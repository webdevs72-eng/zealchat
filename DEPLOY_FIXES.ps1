# Deploy Flutter CallKit Incoming Fixes
# This deploys both Flutter app and Cloud Functions

Write-Host "🚀 Deploying CallKit Incoming Call Fixes" -ForegroundColor Cyan
Write-Host ""

# Step 1: Deploy Cloud Functions
Write-Host "📤 Step 1: Deploying Cloud Functions..." -ForegroundColor Yellow
Set-Location functions
npm run deploy
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Cloud Functions deployment failed!" -ForegroundColor Red
    Set-Location ..
    exit 1
}
Set-Location ..
Write-Host "✅ Cloud Functions deployed" -ForegroundColor Green
Write-Host ""

# Step 2: Build Flutter App
Write-Host "🏗️  Step 2: Building Flutter APK..." -ForegroundColor Yellow
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"
$env:Path = "$env:JAVA_HOME\bin;$env:Path"

flutter build apk --release

if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Flutter build failed!" -ForegroundColor Red
    exit 1
}
Write-Host "✅ APK built successfully" -ForegroundColor Green
Write-Host ""

# Step 3: Install on device
Write-Host "📱 Step 3: Installing on device..." -ForegroundColor Yellow
adb install -r build\app\outputs\flutter-apk\app-release.apk

if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ App installed!" -ForegroundColor Green
    Write-Host ""
    Write-Host "🎉 DEPLOYMENT COMPLETE!" -ForegroundColor Green
    Write-Host ""
    Write-Host "📋 Test Steps:" -ForegroundColor Cyan
    Write-Host "1. Force-stop the app: adb shell am force-stop com.zealchat.com"
    Write-Host "2. Trigger a call from web interface"
    Write-Host "3. You should see NATIVE FULL-SCREEN incoming call UI!"
    Write-Host ""
} else {
    Write-Host "❌ Installation failed" -ForegroundColor Red
}
