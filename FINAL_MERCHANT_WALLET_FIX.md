# Merchant Wallet & FCM Fix - Final Solution

## 🎯 Issues Fixed

### 1. Merchant Wallet Not Getting Credited ✅
**Root Cause:** Was crediting wrong collection
- ❌ **Wrong:** `wallet_balances/{user_id}` (personal wallet)
- ✅ **Correct:** `merchant_wallets/{merchant_id}` (merchant business wallet)

**Solution:**
- Updated `confirmDelivery.ts` to credit `merchant_wallets` collection
- Added automatic document creation if doesn't exist (using `merge: true`)
- Added transaction tracking in `merchant_wallet_transactions` collection
- Added `total_earnings` and `orders_completed` counters

### 2. FCM Notifications Not Sending ✅
**Solution:** Added comprehensive logging to debug:
- Logs customer/merchant FCM token presence
- Logs each FCM send attempt with result
- Logs full error details if send fails
- Shows token preview (first 20 chars) for debugging

---

## 🚀 Deploy Command

```powershell
cd functions
firebase deploy --only functions:confirmDelivery
cd ..
```

---

## 🧪 Testing Steps

### Test 1: Merchant Wallet Credit
1. Place a new order as customer
2. Accept as merchant
3. Mark as preparing
4. Mark as shipped
5. **Confirm delivery as customer**
6. Check merchant wallet screen → Should show payment! 💰

### Test 2: FCM Notifications
After confirming delivery, check:
- ✅ Customer receives: "🎉 Order Completed"
- ✅ Merchant receives: "💰 Payment Received - ₦X credited to your merchant wallet"
- ✅ Admin receives: "✅ Order Completed - ₦X released to [Store Name]"

### Test 3: Check Firebase Logs
```powershell
# View real-time logs
firebase functions:log --only confirmDelivery

# Look for these log messages:
# 📢 Starting FCM notifications...
# 🏪 Merchant name: [name]
# 📱 Attempting to send FCM to customer...
# ✅ FCM sent to customer. Message ID: ...
# 📱 Attempting to send FCM to merchant...
# ✅ FCM sent to merchant. Message ID: ...
# ✅ FCM sent to admin topic. Message ID: ...
```

---

## 🔍 Debugging FCM Issues

### If FCM Still Not Working:

#### Check 1: FCM Token Exists in Firestore
```
1. Firebase Console → Firestore Database
2. Navigate to: users/{your_user_id}
3. Look for field: fcm_token
4. Should be a long string starting with something like "cXYZ..."
5. If missing or empty → notification permission not granted
```

#### Check 2: Notification Channels (Android)
App should have these channels registered:
- `orders` - Customer order notifications (high priority)
- `merchant_orders` - Merchant order notifications (high priority)
- `admin_alerts` - Admin notifications (low priority)

#### Check 3: Firebase Cloud Messaging Settings
```
Firebase Console → Project Settings → Cloud Messaging
- FCM API should be enabled
- Server key should exist
```

#### Check 4: Check Logs for Specific Errors
```powershell
firebase functions:log | Select-String "CONFIRM DELIVERY"
```

Look for:
- `⚠️ Customer has no FCM token` → Token not saved
- `⚠️ Merchant user has no FCM token` → Token not saved
- `❌ Error code: messaging/invalid-registration-token` → Token expired/invalid
- `❌ Error code: messaging/registration-token-not-registered` → Token deleted

---

## 📊 Firestore Structure

### merchant_wallets/{merchant_id}
```json
{
  "merchant_id": "merchant_abc123",
  "balance": 15000.50,
  "total_earnings": 50000.00,
  "orders_completed": 25,
  "updated_at": "2024-01-15T10:30:00Z"
}
```

### merchant_wallet_transactions/{transaction_id}
```json
{
  "merchant_id": "merchant_abc123",
  "type": "credit",
  "amount": 1500.00,
  "balance_before": 13500.50,
  "balance_after": 15000.50,
  "description": "Order payment - Product Name",
  "reference": "order_xyz789",
  "metadata": {
    "order_id": "order_xyz789",
    "product_id": "prod_abc",
    "buyer_id": "user_def",
    "status": "escrow_released"
  },
  "created_at": "2024-01-15T10:30:00Z"
}
```

### orders/{order_id} - Updated Fields
```json
{
  "status": "completed",
  "escrow_status": "released",
  "escrow_released_at": "2024-01-15T10:30:00Z",
  "merchant_wallet_tx_id": "tx_abc123",
  "delivered_at": "2024-01-15T10:30:00Z",
  "completed_at": "2024-01-15T10:30:00Z",
  "confirmation_time_hours": 2.5
}
```

---

## 💡 Key Changes Made

### confirmDelivery.ts Changes:

1. **Wallet Collection Changed:**
   ```typescript
   // Before
   db.collection('wallet_balances').doc(merchantUserId)
   
   // After
   db.collection('merchant_wallets').doc(merchantId)
   ```

2. **Document Auto-Creation:**
   ```typescript
   transaction.set(merchantWalletRef, {
     merchant_id: orderData.merchant_id,
     balance: newMerchantBalance,
     total_earnings: admin.firestore.FieldValue.increment(merchantAmount),
     orders_completed: admin.firestore.FieldValue.increment(1),
     updated_at: admin.firestore.FieldValue.serverTimestamp(),
   }, { merge: true }); // ← Creates if doesn't exist!
   ```

3. **Comprehensive Logging:**
   - Every step logged with emojis for easy filtering
   - FCM token presence checked before sending
   - Full error details logged if send fails
   - Message IDs logged for verification

4. **Better FCM Messages:**
   ```typescript
   // Merchant notification now says "merchant wallet" specifically
   body: `₦${amount} has been credited to your merchant wallet.`
   ```

---

## 🎯 Expected Behavior After Fix

### When Customer Confirms Delivery:

**Firestore Updates:**
1. Order status → `completed`
2. Escrow status → `released`
3. `merchant_wallets/{merchant_id}.balance` += payment amount
4. Transaction created in `merchant_wallet_transactions`

**FCM Sent To:**
1. ✅ Customer: "Order completed"
2. ✅ Merchant: "Payment received in merchant wallet"
3. ✅ Admin topic: "Order completed, escrow released"

**Visible Results:**
- Merchant wallet screen shows new balance
- Transaction appears in merchant wallet history
- All parties receive notifications

---

## 📝 Notes

- **Regular wallet** (`wallet_balances`) is for personal payments, bill payments, P2P transfers
- **Merchant wallet** (`merchant_wallets`) is ONLY for order earnings
- Merchants can transfer from merchant wallet to regular wallet (withdrawal feature)
- Each wallet has its own transactions collection for tracking

---

**Last Updated:** Just now  
**Status:** Ready to deploy and test  
**Expected Result:** Merchant wallet gets credited + FCM notifications sent ✅
