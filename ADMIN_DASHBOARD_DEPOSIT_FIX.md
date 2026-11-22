# Admin Dashboard Deposit Fix

## Issue
Virtual account deposits (when users transfer money to their dedicated account) were counting as **revenue** but NOT as **deposits** in the admin dashboard statistics.

## Root Cause
The `getDashboardStats` function was only checking `checkout_transactions` collection for deposits. However, virtual account deposits are processed through the `stroWalletWebhook` and stored in `wallet_transactions` with:
- `type: 'credit'`
- `source: 'virtual_account'`

## Solution
Modified `getDashboardStats` to check wallet transactions and identify deposits by their source:

### Deposit Detection Logic
```typescript
if (type === 'credit') {
  // Check if this is a deposit (virtual account or checkout)
  if (source === 'virtual_account' || source === 'checkout') {
    todayDeposits++;
    todayDepositAmount += txn.amount;
  }
}
```

## Changes Made

### File: `functions/src/admin/getDashboardStats.ts`

#### Today's Stats (lines ~100-130)
**Before:**
- Wallet credits counted as generic revenue
- Only `checkout_transactions` counted as deposits

**After:**
- Wallet credits with `source: 'virtual_account'` or `source: 'checkout'` count as deposits
- Other wallet credits (refunds, etc.) still count as revenue

#### All-Time Stats (lines ~180-210)
**Before:**
- Only `checkout_transactions` counted in total deposits

**After:**
- Both `checkout_transactions` AND wallet transactions with `source: 'virtual_account'` or `source: 'checkout'` count in total deposits

## Deposit Sources Now Tracked

1. **Virtual Account Deposits** (`source: 'virtual_account'`)
   - User transfers money to their StroWallet virtual account
   - Processed by `stroWalletWebhook`
   - Stored in `wallet_transactions` collection
   - Amount is net of StroWallet's fee

2. **Checkout Deposits** (`source: 'checkout'`)
   - User pays via checkout link (card/bank)
   - Processed by `strowalletCheckoutWebhook`
   - Stored in both `checkout_transactions` AND `wallet_transactions`
   - Now counted from wallet_transactions to avoid duplication

## Revenue vs Deposits

### Deposits (Money In)
- Virtual account transfers
- Checkout payments (card/bank)
- **Note:** These are user funds, not platform profit

### Revenue (Money Out/Spent)
- Bill payments (airtime, data, cable, electricity)
- Transfer fees
- Deposit fees (from checkout_transactions)

### Profit (Platform Earnings)
- Bill payment margins (`profit_earned` field)
- Transfer admin fees
- Deposit fees (admin fee minus StroWallet fee)

## Testing

After deploying this fix:

1. **Virtual Account Deposit Test:**
   - User transfers ₦5,000 to their virtual account
   - ✅ Should show in "Today's Deposits" count
   - ✅ Should add ₦5,000 to "Today's Deposit Amount"
   - ✅ Should show in "Total Deposits" count
   - ✅ Should add ₦5,000 to "Total Deposit Amount"

2. **Checkout Deposit Test:**
   - User deposits ₦10,000 via checkout link
   - ✅ Should show in "Today's Deposits" count
   - ✅ Should add ₦10,000 to "Today's Deposit Amount"

3. **Revenue Test:**
   - User buys ₦1,000 airtime
   - ✅ Should show in "Today's Revenue"
   - ✅ Should NOT show in "Today's Deposits"

## Deployment

```bash
cd functions
npm run build
firebase deploy --only functions:getDashboardStats
```

## Database Structure Reference

### Virtual Account Deposit Flow
```
1. User transfers ₦5,000 to virtual account
2. StroWallet takes fee (e.g., ₦25)
3. Webhook credits ₦4,975 to user wallet
4. Stored in wallet_transactions:
   {
     type: 'credit',
     source: 'virtual_account',
     amount: 4975,
     metadata: {
       transaction_amount: 5000,
       fee_amount: 25,
       settled_amount: 4975,
       source_bank: 'GTBank',
       ...
     }
   }
```

### Checkout Deposit Flow
```
1. User pays ₦10,000 via checkout
2. Stored in checkout_transactions:
   {
     status: 'success',
     amount: 10000,
     admin_deposit_fee: 150,
     strowallet_fee: 100,
     ...
   }
3. Also stored in wallet_transactions:
   {
     type: 'credit',
     source: 'checkout',
     amount: 10000,
     ...
   }
```

## Impact
- ✅ Virtual account deposits now properly counted in dashboard
- ✅ Deposit statistics are now accurate
- ✅ Revenue remains separate from deposits
- ✅ No impact on user-facing features
- ✅ Historical data will be reflected correctly when stats are recalculated
