#Requires -Version 5.1
<#
ft135_update_test.ps1 — essai automatique de la mise à jour silencieuse
(FT-135, AC-11), sur un vrai Windows (runner GitHub), sans rien publier.

À partir du dossier préparé par tool/package_windows.ps1
(build\dist\proxyforge-<version>\), compile deux installeurs d'essai
(0.1.98 et 0.1.99, jamais publiés), puis :

  1. installe 0.1.98 en silencieux, sans /RELAUNCH : l'app ne doit pas
     démarrer ; unins000.exe doit être à côté de l'exe (type « installée ») ;
  2. lance l'app, pose des témoins dans les dossiers utilisateur et le
     registre ;
  3. fait ce que fait l'app sur « Redémarrer » : démarre l'installeur 0.1.99
     avec les arguments de silentInstallArguments, puis ferme l'app ;
     attend : version 0.1.99 installée, app relancée, témoins intacts ;
  4. même chose avec l'app laissée ouverte (l'installeur doit la fermer) ;
  5. installation silencieuse sans /RELAUNCH : l'app ne doit pas repartir.

Ne prouve pas l'absence d'alerte SmartScreen (pas de session interactive
ordinaire) : c'est l'essai à la main (AC-12).

Usage : pwsh tool/qa/ft135_update_test.ps1   (après package_windows.ps1)
Sortie : code = nombre de vérifications en échec ; journaux dans
build\ft135\journaux avec espace\.
#>
[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

$InCi = $env:GITHUB_ACTIONS -eq 'true'
$script:Failed = 0

# GitHub ne garde que 10 annotations « notice » par étape : les « ok » sont
# regroupés dans un bilan final (une annotation par tranche de 15 lignes).
$script:Passed = New-Object System.Collections.Generic.List[string]
function Note([string]$Message) {
  Write-Host "ok : $Message"
  $script:Passed.Add($Message)
}
function Write-Summary {
  if (-not $InCi) { return }
  $n = $script:Passed.Count
  for ($i = 0; $i -lt $n; $i += 15) {
    $chunk = $script:Passed.GetRange($i, [Math]::Min(15, $n - $i))
    $text = "ok ($($i + 1)-$($i + $chunk.Count)/$n) : " + ($chunk -join ' | ')
    Write-Host ('::notice title=FT-135 bilan::' + ($text -replace '%', '%25'))
  }
}
function Fail([string]$Message) {
  [Console]::Error.WriteLine("ÉCHEC : $Message")
  if ($InCi) { Write-Host ('::error title=FT-135::' + ($Message -replace '%', '%25' -replace "`r", '' -replace "`n", '%0A')) }
  $script:Failed++
}
function Check([bool]$Condition, [string]$Ok, [string]$Ko) {
  if ($Condition) { Note $Ok } else { Fail $Ko }
}

# Toute exception du script devient une annotation lisible sans connexion.
trap {
  Fail "exception du script (ligne $($_.InvocationInfo.ScriptLineNumber)) : $($_.Exception.Message)"
  Write-Summary
  exit 99
}

$Root = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
Set-Location $Root

# Arguments de l'app (lib/features/update/domain/installer_arguments.dart),
# à garder identiques (vérifié par test/windows/installer_relaunch_test.dart).
$SilentArgs = @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS', '/RELAUNCH=1')

# Un argument avec espace est entouré de guillemets en entier, comme le fait
# Process.start de Dart sous Windows.
function Join-Args([string[]]$Arguments) {
  ($Arguments | ForEach-Object { if ($_ -match '\s') { '"' + $_ + '"' } else { $_ } }) -join ' '
}

# --- Installeurs d'essai -----------------------------------------------------

$Dist = Join-Path $Root 'build\dist'
$Stage = if (Test-Path $Dist) { Get-ChildItem $Dist -Directory -Filter 'proxyforge-*' | Select-Object -First 1 } else { $null }
if (-not $Stage) { Fail 'dossier build\dist\proxyforge-* absent : lancer d''abord tool/package_windows.ps1'; exit 1 }

$iscc = (Get-Command iscc -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
if (-not $iscc) {
  $iscc = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
  ) | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $iscc) { Fail 'Inno Setup 6 introuvable'; exit 1 }

$Out = Join-Path $Root 'build\ft135'
$Logs = Join-Path $Out 'journaux avec espace'
if (Test-Path $Out) { Remove-Item -Recurse -Force $Out }
New-Item -ItemType Directory -Force -Path $Logs | Out-Null

$Iss = Join-Path $Root 'windows\installer\proxyforge.iss'
foreach ($v in @('0.1.98', '0.1.99')) {
  & $iscc /Q "/DAppVersion=$v" "/DSourceDir=$($Stage.FullName)" "/DOutputDir=$Out" $Iss | Out-Host
  if ($LASTEXITCODE -ne 0) { Fail "compilation de l'installeur $v en échec (code $LASTEXITCODE)"; exit 1 }
}
$Old = Join-Path $Out 'proxyforge-0.1.98-windows-setup.exe'
$New = Join-Path $Out 'proxyforge-0.1.99-windows-setup.exe'
Note "installeurs d'essai compilés depuis $($Stage.Name) (script proxyforge.iss de la branche)"

# --- Repères -----------------------------------------------------------------

$App = Join-Path $env:LOCALAPPDATA 'Programs\proxyforge'
$Exe = Join-Path $App 'proxyforge.exe'
$UninstallKey = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\{0BDBFB4E-E9D5-4426-A61E-ED70F07FA8EC}_is1'
$Support = Join-Path $env:APPDATA 'dev.thiebaultmateo\proxyforge'
$LocalData = Join-Path $env:LOCALAPPDATA 'dev.thiebaultmateo\proxyforge'
$RegKey = 'HKCU:\Software\proxyforge'

function Installed-Version {
  $item = Get-ItemProperty $UninstallKey -ErrorAction SilentlyContinue
  if ($item) { $item.DisplayVersion } else { $null }
}
function App-Processes {
  @(Get-Process proxyforge -ErrorAction SilentlyContinue | Where-Object {
    try { $_.Path -eq $Exe } catch { $false }
  })
}
function Wait-App([int]$Seconds, [int[]]$NotIds = @()) {
  $deadline = (Get-Date).AddSeconds($Seconds)
  do {
    $p = @(App-Processes | Where-Object { $NotIds -notcontains $_.Id })
    if ($p.Count -gt 0) { return $p }
    Start-Sleep -Milliseconds 500
  } while ((Get-Date) -lt $deadline)
  return @()
}
function Stop-App {
  Get-Process proxyforge -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
  Start-Sleep -Seconds 2
}
function Run-Setup([string]$Setup, [string[]]$Arguments, [int]$TimeoutSeconds = 300) {
  $p = Start-Process -FilePath $Setup -ArgumentList (Join-Args $Arguments) -PassThru
  $null = $p.Handle   # sans lui, ExitCode peut rester vide (Start-Process -PassThru)
  if (-not $p.WaitForExit($TimeoutSeconds * 1000)) {
    Fail "$([IO.Path]::GetFileName($Setup)) toujours en cours après $TimeoutSeconds s"
    return -1
  }
  return $p.ExitCode
}
function Log-Tail([string]$Path) {
  if (Test-Path -LiteralPath $Path) { (Get-Content -LiteralPath $Path -Tail 15) -join "`n" } else { '(journal absent)' }
}

# --- 1. Installation 0.1.98, silencieuse, sans /RELAUNCH ----------------------

$log1 = Join-Path $Logs 'install-0.1.98.log'
$code = Run-Setup $Old @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', "/LOG=$log1")
Check ($code -eq 0) 'installation 0.1.98 : code 0' "installation 0.1.98 : code $code`n$(Log-Tail $log1)"
Check ((Installed-Version) -eq '0.1.98') 'version installée : 0.1.98' "version installée : $(Installed-Version)"
Check (Test-Path (Join-Path $App 'unins000.exe')) 'unins000.exe à côté de proxyforge.exe (type « installée »)' 'unins000.exe absent du dossier du programme'
Start-Sleep -Seconds 5
Check (@(App-Processes).Count -eq 0) 'installation silencieuse sans /RELAUNCH : app non lancée' 'installation silencieuse sans /RELAUNCH : l''app a été lancée'

# --- 2. Premier lancement et témoins -----------------------------------------

Start-Process -FilePath $Exe | Out-Null
$first = @(Wait-App 30)
Check ($first.Count -gt 0) 'app 0.1.98 lancée' 'app 0.1.98 : ne démarre pas'
Start-Sleep -Seconds 10
foreach ($dir in @($Support, $LocalData)) {
  $list = if (Test-Path $dir) { (Get-ChildItem $dir -Recurse -Name) -join ', ' } else { '(absent)' }
  Note "dossier $dir après le premier lancement : $list"
}

New-Item -ItemType Directory -Force -Path (Join-Path $Support 'designs') | Out-Null
New-Item -ItemType Directory -Force -Path $LocalData | Out-Null
$witnesses = @{
  (Join-Path $Support 'ft135-temoin.json')          = '{"temoin":"reglages"}'
  (Join-Path $Support 'designs\ft135-temoin.txt')   = 'design'
  (Join-Path $LocalData 'ft135-temoin.txt')         = 'cache'
}
foreach ($w in $witnesses.GetEnumerator()) { Set-Content -LiteralPath $w.Key -Value $w.Value -NoNewline }
$settings = Join-Path $Support 'settings.json'
$settingsHash = if (Test-Path $settings) { (Get-FileHash $settings).Hash } else { $null }
New-Item -Path $RegKey -Force | Out-Null
New-ItemProperty -Path $RegKey -Name 'ft135_temoin' -Value 'registre' -Force | Out-Null

function Check-Witnesses([string]$Step) {
  foreach ($w in $witnesses.GetEnumerator()) {
    $ok = (Test-Path -LiteralPath $w.Key) -and ((Get-Content -LiteralPath $w.Key -Raw) -eq $w.Value)
    Check $ok "$Step : témoin intact ($($w.Key))" "$Step : témoin perdu ou modifié ($($w.Key))"
  }
  if ($settingsHash) {
    Check ((Get-FileHash $settings).Hash -eq $settingsHash) "$Step : settings.json inchangé" "$Step : settings.json modifié"
  }
  $reg = (Get-ItemProperty -Path $RegKey -Name 'ft135_temoin' -ErrorAction SilentlyContinue)
  Check ($reg -and $reg.ft135_temoin -eq 'registre') "$Step : clé HKCU\Software\proxyforge intacte" "$Step : clé HKCU\Software\proxyforge perdue"
}

# --- 3. Mise à jour comme l'app : installeur démarré, puis l'app se ferme ------

$log2 = Join-Path $Logs 'install-0.1.99.log'
$setup = Start-Process -FilePath $New -ArgumentList (Join-Args ($SilentArgs + "/LOG=$log2")) -PassThru
$null = $setup.Handle
$first | Stop-Process -Force -ErrorAction SilentlyContinue   # exit(0) de l'app
if (-not $setup.WaitForExit(300000)) { Fail 'mise à jour : installeur toujours en cours après 300 s' }
Check ($setup.ExitCode -eq 0) 'mise à jour (app fermée) : code 0' "mise à jour (app fermée) : code $($setup.ExitCode)`n$(Log-Tail $log2)"
Check ((Installed-Version) -eq '0.1.99') 'mise à jour (app fermée) : 0.1.99 installée' "mise à jour (app fermée) : version $(Installed-Version)"
Check (Test-Path -LiteralPath $log2) 'journal écrit dans un dossier avec espace' 'journal absent (argument /LOG avec espace ?)'
$second = @(Wait-App 60 ($first | ForEach-Object Id))
Check ($second.Count -gt 0) 'mise à jour (app fermée) : app relancée par l''installeur' "mise à jour (app fermée) : app non relancée`n$(Log-Tail $log2)"
Check-Witnesses 'mise à jour (app fermée)'

# --- 4. Mise à jour avec l'app restée ouverte --------------------------------

if ($second.Count -eq 0) { Start-Process -FilePath $Exe | Out-Null; $second = @(Wait-App 30) }
$log3 = Join-Path $Logs 'install-0.1.99-app-ouverte.log'
$code = Run-Setup $New ($SilentArgs + "/LOG=$log3")
Check ($code -eq 0) 'mise à jour (app ouverte) : code 0' "mise à jour (app ouverte) : code $code`n$(Log-Tail $log3)"
$third = @(Wait-App 60 ($second | ForEach-Object Id))
Check ($third.Count -gt 0) 'mise à jour (app ouverte) : app fermée puis relancée' "mise à jour (app ouverte) : pas de nouvelle app`n$(Log-Tail $log3)"
Check-Witnesses 'mise à jour (app ouverte)'

# --- 5. Silencieux sans /RELAUNCH : pas de relance ---------------------------

Stop-App
$log4 = Join-Path $Logs 'install-0.1.99-sans-relance.log'
$code = Run-Setup $New @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/CLOSEAPPLICATIONS', "/LOG=$log4")
Check ($code -eq 0) 'silencieux sans /RELAUNCH : code 0' "silencieux sans /RELAUNCH : code $code"
Start-Sleep -Seconds 10
Check (@(App-Processes).Count -eq 0) 'silencieux sans /RELAUNCH : app non relancée' 'silencieux sans /RELAUNCH : app relancée'

Stop-App
if ($script:Failed -eq 0) { Note 'FT-135 : toutes les vérifications sont passées' }
Write-Summary
exit $script:Failed
