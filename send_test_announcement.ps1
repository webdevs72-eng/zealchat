# ZealChat - Send Test FCM Announcement
# This script creates a test announcement notification via Firestore

Write-Host "================================================" -ForegroundColor Cyan
Write-Host "   ZealChat - Test FCM Announcement System" -ForegroundColor Cyan
Write-Host "================================================" -ForegroundColor Cyan
Write-Host ""
Write-Host "This will send a test FCM push notification to" -ForegroundColor Yellow
Write-Host "all users subscribed to the 'announcements' topic." -ForegroundColor Yellow
Write-Host ""
Write-Host "Prerequisites:" -ForegroundColor White
Write-Host "  ✓ App is running on your device" -ForegroundColor Green
Write-Host "  ✓ User is logged in" -ForegroundColor Green
Write-Host "  ✓ User subscribed to topics (happens on login)" -ForegroundColor Green
Write-Host "  ✓ Cloud Functions are deployed" -ForegroundColor Green
Write-Host ""

# Create unique ID for this test
$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$testId = "test_fcm_$timestamp"

Write-Host "Creating test notification..." -ForegroundColor Yellow
Write-Host "Test ID: $testId" -ForegroundColor Gray
Write-Host ""

# Create JSON payload
$jsonData = @{
    topic = "announcements"
    title = "🔔 Test FCM Notification"
    body = "This is a test announcement sent at $(Get-Date -Format 'HH:mm:ss'). If you see this, FCM is working!"
    data = @{
        type = "announcement"
        announcement_id = $testId
        priority = "high"
        target_audience = "all"
        click_action = "FLUTTER_NOTIFICATION_CLICK"
    }
    status = "pending"
} | ConvertTo-Json -Depth 3

# Save to temp file
$tempFile = "$env:TEMP\fcm_test_payload.json"
$jsonData | Out-File -FilePath $tempFile -Encoding UTF8

Write-Host "Payload created:" -ForegroundColor White
Write-Host $jsonData -ForegroundColor Gray
Write-Host ""

# Use Firebase CLI to write to Firestore
Write-Host "Sending to Firestore..." -ForegroundColor Yellow
$result = firebase firestore:write "fcm_topic_notifications/$testId" --data-file $tempFile --project flutterpay-b3e07 2>&1

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "================================================" -ForegroundColor Green
    Write-Host "✅ Test notification request created!" -ForegroundColor Green
    Write-Host "================================================" -ForegroundColor Green
    Write-Host ""
    Write-Host "What happens next:" -ForegroundColor Cyan
    Write-Host "  1. Cloud Function triggers (2-5 seconds)" -ForegroundColor White
    Write-Host "  2. FCM sends to 'announcements' topic" -ForegroundColor White
    Write-Host "  3. Notification appears on subscribed devices" -ForegroundColor White
    Write-Host ""
    Write-Host "Check your device now!" -ForegroundColor Yellow
    Write-Host ""
    
    # Wait and check status
    Write-Host "Waiting 5 seconds to check status..." -ForegroundColor Gray
    Start-Sleep -Seconds 5
    
    Write-Host ""
    Write-Host "Checking Cloud Function status..." -ForegroundColor Yellow
    firebase functions:log --only sendFCMTopicNotification 2>&1 | Select-Object -Last 10
    
    Write-Host ""
    Write-Host "To verify in Firebase Console:" -ForegroundColor Cyan
    Write-Host "  1. Firestore → fcm_topic_notifications → $testId" -ForegroundColor White
    Write-Host "  2. Check 'status' field (should be 'sent')" -ForegroundColor White
    Write-Host "  3. Functions → Logs (for detailed execution)" -ForegroundColor White
    
} else {
    Write-Host ""
    Write-Host "❌ Failed to create notification request" -ForegroundColor Red
    Write-Host "Error: $result" -ForegroundColor Red
    Write-Host ""
    Write-Host "Make sure:" -ForegroundColor Yellow
    Write-Host "  - Firebase CLI is logged in: firebase login" -ForegroundColor White
    Write-Host "  - Project is correct: firebase use flutterpay-b3e07" -ForegroundColor White
}

Write-Host ""
Write-Host "================================================" -ForegroundColor Cyan
Write-Host "Press any key to exit..." -ForegroundColor Gray
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
