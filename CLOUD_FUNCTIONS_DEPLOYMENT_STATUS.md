# Cloud Functions Deployment Status

## 📋 Current Status: **PERMISSION FIX REQUIRED**

The Cloud Functions code is ready and compiled, but deployment requires fixing IAM permissions in Google Cloud Console.

---

## ✅ Completed Steps

### 1. Firebase CLI Setup
- ✅ Installed Firebase Tools globally
- ✅ Logged in as: `pomosoro@gmail.com`
- ✅ Active project set: `flutterpay-b3e07`

### 2. Functions Code Created
- ✅ `functions/src/sendFCMNotification.ts` - Main FCM sender function
- ✅ `functions/src/index.ts` - Function exports
- ✅ `functions/package.json` - Dependencies (Node.js 20)
- ✅ `functions/tsconfig.json` - TypeScript configuration
- ✅ `firebase.json` - Firebase project configuration
- ✅ `firestore.indexes.json` - Firestore indexes

### 3. Dependencies Installed
- ✅ `firebase-admin` v12.0.0 - Firebase Admin SDK
- ✅ `firebase-functions` v4.5.0 - Cloud Functions SDK
- ✅ TypeScript compilation successful

### 4. Firestore Rules Updated
- ✅ Added `fcm_notifications` collection rules
- ✅ Added `fcm_topic_notifications` collection rules
- ✅ Users can create notifications, only Cloud Functions can update

### 5. Functions Created (3 total)

#### `sendFCMNotification`
- **Trigger**: Firestore onCreate(`fcm_notifications/{notificationId}`)
- **Purpose**: Sends FCM push notifications to individual devices
- **Features**:
  - Reads FCM token from notification document
  - Sends notification via Firebase Admin SDK
  - Updates status to 'sent' or 'failed'
  - Logs message ID
  - Platform-specific settings (Android/iOS)

#### `sendFCMTopicNotification`
- **Trigger**: Firestore onCreate(`fcm_topic_notifications/{notificationId}`)
- **Purpose**: Sends FCM notifications to topic subscribers
- **Features**:
  - Broadcasts to all users subscribed to a topic
  - Admin-only (via Firestore rules)
  - Updates status tracking

#### `cleanupOldNotifications`
- **Trigger**: Cloud Scheduler (every 24 hours)
- **Purpose**: Removes notification requests older than 7 days
- **Features**:
  - Prevents database bloat
  - Cleans both notification collections
  - Runs automatically

---

## ⚠️ Current Blocker: IAM Permissions

### Error Details
```
PERMISSION_DENIED: Failed to create 1st Gen function
Unable to retrieve repository metadata for gcf-artifacts
Service account needs: roles/artifactregistry.reader
```

### Solution
**Follow the guide in:** `FIX_CLOUD_FUNCTIONS_PERMISSIONS.md`

**Quick steps:**
1. Go to: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
2. Find service account: `flutterpay-b3e07@appspot.gserviceaccount.com`
3. Grant role: **Artifact Registry Reader** (`roles/artifactregistry.reader`)
4. Wait 1-2 minutes
5. Run: `firebase deploy --only functions`

---

## 📝 Next Steps (After Fixing Permissions)

### 1. Deploy Functions
```bash
firebase deploy --only functions
```

Expected output:
```
✔  functions[sendFCMNotification(us-central1)]: Successful create operation.
✔  functions[sendFCMTopicNotification(us-central1)]: Successful create operation.
✔  functions[cleanupOldNotifications(us-central1)]: Successful create operation.
```

### 2. Deploy Firestore Rules (if needed)
```bash
firebase deploy --only firestore:rules
```

### 3. Test the Implementation

#### Test FCM Notifications
1. **Open your Flutter app**
2. **Log in** to get an FCM token
3. **Send a chat message** to another user
4. **Check Firebase Console → Functions → Logs**:
   - Should see: `📨 Sending FCM notification to token: ...`
   - Should see: `✅ Successfully sent FCM: <message_id>`
5. **Verify notification appears** on recipient's device

#### Test in Different States
- ✅ **Foreground**: App open - notification should appear in-app
- ✅ **Background**: App minimized - notification in system tray
- ✅ **Terminated**: App closed - notification should wake app

#### Check Firestore
1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore
2. Look for `fcm_notifications` collection
3. Documents should have:
   - `status: 'sent'`
   - `sent_at: <timestamp>`
   - `message_id: <fcm_message_id>`

---

## 🔍 Monitoring & Debugging

### View Function Logs
```bash
firebase functions:log
```

Or in Firebase Console:
https://console.firebase.google.com/project/flutterpay-b3e07/functions/logs

### Common Issues

#### 1. Notifications not sending
- Check FCM token is valid in `users/{uid}/fcm_token`
- Verify Cloud Functions logs for errors
- Ensure device has notification permissions

#### 2. Notifications not appearing
- Check notification channels (Android Settings → Apps → ZealChat → Notifications)
- Verify device not in battery optimization
- Test with Firebase Console "Cloud Messaging" test feature

#### 3. High costs
- Enable the cleanup function
- Monitor usage in Firebase Console → Functions → Usage
- Set budget alerts in Google Cloud Console

---

## 💰 Cost Considerations

### Cloud Functions Pricing (Blaze Plan)
- **Invocations**: First 2M/month free, then $0.40 per million
- **Compute time**: First 400K GB-seconds free, then $0.0000025 per GB-second
- **Networking**: First 5GB/month free, then $0.12 per GB

### Expected Usage
- **Typical notification**: ~200ms execution time
- **100 notifications/day**: ~$0.002/month (basically free)
- **10,000 notifications/day**: ~$0.20/month
- **FCM itself**: Free (unlimited)

---

## 📂 Files Created

```
zealchat_flutter/
├── functions/
│   ├── src/
│   │   ├── index.ts                    # Function exports
│   │   └── sendFCMNotification.ts      # FCM sender logic
│   ├── .gitignore                      # Ignore node_modules, lib/
│   ├── package.json                    # Dependencies (Node 20)
│   └── tsconfig.json                   # TypeScript config
├── firebase.json                       # Firebase config
├── firestore.indexes.json              # Firestore indexes
├── firestore.rules                     # Updated with FCM rules
├── FCM_BACKEND_SETUP.md               # Original setup guide
├── FIX_CLOUD_FUNCTIONS_PERMISSIONS.md # Permission fix guide
└── CLOUD_FUNCTIONS_DEPLOYMENT_STATUS.md # This file
```

---

## ✅ Ready to Deploy

Once you've fixed the permissions following `FIX_CLOUD_FUNCTIONS_PERMISSIONS.md`, just run:

```bash
firebase deploy --only functions
```

And your FCM notification system will be live! 🚀

---

## 🆘 Support

If you encounter issues:
1. Check `firebase-debug.log` for detailed errors
2. Review Cloud Functions logs in Firebase Console
3. Ensure Blaze plan is active
4. Verify all APIs are enabled (they auto-enable during deployment)

**Contact**: Firebase Support or check [Firebase Documentation](https://firebase.google.com/docs/functions)
