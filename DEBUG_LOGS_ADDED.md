# Debug Logs Added - LiveKit Call Flow

## Summary
Added comprehensive debug logging to track the entire call flow from caller to callee.

## Files Modified

### 1. ✅ `lib/core/services/fcm_notification_sender.dart`
**Added logs to:**
- `sendCallNotification()` method - Logs all call notification parameters
- `sendToUser()` method - Logs:
  - User ID, title, body, type, data
  - FCM token fetching
  - FCM token found (first 20 chars)
  - Notification document creation
  - Document ID and collection path
  - Errors with full stack trace

**Debug prefix:** `[DEBUG-FCM]`

### 2. ✅ `lib/features/calls/services/call_service.dart`
**Added logs to:**
- `createCall()` method - Full call data dump after creation:
  - Call ID, caller/receiver info
  - Room name
  - Firestore path
  - Status and timestamps
  
- `watchIncomingCalls()` method - Comprehensive Firestore listener logs:
  - Snapshot metadata (size, cached, pending writes)
  - All document IDs and data
  - Parsed call objects with full details
  - Clear indication if no calls found

**Debug prefix:** `[DEBUG-CALLER]` and `[DEBUG-CALLEE-FIRESTORE]`

### 3. ✅ `lib/features/calls/services/livekit_service.dart`
**Added logs to:**
- `connect()` method - After connection:
  - Room name and SID
  - Local participant identity and name
  - Connection state
  - Server URL

**Debug prefix:** `[DEBUG-LIVEKIT]`

### 4. ✅ `lib/app/main_screen.dart`
**Added logs to:**
- `incomingCallsProvider` listener - Tracks the entire UI response:
  - AsyncValue state changes
  - Data/Loading/Error states
  - Call filtering logic (recent vs old, new vs duplicate)
  - Busy check results
  - Clear indication when incoming call screen should show

**Debug prefix:** `[DEBUG-CALLEE-UI]`

## Testing Instructions

### Platform Setup
- **CALLER**: Web Browser (Chrome/Firefox/Edge) - Check browser DevTools console (F12)
- **CALLEE**: Android Device - Check Android logcat or VS Code Debug Console

### Step 1: Start Android Device (Callee)
1. Connect Android device via USB
2. Enable USB debugging
3. Run app:
   ```powershell
   cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
   flutter run
   ```
4. In a separate terminal, monitor logs:
   ```powershell
   adb logcat -s flutter
   ```
   Or use VS Code Debug Console
5. Login as User A
6. Look for:
   ```
   📞 [CallService] Setting up incoming calls listener for user: <userId>
   📞 [MainScreen.build] Setting up incoming call listener for user: <userId>
   ```

### Step 2: Open Web Browser (Caller)
1. Open browser (Chrome/Firefox/Edge)
2. Navigate to web app URL
3. Login as User B
4. Open DevTools console (F12)
5. Navigate to chat with User A

### Step 3: Make Call from Browser
1. Click call button in web browser
2. **Watch BOTH logs simultaneously:**
   - **Browser console** (caller logs)
   - **Android logcat** (callee logs)

### Step 4: Check Browser Console (Caller)
Should see:
```
📞 [CallService] Creating call...
🔍 [DEBUG-CALLER] ═══════════════════
🔍 [DEBUG-CALLER] Full call data: ...
📤 [DEBUG-FCM] Sending call notification
📤 [DEBUG-FCM] FCM token found: ...
✅ [DEBUG-FCM] FCM notification document created
🎙️ [DEBUG-LIVEKIT] Connected to room: ...
```

### Step 5: Check Android Logcat (Callee)
Should see:
```
🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 1
🔔 [DEBUG-CALLEE-FIRESTORE] Doc ID: <callId>
🔔 [DEBUG-CALLEE-FIRESTORE] ✅ 1 INCOMING CALL(S) FOUND

🔔 [DEBUG-CALLEE-UI] incomingCallsProvider state changed
🔔 [DEBUG-CALLEE-UI] ✅ DATA RECEIVED
🔔 [DEBUG-CALLEE-UI] Incoming calls count: 1
🔔 [DEBUG-CALLEE-UI] 🎉 SHOULD SHOW INCOMING CALL SCREEN NOW!
```

## Expected Flow

### Happy Path (Everything Works)

**CALLER CONSOLE:**
```
📞 [CallService] Creating call...
📞 [CallService] Caller: UserB (uid123)
📞 [CallService] Receiver: UserA (uid456)
🔍 [DEBUG-CALLER] ═══════════════════
🔍 [DEBUG-CALLER] Full call data:
🔍 [DEBUG-CALLER]   ID: abc123xyz
🔍 [DEBUG-CALLER]   Room: room_1234567890_uid123_uid456
🔍 [DEBUG-CALLER] Firestore path: calls/abc123xyz
📤 [DEBUG-FCM] sendCallNotification() called
📤 [DEBUG-FCM] Receiver ID: uid456
📤 [DEBUG-FCM] Caller Name: UserB
📤 [DEBUG-FCM] Call ID: abc123xyz
📤 [DEBUG-FCM] sendToUser() called
📤 [DEBUG-FCM] Fetching FCM token for user from Firestore...
✅ [DEBUG-FCM] FCM token found: abcd1234567890...
📤 [DEBUG-FCM] Creating notification document in fcm_notifications collection...
✅ [DEBUG-FCM] FCM notification document created: notif123
✅ [DEBUG-FCM] Collection: fcm_notifications/notif123
📞 [ActiveCallScreen] Connecting to LiveKit server...
🎙️ [DEBUG-LIVEKIT] Connected to room: room_1234567890_uid123_uid456
🎙️ [DEBUG-LIVEKIT] Local participant: uid123
```

**CALLEE CONSOLE:**
```
📞 [CallService] Setting up incoming calls listener for user: uid456
📞 [MainScreen.build] Setting up incoming call listener for user: uid456
🔔 [DEBUG-CALLEE-FIRESTORE] ═══════════════════
🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot size: 1
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 1
🔔 [DEBUG-CALLEE-FIRESTORE] Doc ID: abc123xyz
🔔 [DEBUG-CALLEE-FIRESTORE] Parsed calls: 1
🔔 [DEBUG-CALLEE-FIRESTORE] Call ID: abc123xyz
🔔 [DEBUG-CALLEE-FIRESTORE]   Caller: UserB (uid123)
🔔 [DEBUG-CALLEE-FIRESTORE]   Status: ringing
🔔 [DEBUG-CALLEE-FIRESTORE]   Room: room_1234567890_uid123_uid456
🔔 [DEBUG-CALLEE-FIRESTORE] ✅ 1 INCOMING CALL(S) FOUND
🔔 [DEBUG-CALLEE-UI] ═══════════════════
🔔 [DEBUG-CALLEE-UI] incomingCallsProvider state changed
🔔 [DEBUG-CALLEE-UI] ✅ DATA RECEIVED
🔔 [DEBUG-CALLEE-UI] Incoming calls count: 1
🔔 [DEBUG-CALLEE-UI] Call [0]:
🔔 [DEBUG-CALLEE-UI]   ID: abc123xyz
🔔 [DEBUG-CALLEE-UI]   Caller: UserB
🔔 [DEBUG-CALLEE-UI] New calls to show: 1
🔔 [DEBUG-CALLEE-UI] 🎉 SHOULD SHOW INCOMING CALL SCREEN NOW!
```

## Troubleshooting Guide

### Problem: No logs on callee side at all
**Check:**
- Is callee logged in?
- Is MainScreen mounted?
- Is Firestore listener set up? (Look for "Setting up incoming call listener")

### Problem: Caller logs stop after "Creating call..."
**Check:**
- Firestore write permissions
- Network connectivity
- Browser console errors

### Problem: FCM token not found
**Check:**
- Has callee granted notification permissions?
- Is FCM token stored in Firestore users collection?
- Check: `users/<userId>` → `fcm_token` field

### Problem: Firestore snapshot shows 0 docs
**Check:**
- Are Firestore security rules allowing read?
- Is the query correct? (receiver_id == userId, status == 'ringing')
- Check Firestore console manually for the call document

### Problem: Snapshot has docs but UI doesn't show
**Check:**
- Are calls being filtered out as "too old"? (Age > 60s)
- Are calls being filtered as "duplicates"?
- Look for "[DEBUG-CALLEE-UI] All calls filtered out"

### Problem: Everything logs correctly but no incoming call screen
**Check:**
- Is widget mounted?
- Is there a dialog already showing?
- Check for JavaScript errors in console
- Check Flutter widget tree for overlays

## Next Steps After Testing

1. Run the test and collect logs from both browsers
2. Compare actual logs with expected flow above
3. Identify exactly where the flow breaks
4. Report back with the specific logs around the failure point
