#define AppName "RACKBOX"
#ifndef AppVersion
  #define AppVersion "0.4.1"
#endif
[Setup]
AppId={{86D1C4A6-2E4F-45C2-9AE9-6B2D7E91EC57}
AppName={#AppName}
AppVersion={#AppVersion}
DefaultDirName={localappdata}\Programs\RACKBOX
DefaultGroupName=RACKBOX
PrivilegesRequired=lowest
CloseApplications=yes
RestartApplications=no
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
OutputDir=..\dist
OutputBaseFilename=RACKBOX-Setup-x64
SetupIconFile=..\windows\runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\RACKBOX.exe
[Files]
Source: "..\package\portable\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked
[Icons]
Name: "{group}\RACKBOX"; Filename: "{app}\RACKBOX.exe"; IconFilename: "{app}\RACKBOX.exe"; AppUserModelID: "com.serverbox.SERVERBOX"
Name: "{userdesktop}\RACKBOX"; Filename: "{app}\RACKBOX.exe"; IconFilename: "{app}\RACKBOX.exe"; AppUserModelID: "com.serverbox.SERVERBOX"; Tasks: desktopicon
[Run]
Filename: "{app}\RACKBOX.exe"; Description: "Launch RACKBOX"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
Type: filesandordirs; Name: "{app}\.serverbox-update"
