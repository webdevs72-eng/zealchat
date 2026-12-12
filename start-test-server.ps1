# Payscribe Test Server Launcher
# PowerShell script to start the test server

Write-Host ""
Write-Host "╔════════════════════════════════════════════════╗" -ForegroundColor Cyan
Write-Host "║   🧪 Starting Payscribe Test Server...        ║" -ForegroundColor Cyan
Write-Host "╚════════════════════════════════════════════════╝" -ForegroundColor Cyan
Write-Host ""

# Check if node_modules exists
if (-not (Test-Path "test-server/node_modules")) {
    Write-Host "📦 Installing dependencies..." -ForegroundColor Yellow
    Set-Location test-server
    npm install
    Set-Location ..
    Write-Host "✅ Dependencies installed!" -ForegroundColor Green
    Write-Host ""
}

# Start the server
Write-Host "🚀 Launching server..." -ForegroundColor Green
Write-Host ""
Set-Location test-server
npm start
