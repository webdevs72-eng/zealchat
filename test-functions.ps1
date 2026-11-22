# ═══════════════════════════════════════════════════════════
# Test Cloud Functions from Terminal
# ═══════════════════════════════════════════════════════════
# 
# Prerequisites:
#   1. Start emulator: firebase emulators:start --only functions
#   2. Then run these commands
#
# ═══════════════════════════════════════════════════════════

$BASE_URL = "http://127.0.0.1:5001/flutterpay-b3e07/us-central1"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "🧪 Cloud Function Testing Environment" -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# Test fetchDataPlans
function Test-FetchDataPlans {
    param(
        [Parameter(Mandatory=$false)]
        [string]$Network = "mtn"
    )
    
    Write-Host "📊 Testing fetchDataPlans..." -ForegroundColor Green
    Write-Host "Network: $Network" -ForegroundColor White
    
    $body = @{
        data = @{
            network = $Network
        }
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$BASE_URL/fetchDataPlans" -Method POST -ContentType 'application/json' -Body $body
    
    Write-Host "✅ Response received:" -ForegroundColor Green
    $response.result | ConvertTo-Json -Depth 10
}

# Test purchaseData
function Test-PurchaseData {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Phone,
        [Parameter(Mandatory=$true)]
        [string]$PlanId,
        [Parameter(Mandatory=$true)]
        [string]$Network
    )
    
    Write-Host "📊 Testing purchaseData..." -ForegroundColor Green
    Write-Host "Phone: $Phone, Plan: $PlanId, Network: $Network" -ForegroundColor White
    
    $body = @{
        data = @{
            phone = $Phone
            planId = $PlanId
            network = $Network
        }
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$BASE_URL/purchaseData" -Method POST -ContentType 'application/json' -Body $body
    
    Write-Host "✅ Response received:" -ForegroundColor Green
    $response.result | ConvertTo-Json -Depth 10
}

# Test purchaseAirtime
function Test-PurchaseAirtime {
    param(
        [Parameter(Mandatory=$true)]
        [string]$Phone,
        [Parameter(Mandatory=$true)]
        [decimal]$Amount,
        [Parameter(Mandatory=$true)]
        [string]$Network
    )
    
    Write-Host "📊 Testing purchaseAirtime..." -ForegroundColor Green
    Write-Host "Phone: $Phone, Amount: ₦$Amount, Network: $Network" -ForegroundColor White
    
    $body = @{
        data = @{
            phone = $Phone
            amount = $Amount
            network = $Network
        }
    } | ConvertTo-Json
    
    $response = Invoke-RestMethod -Uri "$BASE_URL/purchaseAirtime" -Method POST -ContentType 'application/json' -Body $body
    
    Write-Host "✅ Response received:" -ForegroundColor Green
    $response.result | ConvertTo-Json -Depth 10
}

# Menu
Write-Host "Available Commands:" -ForegroundColor Cyan
Write-Host "  Test-FetchDataPlans -Network 'mtn'" -ForegroundColor White
Write-Host "  Test-PurchaseData -Phone '08012345678' -PlanId 'PSPLAN_123' -Network 'mtn'" -ForegroundColor White
Write-Host "  Test-PurchaseAirtime -Phone '08012345678' -Amount 100 -Network 'mtn'" -ForegroundColor White
Write-Host ""
Write-Host "Example:" -ForegroundColor Yellow
Write-Host "  Test-FetchDataPlans -Network 'mtn'" -ForegroundColor Gray
Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
