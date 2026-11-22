# LiveKit Implementation Guide for ZealChat

## ✅ Completed Steps

### 1. VPS Setup (DONE)
- **Server**: call.zealmessenger.chat (185.174.252.82)
- **LiveKit Server**: Running in Docker (network_mode: host, port 7880)
- **Caddy Proxy**: Installed as system service, provides HTTPS/WSS
- **SSL**: Automatic via Caddy + Let's Encrypt
- **Credentials**:
  - API_KEY: `403b58ec079426fb5334d0001ebd2be7`
  - API_SECRET: `Hab6a7IscQ+5HqrK+yP7q7EQcemhAtDiGn3LXrr5pK4=`
  - WebSocket URL: `wss://call.zealmessenger.chat`

### 2. Firebase Cloud Functions (DONE)
All 5 LiveKit Cloud Functions deployed successfully:

#### `createLiveKitToken`
- Generates JWT access tokens for LiveKit rooms
- Uses Firebase Secrets for credentials
- Located: `functions/src/calls/livekitCallFunctions.ts`

#### `createCall`
- Creates new call document in Firestore
- Generates room name and initial token
- Sends FCM notifications to recipients
- Returns: `{ callId, token, roomName }`

#### `joinCall`
- Allows users to join existing calls
- Generates token for joining participant
- Updates call status in Firestore
- Returns: `{ token, roomName }`

#### `endCall`
- Marks call as ended
- Updates participant status
- Calculates call duration

#### `rejectCall`
- Rejects incoming call
- Updates participant status to 'declined'

**Function URLs** (europe-west1):
```
https://europe-west1-flutterpay-b3e07.cloudfunctions.net/createLiveKitToken
https://europe-west1-flutterpay-b3e07.cloudfunctions.net/createCall
https://europe-west1-flutterpay-b3e07.cloudfunctions.net/joinCall
https://europe-west1-flutterpay-b3e07.cloudfunctions.net/endCall
https://europe-west1-flutterpay-b3e07.cloudfunctions.net/rejectCall
```

### 3. Flutter SDK (DONE)
- ✅ Added `livekit_client: ^2.2.0` to pubspec.yaml
- ✅ Dependencies installed successfully

### 4. Flutter Services Created (DONE)

#### `LiveKitCallService`
**Location**: `lib/features/calls/services/livekit_call_service.dart`

**Features**:
- Create and join calls via Cloud Functions
- Connect to LiveKit server (wss://call.zealmessenger.chat)
- Toggle camera, microphone, speaker
- Switch between front/back camera
- Watch call state changes from Firestore
- Clean disconnect handling

**Key Methods**:
```dart
// Create new call
Future<Map<String, dynamic>> createCall({
  required String conversationId,
  required List<String> recipientIds,
  required String type, // 'audio' or 'video'
  required String initiatorName,
  String? initiatorAvatar,
})

// Join existing call
Future<Map<String, dynamic>> joinCall(String callId)

// Connect to LiveKit room
Future<Room> connectToRoom({
  required String token,
  required String roomName,
  bool enableVideo = true,
  bool enableAudio = true,
})

// Call controls
Future<void> toggleCamera()
Future<void> toggleMicrophone()
Future<void> toggleSpeaker()
Future<void> switchCamera()

// End call
Future<void> endCall(String callId)
Future<void> rejectCall(String callId)
```

### 5. Flutter UI Screens Created (DONE)

#### `LiveKitCallScreen`
**Location**: `lib/features/calls/screens/livekit_call_screen.dart`

**Features**:
- Full-screen video/audio call interface
- Grid view for multiple participants (1, 2, or 3+ participants)
- Real-time participant tracking
- Call controls (mic, camera, speaker, flip, end)
- Connection status display
- Participant count badge
- End-to-end encryption indicator

**Usage**:
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => LiveKitCallScreen(
      callId: callId,
      token: token,
      roomName: roomName,
      isVideoCall: true,
      isInitiator: true,
    ),
  ),
);
```

#### `IncomingCallScreen`
**Location**: `lib/features/calls/screens/incoming_call_screen.dart`

**Features**:
- Beautiful incoming call UI with caller info
- Pulsing avatar animation
- Accept/Decline buttons
- Call type indicator (video/audio)
- Smooth transition to call screen on accept

**Usage**:
```dart
Navigator.push(
  context,
  MaterialPageRoute(
    builder: (context) => IncomingCallScreen(
      callId: callId,
      callerName: 'John Doe',
      callerAvatar: 'https://...',
      callType: 'video', // or 'audio'
    ),
  ),
);
```

## 🔧 Integration Steps

### Step 1: Add Call Buttons to Chat Screen

Add these buttons to your chat screen app bar:

```dart
// In chat_screens.dart AppBar actions
actions: [
  // Audio call button
  IconButton(
    icon: const Icon(Icons.phone),
    onPressed: () => _initiateCall(context, 'audio'),
  ),
  
  // Video call button
  IconButton(
    icon: const Icon(Icons.videocam),
    onPressed: () => _initiateCall(context, 'video'),
  ),
],

// Call initiator method
Future<void> _initiateCall(BuildContext context, String type) async {
  final callService = LiveKitCallService();
  final conversation = ref.read(conversationProvider(_convId)).value;
  
  if (conversation == null) return;
  
  try {
    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Center(child: CircularProgressIndicator()),
    );
    
    // Create call
    final result = await callService.createCall(
      conversationId: _convId,
      recipientIds: [conversation.otherUserId],
      type: type,
      initiatorName: ref.read(authProvider).value?.displayName ?? 'You',
      initiatorAvatar: ref.read(authProvider).value?.photoURL,
    );
    
    // Close loading
    if (mounted) Navigator.pop(context);
    
    // Navigate to call screen
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => LiveKitCallScreen(
            callId: result['callId'],
            token: result['token'],
            roomName: result['roomName'],
            isVideoCall: type == 'video',
            isInitiator: true,
          ),
        ),
      );
    }
  } catch (e) {
    // Close loading
    if (mounted) Navigator.pop(context);
    
    // Show error
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to start call: $e')),
      );
    }
  }
}
```

### Step 2: Handle Incoming Call Notifications

When you receive a call notification via FCM, navigate to `IncomingCallScreen`:

```dart
// In your FCM notification handler
if (notification.data['type'] == 'call') {
  final callId = notification.data['callId'];
  final callerName = notification.data['callerName'];
  final callerAvatar = notification.data['callerAvatar'];
  final callType = notification.data['callType']; // 'audio' or 'video'
  
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => IncomingCallScreen(
        callId: callId,
        callerName: callerName,
        callerAvatar: callerAvatar,
        callType: callType,
      ),
    ),
  );
}
```

### Step 3: Add Permissions (Required)

#### Android (`android/app/src/main/AndroidManifest.xml`)
```xml
<!-- Add before <application> -->
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.INTERNET" />
<uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
```

#### iOS (`ios/Runner/Info.plist`)
```xml
<key>NSCameraUsageDescription</key>
<string>ZealChat needs camera access for video calls</string>
<key>NSMicrophoneUsageDescription</key>
<string>ZealChat needs microphone access for voice and video calls</string>
```

### Step 4: Request Permissions at Runtime

```dart
import 'package:permission_handler/permission_handler.dart';

Future<bool> requestCallPermissions(bool isVideoCall) async {
  final permissions = [
    Permission.microphone,
    if (isVideoCall) Permission.camera,
  ];
  
  final statuses = await permissions.request();
  
  return statuses.values.every((status) => status.isGranted);
}

// Before initiating call:
if (await requestCallPermissions(type == 'video')) {
  // Proceed with call
} else {
  // Show permission denied error
}
```

## 🔍 Testing the Implementation

### 1. Test Token Generation
```dart
final callService = LiveKitCallService();
final result = await callService.createCall(
  conversationId: 'test-conv-123',
  recipientIds: ['user-456'],
  type: 'video',
  initiatorName: 'Test User',
);

print('Call ID: ${result['callId']}');
print('Token: ${result['token']}');
print('Room: ${result['roomName']}');
```

### 2. Test Room Connection
```dart
final room = await callService.connectToRoom(
  token: token,
  roomName: roomName,
  enableVideo: true,
  enableAudio: true,
);

print('Connected: ${room.connectionState}');
print('Participants: ${room.remoteParticipants.length}');
```

### 3. Test Call Flow
1. User A clicks video call button in chat
2. `createCall` creates call document + notifies User B
3. User B receives FCM notification
4. User B sees `IncomingCallScreen`
5. User B accepts → `joinCall` → both connect to LiveKit room
6. Video call proceeds with real-time video/audio
7. Either user clicks "End" → `endCall` → room disconnected

## 📊 Firestore Data Structure

### Call Document (`calls/{callId}`)
```javascript
{
  "callId": "auto-generated-id",
  "roomName": "zealchat_room_1731544800000",
  "type": "video", // or "audio"
  "callType": "one_to_one", // or "group"
  "status": "active", // initiating, ringing, active, ended
  "initiatorId": "user-123",
  "initiatorName": "John Doe",
  "initiatorAvatar": "https://...",
  "conversationId": "conv-456",
  "participants": {
    "user-123": {
      "status": "accepted",
      "joinedAt": Timestamp,
      "leftAt": null
    },
    "user-456": {
      "status": "ringing", // or "accepted", "declined", "missed"
      "joinedAt": null,
      "leftAt": null
    }
  },
  "createdAt": Timestamp,
  "startedAt": Timestamp,
  "endedAt": null,
  "duration": null,
  "sdkType": "livekit"
}
```

## 🚀 Production Checklist

- [x] VPS server running LiveKit
- [x] SSL/TLS configured (Caddy)
- [x] Firebase Secrets configured
- [x] Cloud Functions deployed
- [x] Flutter LiveKit SDK installed
- [x] Call service created
- [x] Call screens created
- [ ] Permissions added to AndroidManifest.xml
- [ ] Permissions added to Info.plist
- [ ] Call buttons added to chat screen
- [ ] FCM notification handler for incoming calls
- [ ] Permission request flow implemented
- [ ] Test 1-to-1 video call
- [ ] Test 1-to-1 audio call
- [ ] Test group calls (3+ participants)
- [ ] Test call rejection
- [ ] Test call timeout/missed calls
- [ ] Test network reconnection

## 🔐 Security Notes

1. **End-to-End Encryption**: LiveKit uses DTLS-SRTP for media encryption
2. **Access Tokens**: JWT tokens expire after 1 hour (configurable)
3. **Firebase Secrets**: API keys stored securely in Firebase Secret Manager
4. **Room Names**: Generated with timestamp to prevent collisions
5. **Participant Validation**: Cloud Functions verify user authentication

## 📝 Next Steps

1. **Add call buttons to chat screen** (see Step 1 above)
2. **Configure FCM for incoming calls** (see Step 2 above)
3. **Add platform permissions** (see Step 3 above)
4. **Test end-to-end** with two real devices
5. **Optional**: Add call history screen
6. **Optional**: Add group call support (3+ participants)
7. **Optional**: Add screen sharing feature

## 🛠️ Troubleshooting

### Connection fails with "WebSocket error"
- Check VPS firewall allows ports 443, 7880, 7881
- Verify Caddy is running: `systemctl status caddy`
- Check LiveKit logs: `docker logs livekit-server`

### "Token invalid" error
- Verify Firebase Secrets are correct
- Check API_KEY and API_SECRET match LiveKit server

### No video/audio
- Request camera/microphone permissions
- Check `enableVideo` and `enableAudio` parameters
- Verify device camera/mic work in other apps

### Poor video quality
- Adjust bitrate in `RoomOptions`
- Check network bandwidth
- Consider adaptive streaming settings

## 📞 Support

For issues:
1. Check LiveKit server logs: `docker logs livekit-server`
2. Check Caddy logs: `journalctl -u caddy -f`
3. Check Flutter logs for connection errors
4. Review Firestore call documents for status

---

**Implementation Status**: ✅ Backend Complete, 🔄 Frontend Integration Pending
**Last Updated**: November 14, 2026
