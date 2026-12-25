#ifndef AppVersion
  #define AppVersion "0.2.3"
#endif

[Setup]
AppId={{8D6E7A91-4E53-4C6F-9B61-AB7D92C51023}
AppName=Audiobooks Player
AppVersion={#AppVersion}
AppPublisher=Audiobooks Player
DefaultDirName={localappdata}\Programs\Audiobooks Player
DefaultGroupName=Audiobooks Player
PrivilegesRequired=lowest
OutputDir=..
OutputBaseFilename=audiobooks-windows-setup
SetupIconFile=runner\resources\app_icon.ico
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
DisableProgramGroupPage=yes

[Files]
Source: "..\build\windows\x64\runner\Release\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\Audiobooks Player"; Filename: "{app}\audiobooks.exe"
Name: "{autodesktop}\Audiobooks Player"; Filename: "{app}\audiobooks.exe"; Tasks: desktopicon

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional icons:"

[Run]
Filename: "{app}\audiobooks.exe"; Description: "Launch Audiobooks Player"; Flags: nowait postinstall skipifsilent
