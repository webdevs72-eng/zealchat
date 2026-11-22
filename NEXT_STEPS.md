# 🚀 Next Steps - 100ms Implementation

## Immediate Actions Required

### 1. Configure 100ms Credentials (5 minutes)

#### Get Credentials:
1. Go to https://dashboard.100ms.live/
2. Sign up or log in
3. Create a new workspace/app
4. Navigate to **Developer** section
5. Copy your **App Access Key** and **App Secret**

#### Add to Firestore:
```bash
# Using Firebase Console
1. Open Firebase Console
2. Go to Firestore Database
3. Navigate to collection: app_settings
4. Create document ID: hms
5. Add fields:
   - app_access_key: "your-key-here"
   - app_secret: "your-secret-here"
   - default_room_id: "" (leave empty for dynamic rooms)
```

---

### 2. Deploy Cloud Functions (3 minutes)

```bash
cd functions
npm install
npm run build
firebase deploy --only functions:createHMSMeeting,functions:generateHMSAuthToken,functions:handleHMSCallEvents,functions:checkHMSMissedCalls
```

**Expected Output:**
```
✔ functions[createHMSMeeting] Successful update operation.
✔ functions[generateHMSAuthToken] Successful update operation.
✔ functions[handleHMSCallEvents] Successful update operation.
✔ functions[checkHMSMissedCalls] Successful update operation.
```

---

### 3. Update FCM Notification Handler (10 minutes)

**File**: `lib/main.dart` or your notification service

**Find this section** (around FCM message handling):
```dart
FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
  if (message.data['type'] == 'call') {
    // OLD CODE HERE
  }
});
```

**Replace with**:
```dart
FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
  if (message.data['type'] == 'call') {
    final callId = message.data['callId'] ?? '';
    final roomId = message.data['roomId'] ?? ''; // NEW: HMS room ID
    final authToken = message.data['authToken'] ?? ''; // NEW: HMS auth token
    final callType = message.data['callType'] ?? 'audio';
    final callerName = message.data['callerName'] ?? 'Unknown';
    final callerId = message.data['callerId'] ?? '';
    final callerAvatar = message.data['callerAvatar'];
    
    // Get current user name
    final currentUser = FirebaseAuth.instance.currentUser;
    final userDoc = await FirebaseFirestore.instance
        .collection('users')
        .doc(currentUser?.uid)
        .get();
    final userName = userDoc.data()?['full_name'] ?? 'User';
    
    // Show incoming call UI using HMS
    await HMSCallHandler().showIncomingCall(
      callId: callId,
      callerName: callerName,
      callType: callType,
      callerId: callerId,
      callerAvatar: callerAvatar,
      roomId: roomId, // HMS room ID
      authToken: authToken, // HMS auth token
      userName: userName, // Current user's name
    );
  }
});
```

**Also update background handler**:
```dart
FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  if (message.data['type'] == 'call') {
    // Same logic as above
    await HMSCallHandler().showIncomingCall(
      callId: message.data['callId'] ?? '',
      callerName: message.data['callerName'] ?? 'Unknown',
      callType: message.data['callType'] ?? 'audio',
      callerId: message.data['callerId'] ?? '',
      callerAvatar: message.data['callerAvatar'],
      roomId: message.data['roomId'] ?? '',
      authToken: message.data['authToken'] ?? '',
      userName: 'User',
    );
  }
}
```

---

### 4. Initialize HMS Call Handler (2 minutes)

**File**: `lib/main.dart`

**In your `main()` function**, add:
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Initialize HMS Call Handler
  await HMSCallHandler().initialize();
  
  // Request permissions
  await HMSCallHandler().hasRequiredPermissions();
  
  runApp(MyApp());
}
```

---

### 5. Update Call Initiation Code (5 minutes)

**Find where calls are initiated** (likely in chat or conversation screen).

**Replace**:
```dart
final callService = CallService();
await callService.initiateCall(...);
```

**With**:
```dart
final callService = HMSCallService();
await callService.initiateCall(
  conversationId: conversationId,
  recipientIds: [recipientUserId],
  type: 'video', // or 'audio'
  initiatorName: currentUserName,
  initiatorAvatar: currentUserAvatar,
);
```

---

### 6. Update Navigation to Call Screen (5 minutes)

**Find where you navigate to the call screen** (after accepting a call).

**Replace**:
```dart
Navigator.push(context, MaterialPageRoute(
  builder: (_) => ActiveCallScreen(
    callId: callId,
    meetingId: meetingId,
    authToken: authToken,
    callType: callType,
  ),
));
```

**With**:
```dart
Navigator.push(context, MaterialPageRoute(
  builder: (_) => HMSActiveCallScreen(
    callId: callId,
    roomId: roomId, // Changed from meetingId
    authToken: authToken,
    callType: callType,
    userName: currentUserName,
  ),
));
```

---

## Testing Checklist (15 minutes)

### Test 1: Foreground Call
- [ ] Open app on both devices (User A and User B)
- [ ] User A initiates call to User B
- [ ] User B sees incoming call UI within 2 seconds
- [ ] User B accepts call
- [ ] Both users can see/hear each other
- [ ] Test mute, video toggle, speaker
- [ ] User A ends call successfully

### Test 2: Background Call
- [ ] User B backgrounds the app (home button)
- [ ] User A calls User B
- [ ] User B sees native call UI (CallKit/ConnectionService)
- [ ] User B accepts call
- [ ] App opens to call screen
- [ ] Call works normally

### Test 3: App Terminated Call
- [ ] User B force closes the app
- [ ] Wait 5 seconds
- [ ] User A calls User B
- [ ] User B receives notification and call UI
- [ ] User B accepts call
- [ ] App launches to call screen
- [ ] Call works normally

### Test 4: Missed Call
- [ ] User A calls User B
- [ ] User B doesn't answer
- [ ] Wait 60 seconds
- [ ] Call times out on User A side
- [ ] User B sees missed call notification

---

## Debugging

### Check Logs

**Flutter logs**:
```bash
flutter logs | grep -E "🎬|✅|❌|HMS|100ms"
```

**Look for**:
- `🎬 Initializing 100ms call`
- `✅ 100ms credentials loaded`
- `🚪 Joining HMS room`
- `✅ Joined HMS room successfully`

**Cloud Function logs**:
```bash
firebase functions:log --only createHMSMeeting
```

**Look for**:
- `🎬 Creating 100ms room`
- `✅ 100ms room created`
- `👥 Generating auth tokens`

### Common Issues

**"100ms credentials not configured"**
- Check Firestore `app_settings/hms` document exists
- Verify fields are not empty

**"Failed to join call"**
- Check internet connection
- Verify auth token is valid (check Cloud Function logs)
- Ensure permissions granted

**No incoming notification**
- Check FCM token is updated
- Verify Cloud Functions deployed
- Check notification permissions

---

## Optional: Clean Up Old Dyte Files

These files are no longer needed and can be deleted:

```bash
# Delete old Dyte files (optional)
rm lib/features/calls/services/dyte_call_service.dart
rm lib/features/calls/screens/dyte_call_screen.dart
# Keep active_call_screen.dart if you want to maintain it for reference
```

---

## Production Deployment

Before deploying to production:

1. **Test thoroughly** on both Android and iOS
2. **Monitor logs** for any errors
3. **Check call quality** (video and audio)
4. **Verify background calls** work in all scenarios
5. **Update app version** in pubspec.yaml
6. **Create release notes** mentioning the call system upgrade

---

## Support & Documentation

- **100ms Dashboard**: https://dashboard.100ms.live/
- **100ms Docs**: https://www.100ms.live/docs/flutter/v2/get-started/quickstart
- **Migration Guide**: See `HMS_MIGRATION_GUIDE.md`
- **Implementation Summary**: See `100MS_IMPLEMENTATION_SUMMARY.md`

---

## Time Estimate

| Task | Time |
|------|------|
| Configure 100ms credentials | 5 min |
| Deploy Cloud Functions | 3 min |
| Update FCM handler | 10 min |
| Initialize HMS handler | 2 min |
| Update call initiation | 5 min |
| Update navigation | 5 min |
| Testing | 15 min |
| **Total** | **~45 minutes** |

---

## ✅ Completion Checklist

- [ ] 100ms account created
- [ ] Credentials added to Firestore
- [ ] Cloud Functions deployed successfully
- [ ] FCM handler updated
- [ ] HMS handler initialized in main.dart
- [ ] Call initiation code updated
- [ ] Navigation updated
- [ ] Tested foreground calls
- [ ] Tested background calls
- [ ] Tested terminated app calls
- [ ] Tested missed calls
- [ ] Verified call quality
- [ ] Checked all logs for errors

---

**Once all items are checked, your 100ms implementation is complete! 🎉**
