# Installs jathra.apk on the phone connected by USB (USB debugging on). Keeps the app's data.
$apk = Join-Path $PSScriptRoot 'jathra.apk'
if (-not (Test-Path $apk)) { throw 'jathra.apk is missing. Run build-apk.ps1 first.' }
$adb = (Get-Command adb -ErrorAction SilentlyContinue).Source
if (-not $adb) { $adb = Join-Path $env:LOCALAPPDATA 'Android\Sdk\platform-tools\adb.exe' }
& $adb install -r $apk
if ($LASTEXITCODE -ne 0) { throw 'Install failed. See "Problems" in install\README.md.' }
