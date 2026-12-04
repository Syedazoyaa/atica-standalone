<#
.SYNOPSIS  Build the ATICA application folder (PyInstaller --onedir) into dist\ATICA.
.EXAMPLE   .\scripts\build_app.ps1
.EXAMPLE   .\scripts\build_app.ps1 -SourceRepo D:\src\atica -Fresh
#>
param(
    [string]$SourceRepo,
    [string]$Python = 'py',        # interpreter that creates the build environment (Python 3.12)
    [switch]$Fresh                 # delete and recreate the build environment
)
. "$PSScriptRoot\common.ps1"

$repo = Resolve-SourceRepo $SourceRepo
$version = Get-SourceVersion $repo
Assert-ExpectedVersion $version
Write-Host "ATICA $version from $repo"

# Never reuse the output of an earlier build.
foreach ($dir in @($BuildDir, $AppDir)) { if (Test-Path $dir) { Remove-Item -Recurse -Force $dir } }

if ($Fresh -and (Test-Path $VenvDir)) { Remove-Item -Recurse -Force $VenvDir }
if (-not (Test-Path $VenvPython)) {
    if ($Python -eq 'py') { Invoke-Native 'py' @('-3.12', '-m', 'venv', $VenvDir) }
    else { Invoke-Native $Python @('-m', 'venv', $VenvDir) }
}

Invoke-Native $VenvPython @('-m', 'pip', 'install', '--disable-pip-version-check', '-q', '-r', (Join-Path $ProjectRoot 'requirements-build.txt'))
# A normal (not editable) install of the shared source: the same code that goes into the wheel.
Invoke-Native $VenvPython @('-m', 'pip', 'install', '--disable-pip-version-check', '-q', '--force-reinstall', '--no-deps', "$repo")
Invoke-Native $VenvPython @('-m', 'pip', 'check', '--disable-pip-version-check')

# -I keeps the current folder off sys.path, so only the installed package can be imported.
Invoke-Native $VenvPython @('-I', (Join-Path $PSScriptRoot 'check_source.py'), $repo, $version)

$env:QT_QPA_PLATFORM = 'offscreen'
Invoke-Native $VenvPython @('-I', (Join-Path $PSScriptRoot 'make_icon.py'), (Join-Path $ProjectRoot 'assets\installer_icon.ico'))
Invoke-Native $VenvPython @('-I', (Join-Path $PSScriptRoot 'make_wizard_images.py'), (Join-Path $ProjectRoot 'assets\wizard'))
Remove-Item Env:QT_QPA_PLATFORM

New-Item -ItemType Directory -Force $BuildDir | Out-Null
# PyInstaller resolves DLL dependencies through PATH. With the developer's PATH it can pick up
# libraries of unrelated programs (e.g. Git's OpenSSL), so build with Windows' own folders only.
$userPath = $env:PATH
$env:PATH = "$env:SystemRoot\System32;$env:SystemRoot"
try {
Invoke-Native $VenvPython @('-I', '-m', 'PyInstaller', '--noconfirm', '--clean',
    '--workpath', (Join-Path $BuildDir 'pyinstaller'), '--distpath', $DistDir, (Join-Path $ProjectRoot 'ATICA.spec'))
}
finally { $env:PATH = $userPath }

if (-not (Test-Path $AppExe)) { throw "PyInstaller finished but $AppExe does not exist." }

Invoke-Native $VenvPython @('-I', (Join-Path $PSScriptRoot 'collect_licenses.py'), $repo, $ProjectRoot, (Join-Path $AppDir 'licenses'))
Write-Host "Application built: $AppExe"
