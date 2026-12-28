# FCM Reply & Conditional Notifications Implementation Plan

## Requirements
1. **Reply Action**: Add inline reply button to chat notifications (WhatsApp-style)
2. **Conditional FCM**: Don't send FCM if user is already in the chat screen with that specific user

## Research Summary

### 1. Android Direct Reply Action (Verified Solution)
**Source**: https://developer.android.com/training/notify-user/build-notification

**Components Needed**:
- `RemoteInput`: Captures text input from notification
- `PendingIntent`: Triggers BroadcastReceiver when user replies
- `BroadcastReceiver`: Receives reply text and sends to Firebase
- `NotificationCompat.Action`: Reply button with RemoteInput attached

**Implementation Steps**:
1. Create `RemoteInput` with key for reply text
2. Create `PendingIntent` pointing to BroadcastReceiver
3. Create `NotificationCompat.Action` with reply icon and RemoteInput
4. Add action to notification via `addAction()`
5. BroadcastReceiver extracts reply text, sends to backend/Firestore
6. Update notification to show "Reply sent"

### 2. Conditional FCM Based on App State
**Source**: https://firebase.google.com/docs/cloud-messaging/flutter/receive

**Key Points**:
- **Foreground**: `FirebaseMessaging.onMessage` - app is open and visible
- **Background**: `FirebaseMessaging.onBackgroundMessage` - app is minimized
- **Terminated**: Initial message via `getInitialMessage()`

**Current Implementation** (in `fcm_service.dart`):
```dart
// Foreground messages handled here
FirebaseMessaging.onMessage.listen(_handleForegroundMessage);
```

**Solution**:
- Track current open chat conversation ID in app state
- In `_handleForegroundMessage()`, check if notification is for currently open chat
- If yes: suppress notification, show in-app indicator only
- If no: show notification as normal

## Implementation Plan

### Phase 1: Track Active Conversation (Conditional FCM)

**Files to Modify**:
1. Create new service: `lib/core/services/active_conversation_tracker.dart`
   - Singleton that tracks currently open conversation ID
   - Methods: `setActiveConversation(String? convId)`, `getActiveConversation()`
   
2. Modify: `lib/features/chats/screens/chat_screens.dart`
   - In ChatScreen `initState()`: call `ActiveConversationTracker.setActiveConversation(convId)`
   - In ChatScreen `dispose()`: call `ActiveConversationTracker.setActiveConversation(null)`

3. Modify: `lib/core/services/fcm_service.dart`
   - In `_handleForegroundMessage()`:
     ```dart
     if (message.data['type'] == 'chat_message') {
       final incomingConvId = message.data['conversation_id'];
       final activeConvId = ActiveConversationTracker.instance.getActiveConversation();
       
       if (incomingConvId == activeConvId) {
         // User is already in this chat - don't show notification
         appLogger.i('⚠️ Suppressing notification - user is in this chat');
         return; // Skip notification display
       }
     }
     
     // Show notification as normal if user is NOT in this chat
     await _showNotification(message);
     ```

### Phase 2: Android Reply Action

**Files to Create**:

1. `android/app/src/main/kotlin/com/zealchat/com/NotificationReplyReceiver.kt`
   ```kotlin
   class NotificationReplyReceiver : BroadcastReceiver() {
       override fun onReceive(context: Context, intent: Intent) {
           // Extract reply text from RemoteInput
           val replyText = RemoteInput.getResultsFromIntent(intent)
               ?.getCharSequence(KEY_TEXT_REPLY)?.toString()
           
           if (replyText != null) {
               // Extract conversation ID and sender ID from intent extras
               val conversationId = intent.getStringExtra("conversation_id")
               val senderId = intent.getStringExtra("sender_id")
               
               if (conversationId != null && senderId != null) {
                   // Send message via MethodChannel to Flutter
                   sendReplyToFlutter(context, conversationId, replyText, senderId)
                   
                   // Update notification to show "Reply sent"
                   updateNotificationWithReplyStatus(context, conversationId)
               }
           }
       }
       
       companion object {
           const val KEY_TEXT_REPLY = "key_text_reply"
       }
   }
   ```

2. Register receiver in `android/app/src/main/AndroidManifest.xml`:
   ```xml
   <receiver
       android:name=".NotificationReplyReceiver"
       android:exported="false">
       <intent-filter>
           <action android:name="com.zealchat.REPLY_ACTION" />
       </intent-filter>
   </receiver>
   ```

**Files to Modify**:

1. `lib/core/services/fcm_service.dart` - `_showNotification()` method:
   ```dart
   // Add reply action for chat messages on Android
   if (messageType == 'chat_message' && Platform.isAndroid) {
       androidDetails = AndroidNotificationDetails(
           channelId,
           channelName,
           // ... existing params ...
           actions: [
               AndroidNotificationAction(
                   'reply',
                   'Reply',
                   icon: DrawableResourceAndroidIcon('ic_reply'), // Need icon
                   inputs: [
                       AndroidNotificationActionInput(
                           label: 'Reply to ${displayTitle}',
                       ),
                   ],
               ),
           ],
       );
   }
   ```

2. Add reply handler in `fcm_service.dart`:
   ```dart
   // Handle reply action from notification
   void _onLocalNotificationTap(NotificationResponse response) {
       if (response.actionId == 'reply' && response.input != null) {
           final replyText = response.input!;
           // Extract conversation ID from payload
           // Send message via ChatService
           _handleDirectReply(replyText, conversationId);
       } else {
           // Normal notification tap - navigate to chat
           _handleNotificationTap(remoteMessage);
       }
   }
   ```

### Phase 3: Backend Support (Optional Enhancement)

**Current Flow**:
- Flutter sends message → Firestore → Backend listens → Sends FCM

**With Reply**:
- Notification reply → Flutter receives → ChatService.sendMessage() → Firestore → Backend FCM

**No backend changes needed** - existing flow handles it!

## Testing Plan

### Test Case 1: Conditional FCM
1. User A opens chat with User B
2. User B sends message
3. **Expected**: User A does NOT see notification (already in chat)
4. User A navigates away from chat
5. User B sends another message
6. **Expected**: User A DOES see notification

### Test Case 2: Reply Action
1. User A minimizes app
2. User B sends message to User A
3. User A sees notification with "Reply" button
4. User A types reply in notification
5. **Expected**: Message sent to Firestore, User B receives it
6. **Expected**: Notification updates to "Reply sent"

### Test Case 3: Reply + Navigate
1. Same as Test Case 2, but User A taps notification after replying
2. **Expected**: User A navigates to chat screen with User B

## File Structure Summary

```
lib/
  core/
    services/
      active_conversation_tracker.dart (NEW)
      fcm_service.dart (MODIFY)
  features/
    chats/
      screens/
        chat_screens.dart (MODIFY)

android/
  app/
    src/
      main/
        kotlin/com/zealchat/com/
          NotificationReplyReceiver.kt (NEW)
        AndroidManifest.xml (MODIFY)
        res/
          drawable/
            ic_reply.xml (NEW - reply icon)
```

## Next Steps
1. ✅ Research completed and verified
2. ⏳ Implement Phase 1 (Conditional FCM) - 30 mins
3. ⏳ Implement Phase 2 (Reply Action) - 2 hours
4. ⏳ Testing on physical devices - 1 hour
5. ⏳ Refinements and edge cases - 1 hour

**Total Estimated Time**: 4.5 hours

## Notes
- Reply feature only works on Android 7.0 (API 24)+
- iOS has different implementation (requires Notification Service Extension)
- Current plan focuses on Android first
- Reply sends through normal message flow (Firestore → Backend → FCM to others)
