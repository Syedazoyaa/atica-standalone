; ATICA Windows installer (Inno Setup 6).  Compile it with scripts\build_installer.ps1, which
; passes AppVersion (read from the ATICA source), SourceRepo and ProjectRoot.

#ifndef AppVersion
  #error AppVersion is not defined; run scripts\build_installer.ps1
#endif
#ifndef SourceRepo
  #error SourceRepo is not defined; run scripts\build_installer.ps1
#endif
#ifndef ProjectRoot
  #error ProjectRoot is not defined; run scripts\build_installer.ps1
#endif

#define AppName "ATICA"
#define AppDescription "ATICA - Manufacturing Calculations"
#define AppPublisher "Falcon Informatics"
#define AppURL "https://falconinformatics.com/"
#define AppExeName "ATICA.exe"
; the uninstall registry key Inno Setup derives from AppId
#define UninstallKey "Software\Microsoft\Windows\CurrentVersion\Uninstall\{7954469D-33B8-4F6D-AC70-E44135AB8495}_is1"

[Setup]
; AppId identifies the product to Windows for upgrades and uninstall. Never change it.
AppId={{7954469D-33B8-4F6D-AC70-E44135AB8495}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL={#AppURL}
AppSupportURL={#AppURL}
VersionInfoVersion={#AppVersion}.0
VersionInfoProductVersion={#AppVersion}
VersionInfoProductName={#AppName}
VersionInfoCompany={#AppPublisher}
VersionInfoDescription={#AppName} Setup

; Installation for all users under Program Files, so Windows asks for administrator permission.
; With 64-bit install mode {autopf} is "C:\Program Files". There is no per-user fallback.
PrivilegesRequired=admin
DefaultDirName={autopf}\ATICA
DisableProgramGroupPage=yes
DisableDirPage=no
DisableWelcomePage=no
; The only per-user items touched are the optional removal of settings on uninstall and the
; detection of an older per-user copy; both are intentional (see [Code]).
UsedUserAreasWarning=no
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0.17763

LicenseFile={#SourceRepo}\LICENSE
SetupIconFile={#ProjectRoot}\assets\installer_icon.ico
; Falcon Informatics artwork (scripts\make_wizard_images.py), in three sizes for display scaling
WizardImageFile={#ProjectRoot}\assets\wizard\large_100.bmp,{#ProjectRoot}\assets\wizard\large_150.bmp,{#ProjectRoot}\assets\wizard\large_200.bmp
WizardSmallImageFile={#ProjectRoot}\assets\wizard\small_100.bmp,{#ProjectRoot}\assets\wizard\small_150.bmp,{#ProjectRoot}\assets\wizard\small_200.bmp
UninstallDisplayIcon={app}\{#AppExeName}
UninstallDisplayName={#AppName}
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
CloseApplications=yes
OutputDir={#ProjectRoot}\dist\installer
OutputBaseFilename=ATICA_Setup_{#AppVersion}

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Messages]
SetupWindowTitle=Setup - {#AppName} {#AppVersion}
WelcomeLabel1=Welcome to ATICA {#AppVersion}
WelcomeLabel2=ATICA - Manufacturing Calculations, by {#AppPublisher}.%n%nThis wizard installs the ATICA desktop application for all users of this computer.%n%nClose ATICA if it is running, then click Next.

[InstallDelete]
; an upgrade must not keep libraries of the previous version
Type: filesandordirs; Name: "{app}\_internal"
Type: filesandordirs; Name: "{app}\licenses"

[Files]
Source: "{#ProjectRoot}\dist\ATICA\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
; both shortcuts are always created and point to the installed executable
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; Comment: "{#AppDescription}"
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"; WorkingDir: "{app}"; Comment: "{#AppDescription}"

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,ATICA}"; WorkingDir: "{app}"; Flags: nowait postinstall skipifsilent

[Code]
{ ------------------------------------------------------------ product information page }
procedure CreateProductPage;
var
  Page: TOutputMsgMemoWizardPage;
  Text: String;
begin
  Page := CreateOutputMsgMemoPage(wpWelcome, 'About ATICA', 'What you are installing',
    'Product information. The licence agreement follows on the next page.', '');
  Text := '{\rtf1\ansi\deff0{\fonttbl{\f0 Segoe UI;}}\f0\fs18' +
    '{\b\fs26 ATICA - Manufacturing Calculations}\par ' +
    'Organization: {#AppPublisher}\par Version: {#AppVersion}\par\par ' +
    'ATICA is a desktop application and Python library developed by {#AppPublisher} for ' +
    'manufacturing-related engineering calculations and productivity workflows.\par\par ' +
    '{\b What it does}\par ' +
    '\bullet  Unit conversion, including your own custom units\par ' +
    '\bullet  Packaging hierarchies, full packages and remainders\par ' +
    '\bullet  Material and bill-of-materials (BOM) requirements, and capacity from stock\par ' +
    '\bullet  Production batches, time, capacity and quantity limits\par ' +
    '\bullet  Quality: yield, scrap, rework, recovery and wastage\par ' +
    '\bullet  Purchasing order quantities\par ' +
    '\bullet  CSV and Excel import, bulk unit conversion, and export of results\par\par ' +
    '{\b Intended use}\par ' +
    'For people who plan, buy, produce and check manufactured goods. ATICA calculates; it is not an ' +
    'ERP, inventory or scheduling system. This installer provides the desktop application.\par\par ' +
    '{\b Licensing}\par ' +
    'ATICA is released under the GNU General Public License v3.0, shown next. Components included ' +
    'with the application have their own licences; their notices are installed in the "licenses" folder.' +
    '\par}';
  Page.RichEditViewer.RTFText := Text;
end;

{ Inner pages have a small square for their image; widen it to fit the Falcon Informatics logo. }
procedure WidenLogo;
var
  W, H: Integer;
begin
  W := ScaleX(170);
  H := ScaleY(52);
  with WizardForm do
  begin
    WizardSmallBitmapImage.SetBounds(MainPanel.Width - W - ScaleX(8), (MainPanel.Height - H) div 2, W, H);
    WizardSmallBitmapImage.Anchors := [akTop, akRight];
    PageNameLabel.Width := WizardSmallBitmapImage.Left - PageNameLabel.Left - ScaleX(8);
    PageDescriptionLabel.Width := WizardSmallBitmapImage.Left - PageDescriptionLabel.Left - ScaleX(8);
  end;
end;

procedure InitializeWizard;
begin
  CreateProductPage;
  WidenLogo;
end;

{ ------------------------------------------------- an older copy installed for one user only }
function InitializeSetup: Boolean;
var
  Command: String;
  ResultCode: Integer;
begin
  Result := True;
  { Earlier installers put ATICA under the user's AppData. This installer cannot upgrade that copy
    in place, so offer to remove it (its settings are kept) to avoid two copies and two shortcuts. }
  if not RegQueryStringValue(HKEY_CURRENT_USER, '{#UninstallKey}', 'UninstallString', Command) then
    exit;
  if SuppressibleMsgBox('An earlier copy of ATICA is installed for your user account only.' + #13#10#13#10 +
      'Remove it before installing ATICA for all users? Your settings are kept.' + #13#10 +
      'Close it first if it is running.', mbConfirmation, MB_YESNO, IDNO) = IDYES then
    if not ExecAsOriginalUser(RemoveQuotes(Command), '/VERYSILENT /SUPPRESSMSGBOXES /NORESTART', '',
        SW_HIDE, ewWaitUntilTerminated, ResultCode) then
      MsgBox('The earlier copy could not be removed. Remove it from Windows "Installed apps".',
        mbInformation, MB_OK);
end;

{ ------------------------------------------------------------------------- uninstall }
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
begin
  if CurUninstallStep <> usPostUninstall then
    exit;
  { Settings and logs are kept unless the user explicitly asks to remove them.
    The default answer, also used by a silent uninstall, is No. }
  if SuppressibleMsgBox('Also remove your ATICA settings and log files?' + #13#10 + #13#10 +
      'Choose No to keep them for a later installation.', mbConfirmation,
      MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES then
  begin
    RegDeleteKeyIncludingSubkeys(HKEY_CURRENT_USER, 'Software\ATICA\ATICA');
    RegDeleteKeyIfEmpty(HKEY_CURRENT_USER, 'Software\ATICA');
    if not DelTree(ExpandConstant('{userappdata}\ATICA\ATICA'), True, True, True) then
    begin
      { typically another copy of ATICA still has its log open }
      Log('could not remove the data folder completely');
      SuppressibleMsgBox('Some log files are in use and could not be removed:' + #13#10 +
        ExpandConstant('{userappdata}\ATICA\ATICA') + #13#10#13#10 +
        'Close any running ATICA and delete the folder yourself.', mbInformation, MB_OK, IDOK);
    end;
    RemoveDir(ExpandConstant('{userappdata}\ATICA'));
  end;
end;
