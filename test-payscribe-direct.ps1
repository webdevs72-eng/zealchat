# Test Payscribe Data Lookup API directly
# Replace YOUR_API_KEY with your actual Payscribe public key

param(
    [Parameter(Mandatory=$true)]
    [string]$ApiKey,
    
    [Parameter(Mandatory=$false)]
    [string]$Network = "mtn"
)

$url = "https://api.payscribe.ng/api/v1/data/lookup?network=$Network"

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "🧪 Testing Payscribe Data Lookup API" -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "Network: $Network" -ForegroundColor White
Write-Host "URL: $url" -ForegroundColor Gray
Write-Host ""

try {
    $response = Invoke-RestMethod -Uri $url -Method GET -Headers @{
        "Authorization" = "Bearer $ApiKey"
        "Content-Type" = "application/json"
    }
    
    Write-Host "✅ SUCCESS!" -ForegroundColor Green
    Write-Host ""
    Write-Host "Status: $($response.status)" -ForegroundColor White
    Write-Host "Description: $($response.description)" -ForegroundColor White
    Write-Host ""
    
    if ($response.message.details) {
        $details = $response.message.details
        Write-Host "📊 Response Structure:" -ForegroundColor Cyan
        Write-Host "  Details array length: $($details.Count)" -ForegroundColor White
        
        for ($i = 0; $i -lt $details.Count; $i++) {
            $detail = $details[$i]
            Write-Host ""
            Write-Host "  [$i] Category/Group:" -ForegroundColor Yellow
            Write-Host "      network_name: $($detail.network_name)" -ForegroundColor White
            Write-Host "      category: $($detail.category)" -ForegroundColor White
            Write-Host "      plans array length: $($detail.plans.Count)" -ForegroundColor White
            
            if ($detail.plans.Count -gt 0) {
                Write-Host ""
                Write-Host "      First 3 plans:" -ForegroundColor Cyan
                for ($j = 0; $j -lt [Math]::Min(3, $detail.plans.Count); $j++) {
                    $plan = $detail.plans[$j]
                    Write-Host "        - $($plan.name) (₦$($plan.amount)) [code: $($plan.plan_code)]" -ForegroundColor Gray
                }
            }
        }
        
        Write-Host ""
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
        Write-Host "📦 Full JSON Response:" -ForegroundColor Yellow
        Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
        $response | ConvertTo-Json -Depth 10
    }
    
} catch {
    Write-Host "❌ ERROR!" -ForegroundColor Red
    Write-Host $_.Exception.Message -ForegroundColor Red
    Write-Host ""
    Write-Host $_.Exception -ForegroundColor Gray
}
