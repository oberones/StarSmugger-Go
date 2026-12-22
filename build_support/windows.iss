[Setup]
AppId=games.starsmuggler.godot
AppName=Star Smuggler
AppVersion={#GameVersion}
DefaultDirName={localappdata}\Programs\Star Smuggler
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayIcon={app}\StarSmuggler.exe
Compression=lzma2
SolidCompression=yes

[Files]
Source: "{#Payload}\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Star Smuggler"; Filename: "{app}\StarSmuggler.exe"
