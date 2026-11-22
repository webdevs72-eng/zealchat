# Admin Notification Debugging Checklist

## 1. Check Firebase Functions Deployment

Run:
```bash
cd functions
firebase deploy --only functions:onDepositSuccess,functions:onDepositFailure,functions:sendFCMTopicNotification
```

Check deployment status:
```bash
firebase functions:log --only onDepositSuccess,onDepositFailure,sendFCMTopicNotification
```

## 2. Check Firestore Collections

### Check notification settings:
```
admin_settings/notification_settings
```
Should have:
- deposit_notifications_enabled: true
- failed_deposit_notifications_enabled: true

### Check fcm_topic_notifications:
After a deposit, check if documents are created in:
```
fcm_topic_notifications
```

### Check checkout_transactions:
Verify the deposit transaction has:
- status: 'completed'
- admin_deposit_fee: (number)
- strowallet_fee: (number)

## 3. Check Admin FCM Token

### Check user document:
```
users/{adminUserId}
```
Should have:
- is_admin: true
- fcm_token: "ey..." (valid token)

### Check profiles document:
```
profiles/{adminUserId}
```
Should have:
- fcm_token: "ey..." (same token)

## 4. Test FCM Topic Subscription

In Flutter app, add debug logging to FCM service initialization:
```dart
// In lib/core/services/fcm_service.dart
await subscribeToTopic('admins');
print('✅ Subscribed to admins topic with token: $_fcmToken');
```

## 5. Manual Test

### Create test notification document:
In Firestore console, add to `fcm_topic_notifications`:
```json
{
  "topic": "admins",
  "title": "Test Admin Notification",
  "body": "This is a test",
  "data": {
    "type": "test",
    "click_action": "FLUTTER_NOTIFICATION_CLICK"
  },
  "created_at": <Timestamp.now()>
}
```

This should trigger `sendFCMTopicNotification` function.

## 6. Check Function Logs

View logs for deposit notification:
```bash
firebase functions:log --only onDepositSuccess
```

Look for:
- "📨 Sending deposit notification to admins topic"
- "✅ Deposit notification queued for admins"

View logs for FCM sender:
```bash
firebase functions:log --only sendFCMTopicNotification
```

Look for:
- "📨 Sending FCM notification to topic: admins"
- "✅ Successfully sent topic FCM"

## 7. Common Issues

### Issue: Functions not deployed
**Solution:** Deploy functions:
```bash
cd functions
npm run deploy
```

### Issue: Admin not subscribed to topic
**Solution:** Check FCM initialization logs in app. Force re-subscribe:
```dart
final fcmService = FCMService();
await fcmService.subscribeToTopic('admins');
```

### Issue: Notification settings disabled
**Solution:** Check `admin_settings/notification_settings` and enable:
```dart
await FirebaseFirestore.instance
  .collection('admin_settings')
  .doc('notification_settings')
  .set({
    'deposit_notifications_enabled': true,
    'failed_deposit_notifications_enabled': true,
  });
```

### Issue: No FCM token
**Solution:** Reinitialize FCM service:
```dart
final fcmService = FCMService();
await fcmService.initialize();
```

## 8. Quick Fix Script

Add this to a Flutter debug screen:
```dart
ElevatedButton(
  onPressed: () async {
    final fcm = FCMService();
    await fcm.initialize();
    await fcm.subscribeToTopic('admins');
    
    // Test notification
    await FirebaseFirestore.instance
      .collection('fcm_topic_notifications')
      .add({
        'topic': 'admins',
        'title': 'Test',
        'body': 'Testing admin notifications',
        'data': {'type': 'test'},
        'created_at': FieldValue.serverTimestamp(),
      });
      
    print('Test notification sent!');
  },
  child: Text('Test Admin Notifications'),
)
```
