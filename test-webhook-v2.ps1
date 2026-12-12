# ============================================================================
# WEBHOOK V2 TEST SCRIPT
# ============================================================================
#
# Tests the unified webhook system with sample payloads
#
# Usage:
#   .\test-webhook-v2.ps1 -Provider payscribe -Scenario success
#   .\test-webhook-v2.ps1 -Provider strowallet
#
# ============================================================================

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet('payscribe', 'strowallet', 'vtung')]
    [string]$Provider = 'payscribe',
    
    [Parameter(Mandatory=$false)]
    [ValidateSet('success', 'failed', 'duplicate', 'invalid')]
    [string]$Scenario = 'success',
    
    [Parameter(Mandatory=$false)]
    [string]$Url = 'http://localhost:5001/YOUR_PROJECT/us-central1/unifiedWebhook',
    
    [Parameter(Mandatory=$false)]
    [string]$TransactionRef = ''
)

# Generate test reference if not provided
if ([string]::IsNullOrEmpty($TransactionRef)) {
    $TransactionRef = "TEST_$(Get-Date -Format 'yyyyMMddHHmmss')_$((New-Guid).ToString().Substring(0,8))"
}

Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "🧪 WEBHOOK V2 TEST SCRIPT" -ForegroundColor Cyan
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host "Provider: $Provider" -ForegroundColor Yellow
Write-Host "Scenario: $Scenario" -ForegroundColor Yellow
Write-Host "Reference: $TransactionRef" -ForegroundColor Yellow
Write-Host "URL: $Url" -ForegroundColor Yellow
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# PAYSCRIBE PAYLOADS
# ============================================================================

function Get-PayscribePayload {
    param([string]$Scenario, [string]$Ref)
    
    switch ($Scenario) {
        'success' {
            return @{
                event = "bills.payment.success"
                trans_id = "payscribe-$(New-Guid)"
                ref = $Ref
                service = "airtime"
                amount = 100
                currency = "NGN"
                status = "success"
                created_at = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
            }
        }
        'failed' {
            return @{
                event = "bills.status"
                trans_id = "payscribe-$(New-Guid)"
                ref = $Ref
                service = "data"
                amount = 500
                currency = "NGN"
                status = "failed"
                reason = "Service provider error"
                created_at = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
            }
        }
        'duplicate' {
            return @{
                event = "bills.payment.success"
                trans_id = "DUPLICATE_TEST_123"
                ref = "DUPLICATE_REF_123"
                service = "electricity"
                amount = 1000
                currency = "NGN"
                status = "success"
                created_at = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
            }
        }
        'invalid' {
            return @{
                event = "bills.unknown"
                # Missing required fields
                amount = 100
            }
        }
    }
}

# ============================================================================
# STROWALLET PAYLOADS
# ============================================================================

function Get-StrowalletPayload {
    param([string]$Scenario, [string]$Ref)
    
    switch ($Scenario) {
        'success' {
            return @{
                account_number = "1234567890"
                amount = 5000
                reference = $Ref
                customer_name = "Test User"
                transaction_date = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
                status = "success"
                bank_name = "GTBank"
                narration = "Test wallet funding"
            }
        }
        'failed' {
            return @{
                account_number = "1234567890"
                amount = 5000
                reference = $Ref
                customer_name = "Test User"
                transaction_date = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
                status = "failed"
                bank_name = "GTBank"
                narration = "Failed transaction"
            }
        }
        'duplicate' {
            return @{
                account_number = "1234567890"
                amount = 5000
                reference = "DUPLICATE_STROWALLET_123"
                customer_name = "Test User"
                transaction_date = (Get-Date -Format "yyyy-MM-ddTHH:mm:ssZ")
                status = "success"
                bank_name = "GTBank"
            }
        }
        'invalid' {
            return @{
                # Missing required fields
                amount = 5000
            }
        }
    }
}

# ============================================================================
# GET PAYLOAD
# ============================================================================

$payload = $null

switch ($Provider) {
    'payscribe' {
        $payload = Get-PayscribePayload -Scenario $Scenario -Ref $TransactionRef
    }
    'strowallet' {
        $payload = Get-StrowalletPayload -Scenario $Scenario -Ref $TransactionRef
    }
    'vtung' {
        Write-Host "❌ VTung handler not yet implemented" -ForegroundColor Red
        exit 1
    }
}

# ============================================================================
# PREPARE REQUEST
# ============================================================================

$body = $payload | ConvertTo-Json -Depth 10
$headers = @{
    "Content-Type" = "application/json"
    "X-Webhook-Provider" = $Provider
}

# Add provider-specific signature header (placeholder)
switch ($Provider) {
    'payscribe' {
        $headers["X-Payscribe-Signature"] = "test-signature-$(New-Guid)"
    }
    'strowallet' {
        $headers["X-StroWallet-Signature"] = "test-signature-$(New-Guid)"
    }
}

# ============================================================================
# SEND REQUEST
# ============================================================================

Write-Host "📤 Sending webhook..." -ForegroundColor Cyan
Write-Host ""
Write-Host "Headers:" -ForegroundColor Gray
$headers | Format-Table -AutoSize
Write-Host ""
Write-Host "Body:" -ForegroundColor Gray
Write-Host $body -ForegroundColor Gray
Write-Host ""
Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Cyan

try {
    $response = Invoke-RestMethod `
        -Uri $Url `
        -Method POST `
        -Body $body `
        -Headers $headers `
        -ContentType "application/json" `
        -ErrorAction Stop
    
    Write-Host ""
    Write-Host "✅ SUCCESS" -ForegroundColor Green
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Green
    Write-Host ""
    Write-Host "Response:" -ForegroundColor Green
    $response | ConvertTo-Json -Depth 10 | Write-Host
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Green
    
} catch {
    Write-Host ""
    Write-Host "❌ ERROR" -ForegroundColor Red
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Red
    Write-Host ""
    Write-Host "Status Code: $($_.Exception.Response.StatusCode.value__)" -ForegroundColor Red
    Write-Host "Status Description: $($_.Exception.Response.StatusDescription)" -ForegroundColor Red
    Write-Host ""
    
    if ($_.ErrorDetails.Message) {
        Write-Host "Error Response:" -ForegroundColor Red
        $_.ErrorDetails.Message | Write-Host
    }
    
    Write-Host ""
    Write-Host "═══════════════════════════════════════════════════════════" -ForegroundColor Red
    exit 1
}

# ============================================================================
# INSTRUCTIONS
# ============================================================================

Write-Host ""
Write-Host "📋 NEXT STEPS:" -ForegroundColor Cyan
Write-Host "1. Check Firebase Console logs" -ForegroundColor Gray
Write-Host "2. Verify Firestore collections:" -ForegroundColor Gray
Write-Host "   - webhook_master_logs" -ForegroundColor Yellow
Write-Host "   - webhook_logs" -ForegroundColor Yellow
if ($Provider -eq 'payscribe') {
    Write-Host "   - bill_payment_transactions" -ForegroundColor Yellow
} elseif ($Provider -eq 'strowallet') {
    Write-Host "   - wallet_transactions" -ForegroundColor Yellow
    Write-Host "   - wallet_balances" -ForegroundColor Yellow
}
Write-Host ""

# ============================================================================
# SAMPLE COMMANDS
# ============================================================================

Write-Host "💡 MORE TEST COMMANDS:" -ForegroundColor Cyan
Write-Host ""
Write-Host "# Test Payscribe success" -ForegroundColor Gray
Write-Host ".\test-webhook-v2.ps1 -Provider payscribe -Scenario success" -ForegroundColor Yellow
Write-Host ""
Write-Host "# Test Payscribe failure" -ForegroundColor Gray
Write-Host ".\test-webhook-v2.ps1 -Provider payscribe -Scenario failed" -ForegroundColor Yellow
Write-Host ""
Write-Host "# Test StroWallet funding" -ForegroundColor Gray
Write-Host ".\test-webhook-v2.ps1 -Provider strowallet -Scenario success" -ForegroundColor Yellow
Write-Host ""
Write-Host "# Test duplicate" -ForegroundColor Gray
Write-Host ".\test-webhook-v2.ps1 -Provider payscribe -Scenario duplicate" -ForegroundColor Yellow
Write-Host ""
Write-Host "# Test invalid payload" -ForegroundColor Gray
Write-Host ".\test-webhook-v2.ps1 -Provider payscribe -Scenario invalid" -ForegroundColor Yellow
Write-Host ""
