# Order System Fixes - Deployment Guide

## 🐛 Issues Fixed

### 1. ✅ FCM Notifications Showing "undefined"
**Problem:** Accept/Reject FCM showed "undefined accepted your order" and "undefined cancelled your order"

**Fix:** Updated Cloud Functions to use fallback for merchant name:
- `acceptOrder.ts` - Line 123: `const merchantName = merchantData.business_name || merchantData.name || 'Merchant';`
- `rejectOrder.ts` - Lines 183, 236: Same fallback logic

**Files Modified:**
- `functions/src/orders/acceptOrder.ts`
- `functions/src/orders/rejectOrder.ts`

---

### 2. ✅ Missing Countdown Timer on Merchant Order Detail
**Problem:** No countdown timer showing time left to respond (5 hour deadline)

**Fix:** Added real-time countdown timer with:
- Timer updates every second
- Shows hours, minutes, seconds remaining
- Color changes to red when < 1 hour left
- Shows urgent warning when < 30 minutes
- Auto-calculates from order creation time + 5 hours

**Features:**
- `_countdownTimer` - Timer instance
- `_timeRemaining` - Duration state
- `_startCountdownTimer()` - Initializes and updates
- `_formatDuration()` - Formats as "Xh Ym Zs"
- Color-coded UI (orange → red as deadline approaches)

**Files Modified:**
- `lib/features/orders/screens/merchant_order_detail_screen.dart`

---

### 3. ✅ Customer Can Cancel Order in Wrong Status
**Problem:** User could cancel order even when status was "payment confirmed" (should only be "paid" or "accepted")

**Fix:** Updated `_canBeCancelled()` function to ONLY allow cancellation if:
- Status is `paid` OR `accepted` (before preparing starts)
- Within 2 hours of order creation

**Before:**
```dart
// Could NOT cancel if shipped/delivered/completed/cancelled
if (order.status == OrderStatus.shipped || ...) {
  return false;
}
```

**After:**
```dart
// Can ONLY cancel if paid or accepted
if (order.status != OrderStatus.paid && order.status != OrderStatus.accepted) {
  return false;
}
```

**Files Modified:**
- `lib/features/orders/screens/order_details_screen.dart`

---

### 4. ✅ Compilation Errors Fixed
**merchant_orders_screen.dart:**
- Fixed ambiguous `Order` import (added `as order_model` alias)
- Fixed nullable status access in filtering
- Updated deprecated `.withOpacity()` to `.withValues(alpha:)`

**merchant_dashboard_screen.dart:**
- Removed unused `wallet_providers` import
- Fixed nullable status access in order filtering
- Removed print statements (replaced with comments)
- Added `const` keyword for `_StatCard`

---

## 📦 Deployment Steps

### Step 1: Re-authenticate Firebase CLI
```powershell
cd functions
firebase login --reauth
```
Follow the browser authentication flow.

### Step 2: Deploy Updated Cloud Functions
```powershell
firebase deploy --only functions:acceptOrder,rejectOrder
```

**Expected Output:**
```
✔ functions[acceptOrder(europe-west1)] Successful update operation.
✔ functions[rejectOrder(europe-west1)] Successful update operation.
```

### Step 3: Verify Flutter Code Compiles
```powershell
cd ..
flutter analyze
```

Should show no errors (only minor warnings allowed).

### Step 4: Test the Fixes

#### Test 1: FCM Messages
1. Place an order as customer
2. Accept order as merchant
3. **Verify:** Customer receives FCM: "✅ [Merchant Name] accepted your order!"
4. Place another order
5. Reject order as merchant with reason
6. **Verify:** 
   - Customer receives: "❌ [Merchant Name] cancelled your order. You've been refunded ₦X"
   - Merchant receives: "❌ You rejected order #XXX. Customer has been refunded."
   - Admin receives: "❌ [Merchant Name] rejected an order for ₦X. Reason: [reason]"

#### Test 2: Countdown Timer
1. As merchant, view a new order (status = paid)
2. **Verify:** Timer shows "Time left to respond: Xh Ym Zs" and updates every second
3. **Verify:** When < 1 hour left, background turns red
4. **Verify:** When < 30 minutes, shows "⚠️ Urgent! Order will auto-reject soon"

#### Test 3: Customer Cancel Logic
1. As customer, place an order (status = paid)
2. **Verify:** "Cancel Order" button is enabled, shows time remaining
3. As merchant, accept the order (status = accepted)
4. As customer, refresh order details
5. **Verify:** "Cancel Order" button still enabled (< 2 hours)
6. As merchant, mark as preparing (status = preparing)
7. As customer, refresh order details
8. **Verify:** "Cancel Order" button is DISABLED/HIDDEN

---

## 🎯 Next Steps (From Spec)

### Batch 2: Stats Systems
- Create `updateMerchantStats.ts` trigger (Firestore orders onChange)
- Create `updateCustomerStats.ts` trigger (Firestore orders onChange)
- Implement rank score calculation
- Implement customer rating calculation

### Batch 3: Timeout System
- Create `processOrderTimeouts.ts` scheduled function (runs every 1 minute)
- Handle 5-hour merchant auto-reject
- Send countdown FCM alerts (2h, 1h, 30m, 5m left)
- Handle delivery confirmation reminders (every 6h)
- Handle frozen orders (24h after expected delivery)

### Batch 4: Admin Frozen Orders
- Create frozen orders management screen
- Add navigation to admin dashboard
- Implement `resolveFrozenOrder` Cloud Function

### Batch 5: Customer Order Updates
- Add confirm delivery button (with double-click protection)
- Update delivery timeframe display (show ranges)
- Add support button for frozen orders

### Batch 6: Cleanup
- Remove all old local notification code
- Search for and delete legacy order update functions

### Batch 7: Security
- Update Firestore rules to block client writes to orders
- Deploy rules
- Test that client-side writes fail

---

## 📊 Current Status Summary

### ✅ Completed
- Cloud Functions: `placeOrder`, `acceptOrder`, `rejectOrder`, `cancelOrder`, `confirmDelivery`, `updateOrderStatus`
- FCM topic notifications for admins
- Escrow system (payment held until delivery confirmed)
- Merchant order screens (list + detail) completely recreated
- Double-click protection in `confirmDelivery`
- Countdown timer on merchant order detail
- Customer cancel logic fixed

### 🚧 In Progress
- **Deploy:** acceptOrder & rejectOrder with fixed FCM messages

### ⏳ Not Started
- Stats systems (merchant + customer)
- Timeout scheduled function
- Admin frozen orders screen
- Customer order detail updates
- Code cleanup (remove old notifications)
- Firestore rules updates

---

## 🔧 Technical Notes

### Countdown Timer Implementation
- Uses `Timer.periodic()` with 1-second interval
- Calculates deadline as `order.createdAt + 5 hours`
- Updates `_timeRemaining` state every second
- Cleans up timer in `dispose()`
- Color-coded UI based on time remaining

### Cancel Order Logic
- 2-hour window from order creation
- ONLY allowed for `paid` and `accepted` statuses
- Once `preparing` starts, cannot cancel
- Cloud Function handles refund via `cancelOrder.ts`

### FCM Merchant Name Fallback
```typescript
const merchantName = merchantData.business_name || merchantData.name || 'Merchant';
```
Checks in order:
1. `business_name` (primary merchant field)
2. `name` (fallback)
3. `'Merchant'` (default if both undefined)

---

## 📝 Deployment Checklist

- [ ] Re-authenticate Firebase CLI
- [ ] Deploy acceptOrder function
- [ ] Deploy rejectOrder function
- [ ] Test accept order FCM (no "undefined")
- [ ] Test reject order FCM (no "undefined")
- [ ] Test countdown timer (updates every second)
- [ ] Test countdown timer (turns red < 1h)
- [ ] Test customer cancel (only works for paid/accepted)
- [ ] Test customer cancel (disabled for preparing/shipped)
- [ ] Verify Flutter code has no compilation errors

---

**Last Updated:** Just now
**Status:** Ready for deployment
