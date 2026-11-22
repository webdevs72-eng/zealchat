# Test Call System - Complete Testing Guide

This guide provides step-by-step testing procedures for the new call system.

---

## Before Testing

### 1. Deploy Everything

Follow `DEPLOY_CALL_SYSTEM.md` to:
- ✅ Configure LiveKit credentials
- ✅ Deploy Cloud Functions
- ✅ Set RTDB security rules
- ✅ Build and install Flutter app

### 2. Prepare Test Devices

**You need:**
- 1 × Web browser (caller)
- 1 × Android device (callee)
- USB debugging enabled on Android

---

## Test Scenario 1: Foreground Call (App Open)

**Goal:** Verify calls work when app is in foreground

### Steps:

1. **Open Android app** and keep it in foreground
2. **Start Android logging:**
   ```powershell
   adb logcat -s flutter | Select-String "CallService-RTDB|CallKit|LiveKit|FCM"
   ```

3. **From web browser:** Initiate a call
4. **Watch Android logs** for:
   ```
   🔔 [FCM-Background] INCOMING CALL DETECTED
   ✅ [FCM-Background] CallKit UI shown successfully
   ```

5. **On Android:** Accept the call
6. **Watch logs** for:
   ```
   ✅ [CallKit] User accepted call
   ✅ [LiveKitToken] Token received successfully
   ✅ Connected to LiveKit
   ```

7. **Verify:**
   - ✅ Voice connection established
   - ✅ Audio flows both ways
   - ✅ No echo or distortion

### Expected Timeline:
- **0s:** Call initiated
- **< 1s:** FCM received
- **< 1s:** CallKit UI shown
- **User accepts**
- **< 2s:** LiveKit connected
- **< 3s:** Audio flowing

---

## Test Scenario 2: Background Call (App in Background)

**Goal:** Verify calls work when app is minimized

### Steps:

1. **Open Android app**
2. **Press Home button** (minimize app)
3. **From web:** Initiate a call
4. **Watch Android screen:**
   - CallKit notification should appear immediately
   - Full-screen incoming call UI

5. **Accept the call**
6. **Verify:**
   - ✅ App opens automatically
   - ✅ Navigate to call screen
   - ✅ Audio connects

### Expected Timeline:
Same as Scenario 1

---

## Test Scenario 3: Terminated Call (App Closed) ⚠️ CRITICAL

**Goal:** Verify calls work when app is completely closed

### Steps:

1. **Force stop the Android app:**
   ```powershell
   adb shell am force-stop com.zealchat.app
   ```

2. **Verify app is closed:**
   - No app in recent apps
   - Not running in background

3. **Start logging BEFORE making call:**
   ```powershell
   adb logcat -c
   adb logcat -s flutter | Select-String "FCM-Background|CallKit"
   ```

4. **From web:** Initiate a call

5. **Watch Android device:**
   - CallKit notification should appear
   - Full-screen incoming call UI
   - App should launch automatically

6. **Accept the call**

7. **Verify logs show:**
   ```
   🔔 [FCM-Background] Message received
   🔔 [FCM-Background] INCOMING CALL DETECTED
   📞 [FCM-Background] From: Caller Name
   ✅ [FCM-Background] CallKit UI shown successfully
   ✅ [CallKit] User accepted call
   ```

8. **Verify:**
   - ✅ App launches from terminated state
   - ✅ CallKit UI appears immediately
   - ✅ Audio connects after acceptance

### Expected Timeline:
- **0s:** Call initiated
- **< 1s:** FCM wakes device
- **< 1s:** CallKit UI shown (app still terminated!)
- **User accepts**
- **< 2s:** App launches
- **< 3s:** LiveKit connects
- **< 4s:** Audio flowing

---

## Test Scenario 4: Call Decline

**Goal:** Verify proper handling when user declines

### Steps:

1. **From web:** Initiate a call
2. **On Android:** Decline the call
3. **Watch logs:**
   ```
   ❌ [CallKit] User declined call
   ✅ [CallKit] Call marked as declined in RTDB
   ```

4. **Verify:**
   - ✅ Caller receives "Call declined" notification
   - ✅ Call ends immediately
   - ✅ No resources leaked

---

## Test Scenario 5: Call Timeout (Missed Call)

**Goal:** Verify auto-timeout after 60 seconds

### Steps:

1. **From web:** Initiate a call
2. **On Android:** DO NOT answer
3. **Wait 60 seconds**
4. **Watch logs:**
   ```
   ⏱️ [CallKit] Call timed out (missed)
   ✅ [CallKit] Call marked as missed in RTDB
   ```

5. **Verify:**
   - ✅ CallKit UI disappears
   - ✅ Missed call notification appears
   - ✅ Call archived to Firestore call_history

---

## Test Scenario 6: Multiple Rapid Calls

**Goal:** Verify system handles rapid successive calls

### Steps:

1. **From web:** Make a call
2. **On Android:** Decline
3. **From web:** Immediately make another call
4. **On Android:** Accept
5. **Verify:**
   - ✅ Each call gets unique room name
   - ✅ No interference between calls
   - ✅ Audio works on second call

---

## Test Scenario 7: Network Interruption

**Goal:** Verify graceful handling of network issues

### Steps:

1. **Establish a call**
2. **On Android:** Enable airplane mode for 5 seconds
3. **Disable airplane mode**
4. **Verify:**
   - ✅ LiveKit attempts reconnection
   - ✅ Audio resumes when network returns
   - ✅ No app crash

---

## Verification Checklist

After all tests, verify:

### Firebase Realtime Database
```
calls/
  └── room_123456_abc123/
      ├── caller/
      │   ├── status: "calling" → "connected" → "ended"
      │   └── joined_at: timestamp
      ├── callee/
      │   ├── status: "ringing" → "connected" → "ended"
      │   └── joined_at: timestamp
      └── metadata/
          ├── answered_at: timestamp
          ├── ended_at: timestamp
          └── end_reason: "ended"
```

### Firestore call_history
```
call_history/
  └── {documentId}/
      ├── caller_id
      ├── receiver_id
      ├── status: "ended"
      ├── duration_seconds: 120
      ├── created_at: timestamp
      ├── answered_at: timestamp
      └── ended_at: timestamp
```

### Cloud Functions Logs
```powershell
firebase functions:log --only generateLiveKitToken,sendIncomingCallNotificationRTDB
```

Expected:
```
🔐 [LiveKit] Token generated successfully
📞 [CallNotification-RTDB] FCM sent successfully
```

---

## Performance Benchmarks

### Target Metrics:
- **FCM delivery:** < 1 second
- **CallKit display:** < 1 second after FCM
- **RTDB update latency:** < 100ms
- **LiveKit connection:** < 2 seconds
- **Total time to audio:** < 5 seconds from call initiation

### Measure Performance:

```dart
// Add to call_service_rtdb.dart
final stopwatch = Stopwatch()..start();

// After each step:
print('⏱️ Step X: ${stopwatch.elapsedMilliseconds}ms');
```

---

## Common Issues & Solutions

### Issue: "No CallKit UI appears"

**Debug:**
```powershell
adb logcat -s flutter | Select-String "FCM-Background|CallKit"
```

**Solutions:**
1. Check FCM token exists in profiles collection
2. Verify background handler registered in main.dart
3. Request notification permissions:
   ```dart
   await FlutterCallkitIncoming.requestNotificationPermission();
   ```
4. For Android 14+:
   ```dart
   await FlutterCallkitIncoming.requestFullIntentPermission();
   ```

### Issue: "LiveKit connection fails"

**Debug:**
```
❌ [LiveKitToken] Error generating token
```

**Solutions:**
1. Verify LiveKit credentials in Firebase config:
   ```powershell
   firebase functions:config:get
   ```
2. Check Cloud Function logs:
   ```powershell
   firebase functions:log --only generateLiveKitToken
   ```
3. Verify LiveKit URL format: `wss://project.livekit.cloud`

### Issue: "RTDB permission denied"

**Debug:**
```
❌ [CallService-RTDB] Error creating call: permission-denied
```

**Solutions:**
1. Check RTDB security rules allow authenticated writes
2. Verify user is logged in: `FirebaseAuth.instance.currentUser != null`
3. Check RTDB rules in Firebase Console

### Issue: "Call history not saved"

**Debug:**
Check Firestore logs after call ends

**Solutions:**
1. Verify Firestore permissions allow writes to `call_history`
2. Check archiving logs:
   ```
   📦 [CallService-RTDB] Archiving call to Firestore...
   ```
3. Archiving errors don't block call end (by design)

---

## Load Testing (For 100K Users)

### Simulate Concurrent Calls:

Create a load test script:

```dart
// test/load_test_calls.dart
void main() async {
  final numCalls = 100; // Start small
  
  for (var i = 0; i < numCalls; i++) {
    final roomName = await callService.createCall(...);
    print('Created call $i: $roomName');
    await Future.delayed(Duration(milliseconds: 100));
  }
}
```

### Monitor:
- Firebase RTDB connections: 100K supported
- LiveKit concurrent rooms: Unlimited on Pro plan
- Cloud Functions executions: Auto-scales

---

## Production Monitoring

### Set up Firebase Alerts:

1. Go to Firebase Console → Alerts
2. Create alerts for:
   - Cloud Function errors > 5%
   - RTDB connections > 80% quota
   - Function execution time > 10 seconds

### Monitor LiveKit:

1. Go to LiveKit Cloud Dashboard
2. Watch:
   - Active rooms
   - Egress bandwidth
   - Connection quality

---

## Success Criteria

Call system is production-ready when:

- ✅ All 7 test scenarios pass
- ✅ < 5 second total time to audio
- ✅ Works from terminated state
- ✅ No memory leaks (monitor over 100 calls)
- ✅ Graceful network interruption handling
- ✅ Call history properly archived
- ✅ Cloud Functions 99%+ success rate

---

## Ready to Test?

1. Follow `DEPLOY_CALL_SYSTEM.md` first
2. Run through all 7 test scenarios
3. Check verification checklist
4. Monitor performance
5. Report any issues with full logs

**Good luck testing!** 🧪
