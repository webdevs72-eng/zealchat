# 🧪 Voice Call System - Testing Guide

## Test Environment Setup

### Requirements
- **2 physical Android devices** (Android 10+)
- **2 different user accounts**
- **Active internet connection** on both devices
- **LiveKit server configured** in admin panel
- **Firebase Cloud Functions deployed**

### Before Testing
```bash
# 1. Deploy Cloud Functions
cd functions
firebase deploy --only functions:sendIncomingCallNotification

# 2. Build and install app
flutter clean
flutter pub get
flutter build apk --release
# or
flutter run --release

# 3. Check LiveKit settings in admin panel
# - URL should be set
# - API key should be set
```

---

## Test Cases

### 🟢 Test 1: Basic Call Flow (App Open)

**Scenario:** User A calls User B while both apps are open

**Steps:**
1. Open app on Device A (User A logged in)
2. Open app on Device B (User B logged in)
3. Device A: Navigate to User B's profile
4. Device A: Tap call button
5. Device B: Should see incoming call screen immediately
6. Device B: Tap Answer
7. Both devices: Verify audio works
8. Both devices: Say "Hello, can you hear me?"
9. Device A: End call

**Expected Results:**
- ✅ Device A shows "Calling..." screen
- ✅ Device B shows incoming call screen within 2 seconds
- ✅ After answer, both show "Call connected"
- ✅ Audio is clear on both sides
- ✅ Speaker is enabled by default
- ✅ Call duration counter starts
- ✅ Call ends cleanly when hung up

**Logs to Check:**
```
Device A:
📞 [CallService] Creating call...
✅ [CallService] Call created: abc123
📞 [ActiveCallScreen] Connecting to LiveKit...
✅ [ActiveCallScreen] Successfully connected
✅ Participant joined: User B

Device B:
📬 Received foreground message
📞 Incoming call notification received
📞 [ActiveCallScreen] Connecting to LiveKit...
✅ Participant joined: User A
```

---

### 🟠 Test 2: Incoming Call (App Closed)

**Scenario:** User A calls User B while B's app is completely closed

**Steps:**
1. Device B: Close app completely (swipe away from recents)
2. Device A: Call User B
3. Wait 5 seconds
4. Device B: Should receive FCM notification
5. Device B: Tap notification
6. Device B: Should open to incoming call screen
7. Device B: Answer call
8. Verify audio works

**Expected Results:**
- ✅ Notification appears within 5 seconds
- ✅ Notification is full-screen or heads-up
- ✅ Shows caller name and "Incoming call"
- ✅ Tapping opens app to call screen
- ✅ Answer/Decline buttons visible
- ✅ Audio works after accepting

**Troubleshooting:**
- No notification? Check FCM token in Firestore
- Delayed notification? Check Cloud Function logs
- Can't answer? Check notification permissions

---

### 🔵 Test 3: Minimize During Call

**Scenario:** User minimizes app during active call

**Steps:**
1. Start a call between Device A and B
2. Both answer, verify audio works
3. Device A: Press home button
4. Device A: Should see persistent notification
5. Wait 30 seconds (call continues)
6. Device A: Tap notification
7. Device A: Should return to call screen
8. Verify audio still works

**Expected Results:**
- ✅ Notification shows immediately after minimizing
- ✅ Notification shows: "📞 VOICE Call"
- ✅ Shows other user's name and duration
- ✅ Duration updates every second
- ✅ "Return to Call" and "End Call" buttons visible
- ✅ Audio continues in background
- ✅ Tapping returns to call screen
- ✅ Call state preserved

**Logs to Check:**
```
📞 [CallForegroundService] Foreground service started
✅ Call foreground service started for call: abc123
🔊 Speakerphone enabled
```

---

### 🟣 Test 4: Speaker Toggle

**Scenario:** Test speaker phone on/off functionality

**Steps:**
1. Start a call
2. Verify speaker is ON by default (loud audio)
3. Tap speaker button
4. Verify speaker turned OFF (earpiece audio)
5. Tap speaker button again
6. Verify speaker turned ON
7. Repeat 3-4 times rapidly
8. Verify it works reliably

**Expected Results:**
- ✅ Speaker ON by default (button highlighted blue)
- ✅ Tapping toggles speaker
- ✅ Icon changes (volume_up ↔ volume_down)
- ✅ Audio actually switches (loud ↔ quiet)
- ✅ No crashes or errors
- ✅ Works every time, not intermittent

**Logs to Check:**
```
🔊 [ActiveCallScreen] Speakerphone enabled
🔊 Speakerphone enabled
🔊 Speakerphone disabled
🔊 Speakerphone enabled (fallback)
```

---

### 🟡 Test 5: Mute Functionality

**Scenario:** Test mute/unmute during call

**Steps:**
1. Start a call
2. Device A: Tap mute button
3. Device A: Speak "Can you hear me?"
4. Device B: Should hear nothing
5. Device A: Unmute
6. Device A: Speak "Can you hear me now?"
7. Device B: Should hear clearly

**Expected Results:**
- ✅ Mute button changes color when active
- ✅ Other user can't hear when muted
- ✅ Other user can hear when unmuted
- ✅ No audio artifacts

---

### 🔴 Test 6: Call Timeout

**Scenario:** No answer, call should timeout

**Steps:**
1. Device A: Call User B
2. Device B: Don't answer
3. Wait 60 seconds
4. Device A: Should see "No answer" and call ends

**Expected Results:**
- ✅ Call rings for 60 seconds
- ✅ Auto-ends after timeout
- ✅ Shows "No answer" message
- ✅ Call status updated to "missed" in Firestore
- ✅ Returns to previous screen

---

### 🟤 Test 7: Network Reconnection

**Scenario:** Network drops and recovers during call

**Steps:**
1. Start a call with good network
2. Device A: Turn off WiFi (or enable airplane mode briefly)
3. Wait 5 seconds
4. Device A: Turn WiFi back on
5. Verify call reconnects

**Expected Results:**
- ✅ "Reconnecting..." banner appears
- ✅ Orange banner at top of screen
- ✅ After network returns, reconnects automatically
- ✅ "Connected" message appears
- ✅ Audio resumes
- ✅ No need to restart call

**Logs to Check:**
```
🔄 [ActiveCallScreen] Connection lost - reconnecting...
✅ [ActiveCallScreen] Reconnected to room
```

---

### ⚫ Test 8: Decline Incoming Call

**Scenario:** User declines an incoming call

**Steps:**
1. Device A: Call User B
2. Device B: See incoming call
3. Device B: Tap Decline
4. Device A: Should see call ended

**Expected Results:**
- ✅ Call ends immediately
- ✅ Device A shows "Call declined" or similar
- ✅ Both return to previous screen
- ✅ Call status updated to "declined"

---

### ⚪ Test 9: End Call from Notification

**Scenario:** End call using persistent notification button

**Steps:**
1. Start a call
2. Device A: Minimize app
3. Device A: Swipe down notification shade
4. Device A: Tap "End Call" button
5. Verify call ends

**Expected Results:**
- ✅ Call ends immediately
- ✅ Notification disappears
- ✅ Device B sees call ended
- ✅ App returns to home state

---

### 🟦 Test 10: Simultaneous Calls (Should Prevent)

**Scenario:** Prevent user from accepting second call while on first

**Steps:**
1. Device A calls Device B
2. Device B answers
3. Device C calls Device B (while B is on call with A)
4. Device B: Should NOT be able to accept

**Expected Results:**
- ✅ Device B doesn't receive second call notification
- ✅ Or receives but shows "Already in a call"
- ✅ Device C sees "User busy" or call not answered
- ✅ First call with A continues unaffected

---

### 🟧 Test 11: Background/Foreground Transitions

**Scenario:** Switch between apps during call

**Steps:**
1. Start a call
2. Minimize app (home button)
3. Open another app (e.g., Chrome)
4. Wait 30 seconds
5. Return to call app
6. Verify call still active

**Expected Results:**
- ✅ Audio continues in background
- ✅ Notification stays visible
- ✅ Returning shows correct call duration
- ✅ Call screen state preserved
- ✅ No audio glitches

---

### 🟨 Test 12: Device Lock During Call

**Scenario:** Lock device screen during call

**Steps:**
1. Start a call
2. Press power button (lock screen)
3. Wait 30 seconds
4. Unlock device
5. Verify call continues

**Expected Results:**
- ✅ Audio continues while locked
- ✅ Lock screen shows call notification
- ✅ Unlocking returns to call or shows notification
- ✅ Call duration correct

---

### 🟩 Test 13: Battery Saver Mode

**Scenario:** Call during battery saver mode

**Steps:**
1. Enable battery saver on device
2. Start a call
3. Minimize app
4. Wait 5 minutes
5. Check if call is still active

**Expected Results:**
- ✅ Call continues despite battery saver
- ✅ Foreground service prevents killing
- ✅ Audio quality maintained
- ✅ No disconnections

---

### 🟪 Test 14: Bluetooth Headset

**Scenario:** Use Bluetooth headset during call

**Steps:**
1. Connect Bluetooth headset
2. Start a call
3. Verify audio routes to headset
4. Disconnect headset
5. Verify audio routes to speaker/earpiece

**Expected Results:**
- ✅ Auto-routes to Bluetooth when connected
- ✅ Speaker button may not work (expected - BT overrides)
- ✅ Disconnecting BT routes to default (speaker/earpiece)
- ✅ No audio loss during transition

---

### 🟫 Test 15: Call Recovery After Crash

**Scenario:** App crashes during call, should recover

**Steps:**
1. Start a call
2. Force-close app (Settings → Apps → Force Stop)
3. Re-open app
4. Check if call state is recovered

**Expected Results:**
- ✅ If < 5 minutes, call may be recoverable
- ✅ Or shows "Previous call ended"
- ✅ Firestore reflects correct call status
- ✅ No hanging "ringing" calls

---

## Performance Benchmarks

### Expected Metrics

| Metric | Target | Acceptable |
|--------|--------|------------|
| Notification delay | < 3s | < 5s |
| Call connect time | < 2s | < 4s |
| Audio latency | < 200ms | < 400ms |
| Battery drain | < 5%/hour | < 10%/hour |
| Memory usage | < 150MB | < 200MB |
| CPU usage (call) | < 20% | < 30% |

### How to Measure

**Notification Delay:**
```
Device A: Note time when "Call created"
Device B: Note time when notification appears
Difference = Delay
```

**Battery Drain:**
```
1. Charge to 100%
2. Start 1-hour call
3. Check battery after call
4. Calculate drain rate
```

---

## Common Issues & Fixes

### Issue: Speaker toggle fails

**Check:**
```dart
// In logs, look for:
❌ Speaker toggle error: ...
```

**Fix:**
- Unplug wired headphones
- Disconnect Bluetooth devices
- Restart app
- Check MODIFY_AUDIO_SETTINGS permission

### Issue: Call disconnects in background

**Check:**
```
// Verify foreground service running
adb logcat | grep ForegroundService
```

**Fix:**
- Ensure FOREGROUND_SERVICE permission
- Check Android battery optimization settings
- Add app to "Do not optimize" list

### Issue: No incoming notification

**Check Firestore:**
```
profiles/{userId}.fcm_token
// Should exist and be recent
```

**Fix:**
- Re-login to refresh token
- Check notification permissions
- Verify Cloud Function deployed
- Check Firebase Functions logs

---

## Automated Testing (Future)

### Integration Tests

```dart
testWidgets('Complete call flow', (tester) async {
  // 1. Start call
  await tester.tap(find.byKey(Key('call_button')));
  await tester.pumpAndSettle();
  
  // 2. Verify call screen
  expect(find.text('Calling...'), findsOneWidget);
  
  // 3. Simulate answer
  // ...
  
  // 4. Verify active state
  expect(find.text('00:00'), findsOneWidget);
  
  // 5. End call
  await tester.tap(find.byKey(Key('end_call_button')));
  await tester.pumpAndSettle();
  
  // 6. Verify ended
  expect(find.text('Calling...'), findsNothing);
});
```

---

## Test Report Template

```
Date: ___________
Tester: ___________
Devices: ___________ & ___________
App Version: ___________

Test Results:
[ ] Test 1: Basic Call Flow - PASS / FAIL
[ ] Test 2: Incoming Call (App Closed) - PASS / FAIL
[ ] Test 3: Minimize During Call - PASS / FAIL
[ ] Test 4: Speaker Toggle - PASS / FAIL
[ ] Test 5: Mute Functionality - PASS / FAIL
[ ] Test 6: Call Timeout - PASS / FAIL
[ ] Test 7: Network Reconnection - PASS / FAIL
[ ] Test 8: Decline Incoming Call - PASS / FAIL
[ ] Test 9: End Call from Notification - PASS / FAIL
[ ] Test 10: Simultaneous Calls - PASS / FAIL
[ ] Test 11: Background/Foreground - PASS / FAIL
[ ] Test 12: Device Lock - PASS / FAIL
[ ] Test 13: Battery Saver - PASS / FAIL
[ ] Test 14: Bluetooth Headset - PASS / FAIL
[ ] Test 15: Call Recovery - PASS / FAIL

Issues Found:
1. ___________
2. ___________
3. ___________

Notes:
___________
___________
```

---

**Happy Testing! 🧪**
