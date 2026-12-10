# Build the native Android app and copy the APK to apk\smart_health_monitor.apk.
$androidDir = Join-Path $PSScriptRoot "android"
$apkSource = Join-Path $PSScriptRoot "build\app\outputs\apk\debug\app-debug.apk"
$apkDestination = Join-Path $PSScriptRoot "apk\smart_health_monitor.apk"

Push-Location $androidDir
try {
    & ".\gradlew.bat" assembleDebug
    $buildExitCode = $LASTEXITCODE
} finally {
    Pop-Location
}

if ($buildExitCode -ne 0) {
    exit $buildExitCode
}

if (-not (Test-Path $apkSource)) {
    Write-Error "Build completed but the APK was not found at $apkSource."
    exit 1
}

New-Item -ItemType Directory -Force -Path (Split-Path $apkDestination) | Out-Null
Copy-Item $apkSource $apkDestination -Force
Write-Host "APK ready: $apkDestination" -ForegroundColor Green
