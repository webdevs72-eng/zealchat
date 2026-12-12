# Admin Order Notifications - FCM Topic Implementation

## ✅ What Changed

### **Before (Inefficient)**
- Cloud Function queried `admins` collection for `receive_order_notifications == true`
- Fetched each admin's user document to get FCM token
- Sent individual notifications to each admin token
- Required Firestore index (which was missing after deletion)
- More expensive (Firestore reads + multiple FCM sends)

### **After (Efficient)**
- Cloud Function sends **ONE** notification to FCM topic: `admin_order_notifications`
- Admins subscribe/unsubscribe to topic when they toggle the setting
- No Firestore queries needed in notification Cloud Function
- Much cheaper and faster
- Scales to any number of admins

---

## 📁 Files Modified

### 1. Cloud Function
**File:** `functions/src/orders/orderNotifications.ts`

**Changes:**
- Removed entire admin query loop (lines 150-230)
- Added topic-based notification (lines 150-183)
- Sends to topic: `admin_order_notifications`
- Status: ⏳ Deployment timed out but upload successful

### 2. Flutter Notification Settings
**File:** `lib/features/admin/screens/notification_settings_screen.dart`

**Changes:**
- Added import for `firebase_messaging` package
- Added `_handleOrderNotificationTopicSubscription()` method
  - Subscribes to `admin_order_notifications` when enabled
  - Unsubscribes when disabled
- Added `_syncTopicSubscription()` method
  - Syncs subscription state when settings load
  - Ensures admin is subscribed if setting is already enabled
- Status: ✅ Applied

---

## 🔄 How It Works

### When Admin Enables Order Notifications:
1. Admin toggles "Order Notifications" switch ON
2. Admin clicks Save button
3. Setting saved to `admins/{userId}` document: `receive_order_notifications: true`
4. Flutter calls `FirebaseMessaging.instance.subscribeToTopic('admin_order_notifications')`
5. Admin's device is now subscribed to receive all order notifications

### When Order is Created:
1. `placeOrder` Cloud Function creates order document
2. Firestore trigger `onOrderCreated` fires
3. Cloud Function sends **one** notification to topic `admin_order_notifications`
4. FCM delivers notification to **all subscribed devices**
5. All admins who enabled the setting receive the notification

### When Admin Disables Order Notifications:
1. Admin toggles switch OFF
2. Admin clicks Save
3. Setting updated to `false`
4. Flutter calls `FirebaseMessaging.instance.unsubscribeFromTopic('admin_order_notifications')`
5. Admin stops receiving order notifications

---

## 🎯 Benefits

1. **Performance:** One FCM call instead of N admin queries + N FCM calls
2. **Cost:** Saves Firestore reads (no more admin collection queries)
3. **Scalability:** Works with 1 admin or 1000 admins
4. **No Index Required:** No Firestore composite indexes needed
5. **Real-time:** Topic subscriptions are instant
6. **Reliability:** FCM handles delivery, retries, and device management

---

## 🧪 Testing Steps

1. **Enable notifications:**
   ```
   - Open Admin panel
   - Go to Notification Settings
   - Toggle "Order Notifications" ON
   - Click Save
   - Check logs: "✅ [Admin] Subscribed to FCM topic: admin_order_notifications"
   ```

2. **Place an order:**
   ```
   - Open app as regular user
   - Add product to cart
   - Complete checkout with PIN
   - Order should be created
   ```

3. **Verify admin receives notification:**
   ```
   - Admin device should show notification
   - Title: "🛍️ New Order Alert"
   - Body: "[Merchant] received an order for ₦XX from [Customer]"
   ```

4. **Disable notifications:**
   ```
   - Toggle "Order Notifications" OFF
   - Click Save
   - Check logs: "❌ [Admin] Unsubscribed from FCM topic: admin_order_notifications"
   ```

5. **Place another order:**
   ```
   - Admin should NOT receive notification
   ```

---

## 📊 Topic Naming Convention

For future implementations, use this pattern:

| Feature | Topic Name | Example |
|---------|-----------|---------|
| Order notifications | `admin_order_notifications` | ✅ Implemented |
| Withdrawal requests | `admin_withdrawal_notifications` | 🔮 Future |
| Dispute alerts | `admin_dispute_notifications` | 🔮 Future |
| System issues | `admin_system_alerts` | 🔮 Future |
| Merchant applications | `admin_merchant_notifications` | 🔮 Future |

---

## ⚠️ Important Notes

1. **Old System Preserved:** Other admin notifications still use individual tokens (not topics)
2. **Firebase Console:** You can see topic statistics in Firebase Console > Cloud Messaging
3. **Multiple Devices:** If admin has multiple devices, all subscribed devices receive notification
4. **Automatic Cleanup:** FCM automatically removes invalid tokens from topics
5. **No Server-Side Subscription:** We don't track subscriptions in Firestore (FCM handles it)

---

## 🐛 Troubleshooting

### Admin Not Receiving Notifications

**Check 1:** Is the setting enabled?
```dart
// In Firebase Console > Firestore > admins/{adminId}
receive_order_notifications: true
```

**Check 2:** Is device subscribed?
```dart
// In Flutter logs after clicking Save:
✅ [Admin] Subscribed to FCM topic: admin_order_notifications
```

**Check 3:** Is Cloud Function sending?
```bash
# Check Cloud Function logs
firebase functions:log | grep "ORDER NOTIFICATION"
# Should see: "✅ [ORDER NOTIFICATION] Sent to topic 'admin_order_notifications'"
```

**Check 4:** FCM token valid?
```dart
// In Firebase Console > Firestore > users/{adminId}
fcm_token: "eXX..." // Should be populated
```

**Check 5:** Notification permissions?
```dart
// Check device notification permissions are enabled
```

---

## 🚀 Deployment Status

- ✅ Flutter code applied
- ⏳ Cloud Function uploaded (waiting for deployment to complete)
- ⏳ Check Firebase Console to verify function is updated

**Verify deployment:**
```bash
firebase functions:list | grep onOrderCreated
# Should show: onOrderCreated (deployed)
```

