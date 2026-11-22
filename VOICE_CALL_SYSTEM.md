# 📞 Voice Call System - Complete Implementation Guide

## Overview

This document describes the fully-featured background voice call system for ZealChat, including FCM notifications, speaker control, persistent call UI, and proper background handling.

---

## ✨ Features

### Core Functionality
- ✅ **Real-time voice calls** using LiveKit WebRTC
- ✅ **FCM push notifications** for incoming calls (works when app closed)
- ✅ **Full-screen incoming call notifications** with Answer/Decline buttons
- ✅ **Working speaker toggle** with visual feedback
- ✅ **Persistent call notification** when app is minimized
- ✅ **Background call support** - calls continue when app is in background
- ✅ **Call state persistence** - recover calls after app restart
- ✅ **Automatic reconnection** if network drops
- ✅ **Call timeout** - auto-end if no answer after 60 seconds

---

## 🏗️ Architecture

### Components

#### 1. **Cloud Functions** (`functions/src/sendCallNotification.ts`)
- `sendIncomingCallNotification` - Triggers when call document is created
- `updateCallNotification` - Cancels notification when call answered/declined
- `cleanupOldCalls` - Deletes call records older than 30 days

#### 2. **FCM Service** (`lib/core/services/fcm_service.dart`)
- Handles incoming call FCM messages
- Shows full-screen notifications with actions
- Routes to incoming call screen

#### 3. **LiveKit Service** (`lib/features/calls/services/livekit_service.dart`)
- WebRTC audio management
- Speaker phone control
- Mute/unmute functionality
- Connection management and reconnection

#### 4. **Call Foreground Service** (`lib/features/calls/services/call_foreground_service.dart`)
- Keeps app alive during calls
- Shows persistent notification with call duration
- Return to Call and End Call buttons

#### 5. **Call State Manager** (`lib/features/calls/services/call_state_manager.dart`)
- Global call state tracking
- Prevents concurrent calls
- Persists call state for recovery
- Handles minimize/maximize

#### 6. **UI Screens**
- `ActiveCallScreen` - Main call interface
- `IncomingCallScreen` - For receiving calls
- `MinimizedCallOverlay` - Floating overlay when minimized

---

## 🔄 Call Flow

### Outgoing Call

```
1. User taps call button
   ↓
2. CallService.createCall()
   → Creates call document in Firestore (status: ringing)
   → Cloud Function triggered
   ↓
3. sendIncomingCallNotification
   → Gets receiver's FCM token
   → Sends high-priority notification
   ↓
4. ActiveCallScreen opens for caller
   → Connects to LiveKit
   → Enables speakerphone
   → Waits for receiver
   ↓
5. Receiver answers
   → Both users' ActiveCallScreen shows "ongoing"
   → Foreground service starts
   → Call duration begins
```

### Incoming Call

```
1. FCM notification arrives
   → Type: "incoming_call"
   → Shows full-screen notification
   ↓
2. User taps Answer or opens app
   → IncomingCallScreen or ActiveCallScreen opens
   ↓
3. User accepts call
   → Connects to LiveKit
   → Updates call status to "ongoing"
   → Caller sees "Call connected"
   ↓
4. Call active
   → Both users connected
   → Audio flowing
   → Can mute, toggle speaker, end call
```

### Background Behavior

```
User minimizes app during call
   ↓
CallForegroundService running
   ↓
Persistent notification shows:
   - "📞 VOICE Call"
   - "John Doe • 02:34"
   - [Return to Call] [End Call]
   ↓
User taps notification
   → Returns to ActiveCallScreen
   → Call continues seamlessly
```

---

## 🔧 Technical Details

### FCM Notification Structure

**Incoming Call:**
```typescript
{
  notification: {
    title: "📞 Incoming voice call",
    body: "John Doe is calling..."
  },
  data: {
    type: "incoming_call",
    call_id: "abc123",
    caller_id: "user123",
    caller_name: "John Doe",
    call_type: "voice",
    room_name: "room_12345_abc_def"
  },
  android: {
    priority: "high",
    notification: {
      channelId: "incoming_calls",
      priority: "max",
      fullScreenIntent: true,
      sticky: true,
      timeoutAfter: 60000 // 60 seconds
    }
  }
}
```

### Foreground Service Notification

```dart
AndroidNotificationOptions(
  channelId: 'ongoing_call',
  channelName: 'Ongoing Call',
  channelDescription: 'Persistent notification for active calls',
  channelImportance: NotificationChannelImportance.HIGH,
  priority: NotificationPriority.HIGH,
  buttons: [
    NotificationButton(id: 'return_to_call', text: 'Return to Call'),
    NotificationButton(id: 'end_call', text: 'End Call'),
  ],
)
```

### Speaker Control

```dart
// Enable speakerphone
await Hardware.instance.setSpeakerphoneOn(true);

// Toggle
final newState = await livekitService.toggleSpeakerphone();

// State tracked in UI
_isSpeakerOn = true/false;
```

### Call State Persistence

```dart
// Saved to SharedPreferences
{
  'active_call_id': 'abc123',
  'call_start_time': 1234567890 // milliseconds
}

// Recovered on app restart if call < 5 minutes old
await CallStateManager().initialize();
```

---

## 📱 Permissions Required

### Android (`AndroidManifest.xml`)

```xml
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_PHONE_CALL" />
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
<uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
<uses-permission android:name="android.permission.WAKE_LOCK" />
```

### iOS (`Info.plist`)

```xml
<key>NSMicrophoneUsageDescription</key>
<string>Required for voice calls</string>
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
    <string>voip</string>
</array>
```

---

## 🚀 Deployment

### 1. Deploy Cloud Functions

```bash
cd functions
npm install
firebase deploy --only functions:sendIncomingCallNotification,functions:updateCallNotification,functions:cleanupOldCalls
```

### 2. Build and Test

```bash
flutter pub get
flutter run --release
```

### 3. Test Scenarios

#### Test 1: Receive Call (App Closed)
1. Close app completely
2. Have someone call you
3. **Expected:** Full-screen notification appears
4. Tap Answer
5. **Expected:** Call connects, audio works

#### Test 2: Minimize During Call
1. Start a call
2. Press home button
3. **Expected:** Persistent notification shows with duration
4. Tap notification
5. **Expected:** Returns to call screen

#### Test 3: Speaker Toggle
1. During call, tap speaker button
2. **Expected:** Icon changes, speaker turns on/off
3. Toggle multiple times
4. **Expected:** Works reliably each time

#### Test 4: Network Reconnection
1. During call, turn off WiFi briefly
2. **Expected:** "Reconnecting..." banner appears
3. Turn WiFi back on
4. **Expected:** "Connected" appears, call resumes

#### Test 5: Call Timeout
1. Call someone who doesn't answer
2. Wait 60 seconds
3. **Expected:** Call auto-ends with "No answer" message

---

## 🐛 Troubleshooting

### Issue: No incoming call notification

**Possible Causes:**
- FCM token not stored in Firestore
- Cloud Function not deployed
- Notification permissions not granted

**Solution:**
```bash
# Check FCM token
firebase functions:log

# Verify token in Firestore
# profiles/{userId}.fcm_token should exist

# Re-deploy function
firebase deploy --only functions:sendIncomingCallNotification
```

### Issue: Speaker button doesn't work

**Possible Causes:**
- Hardware.instance not initialized
- Bluetooth headset connected (overrides speaker)
- Permission issue

**Solution:**
```dart
// Check logs for errors
// Should see: "🔊 Speakerphone enabled"

// Try fallback method
await Hardware.instance.enableSpeakerphone();
```

### Issue: Call disappears when minimized

**Possible Causes:**
- Foreground service not started
- Android killing background process
- Permission missing

**Solution:**
```xml
<!-- Ensure this is in AndroidManifest.xml -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_PHONE_CALL" />

<service
    android:name="com.pravera.flutter_foreground_task.service.ForegroundService"
    android:foregroundServiceType="phoneCall"
    android:exported="false" />
```

### Issue: Call not recovered after app restart

**Possible Causes:**
- SharedPreferences not saving
- Call too old (>5 minutes)
- State manager not initialized

**Solution:**
```dart
// In main.dart, before runApp:
await CallStateManager().initialize();
```

---

## 📊 Monitoring

### Cloud Function Logs

```bash
# Real-time logs
firebase functions:log --only sendIncomingCallNotification

# Look for:
✅ "FCM notification sent successfully"
❌ "No FCM token for user"
❌ "Error sending call notification"
```

### App Logs

```bash
flutter logs

# Look for:
📞 "[CallService] Creating call..."
✅ "[ActiveCallScreen] Successfully connected to LiveKit"
🔊 "[ActiveCallScreen] Speakerphone enabled"
📞 "[CallForegroundService] Foreground service started"
```

---

## 🔮 Future Enhancements

### Planned Features
- [ ] Video call support
- [ ] Group calls (3+ participants)
- [ ] Call recording
- [ ] Screen sharing
- [ ] Call statistics (quality, duration, data usage)
- [ ] Call history with filters
- [ ] Missed call notifications
- [ ] Voicemail support
- [ ] Call forwarding
- [ ] Do Not Disturb mode

### Performance Optimizations
- [ ] Reduce battery usage during long calls
- [ ] Optimize data usage (adaptive bitrate)
- [ ] Better network switching (WiFi ↔ Cellular)
- [ ] Echo cancellation improvements

---

## 📝 Code Examples

### Starting a Call

```dart
final call = await ref.read(callServiceProvider).createCall(
  callerId: currentUserId,
  callerName: currentUserName,
  receiverId: otherUserId,
  receiverName: otherUserName,
  type: CallType.voice,
);

// Navigate to call screen
context.push('/call/${call.id}');
```

### Handling Incoming Call in FCM

```dart
if (messageType == 'incoming_call') {
  final callId = message.data['call_id'];
  final callerName = message.data['caller_name'];
  
  await _showIncomingCallNotification(
    callId: callId,
    callerName: callerName,
    callType: 'voice',
  );
}
```

### Managing Speaker

```dart
// In ActiveCallScreen
Future<void> _toggleSpeaker() async {
  try {
    final livekitService = ref.read(livekitServiceProvider);
    final newState = await livekitService.toggleSpeakerphone();
    setState(() => _isSpeakerOn = newState);
  } catch (e) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Failed to toggle speaker: $e')),
    );
  }
}
```

---

## 📚 References

- [LiveKit Documentation](https://docs.livekit.io/)
- [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)
- [Flutter Foreground Task](https://pub.dev/packages/flutter_foreground_task)
- [Android Full-Screen Intent](https://developer.android.com/training/notify-user/time-sensitive)

---

## ✅ Checklist

Before releasing:

- [ ] Test receiving calls when app is closed
- [ ] Test minimizing during active call
- [ ] Test speaker toggle reliability
- [ ] Test network reconnection
- [ ] Test call timeout behavior
- [ ] Deploy Cloud Functions to production
- [ ] Verify FCM tokens are being stored
- [ ] Test on multiple Android versions (10+)
- [ ] Test on iOS devices
- [ ] Verify all permissions are requested
- [ ] Test battery usage during long calls
- [ ] Verify foreground service notification shows
- [ ] Test call recovery after app restart
- [ ] Check memory leaks with long calls

---

**Status:** ✅ Fully Implemented  
**Last Updated:** Now  
**Version:** 1.0.0
