# Deploy Cloud Functions Script
# Run this to deploy your admin functions to Firebase

Write-Host "`n🚀 ZealChat Admin Functions Deployment`n" -ForegroundColor Cyan

# Check if Firebase CLI is installed
Write-Host "Checking Firebase CLI..." -ForegroundColor Yellow
try {
    $firebaseVersion = & firebase --version 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✅ Firebase CLI installed: $firebaseVersion" -ForegroundColor Green
    } else {
        Write-Host "❌ Firebase CLI not found" -ForegroundColor Red
        Write-Host "`nPlease install Firebase CLI:" -ForegroundColor Yellow
        Write-Host "  npm install -g firebase-tools`n" -ForegroundColor White
        exit 1
    }
} catch {
    Write-Host "❌ Firebase CLI not found" -ForegroundColor Red
    Write-Host "`nPlease install Firebase CLI:" -ForegroundColor Yellow
    Write-Host "  npm install -g firebase-tools`n" -ForegroundColor White
    exit 1
}

# Check if functions folder exists
if (!(Test-Path "functions")) {
    Write-Host "❌ functions folder not found" -ForegroundColor Red
    Write-Host "   Make sure you're in the project root directory`n" -ForegroundColor Yellow
    exit 1
}

Write-Host "`n📦 Installing function dependencies..." -ForegroundColor Yellow
Push-Location functions
npm install
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to install dependencies" -ForegroundColor Red
    Pop-Location
    exit 1
}
Pop-Location
Write-Host "✅ Dependencies installed" -ForegroundColor Green

Write-Host "`n🔑 Checking Firebase login..." -ForegroundColor Yellow
$loginStatus = & firebase login:list 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Host "✅ Logged in to Firebase" -ForegroundColor Green
} else {
    Write-Host "⚠️  Not logged in. Opening browser for login..." -ForegroundColor Yellow
    & firebase login
    if ($LASTEXITCODE -ne 0) {
        Write-Host "❌ Login failed" -ForegroundColor Red
        exit 1
    }
}

Write-Host "`n🎯 Setting Firebase project..." -ForegroundColor Yellow
& firebase use flutterpay-b3e07
if ($LASTEXITCODE -ne 0) {
    Write-Host "❌ Failed to set project" -ForegroundColor Red
    exit 1
}

Write-Host "`n🚀 Deploying Cloud Functions..." -ForegroundColor Cyan
Write-Host "   This may take 2-5 minutes...`n" -ForegroundColor Yellow

& firebase deploy --only functions

if ($LASTEXITCODE -eq 0) {
    Write-Host "`n✅ ✅ ✅ DEPLOYMENT SUCCESSFUL! ✅ ✅ ✅`n" -ForegroundColor Green
    Write-Host "Next steps:" -ForegroundColor Cyan
    Write-Host "  1. Hard refresh your browser (Ctrl + Shift + R)" -ForegroundColor White
    Write-Host "  2. Clear browser cache (F12 → Application → Clear storage)" -ForegroundColor White
    Write-Host "  3. Logout and login again" -ForegroundColor White
    Write-Host "  4. Go to Profile → Admin Dashboard" -ForegroundColor White
    Write-Host "`n🎉 Your admin dashboard should now work!`n" -ForegroundColor Green
} else {
    Write-Host "`n❌ Deployment failed" -ForegroundColor Red
    Write-Host "`nCheck the error messages above." -ForegroundColor Yellow
    Write-Host "Common fixes:" -ForegroundColor Yellow
    Write-Host "  - Make sure you have owner/editor access to the Firebase project" -ForegroundColor White
    Write-Host "  - Check if billing is enabled (Cloud Functions require Blaze plan)" -ForegroundColor White
    Write-Host "  - Try: firebase logout, then firebase login`n" -ForegroundColor White
    exit 1
}
