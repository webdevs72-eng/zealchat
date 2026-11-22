# Deposit Fee Testing Guide

## What Was Updated

### 1. Admin Side - Profit Settings Screen
**Location:** Admin Dashboard → Profit Settings

**New Section:** "Wallet Deposit Fee"
- **Fee Mode Dropdown:**
  - Percentage (%) - Charges a percentage of deposit amount
  - Fixed Amount (₦) - Charges a flat fee per deposit
  - No Fee - No charges applied

- **Fee Value Input:** Enter the fee amount/percentage

**Examples:**
- `Percentage: 1.5%` → ₦1,000 deposit = ₦15 fee
- `Fixed: ₦50` → Any deposit = ₦50 fee
- `No Fee` → ₦0 fee

### 2. User Side - Fund Wallet Dialog
**Location:** Wallet → Fund Wallet

**New Feature:** Transaction Summary
- Shows live calculation as user types
- Displays:
  - Amount entered
  - Transaction Fee (total of StroWallet + admin fees, shown as one)
  - Net amount user will receive

---

## Testing Steps

### Step 1: Configure Deposit Fee (Admin)

1. **Login as Admin** in your app
2. Go to **Admin Dashboard → Profit Settings**
3. Scroll down to **"Wallet Deposit Fee"** section
4. **Set Fee Mode:**
   - Option A: `Percentage` with value `1.5` (1.5% fee)
   - Option B: `Fixed Amount` with value `50` (₦50 fee)
   - Option C: `No Fee` (no charges)
5. Click **"Save Profit Settings"**
6. Wait for success message

**Verification:** 
- Check Firestore: `admin_settings/default` should have:
  ```json
  {
    "deposit_fee_mode": "percentage",
    "deposit_fee_value": 1.5
  }
  ```

---

### Step 2: Test Fee Display (User)

1. **Login as regular user**
2. Go to **Wallet → Fund Wallet**
3. Enter amount: **₦1,000**
4. **Expected Display:**

**If admin set 1.5% fee:**
```
Transaction Summary
Amount:              ₦1,000.00
Transaction Fee:     -₦15.00
─────────────────────────────
You will receive:    ₦985.00
```

**If admin set ₦50 fixed fee:**
```
Transaction Summary
Amount:              ₦1,000.00
Transaction Fee:     -₦50.00
─────────────────────────────
You will receive:    ₦950.00
```

**If admin set No Fee:**
```
(No transaction summary shown)
```

5. **Try different amounts:**
   - ₦500 (should calculate fee accordingly)
   - ₦5,000 (should calculate fee accordingly)

6. **Try Quick Select buttons** - fee should update instantly

---

### Step 3: Complete Test Payment

1. Click **"Continue to Payment"**
2. Complete payment with test card
3. **After success, verify:**

**Wallet Balance:**
- Should show NET amount (after fees)
- Example: Paid ₦1,000, fee ₦15 → Balance +₦985

**Transaction History:**
- Status should be "Success" (not pending)
- Amount should reflect net amount

**Firestore Check:**
```
wallet_transactions/{id}:
  - amount: 985 (net amount)
  - metadata:
      - original_amount: 1000
      - gross_amount: 1000
      - strowallet_fee: 0 (or actual fee)
      - admin_deposit_fee: 15
```

---

## Common Issues & Fixes

### Issue 1: Fee not showing in dialog
**Cause:** Admin settings not saved or app not reloaded
**Fix:** 
1. Check Firestore `admin_settings/default` has the fields
2. Close and reopen the fund wallet dialog
3. Check browser console for errors

### Issue 2: Wrong fee calculation
**Cause:** Fee mode mismatch
**Fix:**
1. Verify `deposit_fee_mode` is "percentage" or "fixed"
2. Verify `deposit_fee_value` is a number
3. Reload the dialog

### Issue 3: Transaction marked as pending
**Cause:** Old payment before webhook fix
**Fix:** Make a NEW payment with current code

---

## Expected Fee Behavior

### Percentage Mode (1.5%)
| Deposit Amount | Fee    | User Receives |
|---------------|--------|---------------|
| ₦100          | ₦1.50  | ₦98.50        |
| ₦500          | ₦7.50  | ₦492.50       |
| ₦1,000        | ₦15.00 | ₦985.00       |
| ₦5,000        | ₦75.00 | ₦4,925.00     |
| ₦10,000       | ₦150.00| ₦9,850.00     |

### Fixed Mode (₦50)
| Deposit Amount | Fee     | User Receives |
|---------------|---------|---------------|
| ₦100          | ₦50.00  | ₦50.00        |
| ₦500          | ₦50.00  | ₦450.00       |
| ₦1,000        | ₦50.00  | ₦950.00       |
| ₦5,000        | ₦50.00  | ₦4,950.00     |
| ₦10,000       | ₦50.00  | ₦9,950.00     |

---

## Files Modified

1. `lib/features/admin/screens/profit_settings_screen.dart`
   - Added deposit fee configuration UI
   - Saves to Firestore admin_settings/default

2. `lib/features/wallet/widgets/fund_wallet_dialog.dart`
   - Loads fee config on init
   - Shows transaction summary with fee breakdown
   - Real-time calculation

3. `functions/src/checkout/strowalletCheckoutWebhook.ts`
   - Calculates combined fees (StroWallet + admin)
   - Credits net amount to wallet

4. `functions/src/helpers/checkoutHelpers.ts`
   - Stores strowallet_reference at top level
   - Updates by strowallet_reference field

---

## Next Steps

After successful testing:
1. ✅ Verify admin can set deposit fees
2. ✅ Verify users see fee breakdown
3. ✅ Verify correct amount credited after payment
4. 🚀 Deploy to production (if needed)

## Questions?

- **Who sees the fee breakdown?** All users when funding wallet
- **Can admin change fees anytime?** Yes, via Profit Settings screen
- **Do old payments get affected?** No, only new payments
- **Can we have no fees?** Yes, set mode to "No Fee"
