<#
.SYNOPSIS  Check the built application and installer and report their sizes. Exit code 1 on any failure.
.EXAMPLE   .\scripts\verify_build.ps1
#>
param([string]$SourceRepo)
. "$PSScriptRoot\common.ps1"

$repo = Resolve-SourceRepo $SourceRepo
$version = Get-SourceVersion $repo
Assert-ExpectedVersion $version
$script:failures = 0

function Check([string]$Name, [bool]$Ok, [string]$Detail = '') {
    if ($Ok) { Write-Host "  OK    $Name $Detail" }
    else { Write-Host "  FAIL  $Name $Detail"; $script:failures++ }
}

Write-Host 'Output files'
Check 'application executable' (Test-Path $AppExe)
$setup = Join-Path $InstallerDir "ATICA_Setup_$version.exe"
Check 'installer' (Test-Path $setup) $setup
if ($script:failures) { exit 1 }

Write-Host 'Version information'
$info = (Get-Item $AppExe).VersionInfo
Check 'exe ProductVersion' ($info.ProductVersion -eq $version) $info.ProductVersion
Check 'exe FileVersion' ($info.FileVersion -eq $version) $info.FileVersion
Check 'exe ProductName' ($info.ProductName -eq $AppDisplayName) $info.ProductName
Check 'exe CompanyName' ($info.CompanyName -eq $Publisher) $info.CompanyName
$si = (Get-Item $setup).VersionInfo
Check 'installer ProductVersion' ($si.ProductVersion.Trim() -eq $version) $si.ProductVersion.Trim()
Check 'installer ProductName' ($si.ProductName.Trim() -eq $AppDisplayName) $si.ProductName.Trim()
Check 'installer CompanyName' ($si.CompanyName.Trim() -eq $Publisher) $si.CompanyName.Trim()

Write-Host 'Installer script'
$iss = Get-Content -Raw (Join-Path $ProjectRoot 'installer\installer.iss')
Check 'requires administrator' ($iss -match '(?m)^PrivilegesRequired=admin\s*$' -and $iss -notmatch 'PrivilegesRequiredOverridesAllowed')
Check 'installs under Program Files by default' ($iss -match '(?m)^DefaultDirName=\{autopf\}\\ATICA\s*$' -and $iss -notmatch '(?m)^DefaultDirName=.*(localappdata|userpf)')
Check 'destination can be changed' ($iss -match '(?m)^DisableDirPage=no\s*$')
Check 'name is ATICA' ($iss -match '(?m)^#define AppName "ATICA"\s*$')
Check 'licence page shows the unmodified repository LICENSE' ($iss -match '(?m)^LicenseFile=\{#SourceRepo\}\\LICENSE\s*$')
Check 'wizard artwork' (@(Get-ChildItem (Join-Path $ProjectRoot 'assets\wizard') -Filter '*.bmp').Count -eq 6)

Write-Host 'Bundled resources (byte-for-byte equal to the source repository)'
$internal = Join-Path $AppDir '_internal'
$sourceResources = Join-Path $repo 'src\atica\gui\resources'
$files = @(Get-ChildItem -Recurse -File $sourceResources | Where-Object { $_.FullName -notmatch '__pycache__' })
$bad = @()
foreach ($f in $files) {
    $relative = $f.FullName.Substring($sourceResources.Length + 1)
    $copy = Join-Path $internal "atica\gui\resources\$relative"
    if (-not (Test-Path $copy) -or (Get-FileHash $copy).Hash -ne (Get-FileHash $f.FullName).Hash) { $bad += $relative }
}
Check "ATICA resources ($($files.Count) files)" ($bad.Count -eq 0) ($bad -join ', ')
foreach ($relative in @(
        'PySide6\plugins\platforms\qwindows.dll',
        'PySide6\plugins\imageformats\qsvg.dll',
        'PySide6\plugins\imageformats\qico.dll',
        'PySide6\plugins\iconengines\qsvgicon.dll',
        'PySide6\plugins\styles',
        'PySide6\Qt6Svg.dll')) {
    Check $relative (Test-Path (Join-Path $internal $relative))
}
foreach ($name in @('ATICA-LICENSE-GPL-3.0.txt', 'ATICA-THIRD_PARTY_NOTICES.md', 'Font-License-OFL-1.1.txt',
        'STANDALONE_NOTICES.txt', 'Python-LICENSE.txt', 'COMPONENTS.txt')) {
    Check "licenses\$name" (Test-Path (Join-Path $AppDir "licenses\$name"))
}
$stray = @(Get-ChildItem -Recurse -File $AppDir | Where-Object { $_.FullName -match '\\(tests|\.pytest_cache|__pycache__|\.git)\\' -or $_.Name -like '*.spec' })
Check 'no test, cache or project files bundled' ($stray.Count -eq 0)

Write-Host 'Start-up self-test of the frozen application (ATICA.exe --check)'
$log = Join-Path $env:APPDATA 'ATICA\ATICA\atica-gui.log'
$before = if (Test-Path $log) { @(Get-Content $log).Count } else { 0 }
$process = Start-Process -FilePath $AppExe -ArgumentList '--check' -PassThru -WorkingDirectory $env:TEMP
$handle = $process.Handle  # keeps the exit code readable after the process ends
if (-not $process.WaitForExit(90000)) { $process.Kill(); Check 'exits within 90 s' $false }
else { Check 'exit code 0' ($process.ExitCode -eq 0) "(exit $($process.ExitCode))" }
$new = if (Test-Path $log) { @(Get-Content $log | Select-Object -Skip $before) } else { @() }
Check 'no warnings or errors logged during start-up' (@($new | Where-Object { $_ -match 'WARNING|ERROR' }).Count -eq 0) ($new -join ' | ')

Write-Host 'Sizes'
$appBytes = (Get-ChildItem -Recurse -File $AppDir | Measure-Object Length -Sum).Sum
Write-Host ('  application folder : {0:N1} MB in {1} files' -f ($appBytes / 1MB), @(Get-ChildItem -Recurse -File $AppDir).Count)
Write-Host ('  ATICA.exe          : {0:N1} MB' -f ((Get-Item $AppExe).Length / 1MB))
Write-Host ('  installer          : {0:N1} MB ({1:N0} bytes)' -f ((Get-Item $setup).Length / 1MB), (Get-Item $setup).Length)
Write-Host "  installer SHA-256  : $((Get-FileHash $setup).Hash)"

if ($script:failures) { Write-Host "$($script:failures) check(s) FAILED"; exit 1 }
Write-Host 'All checks passed.'
