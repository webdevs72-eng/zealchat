# FCM Push Notification System for Announcements - Testing & Integration Guide

## Overview

Complete end-to-end FCM push notification system for admin announcements that works **even when the app is completely closed**.

### Architecture

```
┌─────────────────────────────────────────────────────────┐
│ Admin Announcement Screen                               │
│ ✏️ Create & Publish Announcement                        │
└────────────────┬────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────┐
│ AnnouncementService                                     │
│ • createAnnouncement()                                  │
│ • Saves to Firestore                                   │
│ • Sends FCM via topic                                  │
└────────────────┬────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────┐
│ FCMNotificationSender                                   │
│ • Creates request in fcm_topic_notifications          │
│ • Triggers Cloud Function                              │
└────────────────┬────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────┐
│ Firebase Cloud Functions (Backend)                      │
│ • Reads fcm_topic_notifications                        │
│ • Sends FCM via Firebase Admin SDK                     │
└────────────────┬────────────────────────────────────────┘
                 │
                 ▼
┌─────────────────────────────────────────────────────────┐
│ Firebase Cloud Messaging (FCM)                          │
│ • Delivers to subscribed users                         │
│ • Works even when app is CLOSED                        │
└────────────────┬────────────────────────────────────────┘
                 │
        ┌────────┴────────┬─────────────────┐
        ▼                 ▼                 ▼
┌──────────────┐  ┌──────────────┐  ┌──────────────┐
│ App Open     │  │ App Background│  │ App Closed   │
│ Foreground   │  │ Background    │  │ Terminated   │
│ Display Now  │  │ Background    │  │ Background   │
│              │  │ Handler       │  │ Handler      │
└──────────────┘  └──────────────┘  └──────────────┘
```

---

## Components

### 1. **AdminAnnouncement Model** (`lib/features/admin/models/admin_models.dart`)
- Enhanced with FCM tracking fields:
  - `notificationSent`: Whether FCM was sent
  - `notificationSentAt`: When FCM was sent
  - `notificationRecipientCount`: How many users received it
  - `fcmNotificationId`: Tracking ID

### 2. **AnnouncementService** (`lib/features/admin/services/announcement_service.dart`)
- `createAnnouncement()` - Creates announcement + sends FCM
- `resendNotifications()` - Retry sending if failed
- `toggleAnnouncement()` - Activate/deactivate
- **Topic Management**:
  - `announcements` - All users
  - `announcements_merchants` - Merchants only
  - `announcements_customers` - Customers only

### 3. **FCMService** (`lib/core/services/fcm_service.dart`)
- Enhanced notification channels (added 'announcements')
- Background message handler for closed app
- Foreground notification display
- Token management & refresh

### 4. **FCMNotificationSender** (`lib/core/services/fcm_notification_sender.dart`)
- Creates FCM requests in Firestore
- Triggers Cloud Functions
- Supports topic-based broadcast

### 5. **NotificationSubscriptionService** (`lib/core/services/notification_subscription_service.dart`)
- `subscribeUserToTopics()` - Subscribe on login
- `unsubscribeUserFromTopics()` - Unsubscribe on logout
- Tracks subscriptions in Firestore

### 6. **Admin Announcements Screen** (`lib/features/admin/screens/admin_announcements_screen.dart`)
- Updated to use AnnouncementService
- Shows notification status on announcement cards
- Resend button for failed notifications

---

## Setup Instructions

### Step 1: Initialize FCM Service

In your `main.dart` or app initialization:

```dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'lib/core/services/fcm_service.dart';

// Register background message handler at TOP LEVEL
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // This is already in fcm_service.dart, but register it here
  await Firebase.initializeApp();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize FCM service - CRITICAL for notifications to work
  final fcmService = FCMService();
  await fcmService.initialize();
  
  // Set up background handler
  FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  
  runApp(const MyApp());
}
```

### Step 2: Subscribe Users to Topics on Login

In your authentication provider or login screen:

```dart
import 'lib/core/services/notification_subscription_service.dart';

// After user logs in successfully
Future<void> _onLoginSuccess(User user, bool isMerchant) async {
  final subscriptionService = NotificationSubscriptionService();
  
  // Subscribe to announcement topics
  await subscriptionService.subscribeUserToTopics(
    userId: user.uid,
    isMerchant: isMerchant,
  );
  
  // Navigate to home screen
}

// On logout
Future<void> _onLogout() async {
  final subscriptionService = NotificationSubscriptionService();
  
  // Unsubscribe from topics
  await subscriptionService.unsubscribeUserFromTopics();
  
  // Clear auth
}
```

### Step 3: Cloud Function for FCM Sending (Backend)

Create a Cloud Function to handle `fcm_topic_notifications` collection:

```javascript
// functions/src/index.ts

import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

export const sendFcmNotifications = functions.firestore
  .document("fcm_topic_notifications/{docId}")
  .onCreate(async (snap, context) => {
    const data = snap.data();
    
    if (data.status !== "pending") {
      return;
    }

    try {
      // Send to topic
      const message = {
        notification: {
          title: data.title,
          body: data.body,
        },
        data: data.data || {},
        topic: data.topic,
      };

      const response = await admin.messaging().send(message);
      
      // Update status to sent
      await snap.ref.update({
        status: "sent",
        sent_at: admin.firestore.FieldValue.serverTimestamp(),
        message_id: response,
      });

      console.log("FCM sent:", response);
    } catch (error) {
      console.error("Error sending FCM:", error);
      
      // Update status to failed
      await snap.ref.update({
        status: "failed",
        error_message: error.message,
        failed_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });
```

Deploy with:
```bash
firebase deploy --only functions
```

---

## Testing the System

### Test Case 1: App Open - Foreground Notification

**Steps:**
1. Open the app
2. Go to Admin Dashboard → Announcements
3. Click "New" to create announcement
4. Fill in:
   - Title: "Test Foreground Notification"
   - Body: "This should appear while app is open"
   - Priority: Normal
   - Audience: All
5. Click "🚀 Publish & Send FCM"

**Expected Result:**
- ✅ Announcement saved to Firestore
- ✅ FCM request created in `fcm_topic_notifications`
- ✅ Cloud Function processes request
- ✅ Notification appears as local notification in-app
- ✅ Shows "✅ Announcement published and FCM notification sent!" message
- ✅ Announcement card shows "📤 FCM sent" badge

---

### Test Case 2: App in Background - Background Notification

**Steps:**
1. Open the app and log in (to subscribe to topics)
2. Press Home button to send app to background
3. Go back to admin panel on another device/account
4. Create new announcement:
   - Title: "Test Background Notification"
   - Body: "This should appear in background"
   - Audience: All
5. Publish announcement
6. Check the background app on original device

**Expected Result:**
- ✅ App is backgrounded but still receives notification
- ✅ Notification appears in system tray
- ✅ Tapping notification opens app (handled by FCMService)
- ✅ Announcement card shows notification details

---

### Test Case 3: App Closed - Background Handler

**Steps:**
1. Open app and log in (to subscribe)
2. Force close the app completely (swipe from recent apps)
3. Go to admin panel on another device
4. Create announcement:
   - Title: "Test Closed App Notification"
   - Body: "This should work even with app closed"
   - Priority: High (use 🔴 prefix)
   - Audience: Customers
5. Publish announcement
6. Open the original app again

**Expected Result:**
- ✅ Notification delivered even though app was closed
- ✅ Background handler `firebaseMessagingBackgroundHandler()` logs the message
- ✅ System notification appears in tray
- ✅ Opening app shows announcement was delivered
- ✅ Check logs for: "🔔 Background message received"

---

### Test Case 4: Selective Audience - Merchants Only

**Steps:**
1. Log in as merchant user
2. Create announcement:
   - Audience: Merchants
   - Title: "Merchant Announcement"
   - Body: "Only merchants should receive this"
3. Publish
4. Switch to customer user account
5. Create same announcement but Audience: Customers

**Expected Result:**
- ✅ Merchant receives notification for Merchants audience
- ✅ Customer receives notification for Customers audience
- ✅ Each receives ONLY their respective announcement
- ✅ Proper topic routing (`announcements_merchants` vs `announcements_customers`)

---

### Test Case 5: High Priority Notification

**Steps:**
1. Create announcement with Priority: High
2. Title should show with 🔴 emoji
3. Body:  "This is urgent"
4. Publish

**Expected Result:**
- ✅ Notification title includes 🔴 prefix
- ✅ Notification uses 'announcements' channel (high importance)
- ✅ Sound plays
- ✅ Vibration triggered
- ✅ LED blinks (if device supports)

---

### Test Case 6: Resend Notifications

**Steps:**
1. Create announcement
2. Look at announcement card in list
3. Click "Resend FCM" button
4. Wait for processing

**Expected Result:**
- ✅ Shows "Resending..." while processing
- ✅ Creates new FCM request
- ✅ Shows success message
- ✅ Updates notification timestamp

---

### Test Case 7: Multiple Announcements

**Steps:**
1. Create 5 announcements with different priorities
2. Ensure device is subscribed to topics
3. Publish all
4. Verify all notifications arrive

**Expected Result:**
- ✅ All 5 notifications received
- ✅ Each shows in system tray
- ✅ Each has correct priority/icon/sound
- ✅ No duplicate notifications

---

## Debugging

### Check 1: User Subscribed to Topics?

```dart
final subscriptionService = NotificationSubscriptionService();
final topics = await subscriptionService.getUserSubscribedTopics(userId);
print('Subscribed topics: $topics');
```

Expected: `[announcements, announcements_customers]` (for customer)

### Check 2: FCM Token Received?

In logs, look for:
```
✅ FCM Token: <long-token-here>
✅ FCM token saved to Firestore
```

If not found, FCM won't work. Check:
- Firebase Console permissions
- Android: `google-services.json` correct?
- iOS: APNs certificate configured?

### Check 3: FCM Request in Firestore?

Check Firestore Console:
- Collection: `fcm_topic_notifications`
- Document: Should have `status: pending` → `status: sent`

If stuck on pending:
- Cloud Function not deployed
- Cloud Function has error
- Check Cloud Function logs

### Check 4: Announcement Has Notification Fields?

Firestore Console → `system_announcements`:
```json
{
  "notification_sent": true,
  "notification_sent_at": "2024-09-12T...",
  "fcm_notification_id": "fcm_..."
}
```

If `notification_sent: false`, FCM wasn't sent.

### Check 5: Background Handler Working?

With app closed, send notification and check Firebase logs:
```
🔔 Background message received: <message-id>
📢 Announcement received in background
  Announcement ID: <id>
  Title: <title>
  Body: <body>
```

---

## Firebase Firestore Rules

Add these rules to allow FCM operations:

```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    
    // FCM Topic Notifications - Only backend writes
    match /fcm_topic_notifications/{document=**} {
      allow create: if request.auth != null && request.auth.token.claims.admin == true;
      allow read: if request.auth != null && request.auth.token.claims.admin == true;
      allow write: if false; // Only backend via Cloud Functions
    }
    
    // System Announcements - Admins write, all read
    match /system_announcements/{document=**} {
      allow create, update: if request.auth != null && request.auth.token.claims.admin == true;
      allow read: if request.auth != null;
      allow delete: if request.auth != null && request.auth.token.claims.admin == true;
    }
    
  }
}
```

---

## Integration Checklist

- [ ] `FCMService.initialize()` called in `main()`
- [ ] Background handler registered: `FirebaseMessaging.onBackgroundMessage()`
- [ ] Users subscribe to topics on login: `subscribeUserToTopics()`
- [ ] Users unsubscribe on logout: `unsubscribeUserFromTopics()`
- [ ] Cloud Function deployed and tested
- [ ] Firestore rules updated
- [ ] Android: `google-services.json` in place
- [ ] iOS: APNs certificate configured in Firebase
- [ ] Admin announcement screen uses `AnnouncementService`
- [ ] Test announcements created and notifications received
- [ ] Check logs for "✅ Platform setup completed!" on first run

---

## Common Issues & Solutions

### ❌ "FCM token is null"
**Cause:** Permissions not granted
**Solution:** 
```dart
final settings = await FirebaseMessaging.instance.requestPermission();
print('Permission: ${settings.authorizationStatus}');
```

### ❌ "No notifications received"
**Cause:** User not subscribed to topics
**Solution:** 
```dart
await NotificationSubscriptionService().subscribeUserToTopics(
  userId: currentUser.uid,
  isMerchant: false,
);
```

### ❌ "Notification received but no sound"
**Cause:** Notification channel misconfigured
**Solution:** Check Android notification channel importance (should be HIGH for announcements)

### ❌ "Cloud Function not triggering"
**Cause:** Function not deployed or has error
**Solution:** 
```bash
firebase deploy --only functions
firebase functions:log
```

### ❌ "fcm_topic_notifications stuck on 'pending'"
**Cause:** Cloud Function failed or not deployed
**Solution:** Deploy function and check logs

---

## Files Modified/Created

| File | Type | Change |
|------|------|--------|
| `lib/features/admin/models/admin_models.dart` | Modified | Added FCM notification fields to AdminAnnouncement |
| `lib/features/admin/services/announcement_service.dart` | **Created** | Complete announcement + FCM service |
| `lib/features/admin/screens/admin_announcements_screen.dart` | Modified | Integrated AnnouncementService, added resend button |
| `lib/core/services/fcm_service.dart` | Modified | Enhanced with announcement channel & handler |
| `lib/core/services/notification_subscription_service.dart` | **Created** | Topic subscription management |
| `lib/core/services/fcm_notification_sender.dart` | Modified | Topic-based sending |
| `functions/src/index.ts` | **Backend** | Cloud Function for FCM sending |

---

## Success Indicators

✅ **System Working When:**
1. Admin creates announcement
2. "✅ Announcement published and FCM notification sent!" appears
3. Announcement card shows "📤 FCM sent" badge
4. User receives notification within seconds
5. Notification works even when app is closed
6. Tapping notification navigates correctly
7. Background handler logs the message

---

## Next Steps

1. **Deploy Cloud Function** (most critical)
   ```bash
   cd functions
   npm install
   firebase deploy --only functions
   ```

2. **Test all 7 test cases** above

3. **Monitor production announcements**
   - Check Firebase Console
   - Check Cloud Function logs
   - Monitor user feedback

4. **Set up monitoring**
   - Track notification delivery rate
   - Monitor failed notifications
   - Set up alerts for high-priority announcements

---

## Support & Troubleshooting

For issues, check:
1. Firebase Console → Cloud Functions → Logs
2. Firestore Console → `fcm_topic_notifications` collection
3. Device logs: `adb logcat | grep "FCM\|announcement"`
4. Firebase Console → Authentication → Sign-in method

---

**System is now fully integrated and ready for testing!** 🚀
