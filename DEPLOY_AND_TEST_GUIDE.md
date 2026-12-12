# Deploy & Test Guide

## ✅ What's Been Fixed

### 1. Merchant Wallet Screen - Completely Rewritten!
**Before:** Hardcoded ₦0.00 placeholder
**After:** Real-time Firestore streams showing actual balance

**Features:**
- Streams `merchant_wallets/{merchant_id}` for balance
- Shows: balance, total_earnings, orders_completed
- Streams `merchant_wallet_transactions` for recent transactions
- Real-time updates (no manual refresh needed)
- Pull-to-refresh and refresh button
- Transaction history with dates and amounts

### 2. confirmDelivery Function - Fixed Wallet Credit
**What it does:**
- Credits `merchant_wallets/{merchant_id}` collection (NOT user wallet)
- Creates document if doesn't exist (using `merge: true`)
- Tracks total_earnings and orders_completed
- Sends FCM to customer, merchant, admin

## 🚀 Deploy Commands

```powershell
# Try deploying confirmDelivery again
cd functions
npm run build
firebase deploy --only functions:confirmDelivery
cd ..
```

If deployment times out, wait a few minutes and try again.

## 🧪 Testing Steps

### Test Full Order Flow:
1. Place order as customer
2. Accept as merchant
3. Mark as preparing
4. Mark as shipped
5. **Confirm delivery as customer** ← This calls confirmDelivery
6. **Check merchant wallet screen** → Should show payment!

### Check Logs:
```powershell
cd functions
firebase functions:log 2>&1 | Select-String "CONFIRM DELIVERY" | Select-Object -Last 20
```

Look for:
- `📢 Starting FCM notifications...`
- `💰 Released ₦X to merchant_wallets/{id}`
- `💵 New merchant balance: ₦X`
- `✅ FCM sent to customer. Message ID: ...`
- `✅ FCM sent to merchant. Message ID: ...`

### If Still Not Working:

**Check 1: Is confirmDelivery deployed?**
```powershell
firebase functions:list | Select-String "confirmDelivery"
```

**Check 2: Is Flutter calling it?**
Search for `confirmDelivery` in customer order detail screen code.

**Check 3: Check Firestore**
After completing order, check Firebase Console:
- `merchant_wallets/{merchant_id}` → Should have balance
- `merchant_wallet_transactions/{tx_id}` → Should have transaction record

## 📊 Expected Firestore Structure

### merchant_wallets/{merchant_id}
```json
{
  "merchant_id": "merchant_123",
  "balance": 100.00,
  "total_earnings": 100.00,
  "orders_completed": 1,
  "updated_at": "2026-11-29T14:15:00Z"
}
```

### merchant_wallet_transactions/{tx_id}
```json
{
  "merchant_id": "merchant_123",
  "type": "credit",
  "amount": 100.00,
  "balance_before": 0.00,
  "balance_after": 100.00,
  "description": "Order payment - Product Name",
  "reference": "order_xyz",
  "metadata": {
    "order_id": "order_xyz",
    "product_id": "prod_abc",
    "buyer_id": "user_def",
    "status": "escrow_released"
  },
  "created_at": "2026-11-29T14:15:00Z"
}
```

## 🎯 Success Criteria

- [ ] confirmDelivery function deploys successfully
- [ ] Customer can confirm delivery
- [ ] Logs show "CONFIRM DELIVERY" messages
- [ ] merchant_wallets collection gets created/updated
- [ ] Merchant wallet screen shows real balance (not ₦0.00)
- [ ] Transaction appears in merchant wallet transactions
- [ ] Merchant receives FCM notification
- [ ] Admin receives FCM notification

## 💡 Why It Wasn't Working Before

1. **confirmDelivery not deployed** - Function wasn't available to call
2. **Merchant wallet screen was placeholder** - Showed hardcoded ₦0.00
3. **Wrong collection** - Was trying to credit `wallet_balances` instead of `merchant_wallets`

Now all fixed! Deploy and test! 🎉
