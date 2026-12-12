# Week 1: Quick Reference Guide

## 📦 What Was Built

### Backend (TypeScript)
- ✅ **5 Constants Modules** (`billTypes`, `statuses`, `providers`, `collections`, `index`)
- ✅ **3 Type Definition Files** (`transaction`, `provider`, `responseRule`)
- ✅ **3 Config Modules** (`secretsManager`, `payscribeSecrets`, `vtungSecrets`)
- ✅ **1 Init Script** (`initializeNewBillSystem.ts`)
- ✅ **1 Setup Guide** (`SECRETS_SETUP.md`)

### Frontend (Flutter/Dart)
- ✅ **4 Constants Files** (`bill_types`, `transaction_status`, `providers`, `collections`)

---

## 🎯 Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Field Naming** | camelCase in code, snake_case only in DB | TypeScript/Dart conventions |
| **Bill Categories** | 'electricity'→'power', 'cable'→'tv' | Clarity & consistency |
| **Status Values** | 'completed'→'success' | Matches API conventions |
| **Credentials Storage** | Firebase Secret Manager | Security, audit trail, no `.env` |
| **Collections** | New `billTransactions` collection | Clean slate, no legacy baggage |

---

## 📋 Usage Examples

### TypeScript (Backend)

```typescript
// Import canonical constants
import { BillType, TransactionStatus, ProviderId, COLLECTIONS } from '../constants';
import { BillTransaction, ProviderBillRequest } from '../types';

// Create a transaction
const transaction: BillTransaction = {
  transactionId: 'TXN123',
  billType: BillType.AIRTIME,
  status: TransactionStatus.INITIATED,
  providerId: ProviderId.VTUNG,
  // ... other fields
};

// Save to Firestore
await db.collection(COLLECTIONS.BILL_TRANSACTIONS).add(transaction);

// Load credentials
import { getVTUngCredentials } from '../config/vtungSecrets';
import { Environment } from '../constants';

const credentials = getVTUngCredentials(Environment.SANDBOX);
console.log(credentials.baseUrl); // https://sandbox.vtu.ng/wp-json
```

### Dart (Flutter)

```dart
// Import canonical constants
import 'package:zealchat_flutter/features/bill_payments/constants/bill_types.dart';
import 'package:zealchat_flutter/features/bill_payments/constants/transaction_status.dart';
import 'package:zealchat_flutter/features/bill_payments/constants/collections.dart';

// Create a transaction map
final transaction = {
  'billType': BillType.airtime.value,
  'status': TransactionStatus.initiated.value,
  'amount': 1000,
};

// Save to Firestore
await FirebaseFirestore.instance
    .collection(Collections.billTransactions)
    .add(transaction);

// Display in UI
Text(
  TransactionStatus.success.displayName,
  style: TextStyle(color: TransactionStatus.success.color),
);

Icon(BillType.airtime.icon);
```

---

## 🔄 Legacy Migration Helpers

### TypeScript
```typescript
import { migrateLegacyBillCategory, migrateLegacyStatus } from '../constants';

// Migrate old bill categories
const legacy = 'electricity';
const newType = migrateLegacyBillCategory(legacy);
// newType === BillType.POWER

// Migrate old statuses
const oldStatus = 'completed';
const newStatus = migrateLegacyStatus(oldStatus);
// newStatus === TransactionStatus.SUCCESS
```

### Dart
```dart
// Migrate old bill categories
final legacyCategory = 'cable';
final newType = BillType.fromLegacy(legacyCategory);
// newType === BillType.tv

// Migrate old statuses
final oldStatus = 'completed';
final newStatus = TransactionStatus.fromLegacy(oldStatus);
// newStatus === TransactionStatus.success
```

---

## 🔐 Firebase Secrets Setup

### Quick Setup Commands

```bash
# VTU.ng Sandbox
firebase functions:secrets:set VTUNG_SANDBOX_USERNAME
firebase functions:secrets:set VTUNG_SANDBOX_PASSWORD

# VTU.ng Live
firebase functions:secrets:set VTUNG_LIVE_USERNAME
firebase functions:secrets:set VTUNG_LIVE_PASSWORD

# Payscribe Sandbox
firebase functions:secrets:set PAYSCRIBE_SANDBOX_API_KEY
firebase functions:secrets:set PAYSCRIBE_SANDBOX_SECRET_KEY
firebase functions:secrets:set PAYSCRIBE_SANDBOX_PUBLIC_KEY

# Payscribe Live
firebase functions:secrets:set PAYSCRIBE_LIVE_API_KEY
firebase functions:secrets:set PAYSCRIBE_LIVE_SECRET_KEY
firebase functions:secrets:set PAYSCRIBE_LIVE_PUBLIC_KEY
```

### Verify Secrets
```bash
firebase functions:secrets:list
firebase functions:secrets:access VTUNG_SANDBOX_USERNAME
```

---

## 🗄️ Firestore Initialization

### Run the Init Script

```bash
cd functions/src/scripts
npm install
npm run init
```

**What it creates:**
- Provider configs (VTU.ng, Payscribe)
- Bill routing rules (all bills → VTU.ng)
- 4 default response rules for VTU.ng
- Outputs required Firestore indexes

---

## 📊 Collections Created

| Collection | Purpose | Documents |
|------------|---------|-----------|
| `billTransactions` | All bill payment transactions | Auto-generated IDs |
| `providerConfigs` | Provider settings | `vtung`, `payscribe` |
| `billRoutingRules` | Bill type → Provider mapping | `airtime`, `data`, `power`, `tv`, `recharge_pin` |
| `responseRules` | Response classification rules | Auto-generated IDs |
| `responseReviewQueue` | Unmatched responses for admin | Auto-generated IDs |

---

## ✅ Validation Checklist

**Before starting Week 2:**

- [ ] All TypeScript files compile: `cd functions && npm run build`
- [ ] All Dart files pass analysis: `flutter analyze`
- [ ] Firebase secrets configured: `firebase functions:secrets:list`
- [ ] Init script run successfully: `cd functions/src/scripts && npm run init`
- [ ] Firestore indexes added to `firestore.indexes.json`
- [ ] No hardcoded strings in new code (use constants)
- [ ] `.env` files removed (secrets in Secret Manager now)

---

## 🚀 Week 2 Preview

**Next up: Core Services**

1. **Security Layer** (1 day)
   - Auth check
   - PIN verification
   - Wallet freeze check
   - Idempotency check

2. **Wallet Service** (1 day)
   - Wallet service (debit/credit)
   - Wallet ledger (audit trail)
   - Profit calculation

3. **ZealPoints Service** (0.5 day)
   - ZealPoints service (earn/redeem)
   - ZealPoints ledger

4. **Response Engine** (1 day)
   - Rule evaluator
   - Response parser
   - Review queue manager

**Total Estimated Time: 3-4 days**

---

## 📞 Support

If you encounter issues:

1. **TypeScript compilation errors**: Check import paths match folder structure
2. **Secret Manager errors**: Verify IAM permissions (Secret Manager Admin role)
3. **Firestore errors**: Ensure indexes are deployed
4. **Migration issues**: Use legacy helper functions provided

---

## 🎓 Remember

**The Golden Rule:**
> Never use string literals for bill types, statuses, providers, or collections.  
> Always import from canonical constants.

**Bad:**
```typescript
const bill = { type: 'electricity', status: 'completed' };
```

**Good:**
```typescript
import { BillType, TransactionStatus } from '../constants';
const bill = { type: BillType.POWER, status: TransactionStatus.SUCCESS };
```

---

**Status:** ✅ Week 1 Complete  
**Next:** Week 2 - Core Services Implementation  
**Documentation:** See `WEEK_1_COMPLETION_SUMMARY.md` for full details
