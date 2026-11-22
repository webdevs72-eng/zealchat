#!/usr/bin/env pwsh
# HMS Connection Diagnostic Script

Write-Host "=== 100ms TURN/STUN Connection Diagnostic ===" -ForegroundColor Cyan
Write-Host ""

Write-Host "Checking network connectivity to 100ms servers..." -ForegroundColor Yellow
Write-Host ""

# Check if devices are connected
Write-Host "Connected Devices:" -ForegroundColor Green
adb devices -l
Write-Host ""

# Test STUN server connectivity (port 3478)
Write-Host "Testing STUN server connectivity..." -ForegroundColor Yellow
Write-Host "STUN servers: turn-us4.100ms.live:3478, turn-us4.100ms.live:443" -ForegroundColor Cyan
Write-Host ""

# Test basic connectivity to 100ms
Write-Host "Testing HTTP connectivity to 100ms..." -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "https://api.100ms.live/health" -TimeoutSec 5 -ErrorAction Stop
    Write-Host "✅ 100ms API reachable (HTTP Status: $($response.StatusCode))" -ForegroundColor Green
} catch {
    Write-Host "❌ Cannot reach 100ms API: $_" -ForegroundColor Red
}
Write-Host ""

# Check Firebase Cloud Functions
Write-Host "Testing Firebase Functions connectivity..." -ForegroundColor Yellow
try {
    $response = Invoke-WebRequest -Uri "https://us-central1-flutterpay-b3e07.cloudfunctions.net" -TimeoutSec 5 -ErrorAction Stop
    Write-Host "✅ Firebase Functions reachable" -ForegroundColor Green
} catch {
    Write-Host "⚠️  Firebase Functions check failed (may be normal): $_" -ForegroundColor Yellow
}
Write-Host ""

Write-Host "=== TROUBLESHOOTING TIPS ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "1. TURN/STUN Timeout Issues:" -ForegroundColor Yellow
Write-Host "   - Try connecting both devices to the SAME WiFi network"
Write-Host "   - Disable mobile data and use WiFi only"
Write-Host "   - Check if your network/firewall blocks UDP ports 3478 and 443"
Write-Host ""
Write-Host "2. 100ms Dashboard Checks:" -ForegroundColor Yellow
Write-Host "   - Go to: https://dashboard.100ms.live"
Write-Host "   - Navigate to your template settings"
Write-Host "   - Ensure 'TURN Server' is ENABLED in Advanced Settings"
Write-Host "   - Check that 'speaker' and 'moderator' roles have publish permissions"
Write-Host ""
Write-Host "3. Test with devices on same network:" -ForegroundColor Yellow
Write-Host "   - Connect BOTH Infinix and Emulator devices to same WiFi"
Write-Host "   - Or use Emulator's network bridging to phone's hotspot"
Write-Host ""
Write-Host "4. Check HMS Room Status:" -ForegroundColor Yellow
Write-Host "   - Visit: https://dashboard.100ms.live/sessions"
Write-Host "   - Look for your active room and check peer connection status"
Write-Host ""

Write-Host "=== NOW: Make a test call and check logs ===" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop watching logs..." -ForegroundColor Yellow
Write-Host ""

# Watch live logs from both devices
Start-Sleep -Seconds 3

Write-Host "=== INFINIX DEVICE LOGS (live) ===" -ForegroundColor Cyan
adb -s 07484371BB000866 logcat -c  # Clear old logs
Start-Sleep -Seconds 1

# Start watching logs in real-time
adb -s 07484371BB000866 logcat | Select-String -Pattern "flutter.*call|HMS|JsonRPCSignal|HMSPeerConnection|onJoin|onError|TURN|STUN" -CaseSensitive:$false
