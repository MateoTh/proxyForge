#Requires -Version 5.1
<#
package_windows.ps1 — construit proxyforge en release sur Windows et produit
les artefacts distribuables (FT-083). NON SIGNÉS : bêta ; SmartScreen
demandera « Informations complémentaires → Exécuter quand même » (signature :
Phase 3.2 de refs/desktop-release/PLAN.md).

Prérequis : Windows, Visual Studio (charge « Développement Desktop en C++ »),
Flutter, moteur d'upscale déposé par tool/fetch_engine.sh. Inno Setup 6 en
option (installeur). Idempotent : réécrit build/dist/.

Usage   :  pwsh tool/package_windows.ps1 [-RequireInstaller]
Sorties :  build/dist/proxyforge-<version>-windows.zip
           build/dist/proxyforge-<version>-windows-setup.exe (si Inno Setup)

En CI : .github/workflows/windows-release.yml.
#>
[CmdletBinding()]
param(
  # Échoue si Inno Setup est absent au lieu de ne produire que le .zip.
  [switch]$RequireInstaller
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest

# En CI, les erreurs remontent aussi en annotations GitHub : lisibles sur la
# page du run et par l'API sans connexion (les logs, eux, l'exigent).
$InCi = $env:GITHUB_ACTIONS -eq 'true'
function Annotate([string]$Message) {
  if ($InCi) { Write-Host ('::error::' + ($Message -replace '%', '%25' -replace "`r", '' -replace "`n", '%0A')) }
}

function Fail([string]$Message) {
  [Console]::Error.WriteLine("erreur : $Message")
  Annotate $Message
  exit 1
}

$Root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
Set-Location $Root

# 1. Le moteur d'upscale doit être présent (sinon l'app sortirait sans upscale).
$Engine = Join-Path $Root 'third_party\engine'
foreach ($f in @('windows\upscayl-bin.exe', 'models\realesrgan-x4plus.bin', 'licenses\NOTICE.txt')) {
  if (-not (Test-Path (Join-Path $Engine $f))) {
    Fail "moteur d'upscale absent ($Engine\$f).`n        Lancez d'abord : bash tool/fetch_engine.sh"
  }
}

# 2. Version depuis pubspec (source unique), sans le numéro de build (+N).
$m = Select-String -Path (Join-Path $Root 'pubspec.yaml') -Pattern '^version:\s*([^+\s]+)' | Select-Object -First 1
if (-not $m) { Fail 'version introuvable dans pubspec.yaml' }
$Version = $m.Matches[0].Groups[1].Value

# 3. Build release (l'install() CMake embarque le moteur sous engine\).
Write-Host "→ flutter build windows --release (version $Version)"
& flutter build windows --release 2>&1 | Tee-Object -Variable BuildLog | Out-Host
$code = $LASTEXITCODE
if ($code -ne 0) {
  # Lignes d'erreur du compilateur / de CMake / de Dart, une annotation chacune.
  $BuildLog | ForEach-Object { "$_" } |
    Where-Object { $_ -match '(: error |error [A-Z]+\d+:|CMake Error|^Error: |: Error: )' } |
    Select-Object -Unique -First 10 | ForEach-Object { Annotate $_ }
  Fail "flutter build windows a échoué (code $code)"
}

$Release = Join-Path $Root 'build\windows\x64\runner\Release'
if (-not (Test-Path (Join-Path $Release 'proxyforge.exe'))) { Fail "exe release introuvable ($Release)" }
if (-not (Test-Path (Join-Path $Release 'engine\upscayl-bin.exe'))) {
  Fail "le build n'a pas embarqué le moteur ($Release\engine) — voir windows/CMakeLists.txt"
}

# 4. Dossier de distribution propre.
$Dist = Join-Path $Root 'build\dist'
$Name = "proxyforge-$Version"
$Stage = Join-Path $Dist $Name
New-Item -ItemType Directory -Force -Path $Dist | Out-Null
if (Test-Path $Stage) { Remove-Item -Recurse -Force $Stage }
Copy-Item -Recurse -Path $Release -Destination $Stage

# 5. Runtime MSVC en déploiement local : l'app (msvcp140, vcruntime140*) et le
#    moteur (vcomp140, OpenMP) ne démarrent pas sur un PC sans « Visual C++
#    Redistributable ». Copies redistribuables de Visual Studio (VC\Redist),
#    repli sur System32.
function Find-RedistDll([string]$Dll, [string]$Folder) {
  $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
  if (Test-Path $vswhere) {
    $vs = & $vswhere -latest -products '*' -property installationPath | Select-Object -First 1
    if ($vs) {
      $hit = Get-ChildItem -Path (Join-Path $vs "VC\Redist\MSVC\*\x64\Microsoft.VC*.$Folder\$Dll") -ErrorAction SilentlyContinue |
        Sort-Object FullName | Select-Object -Last 1
      if ($hit) { return $hit.FullName }
    }
  }
  $sys = Join-Path $env:SystemRoot "System32\$Dll"
  if (Test-Path $sys) { return $sys }
  Fail "$Dll introuvable (Visual Studio VC\Redist ni System32)"
}

foreach ($dll in @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')) {
  $src = Find-RedistDll $dll 'CRT'
  Copy-Item -Force $src (Join-Path $Stage $dll)
  Write-Host "  runtime : $dll ← $src"
}
$src = Find-RedistDll 'vcomp140.dll' 'OpenMP'
Copy-Item -Force $src (Join-Path $Stage 'engine\vcomp140.dll')
Write-Host "  runtime : engine\vcomp140.dll ← $src"

# 6. Archive portable (racine = dossier proxyforge-<version>\).
$Zip = Join-Path $Dist "$Name-windows.zip"
if (Test-Path $Zip) { Remove-Item -Force $Zip }
Compress-Archive -Path $Stage -DestinationPath $Zip -CompressionLevel Optimal
Write-Host "→ $Zip"

# 7. Installeur Inno Setup (optionnel en local, exigé en CI).
$iscc = (Get-Command iscc -ErrorAction SilentlyContinue | Select-Object -First 1 -ExpandProperty Source)
if (-not $iscc) {
  $iscc = @(
    (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe'),
    (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe')
  ) | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $iscc) {
  if ($RequireInstaller) { Fail 'Inno Setup 6 introuvable (ISCC.exe)' }
  Write-Warning 'Inno Setup 6 absent : installeur non produit (le .zip suffit pour tester).'
} else {
  $Iss = Join-Path $Root 'windows\installer\proxyforge.iss'
  & $iscc /Q "/DAppVersion=$Version" "/DSourceDir=$Stage" "/DOutputDir=$Dist" $Iss 2>&1 |
    Tee-Object -Variable IssLog | Out-Host
  $code = $LASTEXITCODE
  if ($code -ne 0) {
    Annotate (($IssLog | ForEach-Object { "$_" } | Select-Object -Last 8) -join "`n")
    Fail "Inno Setup a échoué (code $code)"
  }
  Write-Host "→ $(Join-Path $Dist "$Name-windows-setup.exe")"
}

$size = '{0:N0} Mo' -f ((Get-Item $Zip).Length / 1MB)
Write-Host "ok : proxyforge $Version pour Windows ($size zippé). Non signé : alerte SmartScreen attendue."
