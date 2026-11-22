# Dyte Voice/Video Call System - Complete Architecture

## 🎯 Overview
Full voice and video calling system using Dyte SDK, Firebase Firestore, Firebase Realtime Database (RTDB), and Cloud Functions. Designed to work flawlessly in all app states: **foreground**, **background**, and **terminated**.

---

## 🏗️ System Architecture

### Core Components

1. **Dyte SDK** (Flutter UI Kit + Core SDK)
   - Handles audio/video capture, encoding, transmission
   - Provides pre-built UI components for call screens
   - Manages WebRTC connections

2. **Firebase Firestore** (`calls` collection)
   - Persistent call metadata and history
   - Call state management (initiating, ringing, active, ended, missed, rejected)
   - Participant tracking

3. **Firebase Realtime Database (RTDB)**
   - Real-time call signaling (sub-second latency)
   - Call events: ringing, accepted, declined, ended
   - Presence detection (online/offline)

4. **Cloud Functions**
   - `createDyteMeeting`: Creates Dyte meeting via REST API
   - `addParticipantToMeeting`: Generates authToken for participants
   - `sendCallNotification`: Sends FCM notification to recipient(s)
   - `handleCallEvents`: Listens to RTDB call events, updates Firestore

5. **FCM (Firebase Cloud Messaging)**
   - High-priority data-only notifications
   - Triggers native call UI even when app is terminated
   - Separate notification channels for calls vs messages

6. **Native Call Integration**
   - **iOS**: CallKit (VoIP push notifications)
   - **Android**: ConnectionService (Telecom framework)
   - **Package**: `flutter_callkit_incoming` or custom implementation

---

## 📊 Data Structure

### Firestore: `calls` Collection

```javascript
{
  "callId": "unique_call_id",
  "meetingId": "dyte_meeting_id",  // from Dyte API
  "type": "audio" | "video",
  "callType": "one_to_one" | "group",
  "initiatorId": "user_id",
  "initiatorName": "User Name",
  "initiatorAvatar": "url",
  "conversationId": "conversation_id",  // link to chat
  
  // Participants
  "participants": {
    "user_id_1": {
      "authToken": "dyte_auth_token",
      "status": "ringing" | "accepted" | "declined" | "missed" | "ended",
      "joinedAt": timestamp | null,
      "leftAt": timestamp | null
    },
    "user_id_2": { ... }
  },
  
  // Call state
  "status": "initiating" | "ringing" | "active" | "ended" | "missed" | "rejected",
  "createdAt": timestamp,
  "startedAt": timestamp | null,  // when first participant joined
  "endedAt": timestamp | null,
  "duration": seconds | null,
  
  // Metadata
  "platform": "android" | "ios",
  "appVersion": "1.0.0"
}
```

### RTDB: `call_events/{callId}` Node

```json
{
  "callId": "unique_call_id",
  "event": "ringing" | "accepted" | "declined" | "ended" | "user_joined" | "user_left",
  "userId": "user_id",
  "timestamp": server_timestamp,
  "metadata": {
    "reason": "busy" | "rejected" | "no_answer" | "network_error"
  }
}
```

### RTDB: `user_presence/{userId}` Node

```json
{
  "online": true | false,
  "lastSeen": timestamp,
  "currentCallId": "call_id" | null,
  "inCall": true | false
}
```

---

## 🔄 Call Flow

### 1. Initiating a Call (1:1 Audio/Video)

**Flutter Client:**
```dart
// User taps call button in chat
await _callService.initiateCall(
  conversationId: conversationId,
  recipientId: recipientId,
  type: 'audio', // or 'video'
);
```

**Process:**
1. Client creates call document in Firestore with status: `initiating`
2. Cloud Function `createDyteMeeting` triggered:
   - Calls Dyte REST API to create meeting
   - Returns `meetingId`
   - Updates Firestore call document with `meetingId`
3. Cloud Function `addParticipantToMeeting` triggered:
   - Adds initiator to Dyte meeting, gets `authToken`
   - Adds recipient(s) to Dyte meeting, gets `authToken` for each
   - Updates `participants` map in Firestore
4. Cloud Function `sendCallNotification` triggered:
   - Sends high-priority FCM notification to recipient(s)
   - Payload: `{ callId, callType: 'audio'|'video', callerName, callerId, meetingId, authToken }`
5. Client updates status to `ringing`
6. Client writes to RTDB `call_events/{callId}`: `{ event: 'ringing' }`

### 2. Receiving a Call (All App States)

**A. App in Foreground:**
- FCM notification received in `FirebaseMessaging.onMessage`
- Show in-app call screen overlay (accept/decline buttons)
- Play ringtone

**B. App in Background:**
- FCM notification received in `FirebaseMessaging.onBackgroundMessage`
- Display native call UI via `flutter_callkit_incoming`
- Play system ringtone

**C. App Terminated:**
- FCM wakes up background handler
- `flutter_callkit_incoming` displays native call UI
- iOS: VoIP push via CallKit
- Android: Full-screen intent via ConnectionService

**Code Pattern:**
```dart
// In main.dart (top-level function)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  final data = message.data;
  if (data['type'] == 'call') {
    await FlutterCallkitIncoming.showCallkitIncoming(
      CallKitParams(
        id: data['callId'],
        nameCaller: data['callerName'],
        type: data['callType'] == 'video' ? 1 : 0,
        extra: {
          'meetingId': data['meetingId'],
          'authToken': data['authToken'],
          'callerId': data['callerId'],
        },
      ),
    );
  }
}
```

### 3. Accepting a Call

**Flutter Client:**
```dart
// User taps accept button (native or in-app)
FlutterCallkitIncoming.onEvent.listen((CallEvent event) async {
  if (event.event == Event.actionCallAccept) {
    final callId = event.body['id'];
    final authToken = event.body['extra']['authToken'];
    final meetingId = event.body['extra']['meetingId'];
    
    // Update Firestore
    await _callService.acceptCall(callId);
    
    // Write to RTDB
    await _rtdb.ref('call_events/$callId').push().set({
      'event': 'accepted',
      'userId': currentUserId,
      'timestamp': ServerValue.timestamp,
    });
    
    // Join Dyte meeting
    await _navigateToCallScreen(meetingId, authToken);
  }
});
```

**Process:**
1. Client updates Firestore: `participants[userId].status = 'accepted'`
2. Client writes to RTDB: `{ event: 'accepted' }`
3. Initiator listens to RTDB and sees acceptance
4. Both users navigate to Dyte call screen
5. Cloud Function updates call status to `active` when first participant joins

### 4. Declining a Call

**Flutter Client:**
```dart
// User taps decline button
if (event.event == Event.actionCallDecline) {
  await _callService.declineCall(callId);
  
  await _rtdb.ref('call_events/$callId').push().set({
    'event': 'declined',
    'userId': currentUserId,
    'timestamp': ServerValue.timestamp,
  });
}
```

**Process:**
1. Client updates Firestore: `participants[userId].status = 'declined'`
2. Client writes to RTDB: `{ event: 'declined' }`
3. If all recipients decline, Cloud Function updates call status to `rejected`
4. Initiator sees rejection and call ends

### 5. During Active Call

**Dyte SDK handles:**
- Audio/video streaming
- Mute/unmute
- Camera on/off
- Speaker/earpiece toggle
- Network quality monitoring

**App listens to:**
- Participant join/leave events
- Network issues
- Call duration timer

### 6. Ending a Call

**Flutter Client:**
```dart
// User taps end call button
await _dyteClient.leaveRoom();
await _callService.endCall(callId);

await _rtdb.ref('call_events/$callId').push().set({
  'event': 'ended',
  'userId': currentUserId,
  'timestamp': ServerValue.timestamp,
});
```

**Process:**
1. Client leaves Dyte meeting
2. Client updates Firestore: `participants[userId].leftAt = now`
3. Client writes to RTDB: `{ event: 'ended' }`
4. Cloud Function detects all participants left
5. Updates call status to `ended`, calculates `duration`
6. Sends push notification: "Call ended - 5m 23s"

### 7. Missed Call

**Scenario:** Recipient doesn't answer within 60 seconds

**Process:**
1. Cloud Function has timeout listener on RTDB
2. If no `accepted` event within 60s after `ringing`:
   - Updates Firestore: `participants[userId].status = 'missed'`
   - Updates call status to `missed`
   - Sends push notification: "Missed call from [Name]"
3. Initiator's call screen shows "No answer"

---

## 🔥 Cloud Functions Implementation

### 1. `createDyteMeeting`

**Trigger:** Firestore onCreate `/calls/{callId}`

```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import axios from 'axios';

const DYTE_API_KEY = functions.config().dyte.api_key;
const DYTE_ORG_ID = functions.config().dyte.org_id;
const DYTE_BASE_URL = 'https://api.dyte.io/v2';

export const createDyteMeeting = functions.firestore
  .document('calls/{callId}')
  .onCreate(async (snap, context) => {
    const callData = snap.data();
    const callId = context.params.callId;
    
    if (callData.status !== 'initiating') return null;
    
    try {
      // Create Dyte meeting
      const auth = Buffer.from(`${DYTE_ORG_ID}:${DYTE_API_KEY}`).toString('base64');
      const response = await axios.post(
        `${DYTE_BASE_URL}/meetings`,
        {
          title: `Call ${callId}`,
          presetName: 'default_preset', // configure in Dyte dashboard
          recordOnStart: false,
        },
        {
          headers: {
            'Authorization': `Basic ${auth}`,
            'Content-Type': 'application/json',
          },
        }
      );
      
      const meetingId = response.data.data.id;
      
      // Update Firestore with meetingId
      await snap.ref.update({
        meetingId,
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      console.log(`✅ Dyte meeting created: ${meetingId} for call ${callId}`);
      return null;
      
    } catch (error) {
      console.error('❌ Error creating Dyte meeting:', error);
      await snap.ref.update({
        status: 'failed',
        error: error.message,
      });
      throw error;
    }
  });
```

### 2. `addParticipantToMeeting`

**Trigger:** Firestore onUpdate `/calls/{callId}` (when meetingId is added)

```typescript
export const addParticipantToMeeting = functions.firestore
  .document('calls/{callId}')
  .onUpdate(async (change, context) => {
    const before = change.before.data();
    const after = change.after.data();
    const callId = context.params.callId;
    
    // Only run when meetingId is first added
    if (before.meetingId || !after.meetingId) return null;
    
    const meetingId = after.meetingId;
    const participantIds = Object.keys(after.participants);
    
    try {
      const auth = Buffer.from(`${DYTE_ORG_ID}:${DYTE_API_KEY}`).toString('base64');
      const updates: any = { participants: {} };
      
      // Add each participant to Dyte meeting
      for (const userId of participantIds) {
        // Get user details from Firestore
        const userDoc = await admin.firestore().collection('users').doc(userId).get();
        const userData = userDoc.data();
        
        const participantResponse = await axios.post(
          `${DYTE_BASE_URL}/meetings/${meetingId}/participants`,
          {
            name: userData?.full_name || 'User',
            picture: userData?.profile_pic || '',
            preset_name: 'default_preset',
            custom_participant_id: userId,
          },
          {
            headers: {
              'Authorization': `Basic ${auth}`,
              'Content-Type': 'application/json',
            },
          }
        );
        
        const authToken = participantResponse.data.data.token;
        
        // Store authToken in Firestore
        updates.participants[userId] = {
          ...after.participants[userId],
          authToken,
        };
      }
      
      await change.after.ref.update(updates);
      console.log(`✅ Added ${participantIds.length} participants to meeting ${meetingId}`);
      
      // Trigger notification sending
      await sendCallNotifications(callId, after);
      
      return null;
      
    } catch (error) {
      console.error('❌ Error adding participants:', error);
      throw error;
    }
  });
```

### 3. `sendCallNotification`

```typescript
async function sendCallNotifications(callId: string, callData: any) {
  const initiatorId = callData.initiatorId;
  const participantIds = Object.keys(callData.participants).filter(id => id !== initiatorId);
  
  const db = admin.firestore();
  
  for (const recipientId of participantIds) {
    try {
      // Get recipient's FCM token
      const userDoc = await db.collection('users').doc(recipientId).get();
      const fcmToken = userDoc.data()?.fcm_token;
      
      if (!fcmToken) {
        console.warn(`⚠️ No FCM token for user ${recipientId}`);
        continue;
      }
      
      const authToken = callData.participants[recipientId].authToken;
      
      // Send high-priority data-only notification
      const message = {
        token: fcmToken,
        data: {
          type: 'call',
          callId,
          callType: callData.type, // 'audio' or 'video'
          callerName: callData.initiatorName,
          callerId: initiatorId,
          callerAvatar: callData.initiatorAvatar || '',
          meetingId: callData.meetingId,
          authToken,
        },
        android: {
          priority: 'high' as const,
          ttl: 60000, // 60 seconds
        },
        apns: {
          headers: {
            'apns-priority': '10',
            'apns-push-type': 'voip', // Important for iOS CallKit
          },
          payload: {
            aps: {
              'content-available': 1,
            },
          },
        },
      };
      
      await admin.messaging().send(message);
      console.log(`✅ Call notification sent to ${recipientId}`);
      
    } catch (error) {
      console.error(`❌ Error sending notification to ${recipientId}:`, error);
    }
  }
}
```

### 4. `handleCallEvents`

**Trigger:** RTDB onWrite `/call_events/{callId}/{eventId}`

```typescript
export const handleCallEvents = functions.database
  .ref('/call_events/{callId}/{eventId}')
  .onWrite(async (change, context) => {
    if (!change.after.exists()) return null;
    
    const event = change.after.val();
    const callId = context.params.callId;
    const db = admin.firestore();
    const callRef = db.collection('calls').doc(callId);
    
    try {
      const callDoc = await callRef.get();
      if (!callDoc.exists) return null;
      
      const callData = callDoc.data()!;
      
      switch (event.event) {
        case 'accepted':
          await callRef.update({
            [`participants.${event.userId}.status`]: 'accepted',
            [`participants.${event.userId}.joinedAt`]: admin.firestore.FieldValue.serverTimestamp(),
            status: 'active',
            startedAt: callData.startedAt || admin.firestore.FieldValue.serverTimestamp(),
          });
          break;
          
        case 'declined':
          await callRef.update({
            [`participants.${event.userId}.status`]: 'declined',
          });
          
          // Check if all participants declined
          const allDeclined = Object.values(callData.participants)
            .filter((p: any) => p.userId !== callData.initiatorId)
            .every((p: any) => p.status === 'declined');
          
          if (allDeclined) {
            await callRef.update({ status: 'rejected' });
          }
          break;
          
        case 'ended':
          await callRef.update({
            [`participants.${event.userId}.leftAt`]: admin.firestore.FieldValue.serverTimestamp(),
          });
          
          // Check if all participants left
          const updatedDoc = await callRef.get();
          const updatedData = updatedDoc.data()!;
          const allLeft = Object.values(updatedData.participants)
            .every((p: any) => p.leftAt !== null);
          
          if (allLeft) {
            const duration = calculateDuration(updatedData.startedAt, Date.now());
            await callRef.update({
              status: 'ended',
              endedAt: admin.firestore.FieldValue.serverTimestamp(),
              duration,
            });
          }
          break;
      }
      
      return null;
      
    } catch (error) {
      console.error('❌ Error handling call event:', error);
      throw error;
    }
  });
```

### 5. `checkMissedCalls`

**Trigger:** Scheduled function (runs every minute)

```typescript
export const checkMissedCalls = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async () => {
    const db = admin.firestore();
    const now = Date.now();
    const timeout = 60000; // 60 seconds
    
    // Find calls that are ringing for more than 60 seconds
    const ringingCalls = await db.collection('calls')
      .where('status', '==', 'ringing')
      .where('createdAt', '<', new Date(now - timeout))
      .get();
    
    for (const doc of ringingCalls.docs) {
      const callData = doc.data();
      
      // Update participants who haven't responded
      const updates: any = {};
      for (const [userId, participant] of Object.entries(callData.participants)) {
        const p = participant as any;
        if (p.status === 'ringing') {
          updates[`participants.${userId}.status`] = 'missed';
          
          // Send missed call notification
          await sendMissedCallNotification(userId, callData);
        }
      }
      
      updates.status = 'missed';
      updates.endedAt = admin.firestore.FieldValue.serverTimestamp();
      
      await doc.ref.update(updates);
      console.log(`✅ Marked call ${doc.id} as missed`);
    }
    
    return null;
  });

async function sendMissedCallNotification(userId: string, callData: any) {
  const db = admin.firestore();
  const userDoc = await db.collection('users').doc(userId).get();
  const fcmToken = userDoc.data()?.fcm_token;
  
  if (!fcmToken) return;
  
  await admin.messaging().send({
    token: fcmToken,
    notification: {
      title: 'Missed Call',
      body: `Missed ${callData.type} call from ${callData.initiatorName}`,
    },
    data: {
      type: 'missed_call',
      callId: callData.callId,
      callerId: callData.initiatorId,
    },
  });
}
```

---

## 📱 Flutter Implementation

### File Structure

```
lib/
├── features/
│   └── calls/
│       ├── models/
│       │   ├── call_model.dart
│       │   └── call_participant.dart
│       ├── providers/
│       │   ├── call_providers.dart
│       │   └── call_state_provider.dart
│       ├── repositories/
│       │   └── call_repository.dart
│       ├── services/
│       │   ├── call_service.dart
│       │   ├── dyte_service.dart
│       │   └── call_notification_service.dart
│       ├── screens/
│       │   ├── incoming_call_screen.dart
│       │   ├── outgoing_call_screen.dart
│       │   └── active_call_screen.dart
│       └── widgets/
│           ├── call_button.dart
│           ├── call_controls.dart
│           └── participant_grid.dart
└── core/
    └── services/
        └── call_handler.dart  # Background call handling
```

### Key Dependencies

Add to `pubspec.yaml`:

```yaml
dependencies:
  # Dyte SDK
  dyte_client: ^latest
  dyte_uikit: ^latest
  
  # Native call UI
  flutter_callkit_incoming: ^2.0.0
  
  # Firebase
  firebase_core: ^latest
  cloud_firestore: ^latest
  firebase_database: ^latest  # RTDB
  firebase_messaging: ^latest
  
  # State management
  flutter_riverpod: ^latest
  
  # Audio
  just_audio: ^latest  # For ringtone
  
  # Permissions
  permission_handler: ^latest
```

### Models

**call_model.dart:**

```dart
import 'package:cloud_firestore/cloud_firestore.dart';

class CallModel {
  final String callId;
  final String meetingId;
  final String type; // 'audio' or 'video'
  final String callType; // 'one_to_one' or 'group'
  final String initiatorId;
  final String initiatorName;
  final String? initiatorAvatar;
  final String conversationId;
  final Map<String, CallParticipant> participants;
  final String status; // 'initiating', 'ringing', 'active', 'ended', 'missed', 'rejected'
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int? duration; // in seconds

  CallModel({
    required this.callId,
    required this.meetingId,
    required this.type,
    required this.callType,
    required this.initiatorId,
    required this.initiatorName,
    this.initiatorAvatar,
    required this.conversationId,
    required this.participants,
    required this.status,
    required this.createdAt,
    this.startedAt,
    this.endedAt,
    this.duration,
  });

  factory CallModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return CallModel(
      callId: doc.id,
      meetingId: data['meetingId'] ?? '',
      type: data['type'] ?? 'audio',
      callType: data['callType'] ?? 'one_to_one',
      initiatorId: data['initiatorId'] ?? '',
      initiatorName: data['initiatorName'] ?? '',
      initiatorAvatar: data['initiatorAvatar'],
      conversationId: data['conversationId'] ?? '',
      participants: (data['participants'] as Map<String, dynamic>?)?.map(
        (key, value) => MapEntry(key, CallParticipant.fromMap(value)),
      ) ?? {},
      status: data['status'] ?? 'initiating',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      startedAt: (data['startedAt'] as Timestamp?)?.toDate(),
      endedAt: (data['endedAt'] as Timestamp?)?.toDate(),
      duration: data['duration'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'meetingId': meetingId,
      'type': type,
      'callType': callType,
      'initiatorId': initiatorId,
      'initiatorName': initiatorName,
      'initiatorAvatar': initiatorAvatar,
      'conversationId': conversationId,
      'participants': participants.map((key, value) => MapEntry(key, value.toMap())),
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'startedAt': startedAt,
      'endedAt': endedAt,
      'duration': duration,
    };
  }
}

class CallParticipant {
  final String? authToken;
  final String status; // 'ringing', 'accepted', 'declined', 'missed', 'ended'
  final DateTime? joinedAt;
  final DateTime? leftAt;

  CallParticipant({
    this.authToken,
    required this.status,
    this.joinedAt,
    this.leftAt,
  });

  factory CallParticipant.fromMap(Map<String, dynamic> map) {
    return CallParticipant(
      authToken: map['authToken'],
      status: map['status'] ?? 'ringing',
      joinedAt: (map['joinedAt'] as Timestamp?)?.toDate(),
      leftAt: (map['leftAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authToken': authToken,
      'status': status,
      'joinedAt': joinedAt,
      'leftAt': leftAt,
    };
  }
}
```

### Service Layer

**call_service.dart:**

```dart
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_database/firebase_database.dart';
import '../models/call_model.dart';

class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;

  /// Initiate a call (audio or video)
  Future<String> initiateCall({
    required String conversationId,
    required List<String> recipientIds,
    required String type, // 'audio' or 'video'
    required String initiatorId,
    required String initiatorName,
    String? initiatorAvatar,
  }) async {
    try {
      // Create call document
      final callRef = _firestore.collection('calls').doc();
      final callId = callRef.id;

      // Build participants map
      final participants = <String, dynamic>{};
      for (final userId in [...recipientIds, initiatorId]) {
        participants[userId] = {
          'status': 'ringing',
          'authToken': null,
          'joinedAt': null,
          'leftAt': null,
        };
      }

      await callRef.set({
        'meetingId': '', // Will be filled by Cloud Function
        'type': type,
        'callType': recipientIds.length == 1 ? 'one_to_one' : 'group',
        'initiatorId': initiatorId,
        'initiatorName': initiatorName,
        'initiatorAvatar': initiatorAvatar,
        'conversationId': conversationId,
        'participants': participants,
        'status': 'initiating',
        'createdAt': FieldValue.serverTimestamp(),
        'platform': Platform.isAndroid ? 'android' : 'ios',
      });

      // Write to RTDB for real-time signaling
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'ringing',
        'userId': initiatorId,
        'timestamp': ServerValue.timestamp,
      });

      print('✅ Call initiated: $callId');
      return callId;

    } catch (e) {
      print('❌ Error initiating call: $e');
      rethrow;
    }
  }

  /// Accept an incoming call
  Future<void> acceptCall(String callId) async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;

      // Update Firestore
      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.status': 'accepted',
        'participants.$userId.joinedAt': FieldValue.serverTimestamp(),
      });

      // Write to RTDB for real-time signaling
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'accepted',
        'userId': userId,
        'timestamp': ServerValue.timestamp,
      });

      print('✅ Call accepted: $callId');

    } catch (e) {
      print('❌ Error accepting call: $e');
      rethrow;
    }
  }

  /// Decline an incoming call
  Future<void> declineCall(String callId, {String? reason}) async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;

      // Update Firestore
      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.status': 'declined',
      });

      // Write to RTDB
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'declined',
        'userId': userId,
        'timestamp': ServerValue.timestamp,
        'metadata': {
          'reason': reason ?? 'rejected',
        },
      });

      print('✅ Call declined: $callId');

    } catch (e) {
      print('❌ Error declining call: $e');
      rethrow;
    }
  }

  /// End an active call
  Future<void> endCall(String callId) async {
    try {
      final userId = FirebaseAuth.instance.currentUser!.uid;

      // Update Firestore
      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.leftAt': FieldValue.serverTimestamp(),
      });

      // Write to RTDB
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'ended',
        'userId': userId,
        'timestamp': ServerValue.timestamp,
      });

      print('✅ Call ended: $callId');

    } catch (e) {
      print('❌ Error ending call: $e');
      rethrow;
    }
  }

  /// Listen to call state changes (for initiator)
  Stream<CallModel> watchCall(String callId) {
    return _firestore
        .collection('calls')
        .doc(callId)
        .snapshots()
        .map((doc) => CallModel.fromFirestore(doc));
  }

  /// Listen to call events from RTDB (real-time)
  Stream<DatabaseEvent> watchCallEvents(String callId) {
    return _rtdb.ref('call_events/$callId').onChildAdded;
  }

  /// Get call history for a conversation
  Future<List<CallModel>> getCallHistory(String conversationId) async {
    try {
      final snapshot = await _firestore
          .collection('calls')
          .where('conversationId', isEqualTo: conversationId)
          .orderBy('createdAt', descending: true)
          .limit(50)
          .get();

      return snapshot.docs.map((doc) => CallModel.fromFirestore(doc)).toList();

    } catch (e) {
      print('❌ Error getting call history: $e');
      return [];
    }
  }
}
```

### Background Call Handler

**call_handler.dart:**

```dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:just_audio/just_audio.dart';

class CallHandler {
  static final CallHandler _instance = CallHandler._();
  factory CallHandler() => _instance;
  CallHandler._();

  final AudioPlayer _ringtonePlayer = AudioPlayer();

  /// Initialize call handling
  Future<void> initialize() async {
    // Listen to CallKit events
    FlutterCallkitIncoming.onEvent.listen((CallEvent event) async {
      switch (event.event) {
        case Event.actionCallAccept:
          await _handleCallAccepted(event);
          break;
        case Event.actionCallDecline:
          await _handleCallDeclined(event);
          break;
        case Event.actionCallEnded:
          await _handleCallEnded(event);
          break;
        case Event.actionCallTimeout:
          await _handleCallTimeout(event);
          break;
        default:
          break;
      }
    });

    // Request permissions
    await _requestPermissions();
  }

  /// Show incoming call UI
  Future<void> showIncomingCall({
    required String callId,
    required String callerName,
    required String callType, // 'audio' or 'video'
    required String callerId,
    String? callerAvatar,
    required String meetingId,
    required String authToken,
  }) async {
    final params = CallKitParams(
      id: callId,
      nameCaller: callerName,
      appName: 'ZealChat',
      avatar: callerAvatar,
      handle: callerId,
      type: callType == 'video' ? 1 : 0,
      duration: 60000, // 60 seconds timeout
      textAccept: 'Accept',
      textDecline: 'Decline',
      missedCallNotification: const NotificationParams(
        showNotification: true,
        isShowCallback: true,
        subtitle: 'Missed call',
        callbackText: 'Call back',
      ),
      extra: <String, dynamic>{
        'meetingId': meetingId,
        'authToken': authToken,
        'callerId': callerId,
        'callType': callType,
      },
      android: const AndroidParams(
        isCustomNotification: true,
        isShowLogo: false,
        ringtonePath: 'system_ringtone_default',
        backgroundColor: '#0955fa',
        backgroundUrl: 'assets/images/call_background.png',
        actionColor: '#4CAF50',
        incomingCallNotificationChannelName: 'Incoming Call',
        missedCallNotificationChannelName: 'Missed Call',
      ),
      ios: IOSParams(
        iconName: 'CallKitLogo',
        handleType: callType == 'video' ? 'generic' : 'generic',
        supportsVideo: callType == 'video',
        maximumCallGroups: 1,
        maximumCallsPerCallGroup: 1,
        audioSessionMode: 'default',
        audioSessionActive: true,
        audioSessionPreferredSampleRate: 44100.0,
        audioSessionPreferredIOBufferDuration: 0.005,
        supportsDTMF: false,
        supportsHolding: false,
        supportsGrouping: false,
        supportsUngrouping: false,
        ringtonePath: 'system_ringtone_default',
      ),
    );

    await FlutterCallkitIncoming.showCallkitIncoming(params);
    
    // Play ringtone if in foreground
    await _playRingtone();
  }

  /// Handle call accepted
  Future<void> _handleCallAccepted(CallEvent event) async {
    final callId = event.body['id'];
    final extra = event.body['extra'] as Map<String, dynamic>;
    final meetingId = extra['meetingId'];
    final authToken = extra['authToken'];
    final callType = extra['callType'];

    // Stop ringtone
    await _stopRingtone();

    // Update call status
    await CallService().acceptCall(callId);

    // Navigate to call screen
    // This will be handled by your navigation logic
    print('✅ Navigating to call screen: $meetingId');
  }

  /// Handle call declined
  Future<void> _handleCallDeclined(CallEvent event) async {
    final callId = event.body['id'];

    await _stopRingtone();
    await CallService().declineCall(callId, reason: 'rejected');

    print('✅ Call declined: $callId');
  }

  /// Handle call ended
  Future<void> _handleCallEnded(CallEvent event) async {
    final callId = event.body['id'];

    await _stopRingtone();
    await CallService().endCall(callId);

    print('✅ Call ended: $callId');
  }

  /// Handle call timeout
  Future<void> _handleCallTimeout(CallEvent event) async {
    final callId = event.body['id'];

    await _stopRingtone();
    // Timeout is handled by Cloud Function

    print('⏰ Call timeout: $callId');
  }

  /// Play ringtone
  Future<void> _playRingtone() async {
    try {
      await _ringtonePlayer.setAsset('assets/audio/ringtone.mp3');
      await _ringtonePlayer.setLoopMode(LoopMode.one);
      await _ringtonePlayer.play();
    } catch (e) {
      print('❌ Error playing ringtone: $e');
    }
  }

  /// Stop ringtone
  Future<void> _stopRingtone() async {
    try {
      await _ringtonePlayer.stop();
    } catch (e) {
      print('❌ Error stopping ringtone: $e');
    }
  }

  /// Request permissions
  Future<void> _requestPermissions() async {
    // Microphone permission
    await Permission.microphone.request();
    
    // Camera permission (for video calls)
    await Permission.camera.request();
    
    // Notification permission
    await Permission.notification.request();
  }
}
```

### Main.dart Integration

```dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'call_handler.dart';

// Top-level function for background message handling
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  
  print('📞 Background message received: ${message.data}');
  
  final data = message.data;
  if (data['type'] == 'call') {
    await CallHandler().showIncomingCall(
      callId: data['callId'],
      callerName: data['callerName'],
      callType: data['callType'],
      callerId: data['callerId'],
      callerAvatar: data['callerAvatar'],
      meetingId: data['meetingId'],
      authToken: data['authToken'],
    );
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  
  // Register background message handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  // Initialize call handler
  await CallHandler().initialize();
  
  // Foreground message handler
  FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
    print('📞 Foreground message received: ${message.data}');
    
    final data = message.data;
    if (data['type'] == 'call') {
      await CallHandler().showIncomingCall(
        callId: data['callId'],
        callerName: data['callerName'],
        callType: data['callType'],
        callerId: data['callerId'],
        callerAvatar: data['callerAvatar'],
        meetingId: data['meetingId'],
        authToken: data['authToken'],
      );
    }
  });
  
  runApp(const MyApp());
}
```

---

## 🔐 Security & Firestore Rules

```javascript
// Firestore rules for calls collection
match /calls/{callId} {
  allow create: if isAuthenticated() && 
    request.resource.data.initiatorId == request.auth.uid;
  
  allow read: if isAuthenticated() && 
    request.auth.uid in resource.data.participants.keys();
  
  allow update: if isAuthenticated() && 
    request.auth.uid in resource.data.participants.keys() &&
    // Only allow updating own participant status
    request.resource.data.diff(resource.data).affectedKeys()
      .hasOnly(['participants', 'updatedAt']);
  
  allow delete: if false; // Don't allow deleting calls
}
```

```json
// RTDB rules
{
  "rules": {
    "call_events": {
      "$callId": {
        ".read": "auth != null",
        ".write": "auth != null"
      }
    },
    "user_presence": {
      "$userId": {
        ".read": "auth != null",
        ".write": "auth != null && auth.uid == $userId"
      }
    }
  }
}
```

---

## 📋 Implementation Checklist

### Phase 1: Backend Setup
- [ ] Set up Dyte account and get API credentials
- [ ] Create Dyte presets in dashboard (audio/video permissions)
- [ ] Add Dyte credentials to Firebase Functions config
- [ ] Implement `createDyteMeeting` Cloud Function
- [ ] Implement `addParticipantToMeeting` Cloud Function
- [ ] Implement `sendCallNotification` Cloud Function
- [ ] Implement `handleCallEvents` Cloud Function
- [ ] Implement `checkMissedCalls` scheduled function
- [ ] Deploy Cloud Functions
- [ ] Set up Firestore rules
- [ ] Set up RTDB rules

### Phase 2: Flutter Client
- [ ] Add dependencies to pubspec.yaml
- [ ] Create data models (CallModel, CallParticipant)
- [ ] Implement CallService (Firestore + RTDB)
- [ ] Implement DyteService wrapper
- [ ] Implement CallHandler (background handling)
- [ ] Integrate flutter_callkit_incoming
- [ ] Set up FCM background handler in main.dart
- [ ] Create IncomingCallScreen
- [ ] Create OutgoingCallScreen
- [ ] Create ActiveCallScreen (Dyte UI Kit)
- [ ] Add call buttons to chat screens
- [ ] Implement call history UI

### Phase 3: Native Configuration
- [ ] **Android:**
  - [ ] Add ConnectionService permissions to AndroidManifest.xml
  - [ ] Configure FCM high-priority notifications
  - [ ] Add full-screen intent permission
  - [ ] Test background/terminated state
- [ ] **iOS:**
  - [ ] Enable VoIP push notifications in Xcode
  - [ ] Configure CallKit in Info.plist
  - [ ] Add Background Modes capability
  - [ ] Test background/terminated state with VoIP push

### Phase 4: Testing
- [ ] Test 1:1 audio call (foreground/background/terminated)
- [ ] Test 1:1 video call (foreground/background/terminated)
- [ ] Test group audio call
- [ ] Test group video call
- [ ] Test call rejection
- [ ] Test missed calls
- [ ] Test simultaneous calls (busy scenario)
- [ ] Test poor network conditions
- [ ] Test battery impact
- [ ] Test on different devices (Android/iOS)

### Phase 5: Optimization
- [ ] Add call quality indicators
- [ ] Implement call reconnection logic
- [ ] Add analytics/logging
- [ ] Optimize battery usage
- [ ] Implement call recording (optional)
- [ ] Add call statistics

---

## 🚀 Next Steps

1. **Confirm Dyte Account Setup:**
   - Sign up at [https://dyte.io](https://dyte.io)
   - Get Organization ID and API Key
   - Create default preset for audio/video calls

2. **Start with Backend:**
   - Implement Cloud Functions first
   - Test with Postman/curl before Flutter integration

3. **Flutter Implementation:**
   - Start with models and services
   - Then implement UI screens
   - Finally integrate native call UI

4. **Testing Strategy:**
   - Test on physical devices (not emulators) for best results
   - Test background/terminated states early

---

## 📚 Resources

- [Dyte REST API Documentation](https://docs.dyte.io/guides/rest-apis/quickstart)
- [Dyte Flutter SDK Documentation](https://docs.dyte.io/flutter/quickstart)
- [flutter_callkit_incoming Package](https://pub.dev/packages/flutter_callkit_incoming)
- [Firebase Realtime Database Documentation](https://firebase.google.com/docs/database)
- [FCM High Priority Notifications](https://firebase.google.com/docs/cloud-messaging/concept-options)

---

**Architecture designed for production-ready voice/video calling with Dyte SDK 🎉**
