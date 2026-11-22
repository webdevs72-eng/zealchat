# FCM Token Storage Fix

## Problem Identified
- FCM tokens were being saved to `profiles` collection
- Webhook functions were looking for tokens in `users` collection
- **Result:** No notifications sent to users or admins

## Root Cause
From `lib/core/services/fcm_service.dart` line 247:
```dart
// OLD (WRONG):
await _firestore.collection('profiles').doc(user.uid).update({
  'fcm_token': token,
  ...
});
```

## Fix Applied
Changed FCM service to save tokens to `users` collection with correct field name:

```dart
// NEW (CORRECT):
await _firestore.collection('users').doc(user.uid).set({
  'fcmToken': token,  // camelCase to match webhook expectations
  'fcm_token_updated_at': FieldValue.serverTimestamp(),
}, SetOptions(merge: true));
```

### Why `fcmToken` (camelCase)?
All webhook functions check for `fcmToken` first:
```typescript
const fcmToken = userDoc.data()?.fcmToken;  // Primary field name
```

## Changes Made

### File: `lib/core/services/fcm_service.dart`
**Line ~246-252:**
- ✅ Changed collection from `profiles` → `users`
- ✅ Changed field name from `fcm_token` → `fcmToken`
- ✅ Used `set()` with `merge: true` instead of `update()` (safer)

## Verification

### Check Webhook Functions
All these functions correctly check `users` collection for `fcmToken`:
- ✅ `payscribeVirtualAccountWebhook.ts` - line 393
- ✅ `strowalletCheckoutWebhook.ts` - line 281
- ✅ `sendChatNotification.ts` - line 131
- ✅ `adminNotificationHelper.ts` - line 73
- ✅ `syncVirtualAccount.ts` - line 97

### Current Token Storage Location
```
Firestore Structure:
users/
  {userId}/
    fcmToken: "dXyz123..."              ← Primary field (camelCase)
    fcm_token_updated_at: timestamp     ← Metadata
    firstName: "..."
    lastName: "..."
    email: "..."
    ... other user fields
```

## Next Steps

### 1. Redeploy Flutter App
Since FCM initialization happens on app startup:
```bash
# Build and deploy the app
flutter build apk --release
# OR
flutter build appbundle --release
```

### 2. Users Must Log In Again
For FCM tokens to register in the correct location:
1. Users must **restart the app** OR **log out and log back in**
2. FCM service initializes on app startup (see `lib/main.dart`)
3. Token automatically saved to `users/{userId}/fcmToken`

### 3. Test Deposit Notifications
After redeploying and logging in:

```bash
# Make a test deposit to your virtual account
# Then check Cloud Function logs:
firebase functions:log --only payscribeVirtualAccountWebhook -n 50
```

**Expected Output:**
```
✅ Found user: 36WsYhv76tbTwcumvSOLJWugVaG2
💰 Crediting wallet...
✅ Wallet credited successfully
📨 Sending notification to user...
✅ User notification sent
📢 Sending wallet_deposit_notifications_enabled notification to admins...
✅ Notification sent to admin: 36WsYhv76tbTwcumvSOLJWugVaG2
✅ Sent notifications to 1 admins
```

### 4. Verify in Firebase Console
Check that FCM tokens are being saved:
```
Firestore → users → {your_user_id} → Look for:
fcmToken: "dXyz123..."
fcm_token_updated_at: <timestamp>
```

## Testing Checklist

- [ ] Rebuild Flutter app with fix
- [ ] Deploy to test device
- [ ] Log into app (or restart if already logged in)
- [ ] Verify FCM token saved to `users` collection in Firebase Console
- [ ] Make test deposit to virtual account
- [ ] Verify user receives push notification
- [ ] Verify admin receives push notification (if enabled)
- [ ] Check webhook logs show successful notification sends

## Rollback Plan (if needed)

If notifications still don't work:

1. **Check FCM permissions** on device:
   - Go to App Settings → Notifications
   - Ensure notifications are enabled

2. **Check Firebase Cloud Messaging**:
   ```bash
   # View FCM logs
   firebase functions:log --only sendFCMNotification -n 50
   ```

3. **Manual token check**:
   - Add debug logging to see if token exists:
   ```dart
   final token = await FirebaseMessaging.instance.getToken();
   print('FCM Token: $token');
   ```

## Why This Happened

The app was originally designed with a `profiles` collection for user data, but later migrated to use only `users` collection. The FCM service was not updated during this migration.

## Prevention

Going forward:
- ✅ **Only use `users` collection** for all user data
- ✅ **No `profiles` collection** should be referenced anywhere
- ✅ Use consistent field naming: `fcmToken` (camelCase) across platform
