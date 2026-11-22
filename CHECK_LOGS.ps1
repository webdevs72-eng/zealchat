# Clear logs first
Write-Host "🧹 Clearing old logs..." -ForegroundColor Cyan
adb logcat -c

Write-Host "📱 Monitoring logs for incoming calls..." -ForegroundColor Green
Write-Host "Trigger a call from your web interface now!" -ForegroundColor Yellow
Write-Host ""

# Monitor relevant logs
adb logcat -s "flutter" "ZealChat" "FCMService" "CallKit" "flutter_callkit_incoming" "FirebaseMessaging" | Select-String -Pattern "(incoming_call|CallKit|flutter_callkit|FCM|background|showCallkitIncoming|ACTION_CALL)"
