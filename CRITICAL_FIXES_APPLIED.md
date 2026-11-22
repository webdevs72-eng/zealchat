# Critical Fixes Applied - Real-Time Chat

## Issues Fixed

### 1. ✅ Chat Tab Shows Old Message Preview
**Problem:** Unread count updates correctly, but shows preview of previous message, not the most recent one.

**Root Cause:** Cloud Function `onMessageCreate` only updated RTDB unread counts, but never updated Firestore conversation's `last_message_content`, `last_message_type`, `last_message_at` fields.

**Fix Applied:**
- Modified `functions/src/messaging/onMessageCreate.ts` to update BOTH:
  1. RTDB unread counts (existing)
  2. Firestore conversation last message fields (NEW)

```typescript
// NEW: Update conversation last message
const firestoreUpdates = {
  last_message_content: messageContent,
  last_message_type: messageType,
  last_message_at: createdAt,
  last_message_sender_id: senderId,
  updated_at: admin.firestore.FieldValue.serverTimestamp(),
};

await db.collection('conversations').doc(convId).update(firestoreUpdates);
```

**Status:** Code updated, needs deployment (Firebase CLI timeout issue)

---

### 2. ✅ Read Receipts Don't Update in Real-Time
**Problem:** User A sends message, User B reads it, but User A doesn't see blue checkmarks until closing and reopening chat.

**Root Cause:** Used `asyncExpand` which creates NEW stream subscriptions every time Firestore emits, breaking the RTDB stream continuity.

**Fix Applied:**
- Changed from `asyncExpand` → `switchMap`
- This ensures RTDB `last_read_at` stream stays active and emits changes continuously

**Before:**
```dart
return Stream.fromFuture(...).asyncExpand((convDoc) {
  return Rx.combineLatest2(...);  // Creates NEW subscription each time!
});
```

**After:**
```dart
return Stream.fromFuture(...).switchMap((otherUserId) {
  return Rx.combineLatest2(...);  // Single persistent subscription
});
```

**File Modified:** `lib/features/chats/repositories/chat_repository.dart`

---

## How It Works Now

### Message Flow:
```
1. User A sends message
   ↓
2. Firestore: conversations/{convId}/messages/{msgId} created
   ↓
3. Cloud Function `onMessageCreate` triggers:
   - Updates RTDB: read_receipts/{convId}/unread_counts/{userB} = +1
   - Updates Firestore: conversations/{convId}/last_message_content = "..."
   ↓
4. User B's chat tab:
   - Conv stream (Firestore) emits → new last message preview
   - Unread stream (RTDB) emits → badge shows "1"
   ↓
5. User B opens chat
   - _markAsRead() updates RTDB: read_receipts/{convId}/members/{userB}/last_read_at = NOW
   ↓
6. User A's chat screen:
   - Rx.combineLatest2 receives RTDB change
   - UI rebuilds with blue checkmarks ✓✓
```

### Stream Architecture:
```
watchRecentMessages():
├─ Stream.fromFuture(fetchConversation)  [one-time: get other user ID]
└─ .switchMap(otherUserId =>
    └─ Rx.combineLatest2(
        ├─ Firestore messages stream  [emits on new message]
        └─ RTDB last_read_at stream   [emits when recipient reads]
       )
    )
```

---

## Deployment Required

**Cloud Function needs deployment:**
```bash
cd functions
npm run build
firebase deploy --only functions:onMessageCreate
```

**Note:** Firebase CLI has timeout issues. If it fails, the code is correct and compiled (check `functions/lib/messaging/onMessageCreate.js`). Try deploying again or use Firebase Console to trigger redeployment.

---

## Testing Instructions

### Test 1: Last Message Preview
1. User A sends message "Hello World" to User B
2. User B stays on chat tab (don't open conversation)
3. **Expected:** Chat tab shows "Hello World" as preview
4. **Expected:** Badge shows "1" unread

### Test 2: Real-Time Read Receipts
1. User A sends message to User B
2. User A stays in chat screen (don't close)
3. User B opens chat screen
4. **Expected:** User A instantly sees blue checkmarks (no need to close/reopen)
5. User B sends reply
6. **Expected:** User A sees new message appear instantly

### Test 3: Combined Test
1. User A and User B both in chat screen
2. User A sends "Test 1"
3. **Expected:** User B sees it instantly
4. **Expected:** User A sees blue checkmarks after 3 seconds (User B's _markAsRead timer)
5. User B sends "Test 2"
6. **Expected:** User A sees it instantly
7. **Expected:** User B sees blue checkmarks after 3 seconds

---

## Technical Details

### Why `switchMap` Instead of `asyncExpand`?

**asyncExpand:** Every emission creates new inner stream subscriptions
- Firestore emits message → NEW combineLatest2 subscription created
- Previous RTDB stream is lost
- Result: RTDB changes don't trigger UI updates

**switchMap:** Switches to new inner stream, but maintains it
- Firestore initial fetch → combineLatest2 subscription created
- Subscription persists for lifetime of outer stream
- Result: RTDB changes continuously trigger UI updates

### Why `combineLatest2`?

- Emits whenever EITHER stream emits (after both emit at least once)
- Perfect for: "Show messages + their read status"
- Messages change → recalculate read status
- Read status changes → recalculate without fetching messages

---

## Files Modified

1. `functions/src/messaging/onMessageCreate.ts` - Added Firestore conversation update
2. `lib/features/chats/repositories/chat_repository.dart` - Fixed stream with `switchMap`

---

## What Happens If Cloud Function Doesn't Deploy?

**Unread counts:** Will work (already deployed)
**Last message preview:** Won't update (needs new deployment)
**Read receipts:** Will work (Flutter-only fix)

Priority: Deploy Cloud Function to fix last message preview issue.
