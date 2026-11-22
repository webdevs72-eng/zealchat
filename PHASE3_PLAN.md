# Phase 3: Admin Dashboard Updates (Optional)

## Overview
Update admin dashboard to support checkout payment system and remove virtual account management.

## Current Status
- Backend: ✅ Checkout system deployed
- Frontend: ✅ Checkout UI complete
- Admin: ⚠️ Needs updates

---

## Changes Needed

### 1. Remove Virtual Account Management
**Files to Update:**
- Admin dashboard screens
- Virtual account monitoring
- KYC approval screens

### 2. Add Checkout Transaction Monitoring
**New Features:**
- View all checkout transactions
- Filter by status (pending, success, failed)
- Search by user/reference
- Export transaction reports
- View transaction timeline

### 3. Update StroWallet Configuration Screen
**Current:** Manages API keys for virtual accounts
**Update:** Add checkout-specific settings
- Test/Live mode toggle
- Webhook URL display
- Transaction limits configuration

### 4. Update Transaction Monitoring
**Add Checkout Transactions:**
- Merge checkout + bill payment transactions
- Unified transaction view
- Better filtering and search

---

## Analysis

### Admin Files to Check:

1. **Admin Dashboard**
   - `lib/features/admin/screens/admin_dashboard_home_screen.dart`
   - Stats cards (may reference virtual accounts)

2. **StroWallet Config**
   - `lib/features/admin/screens/strowallet_config_screen.dart`
   - API key management

3. **Transaction Monitoring**
   - `lib/features/admin/screens/transaction_monitoring_screen.dart`
   - View all transactions

4. **User Management** (if exists)
   - View user wallet balances
   - View user transaction history

---

## Decision Point

**Question:** Does the admin dashboard currently have:
1. Virtual account management screens?
2. Transaction monitoring?
3. User wallet management?

**If NO:** Phase 3 may not be needed - admin can view data directly in Firestore console

**If YES:** Need to update admin screens to:
- Remove virtual account UI
- Add checkout transaction viewing
- Update statistics/reports

---

## Next Steps

1. ✅ Analyze admin dashboard code
2. Determine if updates are needed
3. If needed: Implement admin updates
4. If not needed: Mark as complete and proceed to testing

---

## Priority: Medium

**Rationale:**
- Admins can use Firestore console for now
- Core functionality (deposits, bill payments) works without admin updates
- Can be done later if needed

**Recommendation:**
- Check existing admin screens first
- If minimal virtual account references, just remove them
- If extensive admin features, consider Phase 3 updates
