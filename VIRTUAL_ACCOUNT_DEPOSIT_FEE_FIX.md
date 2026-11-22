# Virtual Account Deposit Fee Fix

## Issue
Virtual account deposits (StroWallet) were **NOT** subjected to the admin deposit fee configured in the admin profit settings screen. Only checkout deposits (card/bank payments) had the fee applied.

## Root Cause
The `stroWalletWebhook` function was missing the logic to:
1. Fetch admin deposit fee settings from `admin_settings/default`
2. Calculate and deduct the admin deposit fee
3. Credit only the net amount (after both StroWallet fee and admin fee)
4. Track the admin fee for profit calculations

Meanwhile, the `payscribeVirtualAccountWebhook` and `strowalletCheckoutWebhook` already had this logic implemented.

## Solution
Added admin deposit fee calculation to `stroWalletWebhook.ts` to match the behavior of other deposit webhooks.

## Changes Made

### 1. File: `functions/src/billPayment/stroWalletWebhook.ts`

#### Added: Admin Deposit Fee Configuration Fetch (After Step 6)
```typescript
// Get admin deposit fee configuration
const adminSettingsDoc = await admin
  .firestore()
  .collection('admin_settings')
  .doc('default')
  .get();

const adminSettings = adminSettingsDoc.exists ? adminSettingsDoc.data()! : {};
const depositFeeMode = adminSettings.deposit_fee_mode || 'none';
const depositFeeValue = adminSettings.deposit_fee_value || 0;

let adminDepositFee = 0;
if (depositFeeMode === 'percentage') {
  adminDepositFee = (depositAmount * depositFeeValue) / 100;
} else if (depositFeeMode === 'fixed') {
  adminDepositFee = depositFeeValue;
}

adminDepositFee = Math.round(adminDepositFee * 100) / 100;
const netAmount = depositAmount - adminDepositFee;
```

#### Updated: Wallet Credit Call
- **Before:** Credited `depositAmount` (settled amount after StroWallet fee)
- **After:** Credits `netAmount` (settled amount minus admin fee)
- **Metadata:** Added `admin_deposit_fee`, `strowallet_fee`, and `net_amount` fields

#### Updated: Description
- **Before:** `"Deposit via GTBank - ₦5000 (fee: ₦25)"`
- **After:** `"Deposit via GTBank - ₦5000 (StroWallet fee: ₦25, Admin fee: ₦50)"`

#### Updated: FCM Notification
- Shows `netAmount` to user
- Includes `admin_fee` in notification data

#### Updated: Virtual Account Stats
- Tracks `netAmount` instead of `depositAmount`

### 2. File: `functions/src/admin/getDashboardStats.ts`

#### Updated: Today's Stats Processing
Added profit tracking for virtual account deposits:
```typescript
if (source === 'virtual_account' || source === 'checkout') {
  todayDeposits++;
  todayDepositAmount += txn.amount || 0;
  
  // Add admin deposit fee to profit
  const adminDepositFee = metadata.admin_deposit_fee || 0;
  todayProfit += adminDepositFee;
}
```

#### Updated: All-Time Stats Processing
Same logic applied to total profit calculation.

## Fee Flow Example

### Scenario: User transfers ₦10,000 to virtual account

**Admin Settings:**
- Deposit Fee Mode: `percentage`
- Deposit Fee Value: `1` (1%)

**Fee Breakdown:**
```
User transfers:           ₦10,000
StroWallet fee:          -₦    25  (deducted by StroWallet)
Settled amount:           ₦ 9,975  (amount webhook receives)
Admin deposit fee (1%):  -₦    99.75 (deducted by platform)
Net amount credited:      ₦ 9,875.25 (amount user receives)
```

**Profit:**
- Platform earns: ₦99.75 (admin deposit fee)
- StroWallet earns: ₦25 (their fee)

## Comparison: Deposit Methods

### 1. Virtual Account (StroWallet)
```
User Amount:        ₦10,000
StroWallet Fee:     ₦25 (0.25%)
Settled:            ₦9,975
Admin Fee (1%):     ₦99.75
User Gets:          ₦9,875.25
Platform Profit:    ₦99.75
```

### 2. Checkout Link (StroWallet)
```
User Amount:        ₦10,000
StroWallet Fee:     ₦100 (1%)
Settled:            ₦9,900
Admin Fee (1%):     ₦99
User Gets:          ₦9,801
Platform Profit:    ₦99
```

### 3. Virtual Account (Payscribe)
```
User Amount:        ₦10,000
Payscribe Fee:      ₦0 (free)
Settled:            ₦10,000
Admin Fee (1%):     ₦100
User Gets:          ₦9,900
Platform Profit:    ₦100
```

## Database Schema

### Wallet Transaction Document
```typescript
{
  type: 'credit',
  source: 'virtual_account',
  amount: 9875.25,          // Net amount credited to user
  description: 'Deposit via GTBank - ₦10000 (StroWallet fee: ₦25, Admin fee: ₦99.75)',
  metadata: {
    session_id: 'SESSION_123',
    transaction_amount: 10000,
    strowallet_fee: 25,
    admin_deposit_fee: 99.75,
    settled_amount: 9975,
    net_amount: 9875.25,
    source_bank: 'GTBank',
    source_account: '0123456789',
    // ... other fields
  }
}
```

## Admin Profit Settings

Admins can configure the deposit fee in the Admin Dashboard:

### Fee Modes:
1. **None:** No deposit fee (0%)
2. **Percentage:** e.g., 1% of deposit amount
3. **Fixed:** e.g., ₦100 flat fee per deposit

### Where to Set:
- Admin Dashboard → Settings → Profit Settings
- Configure `deposit_fee_mode` and `deposit_fee_value`

## Impact

### Before Fix:
- ❌ Virtual account deposits had NO admin fee
- ❌ Platform earned nothing from virtual account deposits
- ❌ Inconsistent with checkout deposits

### After Fix:
- ✅ Virtual account deposits have admin fee applied
- ✅ Platform earns profit from all deposit methods
- ✅ Consistent fee application across all deposit methods
- ✅ Admin fee properly tracked in dashboard stats

## User Impact

Users will now see:
1. **Notification:** "₦9,875.25 credited to your wallet" (net amount)
2. **Transaction Description:** Clear breakdown showing both fees
3. **Balance:** Reflects net amount after all fees

This is **transparent** and **consistent** with other deposit methods.

## Testing Checklist

After deploying:

- [ ] Virtual account deposit with 0% admin fee → user gets full settled amount
- [ ] Virtual account deposit with 1% admin fee → user gets 99% of settled amount
- [ ] Virtual account deposit with fixed ₦100 fee → user gets settled amount - ₦100
- [ ] Admin dashboard shows correct profit from virtual account deposits
- [ ] FCM notification shows correct net amount
- [ ] Transaction history shows correct fee breakdown
- [ ] Dashboard stats count virtual account deposits properly
- [ ] Dashboard stats show admin fee as profit

## Deployment

```bash
cd functions
npm run build
firebase deploy --only functions:stroWalletWebhook,functions:getDashboardStats
```

Or deploy all functions:
```bash
firebase deploy --only functions
```

## Rollback Plan

If issues arise, revert by:
1. Restoring previous `stroWalletWebhook.ts` from git
2. Redeploying the function
3. Users will receive full settled amount (old behavior)

## Notes

- This change only affects **NEW** deposits going forward
- Historical deposits remain unchanged
- The admin fee is separate from StroWallet's fee
- StroWallet fee is deducted before the webhook receives the amount
- Admin fee is deducted from the settled amount
- Both fees are clearly shown in transaction descriptions
