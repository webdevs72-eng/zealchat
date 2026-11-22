# Group Chat System - Current State & Requirements

## Current Implementation

### ✅ What's Working

#### 1. **FCM Notifications**
- **Location:** `functions/src/sendChatNotification.ts`
- **Behavior:** When a message is sent in a group chat:
  - Sends FCM notification to **ALL group members** (except sender)
  - Notification title shows: `{Sender Name} in {Group Name}`
  - Each member gets individual notification
  - Checks if sender is blocked before sending
  - Skips members without FCM tokens

#### 2. **Group Chat Display**
- Group icon indicator (group icon badge on avatar)
- Group name displayed in chat list
- Last message preview works
- Unread count works (tracked per user)

#### 3. **Data Model**
- **Conversation:**
  - `type: "group"` (vs "direct")
  - `name`: Group name
  - `avatar_url`: Group avatar
  - `participant_ids`: Array of member user IDs
  
- **ConversationMember:**
  - `role`: "member" | "admin" | "owner"
  - `is_pinned`: User-specific pin status
  - `is_archived`: User-specific archive status
  - `last_read_at`: User's last read timestamp
  - `joined_at`: When user joined group

#### 4. **Read Receipts (RTDB)**
- Path: `read_receipts/{convId}/members/{userId}/last_read_at`
- Path: `read_receipts/{convId}/unread_counts/{userId}`
- Works for both direct AND group chats
- Each member has their own unread count
- Updates when opening chat screen

---

## ❌ Missing Features

### 1. **Group Info Screen** ⚠️ CRITICAL
**What's needed:**
- Tap group name/avatar in chat screen → Opens group info
- Display:
  - Group name
  - Group avatar
  - Group description (need to add to model)
  - Member count (e.g., "12 members")
  - List of all members with:
    - Avatar
    - Name
    - Role badge (Owner/Admin/Member)
    - Online status indicator
  - Created date
  - Created by (owner)

**Actions:**
- View member profile (tap member)
- Add members (if admin/owner)
- Remove members (if admin/owner)
- Make admin (if owner)
- Leave group
- Mute notifications
- Change group name (if admin/owner)
- Change group avatar (if admin/owner)
- Delete group (if owner)

### 2. **Mute Notifications** ⚠️ IMPORTANT
**What's needed:**
- User-specific mute setting per conversation
- Options:
  - Mute for 1 hour
  - Mute for 8 hours
  - Mute for 1 week
  - Mute forever
  - Unmute
- When muted:
  - FCM function should check mute status before sending
  - Show muted icon in chat list
  - Still show unread count
  - No sound/vibration/banner notification

**Implementation:**
- Add to `ConversationMember` model:
  - `is_muted: boolean`
  - `muted_until: timestamp | null`
- Update Cloud Function to check mute status

### 3. **Leave Group** ⚠️ IMPORTANT
**What's needed:**
- "Leave Group" button in group info
- Confirmation dialog
- Action:
  - Remove user from `participant_ids`
  - Delete user's `ConversationMember` document
  - Add system message: "{User} left the group"
  - Remove conversation from user's chat list
  - Can't send messages anymore
- Owner can't leave (must transfer ownership or delete group)

### 4. **Group Read Receipts Display** ⚠️ MEDIUM
**Current:** Read receipts work in RTDB but not displayed in UI

**What's needed:**
- Below each message show read status:
  - **Sent** (single checkmark) - Message created
  - **Delivered** (double checkmark) - At least one member received
  - **Read** (blue double checkmark) - All members read
- Tap checkmark → Show list of who read and who didn't:
  ```
  Read by (5):
  ✓ John Doe      12:30 PM
  ✓ Jane Smith    12:32 PM
  ...
  
  Delivered to (2):
  ✓ Mike Johnson
  ✓ Sarah Lee
  
  Pending (1):
  ○ Bob Wilson (offline)
  ```

**Implementation:**
- Query `read_receipts/{convId}/members/{userId}/last_read_at` for all members
- Compare with message timestamp
- Show aggregate status
- Tap for detailed modal

### 5. **Add Members to Group** ⚠️ MEDIUM
**What's needed:**
- "Add Member" button in group info (only if admin/owner)
- Opens contact picker (like new chat screen)
- Shows contacts NOT already in group
- Multi-select
- Confirm → Adds to group
- System message: "{Admin} added {User1}, {User2}"
- New members can see message history (or not - configurable)

### 6. **Remove Members** ⚠️ MEDIUM
**What's needed:**
- In member list, swipe left or long-press → "Remove" option
- Only admin/owner can remove
- Can't remove owner
- Confirmation dialog
- Action:
  - Remove from `participant_ids`
  - Delete `ConversationMember` document
  - System message: "{User} was removed by {Admin}"
  - Removed user loses access

### 7. **Admin Management** ⚠️ LOW
**What's needed:**
- Owner can promote members to admin
- Owner can demote admins to member
- Show admin badge in member list
- Admins can:
  - Add members
  - Remove members (except owner)
  - Change group name/avatar
  - Edit group description

### 8. **Group Settings** ⚠️ LOW
**What's needed:**
- Edit group name
- Edit group avatar (upload image)
- Edit group description
- Group permissions:
  - Who can send messages (Everyone / Admins only)
  - Who can add members (Everyone / Admins only)
  - Who can edit group info (Everyone / Admins only)

---

## Read Receipts - How They Work

### For Direct Chats (1-on-1)
```
read_receipts/
  {conversationId}/
    members/
      {userId}/
        last_read_at: timestamp
    unread_counts/
      {userId}: number
```

**Display:**
- Sent ✓ (gray) - Message sent
- Delivered ✓✓ (gray) - Other user received (app opened or FCM delivered)
- Read ✓✓ (blue) - Other user opened chat and saw message

### For Group Chats
**Same structure** but with multiple members:
```
read_receipts/
  {conversationId}/
    members/
      {user1}: { last_read_at: 1234... }
      {user2}: { last_read_at: 1234... }
      {user3}: { last_read_at: 1234... }
    unread_counts/
      {user1}: 0
      {user2}: 3
      {user3}: 12
```

**Display Logic:**
- ✓ (gray) = Sent (0 members read)
- ✓✓ (gray) = Delivered (at least 1 member read but not all)
- ✓✓ (blue) = Read (ALL members read)

**Tap checkmark:**
- Show modal with breakdown of who read/delivered/pending

---

## Implementation Priority

### Phase 1: Essential (Now)
1. ✅ Group Info Screen (view only - name, avatar, members)
2. ✅ Leave Group
3. ✅ Mute Notifications

### Phase 2: Important (Next)
4. Group Read Receipts Display
5. Add Members
6. Remove Members

### Phase 3: Nice-to-Have (Later)
7. Admin Management
8. Edit Group Settings
9. Group Permissions

---

## Files to Create/Modify

### New Files Needed:
1. `lib/features/chats/screens/group_info_screen.dart` - Group details & settings
2. `lib/features/chats/widgets/group_member_list_item.dart` - Member list item widget
3. `lib/features/chats/widgets/read_receipt_indicator.dart` - Checkmark widget
4. `lib/features/chats/widgets/read_receipt_modal.dart` - Show who read
5. `lib/features/chats/widgets/mute_options_modal.dart` - Mute duration picker
6. `lib/features/chats/services/group_service.dart` - Group operations (add/remove/leave)

### Files to Modify:
1. `lib/features/chats/models/conversation.dart` - Add description, muted fields
2. `lib/features/chats/screens/chat_screens.dart` - Add tap on group name → group info
3. `functions/src/sendChatNotification.ts` - Check mute status before sending
4. `lib/features/chats/repositories/chat_repository.dart` - Add group operations

---

## Data Model Changes Needed

### Conversation (Firestore)
```dart
// ADD:
String? description;  // Group description
DateTime? muted_until;  // When mute expires (null = not muted)
bool? is_muted;  // Quick check if muted
String? created_by;  // User ID of creator/owner
```

### ConversationMember (Firestore subcollection)
```dart
// Already has:
String role;  // member, admin, owner
bool is_muted;  // User-specific mute
DateTime? muted_until;  // User-specific mute expiry
```

---

## Questions to Answer

1. **Message History for New Members:**
   - Should new members see old messages?
   - WhatsApp: Can see messages after they joined
   - Telegram: Can optionally see all history

2. **Group Size Limit:**
   - Max participants per group?
   - WhatsApp: 1024
   - Telegram: 200,000

3. **Delete Group vs Leave:**
   - Owner leaving → Transfer ownership or delete?
   - Require transfer before leaving?

4. **Permissions:**
   - Default: Everyone can send messages
   - Option to make admin-only?

5. **Group Avatar:**
   - Upload to Firebase Storage
   - Path: `group_avatars/{groupId}/{timestamp}.jpg`
   - Generate thumbnail?
