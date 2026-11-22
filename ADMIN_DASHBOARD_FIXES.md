# Admin Dashboard Statistics Fixes

## Issues Fixed

### 1. ✅ Refunds Counted as Revenue
**Problem:** Failed purchase refunds were being counted as platform revenue, inflating the revenue numbers.

**Solution:** 
- Removed the logic that counted wallet credits (including refunds) as revenue
- Only deposits (virtual account or checkout) contribute to the deposit amount
- Admin fees from deposits and withdrawals contribute to profit
- Refunds no longer affect revenue or profit calculations

**Changes in `functions/src/admin/getDashboardStats.ts`:**
```typescript
// Before: Refunds counted as revenue
if (source === 'virtual_account' || source === 'checkout') {
  // Deposit logic
} else {
  todayRevenue += txn.amount || 0;  // ❌ Counted refunds as revenue
}

// After: Refunds not counted
if (source === 'virtual_account' || source === 'checkout') {
  // Deposit logic
}
// Do NOT count refunds or other credits as revenue
```

---

### 2. ✅ Total User Wallet Balance Added
**Problem:** There was no way to see the total amount held in all user wallets.

**Solution:**
- Added calculation to sum all user wallet balances from the `wallet` collection
- Added new field `total_wallet_balance` to API response
- Added new UI card on admin dashboard to display total user wallet balance

**Changes:**
1. **Cloud Function** (`functions/src/admin/getDashboardStats.ts`):
   ```typescript
   // Calculate total of all user wallet balances
   const walletsSnapshot = await admin.firestore().collection('wallet').get();
   let totalWalletBalance = 0;
   walletsSnapshot.forEach((doc) => {
     const wallet = doc.data();
     totalWalletBalance += wallet.balance || 0;
   });
   ```

2. **Flutter Model** (`lib/features/admin/models/admin_models.dart`):
   ```dart
   final double totalWalletBalance;
   final double totalWithdrawalAmount;
   ```

3. **Dashboard UI** (`lib/features/admin/screens/admin_dashboard_home_screen.dart`):
   - Added new section "User Wallet Balances"
   - Shows total balance across all users with orange wallet icon
   - Displays: `₦X,XXX,XXX.XX - Sum of all user wallet balances`

---

### 3. ✅ Category Breakdown Always Zero
**Problem:** The category breakdown section (Airtime, Data, Cable TV, Electricity) always showed zero transactions, zero revenue, and zero profit.

**Root Cause:** 
- Cloud function was returning `transactions_by_category` (just counts)
- UI expected `category_breakdown` with structure: `{ count, revenue, profit }`
- Field names didn't match between API and UI

**Solution:**
- Added proper `categoryBreakdown` object to track count, revenue, and profit per category
- Populate it when processing bill payment transactions
- Return it in the API response as `category_breakdown`

**Changes in Cloud Function:**
```typescript
// Added breakdown structure
const categoryBreakdown: Record<string, any> = {
  airtime: { count: 0, revenue: 0, profit: 0 },
  data: { count: 0, revenue: 0, profit: 0 },
  cable_tv: { count: 0, revenue: 0, profit: 0 },
  electricity: { count: 0, revenue: 0, profit: 0 },
};

// Update when processing transactions
if (category === 'airtime') {
  categoryBreakdown.airtime.count++;
  categoryBreakdown.airtime.revenue += txn.amount || 0;
  categoryBreakdown.airtime.profit += txn.profit_earned || 0;
}
// ... similar for data, cable, electricity

// Return in response
return {
  stats: {
    // ...
    category_breakdown: categoryBreakdown,
    // ...
  }
};
```

---

## Deployment

**Cloud Function Deployed:**
```bash
firebase deploy --only functions:getDashboardStats --force
✅ Successfully deployed
```

---

## Testing Checklist

1. **Revenue Accuracy:**
   - [ ] Create a failed transaction and issue refund
   - [ ] Verify refund does NOT increase today's revenue
   - [ ] Verify refund does NOT increase total revenue

2. **Total Wallet Balance:**
   - [ ] Open admin dashboard
   - [ ] Verify "User Wallet Balances" section appears
   - [ ] Verify amount matches sum of all user wallets
   - [ ] Add funds to user wallet and refresh dashboard
   - [ ] Verify total increases correctly

3. **Category Breakdown:**
   - [ ] Purchase airtime, data, cable, or electricity
   - [ ] Refresh admin dashboard
   - [ ] Verify category breakdown shows non-zero counts
   - [ ] Verify revenue matches purchase amount
   - [ ] Verify profit matches admin profit from transaction

---

## Additional Changes

**Model Updates:**
- Added `totalWithdrawals: int`
- Added `totalWithdrawalAmount: double`
- Added `totalWalletBalance: double`

**UI Improvements:**
- New "User Wallet Balances" section with orange theme
- Better visual hierarchy on dashboard
- Clear labeling for all balance metrics

---

## Files Modified

1. `functions/src/admin/getDashboardStats.ts` - Cloud Function logic
2. `lib/features/admin/models/admin_models.dart` - Data model
3. `lib/features/admin/screens/admin_dashboard_home_screen.dart` - UI
4. `lib/features/authentication/services/auth_service.dart` - Account deletion (separate fix)
5. `lib/features/admin/repositories/admin_repository.dart` - Announcement filtering (separate fix)

---

## Notes

- All changes are backward compatible
- Existing data will continue to work correctly
- New fields default to 0 if not present
- Total wallet balance calculated in real-time on each dashboard load
