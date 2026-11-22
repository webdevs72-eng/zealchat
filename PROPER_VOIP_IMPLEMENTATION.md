# Proper VoIP Implementation for Flutter

## Research Findings

After researching how professional VoIP apps work in Flutter, here's the **correct approach**:

### ❌ What We Were Doing Wrong

1. **Custom ConnectionService** - Building from scratch is complex and error-prone
2. **Foreground service for keeping app alive** - Not needed for incoming calls
3. **Flutter MethodChannel from FCM** - Can't reliably call Flutter from native when app is killed
4. **Mixing approaches** - IncomingCallActivity + ConnectionService + Foreground Service = confusing

### ✅ The Correct Approach

Use **`flutter_callkit_incoming`** plugin - Industry standard solution used by:
- WhatsApp-style apps
- Video call apps
- VoIP services

## Why flutter_callkit_incoming?

1. **Handles ConnectionService internally** (Android) and CallKit (iOS)
2. **Works when app is killed** - FCM → Native code → Show call UI
3. **No foreground service needed** - Plugin manages everything
4. **Battle-tested** - Used in production apps
5. **Simple API** - Just call `showCallkitIncoming()` from FCM handler

## Implementation Steps

### 1. Add Dependency

```yaml
dependencies:
  flutter_callkit_incoming: ^2.0.0+2
```

### 2. Update FCM Background Handler

```dart
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  final messageType = message.data['type'];
  
  if (messageType == 'incoming_call') {
    // Extract call data
    final callId = message.data['call_id'] ?? '';
    final callerId = message.data['caller_id'] ?? '';
    final callerName = message.data['caller_name'] ?? 'Unknown';
    final callerAvatar = message.data['caller_avatar'];
    final callType = message.data['call_type'] ?? 'voice';
    
    // Show incoming call UI (works when app is killed!)
    final params = CallKitParams(
      id: callId,
      nameCaller: callerName,
      appName: 'ZealChat',
      avatar: callerAvatar,
      handle: callerId,
      type: callType == 'video' ? 1 : 0,
      duration: 60000,
      textAccept: 'Answer',
      textDecline: 'Decline',
      android: AndroidParams(
        isCustomNotification: true,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#0955fa',
        incomingCallNotificationChannelName: "Incoming Call",
      ),
      ios: IOSParams(
        iconName: 'CallKitLogo',
        handleType: 'generic',
        supportsVideo: callType == 'video',
        ringtonePath: 'system_ringtone_default',
      ),
    );
    
    await FlutterCallkitIncoming.showCallkitIncoming(params);
  }
}
```

### 3. Listen to Call Events

```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Register FCM background handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  
  // Listen to call events
  FlutterCallkitIncoming.onEvent.listen((CallEvent? event) {
    switch (event!.event) {
      case Event.actionCallAccept:
        // User accepted call - navigate to call screen
        final callId = event.body['id'];
        navigatorKey.currentState?.pushNamed('/call', arguments: callId);
        break;
        
      case Event.actionCallDecline:
        // User declined call
        break;
        
      case Event.actionCallTimeout:
        // Call timed out
        break;
    }
  });
  
  runApp(MyApp());
}
```

### 4. Request Notification Permission (Android 13+)

```dart
await FlutterCallkitIncoming.requestNotificationPermission({
  "rationaleMessagePermission": "Notification permission required for calls",
  "postNotificationMessageRequired": "Please enable notifications"
});
```

### 5. Update AndroidManifest.xml

```xml
<uses-permission android:name="android.permission.INTERNET"/>
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

### 6. End Call When Done

```dart
await FlutterCallkitIncoming.endCall(callId);
```

## How It Works

```
Call Initiated
  ↓
Cloud Function sends FCM
  data: {
    type: "incoming_call",
    call_id: "...",
    caller_name: "...",
    ...
  }
  ↓
FCM arrives (app killed/background/foreground)
  ↓
firebaseMessagingBackgroundHandler() called
  ↓
FlutterCallkitIncoming.showCallkitIncoming()
  ↓
Plugin calls native Android ConnectionService
  ↓
✅ Native incoming call UI appears!
  (Full screen + ringtone + vibration)
  ↓
User taps Answer
  ↓
Event.actionCallAccept triggered
  ↓
Navigate to call screen
  ↓
Connect WebRTC/LiveKit
```

## Benefits

✅ Works when app is killed
✅ Works on lock screen
✅ Native UI (looks like phone call)
✅ No foreground service needed
✅ No custom ConnectionService code
✅ No IncomingCallActivity needed
✅ Cross-platform (iOS + Android)
✅ Battle-tested in production

## Migration from Current Code

### Remove:
- ❌ `ZealConnectionService.kt`
- ❌ `ZealConnection.kt`
- ❌ `IncomingCallActivity.kt`
- ❌ `CallForegroundService` (for incoming calls - keep for active calls)
- ❌ Custom ConnectionService manifest entries
- ❌ `NativeCallService` MethodChannel

### Keep:
- ✅ FCM setup
- ✅ Cloud Functions
- ✅ LiveKit integration
- ✅ Active call screen
- ✅ Firestore call documents

### Add:
- ✅ `flutter_callkit_incoming` plugin
- ✅ Call event listener in main.dart
- ✅ `showCallkitIncoming()` in FCM handler

## Testing

1. **Install plugin**: `flutter pub add flutter_callkit_incoming`
2. **Update FCM handler** with showCallkitIncoming()
3. **Add event listener** in main.dart
4. **Build & install**: `flutter build apk --release`
5. **Force-stop app**
6. **Trigger call from web**
7. **Should see**: Full-screen incoming call UI ✅

## Why This Is Better

Our custom implementation had issues:
- ConnectionService crashing
- Foreground service not starting
- Complex native code
- Hard to debug

flutter_callkit_incoming:
- Plugin handles everything
- Proven in production
- Simple API
- Works reliably

## References

- [flutter_callkit_incoming GitHub](https://github.com/hiennguyen92/flutter_callkit_incoming)
- [Firebase FCM Background Messages](https://firebase.google.com/docs/cloud-messaging/flutter/receive)
- [ConnectionService Documentation](https://developer.android.com/reference/android/telecom/ConnectionService)

## Next Steps

Would you like me to implement this proper solution? It will:
1. Remove our custom ConnectionService code
2. Add flutter_callkit_incoming plugin
3. Update FCM handler to use the plugin
4. Much simpler and more reliable!
