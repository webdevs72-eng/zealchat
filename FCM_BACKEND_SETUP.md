# FCM Backend Setup Guide

This document explains how to set up the backend Cloud Functions to send Firebase Cloud Messaging (FCM) notifications.

## Overview

The Flutter app creates FCM notification requests in Firestore (`fcm_notifications` collection), and a Cloud Function listens to these requests and sends the actual FCM messages to devices.

## Architecture

1. **Flutter App** → Creates notification request in `fcm_notifications` collection
2. **Cloud Function** → Triggered by new documents, sends FCM via Admin SDK
3. **FCM** → Delivers notification to user's device
4. **Flutter App** → Receives and displays notification

## Backend Implementation

### 1. Initialize Firebase Functions

```bash
firebase init functions
```

Choose TypeScript or JavaScript based on your preference.

### 2. Install Dependencies

```bash
cd functions
npm install firebase-admin firebase-functions
```

### 3. Create FCM Sender Function

Create `functions/src/sendFCMNotification.ts`:

```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

// Initialize Firebase Admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

export const sendFCMNotification = functions.firestore
  .document('fcm_notifications/{notificationId}')
  .onCreate(async (snapshot, context) => {
    const data = snapshot.data();
    
    try {
      const {
        fcm_token,
        title,
        body,
        type,
        data: payload = {},
      } = data;

      if (!fcm_token) {
        console.error('No FCM token provided');
        await snapshot.ref.update({ status: 'failed', error: 'No FCM token' });
        return;
      }

      // Construct FCM message
      const message: admin.messaging.Message = {
        token: fcm_token,
        notification: {
          title: title || 'ZealChat',
          body: body || '',
        },
        data: {
          ...payload,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'high',
          notification: {
            channelId: type === 'call' ? 'calls' : type === 'message' ? 'messages' : 'system',
            priority: type === 'call' ? 'max' : 'high',
            sound: 'default',
          },
        },
        apns: {
          headers: {
            'apns-priority': '10',
          },
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      // Send FCM message
      const response = await admin.messaging().send(message);
      console.log('Successfully sent FCM:', response);

      // Update status
      await snapshot.ref.update({ 
        status: 'sent', 
        sent_at: admin.firestore.FieldValue.serverTimestamp(),
        message_id: response,
      });

    } catch (error) {
      console.error('Error sending FCM:', error);
      await snapshot.ref.update({ 
        status: 'failed', 
        error: String(error),
      });
    }
  });

// Topic notification handler
export const sendFCMTopicNotification = functions.firestore
  .document('fcm_topic_notifications/{notificationId}')
  .onCreate(async (snapshot, context) => {
    const data = snapshot.data();
    
    try {
      const {
        topic,
        title,
        body,
        data: payload = {},
      } = data;

      if (!topic) {
        console.error('No topic provided');
        await snapshot.ref.update({ status: 'failed', error: 'No topic' });
        return;
      }

      // Construct topic message
      const message: admin.messaging.Message = {
        topic: topic,
        notification: {
          title: title || 'ZealChat',
          body: body || '',
        },
        data: {
          ...payload,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
      };

      // Send to topic
      const response = await admin.messaging().send(message);
      console.log('Successfully sent topic FCM:', response);

      // Update status
      await snapshot.ref.update({ 
        status: 'sent', 
        sent_at: admin.firestore.FieldValue.serverTimestamp(),
        message_id: response,
      });

    } catch (error) {
      console.error('Error sending topic FCM:', error);
      await snapshot.ref.update({ 
        status: 'failed', 
        error: String(error),
      });
    }
  });
```

### 4. Update functions/src/index.ts

```typescript
export { sendFCMNotification, sendFCMTopicNotification } from './sendFCMNotification';
```

### 5. Deploy Functions

```bash
firebase deploy --only functions
```

## Firestore Security Rules

Add these rules to `firestore.rules`:

```
// FCM notification requests
match /fcm_notifications/{notificationId} {
  // Only authenticated users can create notification requests
  allow create: if request.auth != null;
  // Only the system (Cloud Functions) can update status
  allow update: if false;
  // Users can't read notification requests (privacy)
  allow read: if false;
}

match /fcm_topic_notifications/{notificationId} {
  // Only admins can create topic notifications
  allow create: if request.auth != null && 
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
  allow update: if false;
  allow read: if false;
}
```

## Testing

1. **Test FCM Token Storage**: Log in to the app and check that your FCM token is saved to `users/{uid}/fcm_token`

2. **Test Notification**: Send a test message and verify:
   - Document created in `fcm_notifications` collection
   - Cloud Function triggered (check logs)
   - Notification received on device

3. **Test Background**: 
   - Close the app completely
   - Send a message
   - Verify notification appears
   - Tap notification and verify app opens to correct screen

## Troubleshooting

### Notifications not sending

1. Check Cloud Function logs:
   ```bash
   firebase functions:log
   ```

2. Verify FCM token is valid:
   ```bash
   # Check user document
   firebase firestore:get users/USER_ID
   ```

3. Ensure Firebase project has Cloud Messaging enabled in Firebase Console

### Notifications not appearing on device

1. Check notification permissions on device
2. Verify notification channels exist (Android)
3. Check app is not in battery optimization
4. Test with Firebase Console "Cloud Messaging" test feature

## Production Checklist

- [ ] Cloud Functions deployed
- [ ] Firestore security rules updated
- [ ] Notification channels created (Android)
- [ ] Notification permissions requested (iOS)
- [ ] Background message handler registered
- [ ] FCM tokens syncing to Firestore
- [ ] Cleanup job for old notification requests (optional)

## Cleanup (Optional)

To prevent the `fcm_notifications` collection from growing indefinitely, add a cleanup function:

```typescript
export const cleanupOldNotifications = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async (context) => {
    const oneWeekAgo = admin.firestore.Timestamp.fromDate(
      new Date(Date.now() - 7 * 24 * 60 * 60 * 1000)
    );

    const snapshot = await admin.firestore()
      .collection('fcm_notifications')
      .where('created_at', '<', oneWeekAgo)
      .get();

    const batch = admin.firestore().batch();
    snapshot.docs.forEach(doc => batch.delete(doc.ref));
    await batch.commit();

    console.log(`Deleted ${snapshot.size} old notification requests`);
  });
```

## Cost Considerations

- FCM itself is free
- Cloud Functions: Pay per invocation (very cheap for notifications)
- Firestore: Write operations for notification requests
- Recommendation: Set up cleanup to reduce Firestore costs

## Alternative: Direct FCM from Flutter

For simpler setups, you can send FCM directly from Flutter using the Firebase Admin SDK via a backend API, but this requires managing server credentials securely.
