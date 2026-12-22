; proxyforge.iss - installeur Windows (Inno Setup 6), FT-083.
; Compile par tool/package_windows.ps1, qui passe :
;   /DAppVersion=<version pubspec>  /DSourceDir=<dossier release>  /DOutputDir=<build\dist>
; NON SIGNE (beta) : SmartScreen avertira au lancement (Phase 3.2).

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\build\windows\x64\runner\Release"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\build\dist"
#endif

[Setup]
; AppId fixe : ne jamais le changer (sinon les mises a jour s'installent a cote).
AppId={{0BDBFB4E-E9D5-4426-A61E-ED70F07FA8EC}
AppName=proxyforge
AppVersion={#AppVersion}
AppVerName=proxyforge {#AppVersion}
AppPublisher=dev.thiebaultmateo
; Par utilisateur, sans invite UAC : {autopf} = %LOCALAPPDATA%\Programs.
PrivilegesRequired=lowest
DefaultDirName={autopf}\proxyforge
DisableProgramGroupPage=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
OutputBaseFilename=proxyforge-{#AppVersion}-windows-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\proxyforge.exe
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes

[Languages]
Name: "french"; MessagesFile: "compiler:Languages\French.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[InstallDelete]
; Une mise a jour repart d'un moteur et d'assets propres.
Type: filesandordirs; Name: "{app}\data\flutter_assets"
Type: filesandordirs; Name: "{app}\engine"

[Registry]
; FT-120 : la place de la fenetre, retenue par l'app dans cette cle,
; s'efface a la desinstallation (une mise a jour la garde).
Root: HKCU; Subkey: "Software\proxyforge"; Flags: uninsdeletekey

[Icons]
Name: "{autoprograms}\proxyforge"; Filename: "{app}\proxyforge.exe"
Name: "{autodesktop}\proxyforge"; Filename: "{app}\proxyforge.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\proxyforge.exe"; Description: "{cm:LaunchProgram,proxyforge}"; Flags: nowait postinstall skipifsilent
; FT-135 : mise a jour lancee par l'app (/VERYSILENT ... /RELAUNCH=1) :
; l'app s'est fermee, on la relance. Une installation silencieuse sans ce
; parametre (deploiement) ne lance rien.
Filename: "{app}\proxyforge.exe"; Flags: nowait; Check: ShouldRelaunch

[Code]
function ShouldRelaunch: Boolean;
begin
  Result := WizardSilent and (ExpandConstant('{param:RELAUNCH|0}') = '1');
end;
