# Checkout Payment Migration Plan

## 🎯 Goal
Replace Virtual Account deposits with StroWallet Checkout Payment while keeping Firestore balance for bill payments.

---

## 📊 Current System Analysis

### What We Have Now:
```
❌ Virtual Account Creation (Rejected by StroWallet)
✅ Firestore Wallet Balance System
✅ Bill Payment Services (Airtime, Data, Cable, Electricity)
✅ Cloud Functions for Bill Processing
✅ Webhook System (needs update)
✅ Admin Dashboard
```

---

## 🔄 New Flow

### Deposit Flow (NEW):
```
User clicks "Fund Wallet"
  ↓
App calls Cloud Function: generateCheckoutLink(userId, amount)
  ↓
Cloud Function calls StroWallet Checkout API
  ↓
Returns payment link
  ↓
User redirected to StroWallet payment page
  ↓
User pays (Card/Bank/USSD)
  ↓
StroWallet Webhook → Cloud Function
  ↓
Verify payment & Credit Firestore balance
  ↓
User balance updated
```

### Bill Payment Flow (KEEP EXISTING):
```
User buys ₦100 airtime
  ↓
Check Firestore balance (₦5000)
  ↓
Call StroWallet Bill Payment API (YOUR master account pays)
  ↓
Deduct ₦100 from Firestore balance
  ↓
Balance now ₦4900
```

---

## 📝 Components to Modify

### 1. **Flutter App (Frontend)**

#### A. Remove Virtual Account UI
**Files to modify:**
- `lib/features/wallet/screens/wallet_screen.dart`
  - Remove: `_buildNoAccountScreen()`
  - Remove: `_AccountCreationFormDialog`
  - Remove: Virtual account creation button
  - Add: "Fund Wallet" button → Opens checkout

#### B. Add Checkout Payment UI
**New components:**
- Fund wallet dialog (enter amount)
- Redirect to StroWallet checkout page
- Payment success/failure screens
- Payment history

#### C. Update Models
**Files:**
- Remove: `lib/features/wallet/models/strowallet_account.dart` (virtual account model)
- Keep: Wallet balance providers
- Add: Checkout transaction model

---

### 2. **Cloud Functions (Backend)**

#### A. New Functions to Create

**1. `generateCheckoutLink`**
```typescript
Input: { userId, amount, callbackUrl }
Process:
  - Call StroWallet Checkout API
  - Save pending transaction to Firestore
  - Return checkout URL
Output: { checkoutUrl, reference }
```

**2. `strowalletCheckoutWebhook`** (NEW)
```typescript
Input: Webhook payload from StroWallet
Process:
  - Verify payment signature
  - Check if already processed
  - Credit Firestore wallet_balances
  - Record transaction
  - Send notification
Output: 200 OK
```

#### B. Functions to Modify

**1. Remove/Update:**
- ❌ `createVirtualAccount.ts` - DELETE (no longer needed)
- ✅ `stroWalletWebhook.ts` - UPDATE (handle checkout webhooks)

**2. Keep As-Is:**
- ✅ `purchaseAirtime.ts`
- ✅ `purchaseData.ts`
- ✅ `purchaseCableTV.ts`
- ✅ `purchaseElectricity.ts`
- ✅ All admin functions

---

### 3. **Firestore Collections**

#### A. Remove:
```
❌ virtual_accounts/{userId}
```

#### B. Keep:
```
✅ wallet_balances/{userId}
✅ wallet_transactions/{transactionId}
```

#### C. Add:
```
✅ checkout_transactions/{transactionId}
  - user_id
  - amount
  - status (pending/success/failed)
  - checkout_url
  - reference
  - created_at
  - completed_at
```

---

### 4. **Services**

#### A. Remove:
- ❌ `lib/features/wallet/services/strowallet_account_service.dart`

#### B. Keep:
- ✅ `lib/features/wallet/services/wallet_balance_service.dart`
- ✅ `lib/features/bill_payments/services/bill_payment_service.dart`
- ✅ `lib/features/bill_payments/services/strowallet_service.dart`

#### C. Add:
- ✅ `lib/features/wallet/services/checkout_service.dart`

---

### 5. **Admin Dashboard**

#### A. Update Stats:
- Remove: Virtual accounts count
- Add: Checkout transactions count
- Keep: Wallet balances, bill payments

#### B. Update Reports:
- Remove: Virtual account creation logs
- Add: Checkout payment logs
- Keep: Bill payment reports

---

## 🛠️ Implementation Steps

### Phase 1: Cloud Functions (Backend First)

**Step 1.1: Create Checkout Link Function**
```typescript
// functions/src/checkout/generateCheckoutLink.ts
export const generateCheckoutLink = functions.https.onCall(async (data, context) => {
  // Validate auth
  // Call StroWallet Checkout API
  // Save pending transaction
  // Return checkout URL
});
```

**Step 1.2: Create Checkout Webhook Handler**
```typescript
// functions/src/checkout/checkoutWebhook.ts
export const strowalletCheckoutWebhook = functions.https.onRequest(async (req, res) => {
  // Verify signature
  // Find pending transaction
  // Credit wallet balance
  // Send notification
});
```

**Step 1.3: Update Existing Webhook**
```typescript
// Rename stroWalletWebhook → strowalletCheckoutWebhook
// Update webhook URL in StroWallet dashboard
```

**Step 1.4: Deploy Functions**
```powershell
firebase deploy --only functions
```

---

### Phase 2: Flutter App (Frontend)

**Step 2.1: Create Checkout Service**
```dart
class CheckoutService {
  Future<String> generateCheckoutLink(double amount);
  Future<void> openCheckout(String checkoutUrl);
  Stream<CheckoutTransaction> watchTransaction(String reference);
}
```

**Step 2.2: Update Wallet Screen**
- Remove virtual account UI
- Add "Fund Wallet" button
- Add amount input dialog
- Handle redirect to checkout

**Step 2.3: Add Payment Success Screen**
- Show after checkout return
- Display transaction details
- Update balance

**Step 2.4: Update Providers**
- Remove: `virtualAccountProvider`
- Keep: `userWalletBalanceProvider`
- Add: `checkoutTransactionProvider`

---

### Phase 3: Admin Dashboard

**Step 3.1: Update Stats Query**
```typescript
// Remove virtual_accounts count
// Add checkout_transactions count
```

**Step 3.2: Add Checkout Reports**
```typescript
// functions/src/admin/getCheckoutTransactions.ts
```

**Step 3.3: Update Dashboard UI**
- Remove virtual accounts section
- Add checkout transactions section

---

### Phase 4: Testing

**Step 4.1: Test Deposit Flow**
1. Click "Fund Wallet"
2. Enter amount
3. Redirect to checkout
4. Complete payment
5. Verify balance updated

**Step 4.2: Test Bill Payment**
1. Ensure balance > bill amount
2. Buy airtime
3. Verify deduction
4. Confirm airtime received

**Step 4.3: Test Webhook**
1. Monitor Cloud Function logs
2. Verify signature validation
3. Check balance crediting
4. Confirm notifications

---

## 🔑 StroWallet Checkout API

### Endpoint:
```
POST https://strowallet.com/pay/
```

### Request:
```json
{
  "public_key": "pub_...",
  "amount": 5000,
  "email": "user@example.com",
  "currency": "NGN",
  "redirect_url": "https://yourapp.com/payment/success",
  "callback_url": "https://your-cloud-function.com/checkoutWebhook",
  "metadata": {
    "user_id": "xyz123",
    "purpose": "wallet_funding"
  }
}
```

### Response:
```json
{
  "status": true,
  "message": "Payment initialized",
  "data": {
    "payment_url": "https://strowallet.com/checkout/abc123",
    "reference": "STW_12345"
  }
}
```

---

## 📊 Migration Checklist

### Backend:
- [ ] Create `generateCheckoutLink` function
- [ ] Create `checkoutWebhook` function
- [ ] Update webhook URL in StroWallet
- [ ] Test webhook with test payment
- [ ] Deploy all functions
- [ ] Delete `createVirtualAccount` function

### Frontend:
- [ ] Remove virtual account UI
- [ ] Create checkout service
- [ ] Add fund wallet dialog
- [ ] Implement checkout redirect
- [ ] Add payment success screen
- [ ] Update wallet screen
- [ ] Remove virtual account providers
- [ ] Test complete flow

### Database:
- [ ] Create `checkout_transactions` collection
- [ ] Update Firestore rules
- [ ] Keep `wallet_balances` (no changes)
- [ ] Keep `wallet_transactions` (no changes)
- [ ] (Optional) Archive/delete old `virtual_accounts`

### Admin:
- [ ] Update dashboard stats
- [ ] Add checkout reports
- [ ] Remove virtual account section
- [ ] Test admin functions

---

## ⚠️ Breaking Changes

### What Users Will Lose:
- ❌ Virtual account numbers
- ❌ Direct bank transfer to account

### What Users Gain:
- ✅ Multiple payment methods (Card, Bank, USSD)
- ✅ Faster deposits (instant)
- ✅ Better payment UI
- ✅ Payment tracking

---

## 🎯 Expected Outcome

```
User Experience:
  Fund Wallet → Pay via Checkout → Balance Updated → Buy Bills

Technical Flow:
  Flutter App → Cloud Function → StroWallet Checkout → Webhook → Credit Balance

Bill Payments:
  Check Balance → Call StroWallet API → Debit Balance (UNCHANGED)
```

---

## 📅 Estimated Timeline

- **Phase 1 (Backend):** 2-3 hours
- **Phase 2 (Frontend):** 3-4 hours
- **Phase 3 (Admin):** 1-2 hours
- **Phase 4 (Testing):** 2-3 hours

**Total:** 8-12 hours

---

## ✅ Summary

**Changing:**
- Deposit method: Virtual Account → Checkout Payment

**Keeping:**
- Firestore wallet balance system
- Bill payment processing
- Admin dashboard (with updates)
- All existing cloud functions (except createVirtualAccount)

**Result:**
Same user experience, different deposit method, compliant with StroWallet requirements.
