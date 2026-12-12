# Builds the latest 64-bit release APK into this folder. Needs env.local.json in the project root.
$ErrorActionPreference = 'Stop'
Set-Location (Join-Path $PSScriptRoot '..\..')
if (-not (Test-Path 'env.local.json')) { throw 'env.local.json is missing: the app would have no sign-in, sync or globe.' }
flutter build apk --release --split-per-abi --target-platform android-arm64 --dart-define-from-file=env.local.json
if ($LASTEXITCODE -ne 0) { throw 'Build failed.' }
Copy-Item 'build\app\outputs\flutter-apk\app-arm64-v8a-release.apk' (Join-Path $PSScriptRoot 'jathra.apk') -Force
Write-Host "Done: $(Join-Path $PSScriptRoot 'jathra.apk')"
