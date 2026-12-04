# Shared settings and helpers. Dot-source this file; it does nothing by itself.

Set-StrictMode -Version 2.0
$ErrorActionPreference = 'Stop'

# The version this release is expected to have. It is only a guard: every file and installer field
# is generated from src\atica\version.py in the ATICA repository.
$ExpectedVersion = '0.5.1'
$AppDisplayName = 'ATICA'
$Publisher = 'Falcon Informatics'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$BuildDir = Join-Path $ProjectRoot 'build'
$DistDir = Join-Path $ProjectRoot 'dist'
$AppDir = Join-Path $DistDir 'ATICA'
$AppExe = Join-Path $AppDir 'ATICA.exe'
$InstallerDir = Join-Path $DistDir 'installer'
$VenvDir = Join-Path $ProjectRoot '.venv-build'
$VenvPython = Join-Path $VenvDir 'Scripts\python.exe'

function Resolve-SourceRepo([string]$Path) {
    # Order: -SourceRepo parameter, ATICA_SOURCE environment variable, sibling folder "atica".
    if (-not $Path) { $Path = $env:ATICA_SOURCE }
    if (-not $Path) { $Path = Join-Path (Split-Path -Parent $ProjectRoot) 'atica' }
    if (-not (Test-Path (Join-Path $Path 'src\atica\version.py'))) {
        throw "ATICA source repository not found at '$Path'. Pass -SourceRepo <folder> or set ATICA_SOURCE."
    }
    return (Resolve-Path $Path).Path
}

function Get-SourceVersion([string]$Repo) {
    $text = Get-Content -Raw -Path (Join-Path $Repo 'src\atica\version.py')
    if ($text -notmatch '__version__\s*=\s*"([^"]+)"') { throw 'Could not read __version__ from version.py.' }
    return $Matches[1]
}

function Assert-ExpectedVersion([string]$Version) {
    if ($Version -ne $ExpectedVersion) {
        throw "ATICA source is version $Version but this build expects $ExpectedVersion (see scripts\common.ps1)."
    }
}

function Invoke-Native([string]$Exe, [string[]]$Arguments) {
    # Windows PowerShell does not stop on a failing program, so check the exit code explicitly.
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Failed (exit $LASTEXITCODE): $Exe $($Arguments -join ' ')" }
}

function Find-InnoCompiler {
    $candidates = @(
        $env:ISCC,
        (Join-Path $env:LOCALAPPDATA 'Programs\Inno Setup 6\ISCC.exe'),
        (Join-Path ${env:ProgramFiles(x86)} 'Inno Setup 6\ISCC.exe'),
        (Join-Path $env:ProgramFiles 'Inno Setup 6\ISCC.exe')
    )
    foreach ($c in $candidates) { if ($c -and (Test-Path $c)) { return $c } }
    throw 'Inno Setup 6 (ISCC.exe) not found. Install it (winget install JRSoftware.InnoSetup) or set $env:ISCC.'
}
