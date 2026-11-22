# LiveKit Call Flow - Debug Logging Plan

## Problem
Incoming calls are not being received/shown on the callee side when testing with two different browsers.

## Current Flow (No Cloud Function)
1. **Caller** → Creates call in Firestore → Sends FCM notification → Joins LiveKit room
2. **FCM** → Wakes up callee device → Triggers foreground service
3. **Callee** → Gets notified via Firestore listener → Shows incoming call screen → Joins LiveKit room

## Debug Logs to Add

### 1. CALLER SIDE (call_service.dart - createCall method)

**Current logs:** ✅ Already good
- Creating call
- Caller/Receiver info
- Room name generated
- FCM notification sent

**Add these:**
```dart
// After FCM notification sent
print('🔍 [DEBUG-CALLER] Full call data: ${savedCall.toJson()}');
print('🔍 [DEBUG-CALLER] Firestore doc ID: ${savedCall.id}');
print('🔍 [DEBUG-CALLER] Firestore collection path: calls/${savedCall.id}');
```

### 2. FCM NOTIFICATION SENDER (fcm_notification_sender.dart)

**Need to add comprehensive logs:**
```dart
print('📤 [DEBUG-FCM] ═══════════════════════════════════════');
print('📤 [DEBUG-FCM] Sending call notification');
print('📤 [DEBUG-FCM] Receiver ID: $receiverId');
print('📤 [DEBUG-FCM] Caller Name: $callerName');
print('📤 [DEBUG-FCM] Call ID: $callId');
print('📤 [DEBUG-FCM] Call Type: $callType');

// After fetching receiver's FCM token
print('📤 [DEBUG-FCM] Receiver FCM token: ${token.substring(0, 20)}...');

// Before sending
print('📤 [DEBUG-FCM] Notification payload:');
print('📤 [DEBUG-FCM]   - title: Incoming $callType call');
print('📤 [DEBUG-FCM]   - body: $callerName is calling...');
print('📤 [DEBUG-FCM]   - data.type: call');
print('📤 [DEBUG-FCM]   - data.callId: $callId');
print('📤 [DEBUG-FCM]   - data.callerId: $callerId');
print('📤 [DEBUG-FCM]   - data.callerName: $callerName');

// After response
print('✅ [DEBUG-FCM] FCM response: ${response.statusCode}');
print('✅ [DEBUG-FCM] FCM body: ${response.body}');
print('📤 [DEBUG-FCM] ═══════════════════════════════════════');
```

### 3. CALLEE SIDE - Firestore Listener (call_service.dart - watchIncomingCalls)

**Current logs:** ✅ Good but add more
```dart
// In the .map() callback
print('🔔 [DEBUG-CALLEE-FIRESTORE] ═══════════════════════════════════════');
print('🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received');
print('🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot size: ${snapshot.size}');
print('🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs: ${snapshot.docs.length}');

for (var doc in snapshot.docs) {
  print('🔔 [DEBUG-CALLEE-FIRESTORE] Doc ID: ${doc.id}');
  print('🔔 [DEBUG-CALLEE-FIRESTORE] Doc data: ${doc.data()}');
}

final calls = snapshot.docs.map((doc) => Call.fromFirestore(doc)).toList();
print('🔔 [DEBUG-CALLEE-FIRESTORE] Parsed calls: ${calls.length}');
for (final call in calls) {
  print('🔔 [DEBUG-CALLEE-FIRESTORE] Call: ${call.id}');
  print('🔔 [DEBUG-CALLEE-FIRESTORE]   - from: ${call.callerName}');
  print('🔔 [DEBUG-CALLEE-FIRESTORE]   - status: ${call.status}');
  print('🔔 [DEBUG-CALLEE-FIRESTORE]   - roomName: ${call.roomName}');
  print('🔔 [DEBUG-CALLEE-FIRESTORE]   - createdAt: ${call.createdAt}');
}
print('🔔 [DEBUG-CALLEE-FIRESTORE] ═══════════════════════════════════════');
```

### 4. CALLEE SIDE - Main Screen Listener (main_screen.dart)

**Find where incomingCallsProvider is watched and add:**
```dart
// In the ref.listen callback
print('🔔 [DEBUG-CALLEE-UI] ═══════════════════════════════════════');
print('🔔 [DEBUG-CALLEE-UI] incomingCallsProvider state changed');
print('🔔 [DEBUG-CALLEE-UI] AsyncValue state: ${next.runtimeType}');

next.whenData((calls) {
  print('🔔 [DEBUG-CALLEE-UI] Incoming calls received: ${calls.length}');
  for (var call in calls) {
    print('🔔 [DEBUG-CALLEE-UI] Call ID: ${call.id}');
    print('🔔 [DEBUG-CALLEE-UI] Caller: ${call.callerName}');
    print('🔔 [DEBUG-CALLEE-UI] Status: ${call.status}');
  }
  
  if (calls.isNotEmpty) {
    print('🔔 [DEBUG-CALLEE-UI] Should show incoming call screen now!');
  } else {
    print('🔔 [DEBUG-CALLEE-UI] No incoming calls to show');
  }
});

next.whenError((error, stack) {
  print('❌ [DEBUG-CALLEE-UI] Error in incoming calls: $error');
  print('❌ [DEBUG-CALLEE-UI] Stack: $stack');
});

print('🔔 [DEBUG-CALLEE-UI] ═══════════════════════════════════════');
```

### 5. CALLEE SIDE - FCM Message Received (firebase_messaging_handler.dart or similar)

**Need to find and add logs to FCM message handler:**
```dart
print('📬 [DEBUG-FCM-RECEIVE] ═══════════════════════════════════════');
print('📬 [DEBUG-FCM-RECEIVE] FCM message received');
print('📬 [DEBUG-FCM-RECEIVE] Message ID: ${message.messageId}');
print('📬 [DEBUG-FCM-RECEIVE] Notification: ${message.notification?.toMap()}');
print('📬 [DEBUG-FCM-RECEIVE] Data: ${message.data}');
print('📬 [DEBUG-FCM-RECEIVE] Message type: ${message.data['type']}');

if (message.data['type'] == 'call') {
  print('📬 [DEBUG-FCM-RECEIVE] CALL notification detected!');
  print('📬 [DEBUG-FCM-RECEIVE] Call ID: ${message.data['callId']}');
  print('📬 [DEBUG-FCM-RECEIVE] Caller: ${message.data['callerName']}');
}
print('📬 [DEBUG-FCM-RECEIVE] ═══════════════════════════════════════');
```

### 6. LIVEKIT CONNECTION (livekit_service.dart)

**Current logs:** ✅ Good but add room info
```dart
// After connecting
print('🎙️ [DEBUG-LIVEKIT] ═══════════════════════════════════════');
print('🎙️ [DEBUG-LIVEKIT] Connected to room: ${_room?.name}');
print('🎙️ [DEBUG-LIVEKIT] Room SID: ${_room?.sid}');
print('🎙️ [DEBUG-LIVEKIT] Local participant: ${_room?.localParticipant?.identity}');
print('🎙️ [DEBUG-LIVEKIT] Connection state: ${_room?.connectionState}');
print('🎙️ [DEBUG-LIVEKIT] ═══════════════════════════════════════');
```

## Files to Modify

1. ✅ `lib/features/calls/services/call_service.dart` - createCall, watchIncomingCalls
2. ❌ `lib/core/services/fcm_notification_sender.dart` - sendCallNotification
3. ❌ `lib/app/main_screen.dart` - incomingCallsProvider listener
4. ❌ Find FCM message handler file
5. ✅ `lib/features/calls/services/livekit_service.dart` - connect method

## Testing Checklist

After adding logs, test with two browsers:

1. Open callee browser first, check console for:
   - ✅ Firestore listener initialized
   - ✅ User ID logged

2. Make call from caller browser, check console for:
   - ✅ Call created in Firestore
   - ✅ FCM notification sent
   - ✅ LiveKit connection established

3. Check callee browser console for:
   - ✅ FCM message received (if web)
   - ✅ Firestore snapshot received
   - ✅ Incoming call detected
   - ✅ UI updated

## Expected Output (Successful Flow)

**CALLER:**
```
📞 [CallService] Creating call...
✅ [CallService] Call created: abc123
📤 [DEBUG-FCM] Sending call notification
✅ [DEBUG-FCM] FCM response: 200
🎙️ [DEBUG-LIVEKIT] Connected to room: room_123...
```

**CALLEE:**
```
📬 [DEBUG-FCM-RECEIVE] FCM message received
📬 [DEBUG-FCM-RECEIVE] CALL notification detected!
🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received
🔔 [DEBUG-CALLEE-FIRESTORE] Parsed calls: 1
🔔 [DEBUG-CALLEE-UI] Incoming calls received: 1
🔔 [DEBUG-CALLEE-UI] Should show incoming call screen now!
```
