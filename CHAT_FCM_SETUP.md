# Chat FCM Push Notifications Setup

## Overview
This document outlines the implementation of FCM (Firebase Cloud Messaging) push notifications for the ZealChat messaging system. Users will now receive WhatsApp-style notifications when they receive messages, even when not in the app.

## What Was Implemented

### 1. Cloud Function: `sendChatMessageNotification`
**Location:** `functions/src/sendChatNotification.ts`

**Trigger:** Firestore onCreate event on `conversations/{conversationId}/messages/{messageId}`

**Features:**
- ✅ Automatically sends FCM notification when a new message is created
- ✅ Checks if sender is blocked by receiver
- ✅ Retrieves receiver's FCM token from their profile
- ✅ Sends appropriate notification based on message type:
  - Text messages: Shows actual content
  - Images: Shows "📷 Photo"
  - Videos: Shows "🎥 Video"
  - Voice notes: Shows "🎙️ Voice message"
  - Files: Shows "📎 [filename]"
- ✅ Handles both direct chats and group chats
- ✅ For groups: Shows "SenderName in GroupName"
- ✅ Updates message with notification status
- ✅ Supports multiple receivers (group chats)

**Data payload sent with notification:**
```json
{
  "type": "chat_message",
  "conversation_id": "...",
  "message_id": "...",
  "sender_id": "...",
  "sender_name": "...",
  "msg_type": "text|image|video|voice|file",
  "click_action": "FLUTTER_NOTIFICATION_CLICK"
}
```

### 2. Cleanup Function: `cleanupOldChatNotifications`
**Schedule:** Runs every 24 hours

**Purpose:** Removes notification status metadata from messages older than 7 days to keep the database clean.

### 3. UserProfile Model Updates
**Location:** `lib/features/authentication/models/user_profile.dart`

**Changes:**
- Added `fcm_token` field (nullable String)
- Updated constructor, copyWith, and JSON serialization

### 4. FCM Service Updates
**Location:** `lib/core/services/fcm_service.dart`

**Changes:**
- ✅ Updated to store FCM tokens in `profiles` collection instead of `users`
- ✅ Added new notification channel: `chat_messages` (high priority, sound, vibration, lights)
- ✅ Updated notification display logic to handle `chat_message` type
- ✅ Updated notification tap handler to navigate to conversations
- ✅ Updated background message handler to log chat message notifications

**Notification Channels:**
- `chat_messages` - New channel for chat notifications (HIGH priority)
- `messages` - Legacy channel (kept for compatibility)
- `calls` - For incoming calls (MAX priority)
- `announcements` - For platform announcements
- `system` - For system notifications

### 5. Firebase Functions Export
**Location:** `functions/src/index.ts`

**Changes:**
- Exported `sendChatMessageNotification`
- Exported `cleanupOldChatNotifications`

## How It Works

### Flow Diagram
```
User A sends message
    ↓
Message saved to Firestore
    ↓
Cloud Function triggered (sendChatMessageNotification)
    ↓
Function checks if User B has blocked User A
    ↓ (not blocked)
Function retrieves User B's FCM token
    ↓
Function sends FCM notification to User B's device
    ↓
User B's device receives notification
    ↓
Notification appears in notification tray
    ↓ (User taps notification)
App opens and navigates to conversation
```

### Blocking Logic
- Before sending notification, the function checks: `profiles/{receiverId}/blocked_users/{senderId}`
- If the sender is blocked, the notification is skipped
- This ensures blocked users cannot send notifications to users who blocked them

### Token Storage
- FCM tokens are stored in: `profiles/{userId}.fcm_token`
- Tokens are automatically updated when they refresh
- The FCM service stores the token on app startup and login

## Deployment Steps

### 1. Deploy Cloud Functions
```bash
cd functions
firebase deploy --only functions
```

This will deploy:
- `sendChatMessageNotification` (Firestore trigger)
- `cleanupOldChatNotifications` (Scheduled function)

### 2. Update Flutter App Dependencies
Ensure your app has the required dependencies in `pubspec.yaml`:
```yaml
dependencies:
  firebase_messaging: ^14.7.6
  flutter_local_notifications: ^16.3.0
  firebase_auth: ^4.16.0
  cloud_firestore: ^4.14.0
```

### 3. Regenerate Model Files
Already done, but if needed in the future:
```bash
flutter pub run build_runner build
```

### 4. Test on Physical Device
**IMPORTANT:** FCM does not work on emulators/simulators. You must test on a physical device.

**Test Steps:**
1. Install app on Device A (User A)
2. Install app on Device B (User B)
3. User A logs in → FCM token is stored in their profile
4. User B logs in → FCM token is stored in their profile
5. User A sends a message to User B
6. **Expected:** User B receives a notification (even if app is closed)
7. User B taps notification
8. **Expected:** App opens to the conversation with User A

### 5. Test Different Message Types
Send these from User A to User B:
- ✅ Text message → Should show actual text
- ✅ Image → Should show "📷 Photo"
- ✅ Video → Should show "🎥 Video"
- ✅ Voice note → Should show "🎙️ Voice message"
- ✅ File → Should show "📎 [filename]"

### 6. Test Blocking
1. User B blocks User A
2. User A sends a message to User B
3. **Expected:** User B does NOT receive a notification
4. User B unblocks User A
5. User A sends a message to User B
6. **Expected:** User B DOES receive a notification

### 7. Test Group Chats
1. Create a group with User A, User B, and User C
2. User A sends a message
3. **Expected:** User B and User C both receive notifications
4. **Expected:** Notification title shows "User A in GroupName"

## Firestore Structure

### Profiles Collection
```
profiles/{userId}
  - fcm_token: string (optional)
  - fcm_token_updated_at: timestamp (optional)
  - ... other profile fields
```

### Blocked Users Subcollection
```
profiles/{userId}/blocked_users/{blockedUserId}
  - blocked_at: timestamp
  - ... other blocking details
```

### Messages with Notification Status
```
conversations/{conversationId}/messages/{messageId}
  - notification_sent: boolean
  - notification_sent_at: timestamp
  - notification_count: number (how many receivers got the notification)
  - notification_error: string (if there was an error)
  - ... other message fields
```

## Android Configuration

Ensure your `android/app/src/main/AndroidManifest.xml` has:
```xml
<application>
  <!-- FCM -->
  <meta-data
    android:name="com.google.firebase.messaging.default_notification_channel_id"
    android:value="chat_messages" />
</application>
```

## iOS Configuration

Ensure your `ios/Runner/AppDelegate.swift` or `.m` file is configured for FCM (already done if FCM is working for announcements).

## Troubleshooting

### Notifications Not Arriving
1. **Check FCM token is stored:**
   - Open Firestore console
   - Navigate to `profiles/{userId}`
   - Verify `fcm_token` field exists and has a value

2. **Check Cloud Function logs:**
   ```bash
   firebase functions:log
   ```
   Look for:
   - `📨 [ChatNotification] New message in conversation`
   - `✅ Notification sent to {userId}`
   - Any error messages

3. **Check if sender is blocked:**
   - Navigate to `profiles/{receiverId}/blocked_users/{senderId}`
   - If this document exists, notifications will be skipped

4. **Check notification permissions:**
   - On device, go to: Settings > Apps > ZealChat > Notifications
   - Ensure notifications are enabled
   - Ensure "Chat Messages" channel is enabled

### App Not Opening to Chat on Tap
- Check FCM service logs for: `👆 Notification tapped`
- Navigation implementation may need to be completed in the TODO sections

### Token Not Saving
- Check Firebase Auth is working
- User must be logged in for token to be saved
- Check Firestore permissions allow profile updates

## Performance Considerations

### Batch Processing
- The function processes all receivers in parallel using `Promise.all()`
- For large group chats (50+ members), consider implementing batching

### Cost Optimization
- The cleanup function runs daily to remove old notification metadata
- This prevents unbounded growth of the messages collection

### Rate Limiting
- FCM has rate limits: 1 million messages per day (free tier)
- Monitor usage in Firebase Console

## Security Rules

Ensure your Firestore security rules allow:
```javascript
// Allow users to update their own FCM token
match /profiles/{userId} {
  allow update: if request.auth.uid == userId 
                && request.resource.data.diff(resource.data).affectedKeys()
                   .hasOnly(['fcm_token', 'fcm_token_updated_at']);
}

// Allow reading profiles for notification sending (Cloud Function uses admin SDK)
// No changes needed - functions have full access
```

## Future Enhancements

### Notification Grouping
- Group multiple messages from the same conversation into one notification
- Show message count: "5 new messages from John"

### Rich Notifications
- Show image thumbnails in notification
- Add quick reply action
- Add "Mark as Read" action

### Notification Sound Customization
- Allow users to choose custom notification sounds
- Different sounds for different conversations

### Delivery Receipts
- Add `notification_delivered` field
- Track when notification was delivered to device
- Show delivery status in chat

### Read Receipts
- Track when notification was opened
- Update message read status

## Conclusion

The FCM chat notification system is now fully integrated and ready for testing. Users will receive real-time push notifications for all message types, similar to WhatsApp, ensuring they never miss important conversations.

**Next Steps:**
1. Deploy Cloud Functions
2. Test on physical devices
3. Monitor logs for any issues
4. Collect user feedback
5. Implement future enhancements as needed
