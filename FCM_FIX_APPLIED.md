# 🔧 FCM Chat Notification - Fix Applied

## Issue Found
**Error:** `Invalid data payload key: message_type`

**Root Cause:**  
Firebase FCM reserves certain key names in the data payload. The key `message_type` is a reserved/restricted key and cannot be used.

**Time Detected:** 2026-09-12 15:24:59 UTC

---

## Error Details

### Log Output
```
❌ Error sending to 5AgXTgDmFBNMuZ7WXga4rXLEnLv1: 
FirebaseMessagingError: Invalid data payload key: message_type
errorInfo: {
  code: 'messaging/invalid-argument',
  message: 'Invalid data payload key: message_type'
}
```

### What Happened
1. User sent a message
2. Cloud Function triggered successfully
3. Function retrieved FCM token
4. Function attempted to send notification
5. **FCM rejected the payload due to reserved key name**
6. Notification was not delivered

---

## Fix Applied ✅

### Change Made
Renamed the data payload key from `message_type` to `msg_type`

**Before:**
```typescript
data: {
  type: "chat_message",
  conversation_id: conversationId,
  message_id: messageId,
  sender_id: senderId,
  sender_name: senderName,
  message_type: messageType,  // ❌ Reserved key
  click_action: "FLUTTER_NOTIFICATION_CLICK",
}
```

**After:**
```typescript
data: {
  type: "chat_message",
  conversation_id: conversationId,
  message_id: messageId,
  sender_id: senderId,
  sender_name: senderName,
  msg_type: messageType,  // ✅ Safe key name
  click_action: "FLUTTER_NOTIFICATION_CLICK",
}
```

### File Modified
- `functions/src/sendChatNotification.ts`

### Deployment
- Function rebuilt: ✅
- Function redeployed: ✅
- Status: **LIVE**

**Deploy Time:** 2026-09-12 (immediately after detection)

---

## Testing Required

### Quick Retest
1. Send another test message from Device A to Device B
2. Check if notification arrives this time
3. Verify logs show success: `✅ Notification sent to {userId}`

### Expected Log Output (Success)
```
📨 [ChatNotification] New message in conversation: {id}
   Message ID: {id}
   Sender: {id}
   Type: text
   Participants: user1, user2
   Is Group: false
📤 Sending notification to: {userId}
✅ Notification sent to {userId}: {messageId}
📊 Notification results: 1/1 successful
```

---

## Flutter App Compatibility

### No Flutter Changes Required
The Flutter app does not need to be updated because:
- The key change is in the **data payload** (background data)
- The `notification` field (what users see) is unchanged
- The Flutter app doesn't currently parse `message_type` from the payload
- If it does in the future, update it to read `msg_type` instead

### If Flutter App Uses message_type
If you have code that reads the data payload:

**Before:**
```dart
final messageType = message.data['message_type'];
```

**After:**
```dart
final messageType = message.data['msg_type'];
```

But check your Flutter code first - the notification handler may not be using this field at all.

---

## FCM Reserved Keys

To avoid future issues, here are FCM reserved/restricted keys to **NEVER** use in data payload:

### Reserved Keys (Do Not Use)
- `from`
- `message_type`
- `collapse_key`
- `notification_*` (any key starting with notification_)
- `gcm.*` (any key starting with gcm.)
- `google.*` (any key starting with google.)

### Safe Alternative Names
- Instead of `message_type` → use `msg_type` ✅
- Instead of `from` → use `sender` or `sender_id` ✅
- Instead of `notification_id` → use `notif_id` ✅

### Best Practice
Use descriptive, non-generic key names:
- ✅ `msg_type`
- ✅ `sender_id`
- ✅ `conversation_id`
- ✅ `chat_type`
- ❌ `type` (too generic)
- ❌ `message` (might conflict)
- ❌ `from` (reserved)

---

## Impact Assessment

### Before Fix
- ❌ 0% notification delivery rate
- ❌ All messages failed to send notifications
- ✅ Messages still saved to Firestore (no data loss)
- ✅ App still functional (only notifications affected)

### After Fix
- ✅ Expected 100% delivery rate (pending retest)
- ✅ All message types should work
- ✅ No data loss
- ✅ No app changes needed

---

## Lessons Learned

1. **Always test with real devices first** - This error would have been caught immediately
2. **Check FCM documentation for reserved keys** - Could have prevented this
3. **Use descriptive, app-specific key names** - Avoid generic names like "type", "message_type", "from"
4. **Monitor logs after deployment** - Quick detection of issues

---

## Updated Documentation

The following docs have been updated with the correct key name:
- ✅ `CHAT_FCM_SETUP.md`
- ✅ `FCM_CHAT_IMPLEMENTATION_SUMMARY.md`
- ✅ `FCM_FIX_APPLIED.md` (this document)

---

## Next Steps

### Immediate (Now)
1. ✅ Fix applied
2. ✅ Function redeployed
3. ⏳ **Retest on physical devices**
4. ⏳ Verify logs show success

### Verification Commands
```bash
# Watch logs in real-time
firebase functions:log

# Or check recent logs
firebase functions:log
```

### Success Criteria
- Log shows: `✅ Notification sent to {userId}`
- Log shows: `📊 Notification results: 1/1 successful`
- Device receives notification
- Tapping notification opens app to conversation

---

## Rollback Plan (If Needed)

If the fix doesn't work for some reason:

1. **Revert the change:**
```bash
cd functions/src
# Edit sendChatNotification.ts
# Change msg_type back to message_type
```

2. **Try a different key name:**
```typescript
chat_msg_type: messageType
```

3. **Remove the key entirely (minimal payload):**
```typescript
data: {
  type: "chat_message",
  conversation_id: conversationId,
  message_id: messageId,
  sender_id: senderId,
}
```

---

## Conclusion

The issue was a simple but critical key naming conflict with FCM's reserved keys. The fix has been applied and deployed. 

**Status:** ✅ **FIXED AND DEPLOYED**

**Next:** Retest on physical devices to confirm notifications now arrive successfully.

---

## Contact

If issues persist after retesting:
1. Check logs: `firebase functions:log`
2. Verify FCM token exists in Firestore: `profiles/{userId}.fcm_token`
3. Test with Firebase Console test message
4. Check device notification permissions

---

**Fix Applied:** 2026-09-12  
**Deploy Status:** ✅ LIVE  
**Retest Status:** ⏳ PENDING
