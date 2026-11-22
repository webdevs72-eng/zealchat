# Chat FCM Testing Guide

## Prerequisites
- ✅ Cloud Functions deployed (`sendChatMessageNotification`)
- ✅ Two physical devices (Android/iOS) - **FCM does NOT work on emulators**
- ✅ Both devices have the app installed
- ✅ Both users are registered and logged in

## Test Checklist

### Test 1: Basic Text Message Notification
**Setup:**
- Device A: User A logged in
- Device B: User B logged in, app in background or closed

**Steps:**
1. On Device A: Open chat with User B
2. On Device A: Send text message "Hello, testing FCM!"
3. On Device B: **Verify notification appears**
4. On Device B: Tap notification
5. **Expected:** App opens to conversation with User A
6. **Expected:** Message "Hello, testing FCM!" is visible

**Result:** ☐ Pass ☐ Fail

---

### Test 2: Image Message Notification
**Setup:**
- Device A: User A in chat with User B
- Device B: User B app in background

**Steps:**
1. On Device A: Send an image to User B
2. On Device B: **Verify notification shows "📷 Photo"**
3. On Device B: Tap notification
4. **Expected:** App opens to conversation
5. **Expected:** Image is displayed in chat

**Result:** ☐ Pass ☐ Fail

---

### Test 3: Voice Message Notification
**Setup:**
- Device A: User A in chat with User B
- Device B: User B app closed

**Steps:**
1. On Device A: Record and send voice note
2. On Device B: **Verify notification shows "🎙️ Voice message"**
3. On Device B: Tap notification
4. **Expected:** App opens to conversation
5. **Expected:** Voice note is playable

**Result:** ☐ Pass ☐ Fail

---

### Test 4: File Message Notification
**Setup:**
- Device A: User A in chat with User B
- Device B: User B app in background

**Steps:**
1. On Device A: Send a file (PDF, doc, etc.)
2. On Device B: **Verify notification shows "📎 [filename]"**
3. On Device B: Tap notification
4. **Expected:** App opens to conversation
5. **Expected:** File is visible and downloadable

**Result:** ☐ Pass ☐ Fail

---

### Test 5: Blocked User - No Notification
**Setup:**
- Device A: User A
- Device B: User B (blocks User A)

**Steps:**
1. On Device B: Open User A's profile
2. On Device B: Block User A
3. On Device A: Send message to User B
4. On Device B: **Verify NO notification appears**
5. On Firestore Console: Check `conversations/.../messages/...`
6. **Expected:** Message has `notification_sent: false` or no notification fields

**Result:** ☐ Pass ☐ Fail

---

### Test 6: Unblock and Receive Notification
**Setup:**
- Device A: User A
- Device B: User B (previously blocked User A)

**Steps:**
1. On Device B: Unblock User A
2. On Device A: Send message "Testing after unblock"
3. On Device B: **Verify notification DOES appear**
4. **Expected:** Notification works normally again

**Result:** ☐ Pass ☐ Fail

---

### Test 7: Group Chat Notification
**Setup:**
- Create group with User A, User B, User C
- Device A: User A
- Device B: User B (app in background)
- Device C: User C (app closed)

**Steps:**
1. On Device A: Send message "Hello group!"
2. On Device B: **Verify notification shows "User A in [GroupName]"**
3. On Device C: **Verify notification shows "User A in [GroupName]"**
4. On Device B: Tap notification
5. **Expected:** App opens to group chat
6. On Device C: Tap notification
7. **Expected:** App opens to group chat

**Result:** ☐ Pass ☐ Fail

---

### Test 8: Multiple Messages - Sequential Notifications
**Setup:**
- Device A: User A
- Device B: User B (app in background)

**Steps:**
1. On Device A: Send message "Message 1"
2. Wait 2 seconds
3. On Device A: Send message "Message 2"
4. Wait 2 seconds
5. On Device A: Send message "Message 3"
6. On Device B: **Verify 3 separate notifications appear**

**Result:** ☐ Pass ☐ Fail

---

### Test 9: Notification When App is in Foreground
**Setup:**
- Device A: User A
- Device B: User B (app open, NOT in conversation with User A)

**Steps:**
1. On Device B: Be on Home screen or different chat
2. On Device A: Send message to User B
3. On Device B: **Verify in-app notification appears** (local notification)

**Result:** ☐ Pass ☐ Fail

---

### Test 10: Notification When Already in Conversation
**Setup:**
- Device A: User A
- Device B: User B (in conversation with User A)

**Steps:**
1. On Device B: Open chat with User A
2. On Device A: Send message to User B
3. On Device B: **Verify message appears immediately in chat**
4. On Device B: **Verify NO push notification** (optional behavior)

**Result:** ☐ Pass ☐ Fail

**Note:** This behavior depends on your app logic. You may want to suppress notifications when user is already viewing the conversation.

---

## Debugging Steps

### If Notifications Don't Appear

#### 1. Check FCM Token
```bash
# Open Firestore Console
# Navigate to: profiles/{userId}
# Check: fcm_token field exists and has value
```
**FCM Token Present:** ☐ Yes ☐ No

#### 2. Check Cloud Function Logs
```bash
firebase functions:log --limit 50
```

Look for:
- `📨 [ChatNotification] New message in conversation`
- `✅ Notification sent to {userId}`
- Error messages

**Function Executed:** ☐ Yes ☐ No
**Notification Sent:** ☐ Yes ☐ No
**Errors Found:** ☐ Yes ☐ No

Error details (if any):
```
[Write error here]
```

#### 3. Check Device Notification Permissions
```
Settings > Apps > ZealChat > Notifications
```
- Notifications Enabled: ☐ Yes ☐ No
- "Chat Messages" channel enabled: ☐ Yes ☐ No
- Sound enabled: ☐ Yes ☐ No
- Vibration enabled: ☐ Yes ☐ No

#### 4. Check Firestore Message Document
```bash
# Navigate to:
# conversations/{conversationId}/messages/{messageId}
```

Fields to check:
- `notification_sent`: ☐ true ☐ false ☐ missing
- `notification_sent_at`: ☐ present ☐ missing
- `notification_count`: _____ (number)
- `notification_error`: _____ (if present)

#### 5. Check if Sender is Blocked
```bash
# Navigate to:
# profiles/{receiverId}/blocked_users/{senderId}
```
**Blocked Document Exists:** ☐ Yes ☐ No

If Yes, notification will be skipped (expected behavior).

#### 6. Check Internet Connection
- Device A connected: ☐ Yes ☐ No
- Device B connected: ☐ Yes ☐ No

#### 7. Test with Firebase Console
```bash
# Send test notification from Firebase Console
# Console > Cloud Messaging > Send test message
# Use FCM token from profiles/{userId}.fcm_token
```
**Test Notification Received:** ☐ Yes ☐ No

If test notification works but chat notifications don't, the issue is in the Cloud Function.

---

## Performance Testing

### Test 11: Large Group Chat (10+ members)
**Setup:**
- Create group with 10+ members
- All members: app in background

**Steps:**
1. User A sends message
2. **Verify:** All members receive notification
3. **Check:** Cloud Function logs show multiple sends
4. **Measure:** Time taken for all notifications

**Time to send all:** _____ seconds
**All received:** ☐ Yes ☐ No

---

### Test 12: Rapid Fire Messages
**Setup:**
- Device A: User A
- Device B: User B (app in background)

**Steps:**
1. On Device A: Send 10 messages rapidly (1 per second)
2. On Device B: Count notifications received

**Messages sent:** 10
**Notifications received:** _____
**All received:** ☐ Yes ☐ No

---

## Edge Cases

### Test 13: User Not Logged In (No FCM Token)
**Setup:**
- Device A: User A logged in
- Device B: User B logged out

**Steps:**
1. On Device B: Logout
2. On Device A: Send message to User B
3. **Expected:** No notification (User B has no FCM token)
4. On Device B: Login
5. **Expected:** Messages appear (synced from Firestore)

**Result:** ☐ Pass ☐ Fail

---

### Test 14: Expired/Invalid FCM Token
**Setup:**
- Device B: Old FCM token in profile

**Steps:**
1. Manually update User B's `fcm_token` to invalid value in Firestore
2. On Device A: Send message to User B
3. Check Cloud Function logs
4. **Expected:** Error logged, message has `notification_error` field

**Error Logged:** ☐ Yes ☐ No
**Message has error field:** ☐ Yes ☐ No

---

### Test 15: User Deletes and Reinstalls App
**Setup:**
- Device B: User B

**Steps:**
1. On Device B: Uninstall app
2. On Device B: Reinstall app
3. On Device B: Login as User B
4. **Verify:** New FCM token is stored in profile
5. On Device A: Send message to User B
6. **Expected:** Notification arrives

**New token stored:** ☐ Yes ☐ No
**Notification received:** ☐ Yes ☐ No

---

## Summary

**Total Tests:** 15
**Passed:** _____
**Failed:** _____

**Critical Issues Found:**
```
[List any critical issues]
```

**Minor Issues Found:**
```
[List any minor issues]
```

**Overall Assessment:**
☐ Ready for production
☐ Needs fixes
☐ Major issues - do not deploy

---

## Sign-off

**Tester Name:** _____________________
**Date:** _____________________
**Signature:** _____________________

---

## Additional Notes
```
[Add any additional observations or notes]
```
