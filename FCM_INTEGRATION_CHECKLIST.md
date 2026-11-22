# FCM Announcement System - Integration Checklist

## Quick Start (15 minutes)

### 1. Initialize FCM Service ✅

In your `main.dart`:

```dart
import 'package:firebase_messaging/firebase_messaging.dart';
import 'lib/core/services/fcm_service.dart';

// At top level - CRITICAL
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Handler implementation is in fcm_service.dart
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Initialize FCM - MUST DO
  final fcmService = FCMService();
  await fcmService.initialize();
  
  // Register background handler
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler
  );
  
  runApp(const MyApp());
}
```

**Status:** [ ] Done

---

### 2. Subscribe Users on Login ✅

In your auth provider or login handler:

```dart
import 'lib/core/services/notification_subscription_service.dart';

// After successful login
final user = FirebaseAuth.instance.currentUser!;
final userDoc = await FirebaseFirestore.instance
    .collection('users')
    .doc(user.uid)
    .get();

final isMerchant = userDoc['is_merchant'] ?? false;

// Subscribe to topics
final subscriptionService = NotificationSubscriptionService();
await subscriptionService.subscribeUserToTopics(
  userId: user.uid,
  isMerchant: isMerchant,
);
```

**Status:** [ ] Done

---

### 3. Unsubscribe on Logout ✅

In your logout handler:

```dart
import 'lib/core/services/notification_subscription_service.dart';

Future<void> logout() async {
  // Unsubscribe from topics
  final subscriptionService = NotificationSubscriptionService();
  await subscriptionService.unsubscribeUserFromTopics();
  
  // Sign out
  await FirebaseAuth.instance.signOut();
}
```

**Status:** [ ] Done

---

### 4. Deploy Cloud Function ✅ (CRITICAL)

```bash
# In functions directory
firebase deploy --only functions
```

**Check successful deployment:**
```bash
firebase functions:log
```

Should show: `Function deployed successfully`

**Status:** [ ] Done

---

### 5. Test in Admin Dashboard ✅

1. Open app
2. Go to Admin → Announcements
3. Click "New"
4. Create test announcement:
   - Title: "Test FCM"
   - Body: "If you see this, FCM is working!"
   - Audience: All
5. Click "🚀 Publish & Send FCM"

**Expected:**
- ✅ Success message appears
- ✅ Card shows "📤 FCM sent"
- ✅ Notification received on device

**Status:** [ ] Done

---

## Detailed Integration Steps

### Step 1: FCMService Initialization

**File:** `main.dart`

```dart
// MUST be at top level (not in a class)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // This handles notifications even when app is completely closed
  // Implementation is in lib/core/services/fcm_service.dart
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // CRITICAL: Initialize FCM service
  try {
    final fcmService = FCMService();
    await fcmService.initialize();
    print('✅ FCM initialized');
  } catch (e) {
    print('⚠️ FCM init failed: $e');
  }
  
  // Register background handler
  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler
  );
  
  runApp(const MyApp());
}
```

**Verify:** Look for "✅ FCM service initialized successfully" in logs

---

### Step 2: Subscribe Users After Login

**File:** Your auth/login provider

```dart
// When user logs in successfully
Future<void> _handleLoginSuccess(String userId) async {
  // Get user data to check if merchant
  final userDoc = await FirebaseFirestore.instance
      .collection('users')
      .doc(userId)
      .get();
  
  final isMerchant = userDoc.data()?['is_merchant'] ?? false;
  
  // Subscribe to announcement topics
  final subService = NotificationSubscriptionService();
  await subService.subscribeUserToTopics(
    userId: userId,
    isMerchant: isMerchant,
  );
  
  // Continue with navigation
}
```

**Verify in Firestore:**
- Go to `users` collection
- Find your user document
- Check for `subscribed_topics` field
- Should contain: `['announcements', 'announcements_customers']` or `['announcements', 'announcements_merchants']`

---

### Step 3: Unsubscribe on Logout

**File:** Your auth/logout handler

```dart
Future<void> logout() async {
  final subService = NotificationSubscriptionService();
  
  // Unsubscribe from all topics
  await subService.unsubscribeUserFromTopics();
  
  // Sign out
  await FirebaseAuth.instance.signOut();
  
  // Navigate to login
}
```

---

### Step 4: Deploy Cloud Function

**Create Cloud Function:**

File: `functions/src/index.ts`

```typescript
import * as functions from "firebase-functions";
import * as admin from "firebase-admin";

admin.initializeApp();

// Send FCM notifications from Firestore
export const sendFcmNotifications = functions.firestore
  .document("fcm_topic_notifications/{docId}")
  .onCreate(async (snap, context) => {
    const data = snap.data();
    
    // Only process pending notifications
    if (data.status !== "pending") {
      return;
    }

    try {
      const message: admin.messaging.Message = {
        notification: {
          title: data.title,
          body: data.body,
        },
        data: data.data || {},
        topic: data.topic,
      };

      // Send via FCM
      const response = await admin.messaging().send(message);
      
      // Mark as sent
      await snap.ref.update({
        status: "sent",
        sent_at: admin.firestore.FieldValue.serverTimestamp(),
        message_id: response,
      });

      console.log("✅ FCM sent:", response);
    } catch (error: any) {
      console.error("❌ FCM error:", error);
      
      // Mark as failed
      await snap.ref.update({
        status: "failed",
        error_message: error.message,
        failed_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });
```

**Deploy:**
```bash
cd functions
npm install
firebase deploy --only functions:sendFcmNotifications
```

**Verify:**
```bash
firebase functions:log
# Should show: "Function deployed successfully"
```

---

### Step 5: Firestore Security Rules

Add these rules:

```javascript
rules_version = '2';

service cloud.firestore {
  match /databases/{database}/documents {
    
    // FCM requests - admins create, cloud function updates
    match /fcm_topic_notifications/{document=**} {
      allow create: if request.auth != null && 
                      get(/databases/$(database)/documents/users/$(request.auth.uid))
                        .data.is_admin == true;
      allow read: if request.auth.token.claims.admin == true;
      allow write: if false; // Only backend
    }
    
    // System announcements
    match /system_announcements/{document=**} {
      allow create: if request.auth != null && 
                      get(/databases/$(database)/documents/users/$(request.auth.uid))
                        .data.is_admin == true;
      allow read: if request.auth != null;
      allow update: if request.auth.token.claims.admin == true;
      allow delete: if request.auth.token.claims.admin == true;
    }
  }
}
```

---

### Step 6: Test Announcement Creation

1. **Admin Dashboard** → **Announcements**
2. Click **"New"** button
3. Fill in:
   - Title: `"Hello FCM"`
   - Body: `"Testing push notifications"`
   - Priority: `Normal`
   - Audience: `All`
   - Checkbox: ✅ Publish immediately
4. Click **"🚀 Publish & Send FCM"**

**Expected Results:**

✅ Dialog shows loading
✅ Success message appears: "✅ Announcement published and FCM notification sent!"
✅ Notification appears on device immediately
✅ Announcement card shows "📤 FCM sent" badge

---

## Verification Steps

### ✅ Check 1: FCM Token Saved

**In logs look for:**
```
📱 FCM Token: <very-long-token-here>
✅ FCM token saved to Firestore
```

**If missing:**
- [ ] Check Firebase Console → Authentication → Permissions
- [ ] Check `google-services.json` (Android)
- [ ] Check APNs certificate (iOS)

---

### ✅ Check 2: User Subscribed to Topics

**In Firestore Console:**
- Go to `users` collection
- Select your user document
- Look for `subscribed_topics` field
- Should show: `["announcements", "announcements_customers"]`

**If missing:**
- [ ] Verify login handler calls `subscribeUserToTopics()`
- [ ] Check logs for subscription messages

---

### ✅ Check 3: FCM Request Created

**In Firestore Console:**
- Go to `fcm_topic_notifications` collection
- Should see new documents
- Check `status` field: `pending` → `sent`

**If stuck on pending:**
- [ ] Cloud Function not deployed
- [ ] Cloud Function has error
- [ ] Run: `firebase functions:log`

---

### ✅ Check 4: Announcement Created

**In Firestore Console:**
- Go to `system_announcements` collection
- Should see new announcement document
- Check fields:
  - `notification_sent`: `true`
  - `notification_sent_at`: timestamp
  - `fcm_notification_id`: ID

**If notification_sent is false:**
- [ ] Check Cloud Function logs
- [ ] Verify FCM request reached the function

---

### ✅ Check 5: Background Handler Working

**Close app, send notification, then:**
- [ ] Check logs: `🔔 Background message received`
- [ ] Notification appears in system tray
- [ ] Opening app shows announcement

---

## Test Cases

### Test 1: Foreground (App Open) ✅
1. Open app
2. Create announcement
3. Notification appears immediately in-app

**Success:** Notification visible

---

### Test 2: Background (App Minimized) ✅
1. Open app, log in
2. Minimize app (Home button)
3. From another device, create announcement
4. Check notification in tray

**Success:** Notification in tray, tapping opens app

---

### Test 3: Terminated (App Closed) ✅
1. Open app, log in
2. Force close app (swipe from recents)
3. From another device, create announcement
4. Open app again

**Success:** Notification was delivered and handled

---

### Test 4: Merchant vs Customer ✅
1. Log in as merchant, create "For Merchants" announcement
2. Switch to customer, create "For Customers" announcement
3. Verify each user gets only their announcement

**Success:** Proper audience targeting

---

### Test 5: Resend Notification ✅
1. Create announcement
2. Click "Resend FCM" button on card
3. Should send new FCM request

**Success:** New request appears in Firestore

---

## Troubleshooting

### ❌ "No notifications received"

**Checklist:**
- [ ] FCMService initialized in main()
- [ ] User logged in and subscribed to topics
- [ ] Cloud Function deployed
- [ ] Firestore rules allow writes to fcm_topic_notifications
- [ ] Check: `firebase functions:log` for errors
- [ ] Check: Firestore `fcm_topic_notifications` collection status

**Solution:**
```bash
# Deploy function fresh
firebase deploy --only functions

# View logs
firebase functions:log
```

---

### ❌ "Notification received but no title/body"

**Cause:** Message data not formatted correctly

**Check in fcm_topic_notifications:**
```json
{
  "title": "Your Title",
  "body": "Your Body",
  "data": { "type": "announcement" },
  "topic": "announcements"
}
```

---

### ❌ "Cloud Function stuck on pending"

**Solutions:**
1. Check function deployment: `firebase functions:list`
2. View errors: `firebase functions:log`
3. Redeploy: `firebase deploy --only functions`

---

### ❌ "App crashes after notification"

**Check:**
- [ ] Navigation logic in `_handleNotificationTap()`
- [ ] Named routes exist
- [ ] No missing parameters

---

## Success Criteria

✅ **System is working when:**
1. Admin creates announcement → FCM sends
2. Foreground notification appears immediately
3. Background notification appears in tray
4. Closed app receives notification
5. Resend works
6. Audience targeting works
7. Logs show clean operation

---

## Files to Verify

- [ ] `lib/core/services/fcm_service.dart` - Initialized
- [ ] `lib/core/services/notification_subscription_service.dart` - Called on login/logout
- [ ] `lib/features/admin/services/announcement_service.dart` - Used by admin screen
- [ ] `lib/features/admin/screens/admin_announcements_screen.dart` - Using AnnouncementService
- [ ] `functions/src/index.ts` - Cloud Function deployed
- [ ] `main.dart` - FCM initialized + background handler registered

---

## Summary

| Step | Task | Done |
|------|------|------|
| 1 | Initialize FCMService in main() | [ ] |
| 2 | Subscribe users on login | [ ] |
| 3 | Unsubscribe on logout | [ ] |
| 4 | Deploy Cloud Function | [ ] |
| 5 | Test announcement creation | [ ] |
| 6 | Verify all checks | [ ] |
| 7 | Run all test cases | [ ] |

---

**Once all items are checked, your FCM announcement system is fully operational!** 🚀
