# Old Bill Payment System - Deletion Inventory

## Purpose
This document tracks all files from the OLD bill payment system that will be DELETED and replaced with the new architecture.

---

## BACKEND FILES TO DELETE

### A. functions/src/billPayment/ (21 files)
✅ All files in this directory will be DELETED:

1. ❌ `convertAirtimeToCash.ts` - Special feature (airtime to cash)
2. ❌ `createVirtualAccount.ts` - Virtual account creation
3. ❌ `fetchCableTVPlans.ts` - Cable TV plans fetcher
4. ❌ `fetchDataPlans.ts` - Data plans fetcher
5. ❌ `fetchDataPlans_Payscribe_BACKUP.ts` - Backup file
6. ❌ `fundBettingWallet.ts` - Betting wallet funding
7. ❌ `getBillProducts.ts` - Generic products fetcher
8. ❌ `getWalletBalance.ts` - Wallet balance checker
9. ❌ `printRechargePins.ts` - Recharge PIN printer
10. ❌ `purchaseAirtime.ts` - **OLD** Airtime purchase (hardcoded VTU.ng)
11. ❌ `purchaseCableTV.ts` - **OLD** Cable TV purchase
12. ❌ `purchaseData.ts` - **OLD** Data purchase
13. ❌ `purchaseData_Payscribe_BACKUP.ts` - Backup file
14. ❌ `purchaseElectricity.ts` - **OLD** Electricity purchase
15. ❌ `purchaseElectricity_Payscribe_BACKUP.ts` - Backup file
16. ❌ `stroWalletWebhook.ts` - StroWallet webhook handler
17. ❌ `syncBillCategories.ts` - Bill categories sync
18. ❌ `validateBillCustomer.ts` - Customer validation
19. ❌ `validateCableSmartcard.ts` - Smartcard validation
20. ❌ `validateElectricityMeter.ts` - Meter validation
21. ❌ `verifyPendingTransactions.ts` - Pending transaction verifier

### B. backend/src/billPayment/ (18 files)
✅ All files in this directory will be DELETED:

1. ❌ `convertAirtimeToCash.ts`
2. ❌ `createVirtualAccount.ts`
3. ❌ `fetchCableTVPlans.ts`
4. ❌ `fetchDataPlans.ts`
5. ❌ `fundBettingWallet.ts`
6. ❌ `getBillProducts.ts`
7. ❌ `getWalletBalance.ts`
8. ❌ `printRechargePins.ts`
9. ❌ `purchaseAirtime.ts`
10. ❌ `purchaseCableTV.ts`
11. ❌ `purchaseData.ts`
12. ❌ `purchaseElectricity.ts`
13. ❌ `stroWalletWebhook.ts`
14. ❌ `syncBillCategories.ts`
15. ❌ `validateBillCustomer.ts`
16. ❌ `validateCableSmartcard.ts`
17. ❌ `validateElectricityMeter.ts`
18. ❌ `verifyPendingTransactions.ts`

### C. functions/src/helpers/ - Bill Payment Related (Will be DELETED)

API Client helpers (hardcoded to specific providers):
1. ❌ `vtuNgClient.ts` - VTU.ng API client (hardcoded, will be replaced)
2. ❌ `payscribeClient.ts` - Payscribe API client (hardcoded, will be replaced)
3. ❌ `payscribeSDK.ts` - Payscribe SDK wrapper (hardcoded, will be replaced)
4. ❌ `stroWalletClient.ts` - StroWallet client (may keep if needed)

Bill payment specific helpers:
5. ❌ `transactionHelpers.ts` - Transaction helpers (will be recreated)
6. ❌ `unsupportedResponseLogger.ts` - Response logger (will be recreated)
7. ❌ `rechargePinsPdfGenerator.ts` - PDF generator (optional feature)

**KEEP** (not bill payment specific):
- ✅ `adminAlerts.ts` - Admin alerts (generic)
- ✅ `adminHelper.ts` - Admin helpers (generic)
- ✅ `adminNotificationHelper.ts` - Admin notifications (generic)
- ✅ `apiLogger.ts` - API logger (generic)
- ✅ `checkoutHelpers.ts` - Checkout helpers (different feature)
- ✅ `databaseHelpers.ts` - Database helpers (generic)
- ✅ `pinHelper.ts` - PIN helpers (generic)
- ✅ `tempErrorLogger.ts` - Error logger (generic)
- ✅ `webhookVerification.ts` - Webhook verification (generic)
- ✅ `zealpointHelper.ts` - ZealPoints helpers (generic)

### D. backend/src/helpers/ - Bill Payment Related (Will be DELETED)

Same as above:
1. ❌ `vtuNgClient.ts`
2. ❌ `payscribeClient.ts`
3. ❌ `payscribeSDK.ts`
4. ❌ `stroWalletClient.ts`
5. ❌ `transactionHelpers.ts`
6. ❌ `unsupportedResponseLogger.ts`
7. ❌ `rechargePinsPdfGenerator.ts`
8. ❌ `expressAdapter.ts` (backend specific)

---

## TOTAL BACKEND FILES TO DELETE: ~53 files

**Directories to be completely cleared:**
- `functions/src/billPayment/` - DELETE ALL (21 files)
- `backend/src/billPayment/` - DELETE ALL (18 files)

**Helper files to be deleted:**
- 7 files from `functions/src/helpers/`
- 8 files from `backend/src/helpers/`

---

## FRONTEND FILES TO DELETE

### A. lib/features/bill_payments/constants/ (4 files)
⚠️ **EVALUATE** - Some may be reusable:

1. ⚠️ `bill_types.dart` - Bill type enums (may keep structure, update logic)
2. ⚠️ `collections.dart` - Firestore collection names (may keep)
3. ⚠️ `providers.dart` - Network/provider lists (may keep structure)
4. ⚠️ `transaction_status.dart` - Transaction status enum (may keep)

**Decision:** Keep structure, verify compatibility with new system

### B. lib/features/bill_payments/models/ (6 files)
❌ **DELETE ALL** - Will recreate with new architecture:

1. ❌ `bill_models.dart` - Old bill models
2. ❌ `bill_payment_models.dart` - Old payment models
3. ❌ `carousel_ad.dart` - Promotional carousel (optional feature)
4. ❌ `carousel_ad.g.dart` - Generated carousel code
5. ❌ `payment_api_config.dart` - Old API config model (will recreate)
6. ❌ `purchase_result.dart` - Old purchase result model

### C. lib/features/bill_payments/providers/ (4 files)
❌ **DELETE ALL** - Will recreate with new state management:

1. ❌ `bill_payment_provider.dart` - Old state management
2. ❌ `bill_providers.dart` - Old provider state
3. ❌ `carousel_provider.dart` - Carousel state (optional)
4. ❌ `payment_api_provider.dart` - Old API provider state

### D. lib/features/bill_payments/repositories/ (2 files)
❌ **DELETE ALL** - Will recreate with new data layer:

1. ❌ `bill_payment_repository.dart` - Old repository
2. ❌ `bill_repository.dart` - Old bill data repository

### E. lib/features/bill_payments/screens/ (11 files)
❌ **DELETE ALL** - Will recreate screens with same UI/UX but new logic:

1. ❌ `betting_payment_summary_screen.dart` - Betting summary
2. ❌ `bill_categories_screen.dart` - Categories screen
3. ❌ `bill_detail_screens.dart` - **MEGA FILE** with all bill screens
4. ❌ `bill_payments_screen.dart` - Main hub screen
5. ❌ `bill_payment_screen_v2.dart` - Old v2 attempt (deprecated)
6. ❌ `cable_tv_purchase_screen.dart` - **DEPRECATED** standalone cable screen
7. ❌ `data_purchase_screen.dart` - **DEPRECATED** standalone data screen
8. ❌ `electricity_purchase_screen.dart` - **DEPRECATED** standalone electricity screen
9. ❌ `purchase_summary_screen.dart` - Purchase summary
10. ❌ `transaction_history_screen.dart` - Transaction history
11. ❌ `transaction_receipt_screen.dart` - Receipt screen

### F. lib/features/bill_payments/services/ (4 files)
❌ **DELETE ALL** - Will recreate services with new backend integration:

1. ❌ `bill_payment_service.dart` - Main service (calls old cloud functions)
2. ❌ `bill_payment_service_v2.dart` - Old v2 service (deprecated)
3. ❌ `carousel_service.dart` - Carousel service (optional)
4. ❌ `strowallet_service.dart` - StroWallet service (may need to evaluate)

### G. lib/features/bill_payments/utils/ (1 file)
⚠️ **EVALUATE** - May be reusable:

1. ⚠️ `error_formatter.dart` - Error formatting utility (may keep)

### H. lib/features/bill_payments/widgets/ (2 files)
⚠️ **EVALUATE** - May be reusable:

1. ⚠️ `carousel_ads_widget.dart` - Carousel widget (optional, delete if not needed)
2. ⚠️ `pin_bottom_sheet.dart` - PIN entry widget (may keep if reusable)

---

## FRONTEND DELETION SUMMARY

**Total Files:** 34 files

**To DELETE:** ~28 files
- models/ - 6 files
- providers/ - 4 files  
- repositories/ - 2 files
- screens/ - 11 files
- services/ - 4 files
- widgets/ - 1 file (carousel_ads_widget.dart)

**To EVALUATE (may keep):** ~6 files
- constants/ - 4 files (keep structure, verify compatibility)
- utils/ - 1 file (error_formatter.dart)
- widgets/ - 1 file (pin_bottom_sheet.dart)

---

## COMBINED DELETION TOTAL

- **Backend:** ~53 files
- **Frontend:** ~28 files
- **TOTAL:** ~81 files to delete

---

---

## DELETION STRATEGY

### Step 1: Backup (Already done - git repository)
All code is in git, so we can recover if needed.

### Step 2: Delete directories entirely
```bash
# Backend - Firebase Functions
rm -rf functions/src/billPayment/

# Backend - Alternative backend folder
rm -rf backend/src/billPayment/
```

### Step 3: Delete specific helper files
Delete the 7-8 bill-payment-specific helper files from each helpers directory.

### Step 4: Verify no imports remain
Search for broken imports after deletion.

---

## NEW FILES TO CREATE (Next Phases)

Based on `BILL_PAYMENT_SYSTEM_ARCHITECTURE.md`:

### New Backend Structure:
```
functions/src/
├── billPayment/
│   ├── providers/
│   │   ├── IBillPaymentProvider.ts (interface)
│   │   ├── VTPassProvider.ts
│   │   ├── ClubkonnectProvider.ts
│   │   └── VTUNgProvider.ts
│   ├── processBillPayment.ts (unified function)
│   ├── validateCustomer.ts (unified validation)
│   └── fetchProducts.ts (unified fetch)
├── helpers/
│   ├── apiConfigHelper.ts (NEW - fetches active provider)
│   ├── providerFactory.ts (NEW - creates provider instances)
│   ├── transactionHelper.ts (NEW - recreated)
│   └── webhookHandler.ts (NEW - generic)
```

---

## Status: PHASE 2 COMPLETE ✅

**Summary:**
- Backend: 53 files to delete
- Frontend: 28 files to delete (6 files to evaluate/keep)
- Total: 81 files to completely remove

**Next:** PHASE 3 - Backup current UI/UX component specs before deletion

