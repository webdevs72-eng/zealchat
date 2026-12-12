# 📋 ZealChat Bill Payment System - Complete Architecture

## 🎯 Overview

This document provides a **complete map** of the ZealChat bill payment system. It covers every file, its purpose, dependencies, and whether it's safe to delete. This is your guide to understanding the entire system from frontend to backend.

---

## 📊 System Architecture Diagram

```
┌─────────────────────────────────────────────────────────────────┐
│                         USER INTERFACE                           │
│  (Flutter App - lib/features/bill_payments/screens/)            │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                    SERVICES & PROVIDERS                          │
│  (lib/features/bill_payments/services/ & providers/)            │
└──────────────────────────┬──────────────────────────────────────┘
                           │
                           ▼
┌─────────────────────────────────────────────────────────────────┐
│                    CLOUD FUNCTIONS (Backend)                     │
│  (functions/src/billPayment/)                                   │
└──────────────────────────┬──────────────────────────────────────┘
                           │
           ┌───────────────┼───────────────┐
           ▼               ▼               ▼
    ┌──────────┐    ┌──────────┐    ┌──────────┐
    │Payscribe │    │  VTung   │    │StroWallet│
    │   API    │    │   API    │    │   API    │
    └──────────┘    └──────────┘    └──────────┘
           │               │               │
           └───────────────┴───────────────┘
                           │
                           ▼
                    ┌──────────────┐
                    │  Firestore   │
                    │  Database    │
                    └──────────────┘
```

---

## 🗂️ File Structure & Status

### Legend:
- 🟢 **CRITICAL** - DO NOT DELETE (Core functionality)
- 🟡 **IMPORTANT** - Keep unless refactoring (Active use)
- 🟠 **LEGACY** - Old version, can be removed after migration
- 🔵 **NEW** - Recently added for new functionality
- ⚪ **OPTIONAL** - Nice to have, safe to remove
- 🔴 **DEPRECATED** - No longer used, safe to delete

---

## 📱 FRONTEND (Flutter App)

### A. Core Models (`lib/features/bill_payments/models/`)

| File | Status | Purpose | Dependencies | Safe to Delete? |
|------|--------|---------|--------------|-----------------|
| `bill_payment_models.dart` | 🟢 CRITICAL | Main models for all bill types (MobileNetwork, CableProvider, Disco, etc.) | Used by all bill screens | ❌ NO |
| `bill_models.dart` | 🟡 IMPORTANT | Bill-specific models and enums | Used by services | ❌ NO |
| `payment_api_config.dart` | 🔵 NEW | Dynamic API configuration (Payscribe/VTung selection) | Admin API settings | ❌ NO |
| `purchase_result.dart` | 🟡 IMPORTANT | Standardized result model for purchases | Used by services | ❌ NO |
| `carousel_ad.dart` | ⚪ OPTIONAL | Bill payment promotions carousel | UI only | ✅ YES (if not using ads) |
| `carousel_ad.g.dart` | ⚪ OPTIONAL | Generated code for carousel | Depends on carousel_ad.dart | ✅ YES (if not using ads) |

**What they do:**
- Define data structures for bill payments
- Provide type safety across the app
- Handle serialization to/from Firestore

**Dependencies:**
```dart
// Most screens depend on:
import '../models/bill_payment_models.dart';

// Services depend on:
import '../models/purchase_result.dart';
```

---

### B. Services (`lib/features/bill_payments/services/`)

| File | Status | Purpose | Dependencies | Safe to Delete? |
|------|--------|---------|--------------|-----------------|
| `bill_payment_service.dart` | 🟢 CRITICAL | Main service calling Cloud Functions (purchaseAirtime, purchaseData, etc.) | All bill screens | ❌ NO |
| `bill_payment_service_v2.dart` | 🟠 LEGACY | Old version of bill service | May be in transition | ⚠️ Check usage first |
| `strowallet_service.dart` | 🟡 IMPORTANT | Virtual account & wallet operations | Wallet features | ❌ NO (if using virtual accounts) |
| `carousel_service.dart` | ⚪ OPTIONAL | Manages promotional ads | Carousel widget | ✅ YES (if not using ads) |

**Key Methods in `bill_payment_service.dart`:**
```dart
Future<BillPaymentResult> purchaseAirtime({...})    // Calls Cloud Function
Future<BillPaymentResult> purchaseData({...})       // Calls Cloud Function
Future<BillPaymentResult> purchaseElectricity({...}) // Calls Cloud Function
Future<BillPaymentResult> purchaseCableTV({...})    // Calls Cloud Function
Future<BillPaymentResult> fundBettingWallet({...})  // Calls Cloud Function
```

**What they do:**
- Call Firebase Cloud Functions
- Handle errors and format responses
- Manage ZealPoints integration
- Validate inputs before submission

---

### C. Providers (Riverpod State Management) (`lib/features/bill_payments/providers/`)

| File | Status | Purpose | Dependencies | Safe to Delete? |
|------|--------|---------|--------------|-----------------|
| `bill_payment_provider.dart` | 🟡 IMPORTANT | State management for bill payments | Screens | ❌ NO |
| `bill_providers.dart` | 🟡 IMPORTANT | Providers for bill data (networks, plans, etc.) | Screens | ❌ NO |
| `payment_api_provider.dart` | 🔵 NEW | Manages active API config (Payscribe/VTung) | Admin & services | ❌ NO |
| `carousel_provider.dart` | ⚪ OPTIONAL | State for promotional carousel | Carousel widget | ✅ YES (if not using ads) |

**What they do:**
- Provide reactive state to UI
- Cache data (providers, plans, etc.)
- Manage loading states
- Expose API configuration to app

**Example Usage:**
```dart
// In screens:
final apiConfig = ref.watch(activePaymentApiConfigProvider);
final networks = ref.watch(mobileNetworksProvider);
```

---

### D. Screens (`lib/features/bill_payments/screens/`)

| File | Status | Purpose | Used For | Safe to Delete? |
|------|--------|---------|----------|-----------------|
| `bill_payments_screen.dart` | 🟢 CRITICAL | Main hub - shows all bill categories | Home navigation | ❌ NO |
| `bill_detail_screens.dart` | 🟢 CRITICAL | Contains ALL individual bill screens (Airtime, Data, Cable, Electricity, Betting) | Main bill flows | ❌ NO |
| `purchase_summary_screen.dart` | 🟢 CRITICAL | Review screen before payment | All bill types | ❌ NO |
| `betting_payment_summary_screen.dart` | 🟡 IMPORTANT | Specific summary for betting | Betting only | ⚠️ Keep for betting |
| `transaction_receipt_screen.dart` | 🟢 CRITICAL | Shows receipt after payment | All bill types | ❌ NO |
| `transaction_history_screen.dart` | 🟡 IMPORTANT | Shows past bill payments | User history | ❌ NO |
| `bill_categories_screen.dart` | 🟡 IMPORTANT | Alternative bill selection UI | Optional navigation | ⚠️ Check if used |
| `bill_payment_screen_v2.dart` | 🟠 LEGACY | Old unified screen attempt | Replaced by bill_detail_screens | ✅ YES (after migration) |
| `cable_tv_purchase_screen.dart` | 🔴 DEPRECATED | Old standalone Cable TV screen | Replaced by bill_detail_screens | ✅ YES |
| `data_purchase_screen.dart` | 🔴 DEPRECATED | Old standalone Data screen | Replaced by bill_detail_screens | ✅ YES |
| `electricity_purchase_screen.dart` | 🔴 DEPRECATED | Old standalone Electricity screen | Replaced by bill_detail_screens | ✅ YES |

**Current Screen Flow:**
```
bill_payments_screen.dart (Hub)
    ↓
bill_detail_screens.dart (Choose type: Airtime/Data/Cable/etc.)
    ↓
purchase_summary_screen.dart (Review)
    ↓
[PIN Entry - handled by pin feature]
    ↓
transaction_receipt_screen.dart (Receipt)
```

**🚨 IMPORTANT:** `bill_detail_screens.dart` is a **MEGA FILE** containing:
- `AirtimeDetailScreen`
- `DataDetailScreen`
- `CableTVDetailScreen`
- `ElectricityDetailScreen`
- `BettingDetailScreen`

Do NOT delete this file - it's the core of bill payments!

---

### E. Repositories (`lib/features/bill_payments/repositories/`)

| File | Status | Purpose | Dependencies | Safe to Delete? |
|------|--------|---------|--------------|-----------------|
| `bill_payment_repository.dart` | 🟡 IMPORTANT | Data layer for bill transactions | Services | ❌ NO |
| `bill_repository.dart` | 🟡 IMPORTANT | Fetches bill products & providers | Screens | ❌ NO |

**What they do:**
- Abstract Firestore operations
- Provide clean interfaces for data access
- Cache frequently used data

---

### F. Constants (`lib/features/bill_payments/constants/`)

| File | Status | Purpose | Used By | Safe to Delete? |
|------|--------|---------|---------|-----------------|
| `bill_types.dart` | 🟢 CRITICAL | Enum of bill types (Airtime, Data, etc.) | Everything | ❌ NO |
| `providers.dart` | 🟢 CRITICAL | List of networks, discos, cable providers | Screens, services | ❌ NO |
| `transaction_status.dart` | 🟢 CRITICAL | Transaction status enum | All transactions | ❌ NO |
| `collections.dart` | 🟡 IMPORTANT | Firestore collection names | Repositories | ❌ NO |

**What they contain:**
```dart
// bill_types.dart
enum BillType { airtime, data, cable, electricity, betting }

// providers.dart
const List<MobileNetwork> mobileNetworks = [MTN, Glo, Airtel, 9Mobile];
const List<DiscoProvider> discoProviders = [IKEDC, EKEDC, ...];

// transaction_status.dart
enum TransactionStatus { pending, processing, completed, failed }
```

---

### G. Widgets (`lib/features/bill_payments/widgets/`)

| File | Status | Purpose | Used By | Safe to Delete? |
|------|--------|---------|---------|-----------------|
| `pin_bottom_sheet.dart` | 🟡 IMPORTANT | PIN entry dialog for payments | Purchase flows | ⚠️ Check if using unified PIN screen |
| `carousel_ads_widget.dart` | ⚪ OPTIONAL | Promotional ads display | Bill screens | ✅ YES (if not using ads) |

---

### H. Utils (`lib/features/bill_payments/utils/`)

| File | Status | Purpose | Used By | Safe to Delete? |
|------|--------|---------|---------|-----------------|
| `error_formatter.dart` | 🟡 IMPORTANT | Formats error messages for users | Services | ❌ NO |

---

## 🔥 BACKEND (Firebase Cloud Functions)

### Location: `functions/src/billPayment/`

| File | Status | Purpose | Called By | Safe to Delete? |
|------|--------|---------|-----------|-----------------|
| **PURCHASE FUNCTIONS** | | | | |
| `purchaseAirtime.ts` | 🟢 CRITICAL | Processes airtime purchase | Frontend service | ❌ NO |
| `purchaseData.ts` | 🟢 CRITICAL | Processes data purchase | Frontend service | ❌ NO |
| `purchaseCableTV.ts` | 🟢 CRITICAL | Processes cable TV subscription | Frontend service | ❌ NO |
| `purchaseElectricity.ts` | 🟢 CRITICAL | Processes electricity purchase | Frontend service | ❌ NO |
| `fundBettingWallet.ts` | 🟡 IMPORTANT | Funds betting account | Frontend service | ⚠️ Keep if using betting |
| **VALIDATION FUNCTIONS** | | | | |
| `validateBillCustomer.ts` | 🟡 IMPORTANT | Validates customer details | Purchase functions | ❌ NO |
| `validateCableSmartcard.ts` | 🟡 IMPORTANT | Validates smartcard & gets customer name | Cable purchase | ❌ NO |
| `validateElectricityMeter.ts` | 🟡 IMPORTANT | Validates meter & gets customer name | Electricity purchase | ❌ NO |
| **DATA FETCHING FUNCTIONS** | | | | |
| `fetchDataPlans.ts` | 🟢 CRITICAL | Fetches data plans from API | Data screens | ❌ NO |
| `fetchCableTVPlans.ts` | 🟢 CRITICAL | Fetches cable packages | Cable screens | ❌ NO |
| `getBillProducts.ts` | 🟡 IMPORTANT | Generic product fetcher | Various screens | ❌ NO |
| **WALLET FUNCTIONS** | | | | |
| `getWalletBalance.ts` | 🟢 CRITICAL | Gets user wallet balance | All purchases | ❌ NO |
| `createVirtualAccount.ts` | 🟡 IMPORTANT | Creates StroWallet virtual account | Wallet feature | ⚠️ Keep if using virtual accounts |
| **WEBHOOK FUNCTIONS** | | | | |
| `stroWalletWebhook.ts` | 🟡 IMPORTANT | Handles virtual account funding notifications | Auto-triggered | ⚠️ Keep if using virtual accounts |
| **MAINTENANCE FUNCTIONS** | | | | |
| `verifyPendingTransactions.ts` | 🟡 IMPORTANT | Checks status of pending transactions | Scheduled/manual | ❌ NO |
| `syncBillCategories.ts` | ⚪ OPTIONAL | Syncs bill categories to Firestore | Admin maintenance | ✅ YES (if not used) |
| **SPECIAL FEATURES** | | | | |
| `convertAirtimeToCash.ts` | ⚪ OPTIONAL | Converts airtime to cash | Special feature | ✅ YES (if not offering) |
| `printRechargePins.ts` | ⚪ OPTIONAL | Generates recharge PINs | Special feature | ✅ YES (if not offering) |
| **BACKUP FILES** | | | | |
| `fetchDataPlans_Payscribe_BACKUP.ts` | 🔴 DEPRECATED | Old backup | None | ✅ YES |
| `purchaseData_Payscribe_BACKUP.ts` | 🔴 DEPRECATED | Old backup | None | ✅ YES |
| `purchaseElectricity_Payscribe_BACKUP.ts` | 🔴 DEPRECATED | Old backup | None | ✅ YES |

---

### Cloud Function Flow Diagrams

#### Purchase Flow (Example: Airtime)
```
User clicks "Pay Now" on Frontend
            ↓
Frontend calls: purchaseAirtime Cloud Function
            ↓
Cloud Function:
  1. Validates user PIN
  2. Checks wallet balance
  3. Deducts amount from wallet (Firestore transaction)
  4. Calls Payscribe/VTung API
  5. Records transaction in Firestore
  6. Awards ZealPoints
  7. Sends notification
            ↓
Returns success/failure to Frontend
            ↓
Frontend shows receipt or error
```

#### Validation Flow (Example: Electricity)
```
User enters meter number
            ↓
Frontend calls: validateElectricityMeter Cloud Function
            ↓
Cloud Function:
  1. Calls Payscribe/VTung API
  2. Validates meter exists
  3. Fetches customer name
  4. Returns customer details
            ↓
Frontend displays: "John Doe - Prepaid Meter"
            ↓
User proceeds to purchase
```

---

## 🔧 NEW DYNAMIC API SYSTEM (Recent Addition)

### Purpose:
Allow admin to switch between payment providers (Payscribe, VTung) without code changes.

### Files:

| File | Status | Purpose |
|------|--------|---------|
| **FRONTEND** | | |
| `lib/features/bill_payments/models/payment_api_config.dart` | 🔵 NEW | Model & service for API configuration |
| `lib/features/bill_payments/providers/payment_api_provider.dart` | 🔵 NEW | Riverpod providers for API config |
| `lib/features/admin/screens/admin_api_settings_screen.dart` | 🔵 NEW | UI for admin to configure APIs |
| **BACKEND** | | |
| `functions/src/billPayment/apiConfigHelper.ts` | 🔵 TO BE CREATED | Helper to fetch active API config from Firestore |

### Firestore Collection:
```
payment_api_config/
  ├── payscribe/
  │   ├── provider: "payscribe"
  │   ├── is_active: true
  │   ├── is_enabled: true
  │   ├── environment: "sandbox"
  │   ├── api_key: "sk_..."
  │   ├── secret_key: "..."
  │   ├── sandbox_base_url: "https://sandbox.payscribe.ng/api/v1"
  │   └── production_base_url: "https://api.payscribe.ng/api/v1"
  └── vtung/
      ├── provider: "vtung"
      ├── is_active: false
      └── ...
```

### How It Works:
1. Admin goes to Admin Dashboard → API Settings
2. Selects active provider (Payscribe or VTung)
3. Enters API keys for chosen provider
4. Toggles sandbox/production environment
5. Tests connection
6. Saves configuration to Firestore
7. All Cloud Functions automatically use the active API config

---

## 🗄️ Firestore Collections

| Collection | Purpose | Critical? |
|------------|---------|-----------|
| `bill_payment_transactions` | Stores all bill payment transactions | 🟢 YES |
| `wallet_balances` | User wallet balances | 🟢 YES |
| `wallet_transactions` | Wallet transaction history | 🟢 YES |
| `bill_payment_beneficiaries` | Saved recipients | 🟡 NO (nice to have) |
| `payment_api_config` | Dynamic API configuration | 🔵 NEW - YES |
| `zealpoint_transactions` | ZealPoints awards/redemptions | 🟡 NO (if not using ZealPoints) |
| `carousel_ads` | Bill payment promotions | ⚪ NO (optional feature) |

---

## 🔄 Data Flow: Complete Purchase Journey

### 1. User Enters Details
```
User: Opens Airtime Screen
App: Loads mobileNetworks from constants/providers.dart
App: Shows form (phone number, amount, network)
```

### 2. Validation
```
User: Enters phone & clicks Continue
App: Validates format locally
App: Navigates to purchase_summary_screen.dart
```

### 3. Summary & Confirmation
```
App: Fetches wallet balance (getWalletBalance Cloud Function)
App: Calculates charges (using profit settings from Firestore)
App: Shows ZealPoints to earn
User: Reviews and clicks "Pay Now"
App: Shows PIN bottom sheet
```

### 4. Payment Processing
```
User: Enters PIN
App: Calls bill_payment_service.purchaseAirtime()
  ↓
Service: Calls purchaseAirtime Cloud Function with:
  - phone, amount, network, pin, zealpoints_to_use
  ↓
Cloud Function:
  1. Verifies PIN against users/{uid}/pin_hash
  2. Reads active API config from payment_api_config collection
  3. Checks wallet balance from wallet_balances/{uid}
  4. Starts Firestore transaction:
     a. Deducts from wallet_balances/{uid}
     b. Creates wallet_transactions document
     c. Creates bill_payment_transactions document (status: pending)
  5. Calls Payscribe/VTung API with active config
  6. Updates transaction status (completed or failed)
  7. Awards ZealPoints if successful
  8. Sends FCM notification
  ↓
Cloud Function: Returns { success, transaction_id, reference }
  ↓
Service: Returns BillPaymentResult to screen
  ↓
App: Navigates to transaction_receipt_screen.dart
```

### 5. Receipt Display
```
App: Fetches transaction from bill_payment_transactions/{reference}
App: Shows receipt with:
  - Status badge (success/failed)
  - Transaction details
  - Customer info
  - Amount breakdown
  - Share button
  - Download button
```

---

## 🚨 CRITICAL DEPENDENCIES

### DO NOT DELETE These Files Unless You Know What You're Doing:

#### Frontend (Flutter):
1. `lib/features/bill_payments/models/bill_payment_models.dart` - Used by EVERYTHING
2. `lib/features/bill_payments/services/bill_payment_service.dart` - Main service
3. `lib/features/bill_payments/screens/bill_detail_screens.dart` - ALL bill screens in one file
4. `lib/features/bill_payments/screens/purchase_summary_screen.dart` - Review screen
5. `lib/features/bill_payments/screens/transaction_receipt_screen.dart` - Receipt screen
6. `lib/features/bill_payments/constants/providers.dart` - Network/provider lists
7. `lib/features/bill_payments/constants/bill_types.dart` - Bill type enum
8. `lib/features/bill_payments/models/payment_api_config.dart` - Dynamic API config

#### Backend (Cloud Functions):
1. `functions/src/billPayment/purchaseAirtime.ts` - Airtime purchase
2. `functions/src/billPayment/purchaseData.ts` - Data purchase
3. `functions/src/billPayment/purchaseCableTV.ts` - Cable TV purchase
4. `functions/src/billPayment/purchaseElectricity.ts` - Electricity purchase
5. `functions/src/billPayment/getWalletBalance.ts` - Balance checks
6. `functions/src/billPayment/validateElectricityMeter.ts` - Meter validation
7. `functions/src/billPayment/validateCableSmartcard.ts` - Smartcard validation

---

## ✅ SAFE TO DELETE (After Verification)

### Frontend:
- ❌ `lib/features/bill_payments/screens/cable_tv_purchase_screen.dart` (replaced by bill_detail_screens.dart)
- ❌ `lib/features/bill_payments/screens/data_purchase_screen.dart` (replaced by bill_detail_screens.dart)
- ❌ `lib/features/bill_payments/screens/electricity_purchase_screen.dart` (replaced by bill_detail_screens.dart)
- ❌ `lib/features/bill_payments/screens/bill_payment_screen_v2.dart` (old attempt at unified screen)
- ⚠️ `lib/features/bill_payments/models/carousel_ad.dart` (if not using ads)
- ⚠️ `lib/features/bill_payments/services/carousel_service.dart` (if not using ads)
- ⚠️ `lib/features/bill_payments/widgets/carousel_ads_widget.dart` (if not using ads)

### Backend:
- ❌ `functions/src/billPayment/fetchDataPlans_Payscribe_BACKUP.ts` (backup file)
- ❌ `functions/src/billPayment/purchaseData_Payscribe_BACKUP.ts` (backup file)
- ❌ `functions/src/billPayment/purchaseElectricity_Payscribe_BACKUP.ts` (backup file)
- ⚠️ `functions/src/billPayment/convertAirtimeToCash.ts` (if not offering this feature)
- ⚠️ `functions/src/billPayment/printRechargePins.ts` (if not offering this feature)
- ⚠️ `functions/src/billPayment/syncBillCategories.ts` (if not using)

**⚠️ IMPORTANT:** Before deleting ANY file:
1. Search for imports: `grep -r "import.*filename" lib/`
2. Check if functions are called: `grep -r "functionName" lib/`
3. Test the app thoroughly after deletion

---

## 🏗️ Future Unified System (Planned)

The goal is to create ONE set of screens for all bill types:

### NEW Files to Be Created:
1. `lib/features/bill_payments/screens/unified_bill_detail_screen.dart` - Single detail screen
2. `lib/features/bill_payments/screens/unified_purchase_summary_screen.dart` - Single summary
3. `lib/features/bill_payments/screens/unified_pin_screen.dart` - Single PIN screen
4. `lib/features/bill_payments/screens/unified_receipt_screen.dart` - Single receipt
5. `functions/src/billPayment/apiConfigHelper.ts` - Dynamic API helper

### Files That Will Be Replaced:
- `bill_detail_screens.dart` (mega file) → `unified_bill_detail_screen.dart` (dynamic)
- `purchase_summary_screen.dart` → `unified_purchase_summary_screen.dart`
- `transaction_receipt_screen.dart` → `unified_receipt_screen.dart`

### Migration Strategy:
1. Create new unified screens alongside old screens
2. Add feature flag to toggle between old/new
3. Test thoroughly
4. Roll out gradually
5. Remove old files once stable

---

## 🔍 How to Check If a File Is Used

### For Frontend Files (.dart):
```bash
# Search for imports
grep -r "import.*filename.dart" lib/

# Example:
grep -r "import.*data_purchase_screen" lib/
```

### For Cloud Functions (.ts):
```bash
# Search for function calls
grep -r "functionName" functions/src/

# Example:
grep -r "purchaseAirtime" functions/src/
```

### For Routes:
```bash
# Check router.dart
grep "screenName" lib/app/router.dart

# Example:
grep "DataPurchaseScreen" lib/app/router.dart
```

---

## 📞 Support Contacts

### For Code Questions:
- Review this document first
- Check `PRODUCTION_BILL_PAYMENT_IMPLEMENTATION.md` for new system details
- Check function logs in Firebase Console

### For Testing:
1. Use sandbox environment (set in admin API settings)
2. Use test credentials
3. Monitor Firebase Console → Functions → Logs
4. Check Firestore collections for transaction records

---

## 📝 Change Log

| Date | Change | Affected Files |
|------|--------|----------------|
| Recent | Added dynamic API config system | `payment_api_config.dart`, `admin_api_settings_screen.dart`, `payment_api_provider.dart` |
| Recent | Consolidated bill screens | Moved to `bill_detail_screens.dart` |
| Previous | Individual screens per bill type | `cable_tv_purchase_screen.dart`, `data_purchase_screen.dart`, etc. (now deprecated) |

---

## ⚖️ File Deletion Decision Matrix

| Scenario | Action | Files Affected |
|----------|--------|----------------|
| **Not using promotional ads** | SAFE TO DELETE | `carousel_ad.dart`, `carousel_service.dart`, `carousel_ads_widget.dart`, `carousel_provider.dart` |
| **Not offering airtime-to-cash** | SAFE TO DELETE | `convertAirtimeToCash.ts` |
| **Not offering recharge PIN printing** | SAFE TO DELETE | `printRechargePins.ts` |
| **Not using virtual accounts** | CAREFUL - Check usage | `createVirtualAccount.ts`, `stroWalletWebhook.ts`, `strowallet_service.dart` |
| **Migrating to unified screens** | DELETE AFTER MIGRATION | `cable_tv_purchase_screen.dart`, `data_purchase_screen.dart`, `electricity_purchase_screen.dart` |
| **Cleaning up backups** | SAFE TO DELETE | All files ending with `_BACKUP.ts` |

---

## 🎯 Quick Reference: What Powers What

| Feature | Frontend File | Backend Function | Firestore Collection |
|---------|---------------|------------------|----------------------|
| **Airtime Purchase** | `bill_detail_screens.dart` (AirtimeDetailScreen) | `purchaseAirtime.ts` | `bill_payment_transactions` |
| **Data Purchase** | `bill_detail_screens.dart` (DataDetailScreen) | `purchaseData.ts` | `bill_payment_transactions` |
| **Cable TV** | `bill_detail_screens.dart` (CableTVDetailScreen) | `purchaseCableTV.ts` | `bill_payment_transactions` |
| **Electricity** | `bill_detail_screens.dart` (ElectricityDetailScreen) | `purchaseElectricity.ts` | `bill_payment_transactions` |
| **Betting** | `bill_detail_screens.dart` (BettingDetailScreen) | `fundBettingWallet.ts` | `bill_payment_transactions` |
| **Wallet Balance** | Multiple screens | `getWalletBalance.ts` | `wallet_balances` |
| **Virtual Accounts** | Wallet feature | `createVirtualAccount.ts` | `virtual_accounts` |
| **API Configuration** | `admin_api_settings_screen.dart` | None (direct Firestore) | `payment_api_config` |
| **Transaction History** | `transaction_history_screen.dart` | None (direct Firestore) | `bill_payment_transactions` |
| **Receipt** | `transaction_receipt_screen.dart` | None (direct Firestore) | `bill_payment_transactions` |

---

## 🛡️ Safety Rules

### NEVER Delete Without Checking:
1. ❌ Anything in `models/` (data structures)
2. ❌ Anything with "service" in the name (business logic)
3. ❌ Anything in `constants/` (shared data)
4. ❌ Main screens: `bill_payments_screen.dart`, `bill_detail_screens.dart`, `purchase_summary_screen.dart`, `transaction_receipt_screen.dart`
5. ❌ Purchase functions: `purchaseAirtime.ts`, `purchaseData.ts`, etc.

### Safe to Delete (Usually):
1. ✅ Files ending with `_BACKUP.ts`
2. ✅ Files marked 🔴 DEPRECATED in this document
3. ✅ Carousel files (if confirmed not using ads)
4. ✅ Feature-specific files (airtime-to-cash, PIN printing) if not offering those features

### Delete with Caution:
1. ⚠️ Old screen files (after confirming migration complete)
2. ⚠️ `_v2.dart` files (check if they're the current version or old version)
3. ⚠️ StroWallet files (if using different wallet provider)

---

## 📚 Additional Documentation

For more details, see:
- `PRODUCTION_BILL_PAYMENT_IMPLEMENTATION.md` - New unified system implementation guide
- `BILL_PAYMENT_REFACTORING_PLAN.md` - Refactoring strategy (if exists)
- `PAYSCRIBE_TESTING_COMPLETE.md` - API testing results
- `WEBHOOK_SYSTEM_V2.md` - Webhook handler documentation

---

## ✨ Summary: The Golden Rule

**When in doubt, DON'T DELETE IT!**

Instead:
1. Comment it out
2. Test thoroughly
3. Monitor for errors
4. Wait 1 week
5. If no issues, then delete

This bill payment system is the core revenue generator for ZealChat. Breaking it means users can't pay bills, which means lost revenue. Always test in a development environment first.

---

**Last Updated:** December 2026
**Maintained By:** Development Team
**Version:** 2.0 (Dynamic API System)
