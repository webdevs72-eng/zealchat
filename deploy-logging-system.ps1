# Deploy API Logging System
# This creates a comprehensive logging system for all StroWallet operations

Write-Host "📊 Deploying API Logging System..." -ForegroundColor Cyan
Write-Host ""

# Navigate to functions directory
Write-Host "📂 Navigating to functions directory..." -ForegroundColor Yellow
cd functions

# Install dependencies if needed
if (-not (Test-Path "node_modules")) {
    Write-Host "📦 Installing dependencies..." -ForegroundColor Yellow
    npm install
}

# Deploy logging functions
Write-Host ""
Write-Host "☁️  Deploying logging functions..." -ForegroundColor Yellow
firebase deploy --only functions:getAPILogs,functions:getRecentErrors

if ($LASTEXITCODE -ne 0) {
    Write-Host ""
    Write-Host "❌ Function deployment failed!" -ForegroundColor Red
    cd ..
    exit 1
}

# Return to project root
cd ..

# Deploy Firestore rules
Write-Host ""
Write-Host "🔐 Deploying Firestore rules..." -ForegroundColor Yellow
firebase deploy --only firestore:rules

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✅ Logging system deployed successfully!" -ForegroundColor Green
    Write-Host ""
    Write-Host "📊 What was deployed:" -ForegroundColor Cyan
    Write-Host "  - apiLogger.ts (helper functions)" -ForegroundColor White
    Write-Host "  - getAPILogs (Cloud Function)" -ForegroundColor White
    Write-Host "  - getRecentErrors (Cloud Function)" -ForegroundColor White
    Write-Host "  - Firestore rules for strowallet_api_logs collection" -ForegroundColor White
    Write-Host ""
    Write-Host "📝 Features:" -ForegroundColor Cyan
    Write-Host "  ✅ Logs all virtual account creations" -ForegroundColor White
    Write-Host "  ✅ Logs all bill payments (airtime, data, etc.)" -ForegroundColor White
    Write-Host "  ✅ Logs all webhook events" -ForegroundColor White
    Write-Host "  ✅ Logs balance checks" -ForegroundColor White
    Write-Host "  ✅ Logs wallet transactions" -ForegroundColor White
    Write-Host "  ✅ Admin-only query functions" -ForegroundColor White
    Write-Host "  ✅ Statistics and analytics" -ForegroundColor White
    Write-Host ""
    Write-Host "🔍 View logs in Firestore:" -ForegroundColor Cyan
    Write-Host "  Collection: strowallet_api_logs" -ForegroundColor White
    Write-Host ""
    Write-Host "🧪 Test it:" -ForegroundColor Cyan
    Write-Host "  1. Create a virtual account in your app" -ForegroundColor White
    Write-Host "  2. Check Firestore - strowallet_api_logs" -ForegroundColor White
    Write-Host "  3. You should see a log entry with all details" -ForegroundColor White
    Write-Host ""
    Write-Host "📖 Full documentation: API_LOGGING_SYSTEM.md" -ForegroundColor Cyan
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "❌ Deployment failed!" -ForegroundColor Red
    Write-Host "Check the error messages above." -ForegroundColor Red
    Write-Host ""
}
