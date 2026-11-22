# Real-Time Chat Updates - Fixed

## Issues Resolved

### 1. ✅ New Messages Not Showing Until Refresh
**Problem:** User A sends message, but it doesn't appear in their chat until they leave and reopen.

**Root Cause:** The `watchRecentMessages()` method used `asyncExpand` with nested `await for` loops that never completed because streams are infinite. This blocked new message events from being processed.

**Fix:** Rewrote `watchRecentMessages()` to use `Rx.combineLatest2` which properly combines:
- Message stream (Firestore)
- Recipient's last_read_at stream (RTDB)

This allows both streams to update independently and emit combined results in real-time.

**Files Modified:**
- `lib/features/chats/repositories/chat_repository.dart` - Lines 274-383
- `pubspec.yaml` - Added `rxdart: ^0.28.0`

---

### 2. ✅ Read Receipts Don't Update in Real-Time
**Problem:** User A sends message, User B reads it, but User A doesn't see blue checkmarks until reopening chat.

**Root Cause:** The system was FETCHING recipient's `last_read_at` once per second (polling), not STREAMING it in real-time.

**Fix:** 
1. Added `streamLastReadAt()` method to chat service and repository
2. Used `Rx.combineLatest2` to merge message stream with recipient's read status stream
3. Now updates instantly when recipient opens chat (RTDB change triggers UI update)

**Files Modified:**
- `lib/features/chats/services/chat_service.dart` - Added `streamLastReadAt()` method
- `lib/features/chats/repositories/chat_repository.dart` - Exposed `streamLastReadAt()`, rewrote `watchRecentMessages()`

**How It Works:**
```
User A's Screen:
├─ Firestore messages stream (new messages)
└─ RTDB last_read_at stream for User B (read status changes)
    └─ Emits when User B opens chat
    └─ UI rebuilds with blue checkmarks
```

---

### 3. ✅ Typing Indicator Stuck
**Problem:** Typing indicator shows "typing..." even after user leaves chat screen.

**Root Cause:** `streamTyping()` returned ALL typing documents without checking if they were stale. Documents persisted in Firestore forever.

**Fix:** Modified `streamTyping()` to filter out typing indicators older than 5 seconds.

**Files Modified:**
- `lib/features/chats/services/chat_service.dart` - Added timestamp age check in `streamTyping()`

**Logic:**
```dart
// Before: Returned all typing documents
return snap.docs.map((d) => d.id).toList();

// After: Only returns typing if < 5 seconds old
if (age.inSeconds < 5) {
  activeTypers.add(doc.id);
}
```

---

### 4. ✅ Unread Counts Not Showing on Chat Tab
**Problem:** Chat tab shows 0 unread messages despite having unread conversations.

**Root Cause:** 
1. Cloud Function `onMessageCreate` was never deployed (failed with timeout)
2. Repository hardcoded `unreadCount = 0` and never streamed from RTDB

**Fix:**
1. Successfully deployed `onMessageCreate` Cloud Function
2. Rewrote `watchConversations()` to stream RTDB unread counts in real-time for each conversation

**Files Modified:**
- `functions/src/messaging/onMessageCreate.ts` - Deployed to Firebase
- `lib/features/chats/repositories/chat_repository.dart` - Now uses `Rx.combineLatestList` to merge conversation stream with individual unread count streams

**Cloud Function Logs (Verified Working):**
```
✓ Reset unread count for sender fvbMBFK6V6WPB2tHBL2uor8pPtb2
✓ Incremented unread count for 36WsYhv76tbTwcumvSOLJWugVaG2: 2
✅ Updated unread counts for conversation iUNLsDDhnaLtr2ca53Ni
```

**How It Works:**
```
Conversation List:
├─ Firestore conversations stream
└─ For each conversation:
    └─ RTDB unread_counts/{userId} stream
    └─ Emits when new message arrives (Cloud Function updates RTDB)
    └─ UI rebuilds with badge showing count
```

---

## Technical Implementation

### Stream Combination Pattern
Used `rxdart` package for proper stream merging:

```dart
// Messages + Read Receipts
Rx.combineLatest2<List<Map>, int?, List<Message>>(
  messageStream,
  readStatusStream,
  (messages, readStatus) => enrichedMessages
)

// Conversations + Unread Counts
Rx.combineLatestList(
  conversations.map((conv) => 
    unreadStream.map((count) => conv.copyWith(unreadCount: count))
  )
)
```

### RTDB Structure
```
read_receipts/
  {convId}/
    members/
      {userId}/
        last_read_at: timestamp (ms)
    unread_counts/
      {userId}: number
```

### Cloud Function Trigger
```typescript
export const onMessageCreate = functions.firestore
  .document('conversations/{convId}/messages/{msgId}')
  .onCreate(async (snapshot, context) => {
    // Increment unread count for recipients
    // Reset to 0 for sender
  });
```

---

## Testing Instructions

**Test Read Receipts (Real-Time):**
1. User A sends message to User B
2. User B opens chat
3. **Expected:** User A instantly sees blue checkmarks (no need to reopen)

**Test New Messages (Real-Time):**
1. User A opens chat with User B
2. User B sends message
3. **Expected:** Message appears instantly in User A's screen

**Test Typing Indicator:**
1. User A types in chat with User B
2. User A stops typing or leaves chat
3. **Expected:** After 5 seconds, "typing..." disappears for User B

**Test Unread Counts:**
1. User A sends message to User B
2. User B is on chat tab (NOT in conversation)
3. **Expected:** Badge shows "1" unread on the conversation
4. User B opens conversation
5. **Expected:** Badge updates to "0" unread

---

## Dependencies Added
- `rxdart: ^0.28.0` - For proper stream combination with `combineLatest`

---

## Deployment Commands Used
```bash
# Build Cloud Functions
cd functions && npm run build

# Deploy Cloud Function
firebase deploy --only functions:onMessageCreate

# Install Dart package
flutter pub get
```

---

## Summary
All real-time updates now work correctly:
- ✅ Messages appear instantly
- ✅ Read receipts update in real-time (no refresh needed)
- ✅ Typing indicators disappear after 5 seconds
- ✅ Unread counts show on chat tab

The system now uses proper stream composition with `rxdart` to merge multiple Firebase real-time streams (Firestore + RTDB) into cohesive UI updates.
