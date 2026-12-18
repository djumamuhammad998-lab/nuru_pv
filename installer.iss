[Setup]
AppName=NURU PV
AppVersion=1.0.9
AppPublisher=Muhamed Muvuma
DefaultDirName={autopf}\NURU PV
DefaultGroupName=NURU PV
OutputDir=.\installer
OutputBaseFilename=NURU_PV_Setup
Compression=lzma2
SolidCompression=yes
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
UninstallDisplayIcon={app}\nuru_pv.exe

[Files]
Source: "build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\NURU PV"; Filename: "{app}\nuru_pv.exe"
Name: "{autodesktop}\NURU PV"; Filename: "{app}\nuru_pv.exe"

[Run]
Filename: "{app}\nuru_pv.exe"; Description: "Lancer NURU PV"; Flags: nowait postinstall skipifsilent