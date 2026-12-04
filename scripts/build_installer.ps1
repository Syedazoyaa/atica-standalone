<#
.SYNOPSIS  Compile dist\installer\ATICA_Setup_<version>.exe from dist\ATICA with Inno Setup 6.
.EXAMPLE   .\scripts\build_installer.ps1
#>
param([string]$SourceRepo)
. "$PSScriptRoot\common.ps1"

$repo = Resolve-SourceRepo $SourceRepo
$version = Get-SourceVersion $repo
Assert-ExpectedVersion $version

if (-not (Test-Path $AppDir)) { throw "PyInstaller output not found: $AppDir. Run scripts\build_app.ps1 first." }
if (-not (Test-Path $AppExe)) { throw "Application executable not found: $AppExe. Run scripts\build_app.ps1 first." }
$built = (Get-Item $AppExe).VersionInfo.ProductVersion
if ($built -ne $version) { throw "ATICA.exe is version '$built' but the source is $version. Rebuild the application." }
if (-not (Test-Path (Join-Path $AppDir 'licenses\ATICA-LICENSE-GPL-3.0.txt'))) { throw 'Licence files are missing from the application folder.' }

foreach ($kind in 'large', 'small') {
    if (-not (Test-Path (Join-Path $ProjectRoot "assets\wizard\${kind}_200.bmp"))) { throw 'Wizard artwork is missing. Run scripts\build_app.ps1 first.' }
}

$iscc = Find-InnoCompiler
$setup = Join-Path $InstallerDir "ATICA_Setup_$version.exe"
if (Test-Path $InstallerDir) { Remove-Item -Recurse -Force $InstallerDir }

Invoke-Native $iscc @('/Qp', "/DAppVersion=$version", "/DSourceRepo=$repo", "/DProjectRoot=$ProjectRoot",
    (Join-Path $ProjectRoot 'installer\installer.iss'))

if (-not (Test-Path $setup)) { throw "Inno Setup finished but $setup does not exist." }
Write-Host ("Installer built: {0} ({1:N1} MB)" -f $setup, ((Get-Item $setup).Length / 1MB))
