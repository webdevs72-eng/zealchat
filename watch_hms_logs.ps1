#!/usr/bin/env pwsh
# HMS Comprehensive Logging Monitor

Write-Host "=== HMS CALL LOGGING MONITOR ===" -ForegroundColor Cyan
Write-Host ""
Write-Host "📱 Connected Devices:" -ForegroundColor Yellow
adb devices -l
Write-Host ""

Write-Host "🧹 Clearing old logs..." -ForegroundColor Yellow
adb -s 07484371BB000866 logcat -c
adb -s emulator-5554 logcat -c
Write-Host "✅ Logs cleared`n" -ForegroundColor Green

Write-Host "=== INSTRUCTIONS ===" -ForegroundColor Cyan
Write-Host "1. Make a call from Infinix to Emulator (or vice versa)"
Write-Host "2. Accept the call on the other device"
Write-Host "3. Watch the logs below for detailed HMS information"
Write-Host "4. Press Ctrl+C when done`n"
Write-Host "Starting in 3 seconds..." -ForegroundColor Yellow
Start-Sleep -Seconds 3

Write-Host "`n=== INFINIX DEVICE - COMPREHENSIVE HMS LOGS ===" -ForegroundColor Green
Write-Host "Filter: All HMS-related events with emoji indicators`n" -ForegroundColor Gray

# Watch logs with comprehensive patterns
adb -s 07484371BB000866 logcat | Select-String -Pattern "HMS|🎯|✅|❌|🚪|📝|👤|🎬|🔍|🏠|📊|🔧|📡|🔑|📦|⚠️|🔄|JsonRPCSignal|HMSPeerConnection|onJoin|onError|Track|Peer|Room update|Joining|Auth Token" -CaseSensitive:$false
