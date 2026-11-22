# Build script for ZealChat with Java 17
# Sets JAVA_HOME and builds the release APK

Write-Host "🔧 Setting up Java 17..." -ForegroundColor Cyan
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"
$env:Path = "$env:JAVA_HOME\bin;$env:Path"

Write-Host "✓ Java version:" -ForegroundColor Green
java -version

Write-Host "`n🏗️  Building release APK..." -ForegroundColor Cyan
Write-Host "This may take 5-10 minutes on first build..." -ForegroundColor Yellow

flutter build apk --release

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n✅ BUILD SUCCESSFUL!" -ForegroundColor Green
    Write-Host "`nAPK location:" -ForegroundColor Cyan
    Write-Host "  build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor White
    
    Write-Host "`n📱 To install on device:" -ForegroundColor Cyan
    Write-Host "  adb install -r build\app\outputs\flutter-apk\app-release.apk" -ForegroundColor White
} else {
    Write-Host "`n❌ BUILD FAILED" -ForegroundColor Red
    Write-Host "Check the error messages above" -ForegroundColor Yellow
}
