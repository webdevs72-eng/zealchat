# Testing Instructions - Web Browser → Android Call

## Setup

**CALLER**: Web browser (Chrome/Firefox/Edge)
**CALLEE**: Android device (physical device or emulator)

## Step 1: Start Android Device and Monitor Logs

### Option A: Using Android Studio
1. Open Android Studio
2. Connect your Android device via USB (enable USB debugging)
3. Bottom panel → "Logcat" tab
4. Filter by package name or use filter: `tag:flutter`

### Option B: Using Command Line (ADB)
1. Connect Android device via USB
2. Open PowerShell/Command Prompt
3. Run:
   ```powershell
   adb logcat | Select-String "DEBUG-"
   ```
   Or for all Flutter logs:
   ```powershell
   adb logcat -s flutter
   ```

### Option C: Using VS Code (Recommended)
1. Connect Android device
2. Open this Flutter project in VS Code
3. Press F5 or Run → Start Debugging
4. Select "Android" device
5. The Debug Console will show all print() logs

## Step 2: Launch App on Android Device

### Using VS Code:
```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
flutter run
```

Or press F5 in VS Code and select your Android device.

### Expected Android Logs on App Start:
```
📞 [CallService] Setting up incoming calls listener for user: <userId>
📞 [MainScreen.build] Setting up incoming call listener for user: <userId>
🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 0
```

## Step 3: Open Web Browser (Caller)

1. Open Chrome/Firefox/Edge
2. Navigate to your web app URL (e.g., `localhost:PORT` or deployed URL)
3. Login as a different user
4. Open browser DevTools console (F12)
5. Navigate to the chat with the Android user

## Step 4: Make the Call

1. Click the call button in web browser
2. **Watch BOTH logs simultaneously:**
   - Web browser console (caller logs)
   - Android logcat/VS Code Debug Console (callee logs)

## Expected Log Flow

### Web Browser Console (CALLER):
```
📞 [CallService] Creating call...
📞 [CallService] Caller: WebUser (uid123)
📞 [CallService] Receiver: AndroidUser (uid456)
📞 [CallService] Type: voice
📞 [CallService] Saving call to Firestore...
✅ [CallService] Call created: abc123xyz
📞 [CallService] Room name: room_1234567890_uid123_uid456

🔍 [DEBUG-CALLER] ═══════════════════
🔍 [DEBUG-CALLER] Full call data:
🔍 [DEBUG-CALLER]   ID: abc123xyz
🔍 [DEBUG-CALLER]   Caller: WebUser (uid123)
🔍 [DEBUG-CALLER]   Receiver: AndroidUser (uid456)
🔍 [DEBUG-CALLER]   Room: room_1234567890_uid123_uid456
🔍 [DEBUG-CALLER]   Status: ringing
🔍 [DEBUG-CALLER] Firestore path: calls/abc123xyz

📤 [CallService] Sending FCM notification to receiver...
📤 [DEBUG-FCM] ═══════════════════
📤 [DEBUG-FCM] sendCallNotification() called
📤 [DEBUG-FCM] Receiver ID: uid456
📤 [DEBUG-FCM] Caller Name: WebUser
📤 [DEBUG-FCM] Call ID: abc123xyz
📤 [DEBUG-FCM] sendToUser() called
📤 [DEBUG-FCM] Fetching FCM token for user from Firestore...
✅ [DEBUG-FCM] FCM token found: abcd1234567890...
📤 [DEBUG-FCM] Creating notification document...
✅ [DEBUG-FCM] FCM notification document created: notif123
✅ [DEBUG-FCM] Cloud Function should trigger now...

📞 [ActiveCallScreen] Starting call initialization...
📞 [ActiveCallScreen] Connecting to LiveKit server...
🎙️ [DEBUG-LIVEKIT] ═══════════════════
🎙️ [DEBUG-LIVEKIT] LiveKit connection established
🎙️ [DEBUG-LIVEKIT] Room name: room_1234567890_uid123_uid456
🎙️ [DEBUG-LIVEKIT] Local participant: uid123
✅ Connected to LiveKit
```

### Android Logcat (CALLEE):
```
🔔 [DEBUG-CALLEE-FIRESTORE] ═══════════════════
🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot size: 1
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 1
🔔 [DEBUG-CALLEE-FIRESTORE] Doc ID: abc123xyz
🔔 [DEBUG-CALLEE-FIRESTORE] Doc data: {caller_id: uid123, receiver_id: uid456, status: ringing, ...}
🔔 [DEBUG-CALLEE-FIRESTORE] Parsed calls: 1
🔔 [DEBUG-CALLEE-FIRESTORE] ───────────────────
🔔 [DEBUG-CALLEE-FIRESTORE] Call ID: abc123xyz
🔔 [DEBUG-CALLEE-FIRESTORE]   Caller: WebUser (uid123)
🔔 [DEBUG-CALLEE-FIRESTORE]   Receiver: AndroidUser (uid456)
🔔 [DEBUG-CALLEE-FIRESTORE]   Status: ringing
🔔 [DEBUG-CALLEE-FIRESTORE]   Room: room_1234567890_uid123_uid456
🔔 [DEBUG-CALLEE-FIRESTORE]   Type: voice
🔔 [DEBUG-CALLEE-FIRESTORE]   Created: 2024-...
🔔 [DEBUG-CALLEE-FIRESTORE] ✅ 1 INCOMING CALL(S) FOUND
🔔 [DEBUG-CALLEE-FIRESTORE] ═══════════════════

🔔 [DEBUG-CALLEE-UI] ═══════════════════
🔔 [DEBUG-CALLEE-UI] incomingCallsProvider state changed
🔔 [DEBUG-CALLEE-UI] AsyncValue type: _AsyncData<List<Call>>
🔔 [DEBUG-CALLEE-UI] ✅ DATA RECEIVED
🔔 [DEBUG-CALLEE-UI] Incoming calls count: 1
🔔 [DEBUG-CALLEE-UI] Call [0]:
🔔 [DEBUG-CALLEE-UI]   ID: abc123xyz
🔔 [DEBUG-CALLEE-UI]   Caller: WebUser
🔔 [DEBUG-CALLEE-UI]   Status: ringing
🔔 [DEBUG-CALLEE-UI]   Room: room_1234567890_uid123_uid456
🔔 [DEBUG-CALLEE-UI]   Age: 2s
🔔 [DEBUG-CALLEE-UI] Processing incoming calls...
🔔 [DEBUG-CALLEE-UI] Previous calls: 0
🔔 [DEBUG-CALLEE-UI] Checking call abc123xyz: isRecent=true (2s), isNew=true
🔔 [DEBUG-CALLEE-UI] New calls to show: 1
📞 [MainScreen.build] New incoming call detected:
   Call ID: abc123xyz
   Caller: WebUser
✅ [MainScreen.build] User is available - showing incoming call dialog
🔔 [DEBUG-CALLEE-UI] 🎉 SHOULD SHOW INCOMING CALL SCREEN NOW!
🔔 [DEBUG-CALLEE-UI] ═══════════════════
```

## Quick Test Commands

### Run app on Android:
```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
flutter run
```

### Monitor Android logs (separate terminal):
```powershell
adb logcat -s flutter
```

### Filter for debug logs only:
```powershell
adb logcat | Select-String "DEBUG-"
```

### Clear logs before test:
```powershell
adb logcat -c
```

## Troubleshooting

### Can't see Android logs?
- Check device is connected: `adb devices`
- Make sure USB debugging is enabled on Android
- Try restarting ADB: `adb kill-server` then `adb start-server`

### App not installing on Android?
- Check Android device has developer mode enabled
- Check USB cable supports data transfer (not just charging)
- Try: `flutter clean` then `flutter run`

### Firestore not updating on Android?
- Check internet connection on Android device
- Check Firestore security rules
- Try signing out and signing in again on Android

## What to Look For

### ✅ SUCCESS - You should see:
1. **Web browser**: Call created, FCM sent, LiveKit connected
2. **Android**: Firestore snapshot received with 1 call
3. **Android**: "SHOULD SHOW INCOMING CALL SCREEN NOW!"
4. **Android**: Incoming call dialog appears on screen

### ❌ PROBLEM SCENARIOS:

#### Android shows "Snapshot docs count: 0"
**Issue**: Firestore listener not receiving the call document
**Check**:
- Firestore security rules (allow read for receiver)
- Are you logged in as the correct user on Android?
- Check Firestore console - is the call document actually created?

#### Android shows call but "All calls filtered out"
**Issue**: Call is being filtered as too old or duplicate
**Check**:
- Time sync between devices
- Previous test calls not cleaned up

#### Android shows call but no dialog appears
**Issue**: UI not responding to the call
**Check**:
- Is MainScreen mounted?
- Is another dialog already showing?
- Check for errors in Android logs

#### Web browser: "FCM token not found"
**Issue**: Android device doesn't have FCM token stored
**Check**:
- Has Android app requested notification permissions?
- Check Firestore: `users/<androidUserId>` → does it have `fcm_token` field?
- On Android, go to Settings → Grant notification permission

## Expected Result

When everything works:
1. Web browser shows "Connecting..."
2. Android device shows incoming call notification
3. Android app opens incoming call screen with caller's name
4. User can accept/decline the call
