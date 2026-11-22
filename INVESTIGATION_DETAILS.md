# Detailed Investigation Findings - All 13 Tasks

## Task #1: Read Receipt System Issues

**Files Analyzed:**
- `lib/features/chats/services/chat_service.dart`
- `lib/features/chats/repositories/chat_repository.dart`
- `lib/features/chats/models/message.dart`

**Current Implementation:**
1. **Two-level tracking:**
   - Member doc: `/conversations/{convId}/members/{userId}` has `last_read_at` timestamp
   - Message docs: Each message has `read_at` timestamp + `read_by` array

2. **Mark as read flow (when user opens chat):**
   ```dart
   markRead() // Updates member's last_read_at to serverTimestamp
   markAllMessagesRead() // Batch updates all unread messages
   ```

3. **Unread count:** Queries WHERE `created_at` > `last_read_at` AND sender != currentUser

**Problems:**
- `markRead()` and `markAllMessagesRead()` are separate, can race
- No realtime listeners - only called once on screen entry
- `markAllMessagesRead()` fetches messages, then updates one-by-one (not using WriteBatch properly)
- Unread count fetches ALL message docs instead of aggregation
- `markMessagesAsDelivered()` fetches ALL messages to find undelivered

---

## Task #2: Firestore Rules - Profile Upload

**File:** `firestore.rules` lines 68-75

**Root Cause:**
```
allow create: if isAuthenticated() && request.auth.uid == userId;
allow update: if isAuthenticated() && request.auth.uid == userId;
```

Code uses `set({data}, SetOptions(merge: true))` which can trigger BOTH create AND update. Firestore interprets this based on doc existence, causing permission denial if rules separate them.

**Solution:** Use `allow write` which covers both create and update.

---

## Task #4: Full-Screen Profile Picture

**File:** `lib/features/chats/screens/chat_screens.dart` line 929

**Current:** CircleAvatar displays profile pic, but NO tap handler
**Needed:** GestureDetector wrapping avatar, opening `_FullScreenImageViewer` (which already exists in file at line ~2217)

---

## Task #5: Map Casting Error

**File:** `lib/features/onboarding/screens/kyc_review_screen.dart` line 45

**Problem:**
```dart
final userData = userSnapshot.data!.data() as Map<String, dynamic>?;
```
Firebase returns `Map<Object?, Object?>` at runtime, direct cast fails.

**Fix:** Safe casting with `Map.from()`

---

## Task #6: Phone Number Input

**Files:**
- `lib/features/authentication/screens/phone_registration_screen.dart` (lines 68-86)
- `lib/core/utils/phone_utils.dart` (utility exists but not used!)

**Problem:** Manual validation only accepts `+2348...` format

**PhoneUtils functions available:**
- `normalize()` - Handles all formats
- `toE164()` - Converts to +234... format
- `isValid()` - Validates normalized number

**User wants to accept:**
1. `9037631196` (10 digits, no leading 0)
2. `09037631196` (11 digits, with leading 0)
3. `2349037631196` (13 digits with country code)
4. `+2349037631196` (with +)

---

## Task #7: Chat Textfield Contrast

**File:** `lib/features/chats/screens/chat_screens.dart` line 1524

**Problem:**
```dart
final inputBg = isDark ? AppColors.cardDark : const Color(0xFFF0F4FF);
```
`#F0F4FF` is very light blue/white, blends with light text.

**Fix:** Use `Colors.grey[200]!` for better contrast in light theme.

---

## Task #8: Contacts Sync

**Files:**
- `lib/core/services/contacts_service.dart`
- `lib/features/chats/screens/new_chat_screen.dart` (lines 134-136, 191-248)

**Display Logic (ALREADY CORRECT):**
```dart
final contactName = ContactsService.instance.getContactName(phoneNumber);
final displayName = contactName ?? profile['full_name'] ?? 'Unknown';
```
This prioritizes contact name over platform name ✓

**Issue in `_addNewContact()`:**
Directly creates new contact without checking if one exists:
```dart
await FlutterContacts.create(newContact);
```

Should use `FlutterContacts.search(phoneNumber)` first.

---

## Task #9: FCM Message Notifications

**Cloud Function:** `functions/src/sendChatNotification.ts`
**Trigger:** onCreate for `conversations/{conversationId}/messages/{messageId}`

**Flow:**
1. Extract message data and sender info
2. Get conversation participants
3. Get receiver's FCM token from profile
4. Check if receiver blocked sender
5. Send FCM notification
6. Update message with `notification_sent: true`

**Notification Body Logic:**
- text: Shows message content
- image: "📷 Photo"
- video: "🎥 Video"
- audio: "🎵 Audio"
- file: "📎 File"

**TODO:** Check if function is deployed and tokens are saved correctly.

---

## Task #10: Time Format Sync

**Locations:**
- `lib/features/chats/screens/chat_screens.dart` line 1226: `DateFormat('HH:mm')`
- `lib/features/chats/screens/chat_screens.dart` line 2040: `DateFormat('HH:mm')`

**Problem:** Hardcoded to 24-hour format, ignores device settings

**Solution:** Created `TimeFormatUtils`:
```dart
static String getDeviceTimeFormat() {
  final now = DateTime.now();
  final formatted = DateFormat.jm().format(now);
  return formatted.contains('AM') || formatted.contains('PM') ? 'hh:mm a' : 'HH:mm';
}
```

---

## Task #11: Transfer Fund Modal

**Status:** Feature doesn't exist, needs to be built

**Requirements:**
- Add transfer option in chat screen (button or menu)
- Create modal UI for transfer
- Wire up to existing transfer service (`lib/features/transfer/`)

---

## Task #12: Swipe-to-Reply + Forward

**Current:** 
- Long-press shows menu with Reply, Copy, Delete
- No swipe gesture
- No forward option

**Implementation Plan:**
1. **Swipe-to-Reply:** Wrap `_MessageBubble` with `Dismissible` widget
2. **Forward:** Add to context menu, create forward UI (select conversations)

---

## Task #13: Online Status System

**File:** `lib/features/chats/screens/chat_screens.dart` lines 914-927

**Current Implementation:**
```dart
final onlineStatusAsync = ref.watch(
  StreamProvider.autoDispose((ref) {
    return ref.read(chatRepositoryProvider).streamOnlineStatus(userId!);
  }),
);
```

**Data Structure (RTDB):**
```
online_status/
  {userId}/
    is_online: true/false
    last_seen_at: timestamp
```

**Display Logic:**
- If `is_online == true`: Shows "online"
- Else: Shows "last seen Xm ago" or "last seen yesterday"

**TODO:** Debug why stream isn't working:
1. Check RTDB rules allow read for `online_status/{userId}`
2. Verify status is written on app foreground/background
3. Test stream subscription

---

## Summary Statistics

**Total Tasks:** 13 (excluding #3 per user request = 12 active)

**Completed:** 7
- Task #2: Firestore Rules ✅
- Task #4: Full-Screen Profile Pic ✅
- Task #5: Map Casting ✅
- Task #6: Phone Input ✅
- Task #7: Chat Contrast ✅
- Task #8: Contacts Sync ✅
- Task #10: Time Format ✅

**Remaining:** 5
- Task #1: Read Receipts (investigated, complex optimization)
- Task #9: FCM Notifications (needs deployment verification)
- Task #11: Transfer Modal (new feature)
- Task #12: Swipe/Forward (new features)
- Task #13: Online Status (needs debugging)

**Skipped:** 1
- Task #3: Betting Field (user requested ignore)
