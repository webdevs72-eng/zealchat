# Online/Offline Status & Last Seen Implementation TODO

## ✅ Completed
1. Created `PresenceService` in `lib/features/authentication/services/presence_service.dart`
   - Uses Firebase Realtime Database for real-time presence
   - Updates Firestore for querying
   - Tracks online/offline status
   - Updates last seen timestamp
   - Provides formatted last seen text helper

2. Initialized presence tracking in `lib/app/app.dart`
   - Added `WidgetsBindingObserver` to monitor app lifecycle
   - Initializes presence when user logs in
   - Sets offline when user logs out
   - Handles app going to background (sets offline)
   - Handles app coming to foreground (sets online)

## 🔨 Remaining Tasks

### 3. Display Online Status in Chat List (`ConversationTile`)
**File:** `lib/features/chats/screens/chat_screens.dart` (line ~920)

**Changes Needed:**
- Add a provider to stream user presence
- Add green dot indicator for online users
- Position indicator on bottom-right of avatar
- Only show for 1-on-1 chats (not groups)

**Code to Add:**
```dart
// After line 968 (inside Stack, after CircleAvatar):
if (!conversation.isGroup && conversation.otherUserId != null)
  StreamBuilder<Map<String, dynamic>>(
    stream: PresenceService().watchUserPresence(conversation.otherUserId!),
    builder: (context, snapshot) {
      final isOnline = snapshot.data?['isOnline'] as bool? ?? false;
      if (!isOnline) return const SizedBox.shrink();
      
      return Positioned(
        right: 0,
        bottom: 0,
        child: Container(
          width: 14,
          height: 14,
          decoration: BoxDecoration(
            color: Colors.green,
            shape: BoxShape.circle,
            border: Border.all(color: surface, width: 2),
          ),
        ),
      );
    },
  ),
```

### 4. Display Online Status & Last Seen in Chat Detail Header
**File:** `lib/features/chats/screens/chat_screens.dart` (`_AppBarTitle` class, line ~438)

**Changes Needed:**
- Add presence stream to _AppBarTitle
- Show "Online" in green when user is online
- Show "Last seen X ago" when offline
- Replace or supplement the existing `subtitle` parameter

**Code to Modify:**
In `_AppBarTitle.build()` method (line ~457), replace subtitle display:

```dart
// Replace the subtitle Text widget with:
if (subtitle != null)
  Text(subtitle!,
      style: TextStyle(
          color: AppColors.primary, fontSize: 11)),
// ADD THIS BELOW:
if (subtitle == null && !conversation.isGroup && conversation.otherUserId != null)
  StreamBuilder<Map<String, dynamic>>(
    stream: PresenceService().watchUserPresence(conversation.otherUserId!),
    builder: (context, snapshot) {
      final isOnline = snapshot.data?['isOnline'] as bool? ?? false;
      final lastSeenTimestamp = snapshot.data?['lastSeen'] as int?;
      final lastSeen = lastSeenTimestamp != null 
          ? DateTime.fromMillisecondsSinceEpoch(lastSeenTimestamp)
          : null;
      
      final text = PresenceService().getLastSeenText(lastSeen, isOnline);
      final color = isOnline ? Colors.green : 
          (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary);
      
      return Text(
        text,
        style: TextStyle(color: color, fontSize: 11),
      );
    },
  ),
```

### 5. Import PresenceService
**Files to Update:**
- `lib/features/chats/screens/chat_screens.dart`

**Add import:**
```dart
import '../../authentication/services/presence_service.dart';
```

### 6. Test & Verify
- Login with 2 different accounts on 2 devices
- Check chat list shows green dot for online users
- Check chat detail header shows "Online" or "Last seen X ago"
- Test app going to background (should set offline)
- Test app coming back (should set online)
- Test logout (should set offline)

## 📝 Notes

**Why Firebase Realtime Database + Firestore?**
- Realtime Database: Better for presence (instant updates, connection state API)
- Firestore: Better for queries (chat list needs to query user data efficiently)
- Both are updated simultaneously

**Data Structure:**
```
Firebase Realtime Database:
/presence/{userId}
  - isOnline: boolean
  - lastSeen: timestamp (server time)

Firestore:
/users/{userId}
  - is_online: boolean
  - last_seen_at: timestamp
  - (other user fields...)
```

**Performance:**
- Realtime Database listeners are lightweight
- Only 1 listener per visible chat in list
- Only 1 listener in chat detail screen
- Automatically cleaned up when widgets dispose
