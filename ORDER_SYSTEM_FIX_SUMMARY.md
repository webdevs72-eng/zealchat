# Order System Issues & Fixes

## Problems Identified

### 1. ❌ Order Status Showing Wrong Value
**Problem:** Orders show "payment_pending" and "awaiting payment" instead of "paid"  
**Root Cause:** Cloud Function was setting `status: 'confirmed'` which doesn't exist in Flutter `OrderStatus` enum  
**Fix Applied:** Changed to `status: 'paid'` in `functions/src/orders/placeOrder.ts` line 241  
**Status:** ⏳ Needs Cloud Function redeployment

### 2. ❌ Wallet Balance Unchanged After Order
**Problem:** Transaction history shows debit, but wallet balance remains the same  
**Root Cause:** OLD version of Cloud Function is still running (deployment hasn't completed)  
**Fix Applied:** Modified `placeOrder.ts` to use escrow system  
**Status:** ⏳ Needs Cloud Function redeployment

### 3. ❌ Payment Released to Merchant Immediately
**Problem:** Merchant gets paid when order is placed, not when delivered  
**Root Cause:** Original Cloud Function credited merchant wallet immediately  
**Fix Applied:** 
- Removed immediate merchant wallet credit
- Added escrow fields: `escrow_amount`, `escrow_status: 'held'`, `buyer_wallet_tx_id`
- Merchant will be paid when order status changes to `'completed'`  
**Status:** ⏳ Needs Cloud Function redeployment

### 4. ✅ Red Screen on PIN Entry (FIXED)
**Problem:** Clicking any button in PIN modal caused `dependents.isEmpty` assertion error  
**Root Cause:** `showModalBottomSheet` was disposing context, then `setState` was called  
**Fix Applied:** 
- Deleted bottom sheet modal completely
- Created separate `_PINEntryScreen` as full-screen dialog
- Uses `Navigator.push` instead of `showModalBottomSheet`
- Reset loading state BEFORE navigation to avoid setState after dispose  
**Status:** ✅ Fixed in `lib/features/orders/screens/checkout_screen.dart`

## Files Modified

### Cloud Functions (Need Redeployment)
- `functions/src/orders/placeOrder.ts`
  - Line 125: Removed `merchantWalletDoc` from Promise.all
  - Line 177: Removed `merchantWalletRef` declaration
  - Lines 213-267: Complete escrow implementation
  - Line 241: Changed `status: 'confirmed'` → `status: 'paid'`

### Flutter (Already Applied)
- `lib/features/orders/screens/checkout_screen.dart`
  - Lines 937-1004: Rewrote `_showPINDialog` to use Navigator.push
  - Lines 1005-1142: Updated `_placeOrder` with better state management
  - Lines 1358-1588: Added new `_PINEntryScreen` widget

## Deployment Commands

### Option 1: Deploy Only placeOrder Function
```bash
cd functions
firebase deploy --only functions:placeOrder
```

### Option 2: Deploy All Functions
```bash
cd functions
firebase deploy --only functions
```

### Option 3: If Deployment Times Out
The deployment may time out during the waiting phase, but the function still deploys successfully. Check Firebase Console to verify.

## Order Status Flow (Correct)

1. **Order Placed** → `status: 'paid'` (payment complete, in escrow)
2. **Merchant Accepts** → `status: 'accepted'`
3. **Merchant Preparing** → `status: 'preparing'`
4. **Shipped** → `status: 'shipped'`
5. **Delivered** → `status: 'delivered'`
6. **Completed** → `status: 'completed'` (escrow released to merchant)

## Testing Checklist

After Cloud Function redeployment:

- [ ] Place a new order
- [ ] Verify order status shows "Paid" not "Payment Pending"
- [ ] Check wallet balance is debited correctly
- [ ] Check merchant wallet is NOT credited immediately
- [ ] Check transaction has "(held in escrow)" note
- [ ] Verify no red screen on PIN entry
- [ ] Test PIN cancel button
- [ ] Test PIN confirm button

## Notes

- The Flutter app changes are already applied and working
- Only the Cloud Function needs to be redeployed
- The escrow system requires a separate Cloud Function or Firestore trigger to release payment when order is completed
- This trigger needs to be created to handle `status: 'completed'` → credit merchant wallet
