# Deploy Virtual Account Cloud Function
# This fixes the CORS error by using Cloud Functions as a proxy

Write-Host "🚀 Deploying Virtual Account Fix..." -ForegroundColor Cyan
Write-Host ""

# Navigate to functions directory
Write-Host "📂 Navigating to functions directory..." -ForegroundColor Yellow
cd functions

# Check if node_modules exists
if (-not (Test-Path "node_modules")) {
    Write-Host "📦 Installing dependencies..." -ForegroundColor Yellow
    npm install
}

# Deploy the Cloud Function
Write-Host ""
Write-Host "☁️  Deploying createVirtualAccount function..." -ForegroundColor Yellow
firebase deploy --only functions:createVirtualAccount

# Check deployment status
if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "✅ Deployment successful!" -ForegroundColor Green
    Write-Host ""
    Write-Host "📝 Next Steps:" -ForegroundColor Cyan
    Write-Host "1. Whitelist Cloud Functions IP in StroWallet dashboard" -ForegroundColor White
    Write-Host "   - Login to https://strowallet.com" -ForegroundColor White
    Write-Host "   - Go to Settings → API Settings → IP Whitelist" -ForegroundColor White
    Write-Host "   - Add: 0.0.0.0/0 (for testing) or Google Cloud IP ranges" -ForegroundColor White
    Write-Host ""
    Write-Host "2. Test virtual account creation:" -ForegroundColor White
    Write-Host "   flutter run -d chrome" -ForegroundColor White
    Write-Host ""
    Write-Host "3. Check logs if issues occur:" -ForegroundColor White
    Write-Host "   firebase functions:log --only createVirtualAccount" -ForegroundColor White
    Write-Host ""
} else {
    Write-Host ""
    Write-Host "❌ Deployment failed!" -ForegroundColor Red
    Write-Host "Check the error messages above and try again." -ForegroundColor Red
    Write-Host ""
}

# Return to project root
cd ..
