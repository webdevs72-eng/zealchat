# LiveKit + Flutter Call System Implementation Guide

**Based on:** Official LiveKit documentation, industry best practices, and factual research  
**Last Updated:** 2026-09-17

---

## Table of Contents

1. [Architecture Overview](#architecture-overview)
2. [Database Structure](#database-structure)
3. [LiveKit Token Generation](#livekit-token-generation)
4. [Call Signaling Flow](#call-signaling-flow)
5. [Flutter CallKit Integration](#flutter-callkit-integration)
6. [Implementation Steps](#implementation-steps)
7. [Code Examples](#code-examples)

---

## Architecture Overview

### Three-Layer Architecture

```
┌──────────────────────────────────────────────────────────┐
│  Layer 1: Signaling (Firebase Realtime Database)         │
│  Purpose: Real-time call state synchronization           │
│  Latency: < 100ms                                         │
└──────────────────────────────────────────────────────────┘
                          ↓
┌──────────────────────────────────────────────────────────┐
│  Layer 2: Notification (FCM + CallKit)                   │
│  Purpose: Wake app from terminated state                 │
│  Method: Push notifications + Native UI                  │
└──────────────────────────────────────────────────────────┘
                          ↓
┌──────────────────────────────────────────────────────────┐
│  Layer 3: Media Transport (LiveKit)                      │
│  Purpose: Real-time audio/video streaming                │
│  Protocol: WebRTC                                        │
└──────────────────────────────────────────────────────────┘
```

### Why This Architecture?

**Problem with Current System:**
- Firestore for signaling → 20+ second delay
- No proper CallKit integration → App doesn't wake when terminated
- Missing Realtime Database → Can't detect call state changes instantly

**Solution:**
1. **Firebase Realtime Database** for signaling (instant updates)
2. **flutter_callkit_incoming** for native call UI (works when terminated)
3. **LiveKit** for media transport (already working ✅)
4. **Firestore** for call history only (not real-time)

---

## Database Structure

### Firebase Realtime Database (NEW - for signaling)

**Path:** `calls/{roomName}/`

```json
{
  "calls": {
    "room_1789671266_abc123": {
      "created_at": 1789671266719,
      "type": "voice",
      "caller": {
        "uid": "LQ87wIaFS1ggTPs8jRJmACiUZE32",
        "name": "Paul",
        "avatar": null,
        "status": "calling",
        "joined_at": 1789671266719
      },
      "callee": {
        "uid": "5AgXTgDmFBNMuZ7WXga4rXLEnLv1",
        "name": "Test User",
        "avatar": "https://...",
        "status": "ringing",
        "joined_at": null
      },
      "metadata": {
        "room_name": "room_1789671266_abc123",
        "answered_at": null,
        "ended_at": null,
        "end_reason": null
      }
    }
  }
}
```

**Status Values:**
- **Caller:** `calling` → `connected` → `ended`
- **Callee:** `ringing` → `connected` → `declined` | `missed` | `ended`

### Firestore (KEEP - for history only)

**Collection:** `call_history/{callId}`

```javascript
{
  caller_id: "LQ87wIaFS1ggTPs8jRJmACiUZE32",
  caller_name: "Paul",
  receiver_id: "5AgXTgDmFBNMuZ7WXga4rXLEnLv1",
  receiver_name: "Test User",
  type: "voice",
  status: "ended",
  duration_seconds: 120,
  created_at: Timestamp,
  answered_at: Timestamp,
  ended_at: Timestamp,
  room_name: "room_1789671266_abc123"
}
```

**Purpose:** Query call history, analytics, billing. NOT for real-time signaling.

---

## LiveKit Token Generation

### Server-Side Token Generation (Required)

LiveKit requires **JWT tokens** generated server-side for security. Clients cannot generate their own tokens.

#### Firebase Cloud Function Example

```typescript
// functions/src/generateLiveKitToken.ts
import * as functions from 'firebase-functions';
import { AccessToken } from 'livekit-server-sdk';

export const generateLiveKitToken = functions.https.onCall(async (data, context) => {
  // Verify user is authenticated
  if (!context.auth) {
    throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
  }

  const { roomName, participantName } = data;
  const userId = context.auth.uid;

  // Get LiveKit credentials from Firebase Config
  const livekitApiKey = functions.config().livekit.api_key;
  const livekitApiSecret = functions.config().livekit.api_secret;
  const livekitUrl = functions.config().livekit.url; // e.g., wss://your-project.livekit.cloud

  // Create access token
  const token = new AccessToken(livekitApiKey, livekitApiSecret, {
    identity: userId,
    name: participantName,
  });

  // Grant permissions
  token.addGrant({
    roomJoin: true,
    room: roomName,
    canPublish: true,
    canSubscribe: true,
    canPublishData: true,
  });

  // Token valid for 6 hours
  token.ttl = '6h';

  return {
    token: token.toJwt(),
    url: livekitUrl,
  };
});
```

#### Flutter Client Usage

```dart
// Request token from server
final callable = FirebaseFunctions.instance.httpsCallable('generateLiveKitToken');
final result = await callable.call({
  'roomName': roomName,
  'participantName': userName,
});

final token = result.data['token'];
final url = result.data['url'];

// Connect to LiveKit
await livekitService.connect(
  url: url,
  token: token,
  participantName: userName,
);
```

### Configure Firebase Functions

```bash
# Set LiveKit credentials (one-time setup)
firebase functions:config:set \
  livekit.api_key="YOUR_LIVEKIT_API_KEY" \
  livekit.api_secret="YOUR_LIVEKIT_API_SECRET" \
  livekit.url="wss://your-project.livekit.cloud"

# Deploy the function
firebase deploy --only functions:generateLiveKitToken
```

---

## Call Signaling Flow

### Complete End-to-End Flow

```
┌─────────┐                  ┌──────────┐                  ┌─────────┐
│  Web    │                  │ Firebase │                  │ Android │
│ Caller  │                  │   RTDB   │                  │ Callee  │
└─────────┘                  └──────────┘                  └─────────┘
     │                             │                             │
     │ 1. Generate LiveKit token   │                             │
     ├────────────────────────────>│                             │
     │    (Cloud Function)          │                             │
     │                              │                             │
     │ 2. Write to RTDB             │                             │
     ├────────────────────────────>│                             │
     │ calls/{room}/caller          │                             │
     │   status: "calling"          │                             │
     │                              │                             │
     │ 3. Send FCM notification     │                             │
     ├────────────────────────────────────────────────────────────>│
     │ (via Cloud Function)         │                             │
     │                              │                             │
     │                              │ 4. FCM wakes app (< 1s)     │
     │                              │    Shows CallKit UI         │
     │                              │                             │
     │                              │ 5. RTDB listener active     │
     │                              │    (instant updates)        │
     │                              │<────────────────────────────┤
     │                              │                             │
     │ 6. User accepts call         │                             │
     │<─────────────────────────────┼─────────────────────────────┤
     │ (RTDB update detected)       │                             │
     │ calls/{room}/callee          │                             │
     │   status: "connected"        │                             │
     │                              │                             │
     │ 7. Generate LiveKit token    │                             │
     │                              │<────────────────────────────┤
     │                              │                             │
     │ 8. Both connect to LiveKit room                           │
     ├──────────────────────────────────────────────────────────>│
     │                (WebRTC media stream)                       │
     │                                                            │
     │ 9. Voice call established                                  │
     │<──────────────────────────────────────────────────────────>│
     │                                                            │
     │ 10. On end: Update RTDB + Archive to Firestore           │
     └────────────────────────────────────────────────────────────┘
```

### Key Differences from Current System

| Current (Broken) | New (Working) |
|-----------------|---------------|
| ❌ Firestore listener (20+ sec delay) | ✅ Realtime DB listener (< 100ms) |
| ❌ App doesn't wake when terminated | ✅ CallKit wakes app instantly |
| ❌ No real-time status updates | ✅ Status changes sync immediately |
| ❌ Complex Firestore queries | ✅ Simple RTDB paths |

---

## Flutter CallKit Integration

### Setup flutter_callkit_incoming

**Already in pubspec.yaml:** ✅ `flutter_callkit_incoming: ^2.5.8`

### FCM Background Handler (CRITICAL)

This handler runs **even when the app is terminated**:

```dart
// lib/core/services/fcm_background_handler.dart

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:uuid/uuid.dart';

/// MUST be a top-level function (not in a class)
/// This runs in a separate isolate
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  print('🔔 [FCM-Background] Message received: ${message.messageId}');
  
  final type = message.data['type'];
  
  if (type == 'incoming_call') {
    await _handleIncomingCallBackground(message);
  }
}

Future<void> _handleIncomingCallBackground(RemoteMessage message) async {
  final callId = message.data['call_id'] ?? const Uuid().v4();
  final callerId = message.data['caller_id'] ?? '';
  final callerName = message.data['caller_name'] ?? 'Someone';
  final callerAvatar = message.data['caller_avatar'];
  final callType = message.data['call_type'] ?? 'voice';
  final roomName = message.data['room_name'] ?? '';
  
  print('📞 [FCM-Background] Incoming call from: $callerName');
  print('📞 [FCM-Background] Call ID: $callId');
  print('📞 [FCM-Background] Room: $roomName');
  
  try {
    // Show native CallKit UI immediately
    final params = CallKitParams(
      id: callId,
      nameCaller: callerName,
      appName: 'ZealChat',
      avatar: callerAvatar,
      handle: callerId,
      type: callType == 'video' ? 1 : 0,
      duration: 60000, // 60 seconds timeout
      textAccept: 'Answer',
      textDecline: 'Decline',
      missedCallNotification: const NotificationParams(
        showNotification: true,
        isShowCallback: true,
        subtitle: 'Missed call',
        callbackText: 'Call back',
      ),
      extra: <String, dynamic>{
        'call_id': callId,
        'caller_id': callerId,
        'caller_name': callerName,
        'call_type': callType,
        'room_name': roomName,
      },
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#0955fa',
        actionColor: '#4CAF50',
        textColor: '#ffffff',
        incomingCallNotificationChannelName: "Incoming Call",
        missedCallNotificationChannelName: "Missed Call",
        isShowCallID: false,
      ),
      ios: const IOSParams(
        iconName: 'AppIcon',
        handleType: 'generic',
        supportsVideo: true,
        ringtonePath: 'system_ringtone_default',
      ),
    );
    
    await FlutterCallkitIncoming.showCallkitIncoming(params);
    print('✅ [FCM-Background] CallKit UI shown successfully');
    
  } catch (e) {
    print('❌ [FCM-Background] Error showing CallKit: $e');
  }
}
```

### Register Background Handler

```dart
// lib/main.dart

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'core/services/fcm_background_handler.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp();
  
  // Register FCM background handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  
  runApp(MyApp());
}
```

### Listen to CallKit Events

```dart
// lib/core/services/callkit_event_handler.dart

import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:firebase_database/firebase_database.dart';

class CallKitEventHandler {
  static void initialize() {
    FlutterCallkitIncoming.onEvent.listen((CallEvent? event) async {
      if (event == null) return;
      
      final callId = event.body['id'];
      final extra = event.body['extra'] as Map<String, dynamic>?;
      final roomName = extra?['room_name'];
      final callerId = extra?['caller_id'];
      
      switch (event.event) {
        case Event.actionCallAccept:
          print('✅ [CallKit] User accepted call: $callId');
          
          // Update Realtime Database: callee status = "connected"
          if (roomName != null) {
            await FirebaseDatabase.instance
                .ref('calls/$roomName/callee')
                .update({'status': 'connected', 'joined_at': ServerValue.timestamp});
          }
          
          // Navigate to call screen (handled by app navigation)
          break;
          
        case Event.actionCallDecline:
          print('❌ [CallKit] User declined call: $callId');
          
          // Update Realtime Database: callee status = "declined"
          if (roomName != null) {
            await FirebaseDatabase.instance
                .ref('calls/$roomName/callee')
                .update({'status': 'declined'});
            
            // Optionally end the call completely
            await FirebaseDatabase.instance
                .ref('calls/$roomName/metadata')
                .update({
                  'ended_at': ServerValue.timestamp,
                  'end_reason': 'declined',
                });
          }
          break;
          
        case Event.actionCallTimeout:
          print('⏱️ [CallKit] Call timed out: $callId');
          
          // Update Realtime Database: callee status = "missed"
          if (roomName != null) {
            await FirebaseDatabase.instance
                .ref('calls/$roomName/callee')
                .update({'status': 'missed'});
            
            await FirebaseDatabase.instance
                .ref('calls/$roomName/metadata')
                .update({
                  'ended_at': ServerValue.timestamp,
                  'end_reason': 'timeout',
                });
          }
          break;
          
        case Event.actionCallEnded:
          print('📞 [CallKit] Call ended: $callId');
          
          // Update Realtime Database
          if (roomName != null) {
            await FirebaseDatabase.instance
                .ref('calls/$roomName/metadata')
                .update({
                  'ended_at': ServerValue.timestamp,
                  'end_reason': 'ended',
                });
          }
          break;
          
        default:
          break;
      }
    });
  }
}
```

---

## Implementation Steps

### Phase 1: Enable Firebase Realtime Database ✅

```bash
# 1. Enable Realtime Database in Firebase Console
#    https://console.firebase.google.com/project/flutterpay-b3e07/database

# 2. Set security rules (for testing - CHANGE FOR PRODUCTION)
{
  "rules": {
    "calls": {
      "$roomName": {
        ".read": true,
        ".write": true
      }
    }
  }
}
```

**Already in pubspec.yaml:** ✅ `firebase_database: ^11.0.4`

### Phase 2: Create Call Service with RTDB

```dart
// lib/features/calls/services/call_service_rtdb.dart

import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_functions/firebase_functions.dart';

class CallServiceRTDB {
  final DatabaseReference _rtdb = FirebaseDatabase.instance.ref();
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  
  /// Create a new call
  Future<String> createCall({
    required String callerId,
    required String callerName,
    String? callerAvatar,
    required String receiverId,
    required String receiverName,
    String? receiverAvatar,
    required String callType, // 'voice' or 'video'
  }) async {
    final roomName = 'room_${DateTime.now().millisecondsSinceEpoch}_${callerId.substring(0, 6)}';
    
    print('📞 [CallService] Creating call in RTDB...');
    print('📞 [CallService] Room: $roomName');
    
    // Write to Realtime Database
    await _rtdb.child('calls/$roomName').set({
      'created_at': ServerValue.timestamp,
      'type': callType,
      'caller': {
        'uid': callerId,
        'name': callerName,
        'avatar': callerAvatar,
        'status': 'calling',
        'joined_at': ServerValue.timestamp,
      },
      'callee': {
        'uid': receiverId,
        'name': receiverName,
        'avatar': receiverAvatar,
        'status': 'ringing',
        'joined_at': null,
      },
      'metadata': {
        'room_name': roomName,
        'answered_at': null,
        'ended_at': null,
        'end_reason': null,
      },
    });
    
    print('✅ [CallService] Call created in RTDB: calls/$roomName');
    
    // Trigger Cloud Function to send FCM notification
    try {
      await _functions.httpsCallable('sendIncomingCallNotification').call({
        'receiver_id': receiverId,
        'caller_id': callerId,
        'caller_name': callerName,
        'caller_avatar': callerAvatar,
        'call_type': callType,
        'room_name': roomName,
      });
      print('✅ [CallService] FCM notification triggered');
    } catch (e) {
      print('⚠️ [CallService] Failed to send FCM: $e');
    }
    
    return roomName;
  }
  
  /// Listen to call status changes
  Stream<Map<String, dynamic>> watchCallStatus(String roomName) {
    return _rtdb.child('calls/$roomName').onValue.map((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return {};
      
      return Map<String, dynamic>.from(data);
    });
  }
  
  /// Update call status
  Future<void> updateCallStatus({
    required String roomName,
    required String role, // 'caller' or 'callee'
    required String status,
  }) async {
    await _rtdb.child('calls/$roomName/$role').update({
      'status': status,
      if (status == 'connected') 'joined_at': ServerValue.timestamp,
    });
  }
  
  /// End call
  Future<void> endCall(String roomName, String endReason) async {
    await _rtdb.child('calls/$roomName/metadata').update({
      'ended_at': ServerValue.timestamp,
      'end_reason': endReason,
    });
    
    // Archive to Firestore (optional, for history)
    // await _archiveCallToFirestore(roomName);
  }
}
```

### Phase 3: Update Cloud Function

```typescript
// functions/src/sendIncomingCallNotification.ts

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

export const sendIncomingCallNotification = functions.https.onCall(
  async (data, context) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const {
      receiver_id,
      caller_id,
      caller_name,
      caller_avatar,
      call_type,
      room_name,
    } = data;

    console.log(`📞 Sending call notification to: ${receiver_id}`);

    try {
      // Get receiver's FCM token
      const profileDoc = await admin.firestore()
        .collection('profiles')
        .doc(receiver_id)
        .get();

      if (!profileDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'Receiver profile not found');
      }

      const fcmToken = profileDoc.data()?.fcm_token;

      if (!fcmToken) {
        throw new functions.https.HttpsError('failed-precondition', 'No FCM token for receiver');
      }

      // Send FCM notification
      const message: admin.messaging.Message = {
        token: fcmToken,
        data: {
          type: 'incoming_call',
          caller_id: caller_id,
          caller_name: caller_name || 'Someone',
          caller_avatar: caller_avatar || '',
          call_type: call_type,
          room_name: room_name,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'high',
        },
        apns: {
          headers: {
            'apns-priority': '10',
          },
          payload: {
            aps: {
              'content-available': 1,
            },
          },
        },
      };

      const response = await admin.messaging().send(message);
      console.log(`✅ FCM sent successfully: ${response}`);

      return { success: true, messageId: response };
    } catch (error: any) {
      console.error(`❌ Error sending FCM:`, error);
      throw new functions.https.HttpsError('internal', error.message);
    }
  }
);
```

### Phase 4: Update Call Flow in Flutter

```dart
// When initiating a call:
final roomName = await callService.createCall(
  callerId: currentUserId,
  callerName: currentUserName,
  receiverId: receiverUserId,
  receiverName: receiverName,
  callType: 'voice',
);

// Generate LiveKit token
final callable = FirebaseFunctions.instance.httpsCallable('generateLiveKitToken');
final result = await callable.call({
  'roomName': roomName,
  'participantName': currentUserName,
});

// Connect to LiveKit
await livekitService.connect(
  url: result.data['url'],
  token: result.data['token'],
  participantName: currentUserName,
);

// Listen for callee joining
callService.watchCallStatus(roomName).listen((callData) {
  final calleeStatus = callData['callee']?['status'];
  
  if (calleeStatus == 'connected') {
    print('✅ Callee joined the call!');
    // Update UI: show "Connected"
  } else if (calleeStatus == 'declined') {
    print('❌ Call was declined');
    // End call, show "Call Declined"
  }
});
```

---

## Summary

### What Changes?

| Component | Before (Broken) | After (Working) |
|-----------|----------------|-----------------|
| **Signaling** | Firestore (20+ sec delay) | Realtime DB (< 100ms) |
| **Waking App** | FCM only (doesn't wake terminated apps properly) | FCM + CallKit (native UI, works always) |
| **Token Generation** | Client-side (unsafe, doesn't work) | Server-side Cloud Function (secure) |
| **Call Status** | Firestore queries | Realtime DB listeners |
| **History** | Mixed with active calls | Separate Firestore collection |

### Why This Works?

1. **Realtime Database** = Instant updates (< 100ms vs 20+ seconds)
2. **CallKit** = Native OS integration (works when terminated)
3. **LiveKit** = Industry-standard WebRTC (already working ✅)
4. **Separation** = Signaling (RTDB) vs History (Firestore)

### References

- [LiveKit Flutter SDK](https://docs.livekit.io/reference/client-sdk-flutter/)
- [flutter_callkit_incoming](https://pub.dev/packages/flutter_callkit_incoming)
- [Firebase Realtime Database](https://firebase.google.com/docs/database)
- [FCM Background Messages](https://firebase.google.com/docs/cloud-messaging/flutter/receive#background_messages)

---

**Next:** Remove Agora remnants, implement this architecture, test on Android.
