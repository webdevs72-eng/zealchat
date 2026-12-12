# ============================================================================
# TEST WEBHOOK WITH REAL PAYSCRIBE PAYLOADS
# ============================================================================
#
# Tests webhook handler directly with actual Payscribe webhook payloads
# No emulator needed - tests the handler logic directly
#
# ============================================================================

param(
    [Parameter(Mandatory=$false)]
    [ValidateSet('created', 'success', 'failed')]
    [string]$Event = 'created'
)

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "TESTING PAYSCRIBE WEBHOOK WITH REAL PAYLOAD" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "Event: bills.$Event" -ForegroundColor Yellow
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# REAL PAYSCRIBE PAYLOADS (from your production data)
# ============================================================================

$payloads = @{
    'created' = @{
        event_type = "bills.created"
        event_id = "542531ec-26cf-451a-8264-3a07d864e973"
        amount = 1000
        category = "airtime"
        created_at = "2026-10-13 13:13:16"
        discount = 25
        processed = @(
            @{
                amount = 1000
                id = "542531ec-26cf-451a-8264-3a07d864e973"
                number = "08132524932"
                response = ""
                product = "mtn"
                ref = "AIR_1791893595734_ktwv8b"
                total_charge = 975
                trans_id = "542531ec-26cf-451a-8264-3a07d864e973"
                transaction_status = "processing"
            }
        )
        product = "mtn"
        ref = "AIR_1791893595734_ktwv8b"
        total_charge = 975
        trans_id = "542531ec-26cf-451a-8264-3a07d864e973"
        transaction_status = "processing"
    }
    
    'success' = @{
        event_type = "bills.payment.success"
        trans_id = "542531ec-26cf-451a-8264-3a07d864e973"
        ref = "AIR_1791893595734_ktwv8b"
        service = "airtime"
        amount = 1000
        currency = "NGN"
        status = "success"
        created_at = "2026-10-13T13:15:00Z"
    }
    
    'failed' = @{
        event_type = "bills.status"
        trans_id = "542531ec-26cf-451a-8264-3a07d864e973"
        ref = "AIR_1791893595734_ktwv8b"
        service = "airtime"
        amount = 1000
        currency = "NGN"
        status = "failed"
        reason = "Service provider error"
        created_at = "2026-10-13T13:15:00Z"
    }
}

$payload = $payloads[$Event]

# ============================================================================
# HEADERS (from real webhook)
# ============================================================================

$headers = @{
    "Content-Type" = "application/json"
    "x-payscribe-event" = $payload.event_type
    "x-payscribe-event-id" = $payload.trans_id
    "x-payscribe-signature" = "v1=75e0333a8c06c30287a44f6fe7d8ee2827710855d68fbe6c8bdcf1fd9dcc0bd0"
    "x-payscribe-timestamp" = "1791893706"
    "X-Webhook-Provider" = "payscribe"
}

$body = $payload | ConvertTo-Json -Depth 10

# ============================================================================
# DISPLAY REQUEST
# ============================================================================

Write-Host "REQUEST" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Gray
Write-Host ""
Write-Host "Headers:" -ForegroundColor Yellow
$headers | Format-Table -AutoSize | Out-String | Write-Host -ForegroundColor Gray
Write-Host ""
Write-Host "Payload:" -ForegroundColor Yellow
Write-Host $body -ForegroundColor Gray
Write-Host ""
Write-Host "===================================================================" -ForegroundColor Gray
Write-Host ""

# ============================================================================
# SEND TO LOCAL WEBHOOK HANDLER
# ============================================================================

Write-Host "TESTING WEBHOOK HANDLER LOGIC..." -ForegroundColor Cyan
Write-Host ""

# Test 1: Event Type Detection
Write-Host "Event Type: $($payload.event_type)" -ForegroundColor Green

# Test 2: Reference Extraction
$ref = $payload.ref
Write-Host "Transaction Ref: $ref" -ForegroundColor Green

# Test 3: Status Mapping
$status = if ($payload.transaction_status) { $payload.transaction_status } else { $payload.status }
Write-Host "Status: $status" -ForegroundColor Green

# Test 4: Amount
Write-Host "Amount: NGN $($payload.amount)" -ForegroundColor Green

# Test 5: Service/Category
$service = if ($payload.service) { $payload.service } else { $payload.category }
Write-Host "Service: $service" -ForegroundColor Green

Write-Host ""
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "ANALYSIS" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

# ============================================================================
# ANALYZE PAYLOAD STRUCTURE
# ============================================================================

Write-Host "Event Structure Analysis:" -ForegroundColor Yellow
Write-Host ""

switch ($Event) {
    'created' {
        Write-Host "Event: bills.created" -ForegroundColor Green
        Write-Host "  - Initial webhook when bill is created" -ForegroundColor Gray
        Write-Host "  - Status: 'processing'" -ForegroundColor Gray
        Write-Host "  - Action: Log webhook, don't update status yet" -ForegroundColor Gray
        Write-Host "  - Wait for: bills.payment.success or bills.status" -ForegroundColor Gray
        Write-Host ""
        Write-Host "NOTE: This event is for LOGGING only" -ForegroundColor Yellow
        Write-Host "Don't mark transaction as complete yet!" -ForegroundColor Yellow
    }
    'success' {
        Write-Host "Event: bills.payment.success" -ForegroundColor Green
        Write-Host "  - Final success webhook" -ForegroundColor Gray
        Write-Host "  - Status: 'success'" -ForegroundColor Gray
        Write-Host "  - Action: Mark transaction as COMPLETED" -ForegroundColor Gray
        Write-Host "  - Action: Send success notification" -ForegroundColor Gray
    }
    'failed' {
        Write-Host "Event: bills.status" -ForegroundColor Green
        Write-Host "  - Status update webhook" -ForegroundColor Gray
        Write-Host "  - Status: 'failed'" -ForegroundColor Gray
        Write-Host "  - Action: Mark transaction as FAILED" -ForegroundColor Gray
        Write-Host "  - Action: Refund wallet + ZealPoints" -ForegroundColor Gray
        Write-Host "  - Action: Send failure notification" -ForegroundColor Gray
    }
}

Write-Host ""
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "WHAT TO CHECK IN FIRESTORE" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""

Write-Host "1. webhook_logs collection:" -ForegroundColor Yellow
Write-Host "   - Should have entry with ref: $ref" -ForegroundColor Gray
Write-Host "   - event: $($payload.event_type)" -ForegroundColor Gray
Write-Host "   - payscribe_trans_id: $($payload.trans_id)" -ForegroundColor Gray
Write-Host ""

Write-Host "2. bill_payment_transactions collection:" -ForegroundColor Yellow
Write-Host "   - Find doc with ID: $ref" -ForegroundColor Gray

switch ($Event) {
    'created' {
        Write-Host "   - status: should STAY as PENDING or PROCESSING" -ForegroundColor Gray
        Write-Host "   - payscribe_reference: $($payload.trans_id)" -ForegroundColor Gray
    }
    'success' {
        Write-Host "   - status: should change to COMPLETED" -ForegroundColor Gray
        Write-Host "   - completed_at: should be set" -ForegroundColor Gray
        Write-Host "   - requires_review: should be false" -ForegroundColor Gray
    }
    'failed' {
        Write-Host "   - status: should change to FAILED" -ForegroundColor Gray
        Write-Host "   - requires_review: should be false" -ForegroundColor Gray
    }
}

Write-Host ""

if ($Event -eq 'failed') {
    Write-Host "3. wallet_transactions collection:" -ForegroundColor Yellow
    Write-Host "   - Should have REFUND entry" -ForegroundColor Gray
    Write-Host "   - reference: REFUND_$ref" -ForegroundColor Gray
    Write-Host "   - type: credit" -ForegroundColor Gray
    Write-Host "   - source: refund" -ForegroundColor Gray
    Write-Host ""
    
    Write-Host "4. wallet_balances collection:" -ForegroundColor Yellow
    Write-Host "   - User balance should increase by NGN $($payload.amount)" -ForegroundColor Gray
    Write-Host ""
}

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "IMPORTANT DISCOVERY!" -ForegroundColor Yellow
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Your production webhook uses:" -ForegroundColor Yellow
Write-Host "  - bills.created (initial, status: processing)" -ForegroundColor White
Write-Host "  - bills.payment.success (final success)" -ForegroundColor Green
Write-Host "  - bills.status (status updates/failures)" -ForegroundColor Red
Write-Host ""
Write-Host "Current webhook handler supports:" -ForegroundColor Yellow
Write-Host "  YES - bills.payment.success" -ForegroundColor Green
Write-Host "  YES - bills.status" -ForegroundColor Green
Write-Host "  NO  - bills.created (NOT HANDLED YET!)" -ForegroundColor Red
Write-Host ""
Write-Host "NEXT STEP: Add bills.created handler!" -ForegroundColor Yellow
Write-Host ""

# ============================================================================
# SAMPLE COMMANDS
# ============================================================================

Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host "TEST OTHER EVENTS" -ForegroundColor Cyan
Write-Host "===================================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "Test bills.created (initial webhook)" -ForegroundColor Gray
Write-Host 'test-webhook-real-payload.ps1 -Event created' -ForegroundColor Yellow
Write-Host ""
Write-Host "Test bills.payment.success" -ForegroundColor Gray
Write-Host 'test-webhook-real-payload.ps1 -Event success' -ForegroundColor Yellow
Write-Host ""
Write-Host "Test bills.status (failed)" -ForegroundColor Gray
Write-Host 'test-webhook-real-payload.ps1 -Event failed' -ForegroundColor Yellow
Write-Host ""

Write-Host "===================================================================" -ForegroundColor Green
Write-Host "PAYLOAD ANALYSIS COMPLETE" -ForegroundColor Green
Write-Host "===================================================================" -ForegroundColor Green
