# Messaging and Voice Calling Migration Guide

## Overview
This guide documents the migration of messaging (chat) and voice calling features from Supabase to Firebase Realtime Database and Firestore.

## Files Created

### 1. Chat Service
**File:** `lib/features/chats/services/chat_service_firebase.dart`

Handles all messaging operations:
- `getOrCreateConversation()` - Create or retrieve conversation
- `fetchUserConversations()` - Get all user's conversations
- `streamUserConversations()` - Real-time conversation list
- `sendMessage()` - Send text/file message
- `fetchMessages()` - Paginated message history
- `streamMessages()` - Real-time message stream
- `updateMessage()` - Edit message
- `deleteMessage()` - Delete message
- `markMessageAsRead()` - Mark as read
- `getUnreadCount()` - Count unread messages

**Key Features:**
- Conversations stored in `/conversations` collection
- Messages stored as subcollection: `/conversations/{id}/messages`
- Conversation ID derived from sorted participant IDs for consistency
- Last message and timestamp auto-updated on new messages
- Real-time streaming for live chat updates

### 2. Call Service
**File:** `lib/features/chats/services/call_service_firebase.dart`

Handles voice/video calling operations:
- `initiateCall()` - Start new call
- `updateCallStatus()` - Track call lifecycle (initiated → ringing → connected → ended)
- `getCallHistory()` - Fetch past calls
- `streamCall()` - Real-time call status updates
- `addCallParticipant()` - Add participant to call
- `updateParticipantStatus()` - Update participant media state
- `removeParticipant()` - Remove participant
- `getCallParticipants()` - Get active participants
- `logCallEvent()` - Log call events for debugging
- `getCallStats()` - Get user call statistics

**Key Features:**
- Calls stored in `/call_history` collection
- Participants stored as subcollection: `/call_history/{id}/participants`
- Call duration calculated server-side
- Event logging for troubleshooting
- Statistics tracking (total calls, duration, missed calls)

### 3. Chat Providers
**File:** `lib/features/chats/providers/chat_providers_firebase.dart`

Riverpod providers for reactive state management:
- `chatServiceProvider` - Chat service instance
- `callServiceProvider` - Call service instance
- `userConversationsProvider` - Stream of user conversations
- `conversationMessagesProvider` - Stream of conversation messages
- `callProvider` - Stream of call updates
- `callParticipantsProvider` - Stream of participants
- `conversationCreateProvider` - Conversation creation notifier
- `messageSendProvider` - Message sending notifier
- `callInitiateProvider` - Call initiation notifier

## Data Models

### Conversation
```json
{
  "participant_ids": ["user1", "user2"],
  "last_message": "See you soon!",
  "last_message_timestamp": "2024-08-03T10:30:00Z",
  "is_group": false,
  "group_name": null,
  "group_avatar_url": null,
  "created_at": "2024-08-01T10:00:00Z",
  "updated_at": "2024-08-03T10:30:00Z"
}
```

### Message
```json
{
  "sender_id": "user1",
  "content": "Hello!",
  "message_type": "text",
  "file_url": null,
  "timestamp": "2024-08-03T10:30:00Z",
  "is_read": true,
  "edited_at": null
}
```

### Call
```json
{
  "conversation_id": "user1_user2",
  "initiator_id": "user1",
  "participant_ids": ["user1", "user2"],
  "call_status": "connected",
  "call_type": "voice",
  "started_at": "2024-08-03T10:30:00Z",
  "ended_at": "2024-08-03T10:35:00Z",
  "duration_seconds": 300,
  "end_reason": "completed",
  "created_at": "2024-08-03T10:30:00Z",
  "updated_at": "2024-08-03T10:35:00Z"
}
```

### Call Participant
```json
{
  "user_id": "user2",
  "join_status": "joined",
  "joined_at": "2024-08-03T10:30:05Z",
  "left_at": null,
  "audio_enabled": true,
  "video_enabled": false,
  "created_at": "2024-08-03T10:30:00Z",
  "updated_at": "2024-08-03T10:30:05Z"
}
```

## Collection Structure

```
/conversations
  /{conversationId}/
    - participant_ids
    - last_message
    - last_message_timestamp
    - is_group
    - group_name
    - group_avatar_url
    - created_at
    - updated_at
    /messages
      /{messageId}/
        - sender_id
        - content
        - message_type
        - file_url
        - timestamp
        - is_read
        - edited_at

/call_history
  /{callId}/
    - conversation_id
    - initiator_id
    - participant_ids
    - call_status
    - call_type
    - started_at
    - ended_at
    - duration_seconds
    - created_at
    - updated_at
    /participants
      /{userId}/
        - user_id
        - join_status
        - joined_at
        - left_at
        - audio_enabled
        - video_enabled

/call_logs
  /{logId}/
    - call_id
    - user_id
    - event_type
    - message
    - event_data
    - created_at
```

## Real-time Features

### Live Chat
```dart
final messagesStream = chatService.streamMessages(conversationId);
```
Messages stream in real-time as they're sent.

### Conversation List
```dart
final conversationsStream = chatService.streamUserConversations();
```
Conversation list updates when new messages arrive.

### Call Status
```dart
final callStream = callService.streamCall(callId);
```
Call status updates (connected, disconnected, etc.) in real-time.

### Participants
```dart
final participantsStream = callService.streamCallParticipants(callId);
```
Participant list and media state updates in real-time.

## Integration with Dyte/Agora

### Pre-Call Setup
1. Initiate call with `callService.initiateCall()`
2. Get call ID (used for Dyte/Agora room)
3. Add participants with `callService.addCallParticipant()`

### During Call
1. Stream call status updates
2. Update participant media state (`audioEnabled`, `videoEnabled`)
3. Log call events for debugging

### Post-Call
1. Update call status to "ended"
2. Calculate call duration
3. Track statistics

## Firestore Indexes

Create these indexes for optimal performance:

```
Collection: conversations
- Index: (participant_ids, updated_at)
- Purpose: Get user conversations ordered by recency

Collection: call_history
- Index: (initiator_id, created_at)
- Purpose: Get user's call history

Collection: call_logs
- Index: (call_id, created_at)
- Purpose: Get logs for specific call
```

## Query Examples

### Get recent conversations
```dart
final conversations = await _firestore
    .collection('conversations')
    .where('participant_ids', arrayContains: userId)
    .orderBy('updated_at', descending: true)
    .limit(20)
    .get();
```

### Get messages in conversation
```dart
final messages = await _firestore
    .collection('conversations')
    .doc(conversationId)
    .collection('messages')
    .orderBy('timestamp', descending: true)
    .limit(50)
    .get();
```

### Get unread message count
```dart
final count = await _firestore
    .collection('conversations')
    .doc(conversationId)
    .collection('messages')
    .where('is_read', isEqualTo: false)
    .where('sender_id', isNotEqualTo: userId)
    .count()
    .get();
```

### Get user's call history
```dart
final calls = await _firestore
    .collection('call_history')
    .where('initiator_id', isEqualTo: userId)
    .orderBy('created_at', descending: true)
    .limit(50)
    .get();
```

## Migration from Supabase

### Data Import Strategy

1. **Export Supabase Data**
   - Export conversations table
   - Export messages table
   - Export call_history table
   - Export call_participants table

2. **Transform Data**
   - Nest messages under conversations (subcollection)
   - Nest participants under calls (subcollection)
   - Update timestamps to Firestore Timestamp format

3. **Import to Firestore**
   - Use batch writes for efficiency
   - Validate data before import
   - Test with small subset first

## Performance Tips

1. **Message Pagination:** Load messages in chunks (50-100)
2. **Unread Count:** Use Firestore `.count()` for efficiency
3. **Indexes:** Create composite indexes for array-contains queries
4. **Caching:** Use Hive for local message cache
5. **Offline Support:** Implement local queue for offline messages

## Testing Checklist

- [ ] Create one-on-one conversation
- [ ] Send/receive messages in real-time
- [ ] Edit/delete messages
- [ ] Mark messages as read
- [ ] Get unread count
- [ ] Create group conversation
- [ ] Initiate voice call
- [ ] Stream participants joining/leaving
- [ ] End call and track duration
- [ ] Get call history
- [ ] Get call statistics
- [ ] Log and retrieve call events
- [ ] Test with offline mode

## Troubleshooting

### Messages not appearing
- Check conversation ID consistency
- Verify Firestore security rules allow message creation
- Check network connectivity

### Real-time updates slow
- Create Firestore indexes
- Reduce query scope (pagination)
- Check device network quality

### Call participants not syncing
- Ensure participant subcollection updates are atomic
- Check participant ID format consistency

