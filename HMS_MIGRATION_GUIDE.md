# 100ms (HMS) Migration Guide

This guide covers the migration from Dyte/Cloudflare Calls to 100ms SDK for voice/video calls in ZealChat.

## 🎯 Overview

The app has been updated to use **100ms (HMS) SDK** instead of Dyte/Cloudflare Calls. The new implementation provides:

- ✅ Better reliability and stability
- ✅ Proven track record with Flutter apps
- ✅ Background call support via FCM + CallKit
- ✅ Native incoming call UI (iOS CallKit + Android ConnectionService)
- ✅ Better documentation and community support

## 📋 Prerequisites

### 1. Create 100ms Account

1. Go to https://dashboard.100ms.live/
2. Sign up for a free account
3. Create a new app/workspace

### 2. Get Credentials

From your 100ms dashboard:

1. **App Access Key**: Found in Developer section
2. **App Secret**: Found in Developer section (keep this secure!)
3. **Room ID** (Optional): Create a room or use dynamic room creation

## 🔧 Setup Instructions

### Step 1: Configure Firestore

Create a document in Firestore with your 100ms credentials:

**Collection**: `app_settings`  
**Document**: `hms`

**Fields**:
```
app_access_key: "your-app-access-key"
app_secret: "your-app-secret"
default_room_id: "your-room-id" (optional - leave empty for dynamic rooms)
```

**Using Firebase Console**:
1. Open Firebase Console → Firestore Database
2. Navigate to `app_settings` collection (create if doesn't exist)
3. Create document with ID: `hms`
4. Add the fields above with your 100ms credentials

**Using Admin Settings Screen** (after deploying):
1. Open ZealChat admin panel
2. Navigate to Settings → Call Settings
3. Enter your 100ms credentials
4. Click Save

### Step 2: Deploy Cloud Functions

The new HMS Cloud Functions need to be deployed:

```bash
cd functions
npm install
npm run build
firebase deploy --only functions:createHMSMeeting,functions:generateHMSAuthToken,functions:handleHMSCallEvents,functions:checkHMSMissedCalls
```

**New Functions**:
- `createHMSMeeting` - Triggered when call is initiated (generates room & tokens)
- `generateHMSAuthToken` - Callable function for token regeneration
- `handleHMSCallEvents` - Handles call lifecycle events (accept, decline, end)
- `checkHMSMissedCalls` - Scheduled function to mark missed calls

### Step 3: Update Flutter App

The Flutter code has already been updated. Key changes:

**New Files**:
- `lib/features/calls/services/hms_config_service.dart` - Manages 100ms credentials
- `lib/features/calls/services/hms_call_service.dart` - 100ms SDK integration
- `lib/features/calls/screens/hms_active_call_screen.dart` - Video call UI with HMS
- `lib/features/calls/services/hms_call_handler.dart` - Background call handling

**Updated Dependencies**:
- Added: `hmssdk_flutter: ^1.10.0`
- Removed: `dyte_core: ^0.3.0`
- Kept: `flutter_callkit_incoming` (for native call UI)

### Step 4: Update FCM Notification Handler

Update your FCM notification handler to use HMS fields:

```dart
// In your FCM handler (e.g., main.dart or notification service)
FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
  if (message.data['type'] == 'call') {
    final callId = message.data['callId'];
    final roomId = message.data['roomId']; // HMS room ID
    final authToken = message.data['authToken']; // HMS auth token
    final callType = message.data['callType'];
    final callerName = message.data['callerName'];
    final callerId = message.data['callerId'];
    final callerAvatar = message.data['callerAvatar'];
    
    // Show incoming call UI
    await HMSCallHandler().showIncomingCall(
      callId: callId,
      callerName: callerName,
      callType: callType,
      callerId: callerId,
      callerAvatar: callerAvatar,
      roomId: roomId,
      authToken: authToken,
      userName: currentUserName, // Your user's name
    );
  }
});
```

### Step 5: Initialize HMS Call Handler

In your app initialization (typically `main.dart`):

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Initialize HMS Call Handler
  await HMSCallHandler().initialize();
  
  runApp(MyApp());
}
```

### Step 6: Update Call Initiation Code

Replace old Dyte call initiation with HMS:

**Before (Dyte)**:
```dart
final callService = CallService();
await callService.initiateCall(...);
```

**After (100ms)**:
```dart
final callService = HMSCallService();
await callService.initiateCall(
  conversationId: conversationId,
  recipientIds: [recipientId],
  type: 'video', // or 'audio'
  initiatorName: currentUserName,
  initiatorAvatar: currentUserAvatar,
);
```

### Step 7: Update Call Screen Navigation

When navigating to active call screen:

**Before (Dyte)**:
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

**After (100ms)**:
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

## 🧪 Testing

### Test 1: Foreground Call
1. Open app on both devices
2. User A initiates call to User B
3. User B should see incoming call UI immediately
4. Accept call and verify video/audio works

### Test 2: Background Call
1. Open app on User B, then minimize/background it
2. User A initiates call to User B
3. User B should see native incoming call UI (CallKit/ConnectionService)
4. Accept call and verify app opens to call screen

### Test 3: App Terminated Call
1. Force close app on User B
2. User A initiates call to User B
3. User B should receive FCM notification and native call UI
4. Accept call and verify app launches to call screen

### Test 4: Call Controls
1. During active call, test:
   - ✅ Mute/Unmute microphone
   - ✅ Enable/Disable video (video calls)
   - ✅ Switch camera (video calls)
   - ✅ Toggle speaker
   - ✅ End call

### Test 5: Missed Call
1. User A calls User B
2. User B doesn't answer for 60 seconds
3. Call should timeout and be marked as missed
4. User B should see missed call notification

## 🔍 Debugging

### Check Logs

**Flutter App Logs**:
```bash
flutter logs
```

Look for:
- `🎬 Initializing 100ms call`
- `✅ 100ms credentials loaded`
- `🚪 Joining HMS room`
- `✅ Joined HMS room successfully`

**Cloud Function Logs**:
```bash
firebase functions:log --only createHMSMeeting,handleHMSCallEvents
```

Look for:
- `🎬 Creating 100ms room for call`
- `✅ 100ms room created`
- `👥 Generating auth tokens`
- `📲 Sending call notifications`

### Common Issues

#### Issue: "100ms credentials not configured"
**Solution**: 
1. Check Firestore document `app_settings/hms` exists
2. Verify fields: `app_access_key`, `app_secret`
3. Check credentials are not empty strings

#### Issue: "Failed to join call"
**Solution**:
1. Verify `authToken` is valid JWT
2. Check `roomId` exists in 100ms dashboard
3. Ensure device has microphone/camera permissions
4. Check internet connection

#### Issue: "No incoming call notification"
**Solution**:
1. Verify FCM token is updated in Firestore (`users/{userId}/fcm_token`)
2. Check Cloud Function `createHMSMeeting` deployed successfully
3. Verify notification permissions granted
4. Check FCM data payload includes `roomId` and `authToken`

#### Issue: "Call works but no video"
**Solution**:
1. Check camera permission granted
2. Verify `callType` is set to 'video' not 'audio'
3. Check HMS video tracks are being created
4. Ensure HMSVideoView is rendering properly

## 📱 Platform-Specific Notes

### Android
- Requires `RECORD_AUDIO`, `CAMERA`, `POST_NOTIFICATIONS` permissions
- Uses ConnectionService for native incoming call UI
- Background calls require FCM high-priority data-only notifications

### iOS
- Requires microphone and camera permissions in Info.plist
- Uses CallKit for native incoming call UI
- Background calls require VoIP push notifications (configure in Apple Developer Portal)
- CallKit requires real phone number or generic handle

## 🔒 Security Notes

1. **App Secret**: Never expose in client code - only use in Cloud Functions
2. **Auth Tokens**: Generate server-side (Cloud Functions), have 24hr expiry
3. **Room IDs**: Can be reused or created dynamically per call
4. **Firestore Rules**: Ensure `app_settings/hms` is only readable by authenticated users

## 🚀 Production Checklist

Before going live:

- [ ] 100ms credentials configured in Firestore
- [ ] Cloud Functions deployed successfully
- [ ] FCM notification handler updated for HMS fields
- [ ] HMSCallHandler initialized in app startup
- [ ] Tested foreground, background, and terminated call scenarios
- [ ] Verified video and audio quality
- [ ] Tested on both Android and iOS
- [ ] Checked logs for errors
- [ ] Updated app version number
- [ ] Backed up old Dyte implementation (if needed)

## 🔄 Rollback Plan

If you need to rollback to Dyte:

1. Revert `pubspec.yaml` to use `dyte_core: ^0.3.0`
2. Deploy old Cloud Functions: `dyteCallFunctions.ts`
3. Update FCM handler to use `meetingId` instead of `roomId`
4. Restore Dyte credentials in `app_settings/dyte`

## 📚 Resources

- 100ms Documentation: https://www.100ms.live/docs
- 100ms Flutter SDK: https://www.100ms.live/docs/flutter/v2/get-started/quickstart
- 100ms Dashboard: https://dashboard.100ms.live/
- Flutter CallKit Plugin: https://pub.dev/packages/flutter_callkit_incoming

## 💬 Support

For issues or questions:
1. Check 100ms documentation
2. Review Cloud Function logs
3. Check Flutter app logs
4. Verify Firestore credentials
5. Test with 100ms Dashboard test rooms

---

**Migration completed!** 🎉 Your app now uses 100ms for reliable voice and video calls with full background support.
