# Test Deployed Cloud Functions
# Usage: .\test-deployed-function.ps1 fetchDataPlans '{"network":"mtn"}'

param(
    [Parameter(Mandatory=$true)]
    [string]$FunctionName,
    
    [Parameter(Mandatory=$false)]
    [string]$Data = '{}'
)

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "🧪 Testing Cloud Function: $FunctionName" -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "📥 Input Data: $Data" -ForegroundColor White
Write-Host ""

# Check deployment logs first
Write-Host "📋 Checking recent logs..." -ForegroundColor Cyan
firebase functions:log --only $FunctionName -n 10

Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "💡 To test this function properly, you can:" -ForegroundColor Yellow
Write-Host "1. Use the Flutter app (current method)" -ForegroundColor White
Write-Host "2. Use Firebase Emulator locally: firebase emulators:start" -ForegroundColor White
Write-Host "3. Use Postman/cURL with proper auth tokens" -ForegroundColor White
Write-Host "4. Or just check the logs above after testing in the app" -ForegroundColor White
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
