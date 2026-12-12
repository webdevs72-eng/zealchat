# ZealChat Bill Payment System - Complete Refactoring Plan
## From-Scratch Modular Rebuild for Production Scale

---

## 📋 Executive Summary

This document presents a comprehensive refactoring plan to transform ZealChat's bill payment system from a scattered, provider-coupled architecture into a clean, modular, production-ready system capable of supporting 100,000+ users.

### **Current State Assessment**

**Existing Structure:**
- ✅ Working VTU.ng integration with 5 bill categories
- ✅ Functional wallet system with Firestore atomic transactions
- ✅ ZealPoints loyalty program operational
- ✅ PIN security with bcrypt hashing
- ⚠️ **ISSUES:**
  - Provider logic hardcoded in each purchase function (VTU.ng tightly coupled)
  - No sandbox/live environment switching
  - Response handling is brittle (string pattern matching scattered across files)
  - No admin response rule system
  - Duplicate helper code across bill types
  - Credentials in Firestore (not Firebase Secret Manager)
  - No provider abstraction layer

**Target State:**
- ✅ Standalone provider modules (Payscribe, VTU.ng, future providers)
- ✅ Sandbox → Live environment control per bill type
- ✅ Self-learning response rule engine with admin debug queue
- ✅ Shared core services (auth, PIN, wallet, ZealPoints)
- ✅ Thin client architecture (Flutter screens just UI + state)
- ✅ Firebase Secret Manager for all credentials
- ✅ Canonical naming across all layers

---

## 🔍 Current System Audit

### **Existing Cloud Functions (Bill Payment)**

#### **Purchase Functions:**
1. `purchaseAirtime.ts` - VTU.ng hardcoded, 765 lines
2. `purchaseData.ts` - VTU.ng hardcoded, 850+ lines
3. `purchaseElectricity.ts` - VTU.ng hardcoded, 900+ lines
4. `purchaseCableTV.ts` - VTU.ng hardcoded, 710 lines
5. `printRechargePins.ts` - VTU.ng hardcoded
6. `fundBettingWallet.ts` - VTU.ng hardcoded
7. `convertAirtimeToCash.ts` - VTU.ng hardcoded

#### **Validation Functions:**
- `validateBillCustomer.ts` - VTU.ng only
- `validateElectricityMeter.ts` - VTU.ng only
- `validateCableSmartcard.ts` - VTU.ng only

#### **Lookup Functions:**
- `fetchDataPlans.ts` - VTU.ng only
- `fetchCableTVPlans.ts` - VTU.ng only

### **Existing Helper Modules:**

1. **Provider Clients:**
   - `vtuNgClient.ts` - 669 lines, JWT token caching, all API methods
   - `payscribeClient.ts` - Partial implementation (customer management only)
   - `stroWalletClient.ts` - Legacy, not used for bills

2. **Core Helpers:**
   - `transactionHelpers.ts` - Wallet ops, profit calc, ledger
   - `zealpointHelper.ts` - ZealPoints operations
   - `pinHelper.ts` - PIN verification with rate limiting
   - `unsupportedResponseLogger.ts` - Basic logging (needs enhancement)

3. **Admin Helpers:**
   - `adminAlerts.ts` - Insufficient balance notifications
   - `apiLogger.ts` - General API logging

### **Existing Data Models (`types/stroWallet.types.ts`):**

```typescript
export enum BillCategory {
  AIRTIME = 'airtime',
  DATA = 'data',
  CABLE_TV = 'cable',
  ELECTRICITY = 'electricity',
  EDUCATION = 'education',
  BETTING = 'betting',
  RECHARGE_CARD = 'recharge_pin',
  AIRTIME_TO_CASH = 'airtime_to_cash',
}

export enum Environment {
  SANDBOX = 'sandbox',
  PRODUCTION = 'production',
}

export enum TransactionStatus {
  PENDING = 'pending',
  PROCESSING = 'processing',
  COMPLETED = 'completed',
  FAILED = 'failed',
  REFUNDED = 'refunded',
  TIMEOUT = 'timeout',
}
```

### **Existing Flutter Structure:**

```
lib/features/bill_payments/
├── models/
│   ├── bill_payment_models.dart
│   ├── bill_models.dart
│   └── purchase_result.dart
├── repositories/
│   └── bill_payment_repository.dart
├── services/
│   └── bill_payment_service.dart
├── screens/
│   ├── bill_categories_screen.dart
│   ├── bill_detail_screens.dart (MASSIVE FILE - all bill types)
│   ├── purchase_summary_screen.dart
│   ├── transaction_receipt_screen.dart
│   └── transaction_history_screen.dart
├── providers/
│   └── bill_payment_provider.dart
└── widgets/
```

---

## 🎯 Canonical Naming Standards

### **1. Bill Categories (Enum & String Literals)**

**MUST USE EVERYWHERE (Backend, Firestore, Flutter):**

```typescript
// Backend TypeScript
export enum BillType {
  AIRTIME = 'airtime',
  DATA = 'data',
  POWER = 'power',          // ← Changed from 'electricity'
  TV = 'tv',                // ← Changed from 'cable'
  RECHARGE_PIN = 'recharge_pin',
}

// Flutter Dart
enum BillType {
  airtime,
  data,
  power,
  tv,
  rechargePin,
}
```

**Migration Plan:**
- Create `constants/billTypes.ts` with canonical enum
- Replace all `BillCategory` references with `BillType`
- Update Firestore collections to use new field names
- Maintain backward compatibility with existing data

### **2. Transaction Statuses**

```typescript
export enum TransactionStatus {
  INITIATED = 'initiated',    // ← New: User submitted, pre-API call
  PENDING = 'pending',        // ← API called, awaiting confirmation
  SUCCESS = 'success',        // ← Changed from 'completed'
  FAILED = 'failed',
}
```

### **3. Environments**

```typescript
export enum Environment {
  SANDBOX = 'sandbox',
  LIVE = 'live',  // ← Changed from 'production'
}
```

### **4. Provider IDs**

```typescript
export enum ProviderId {
  PAYSCRIBE = 'payscribe',
  VTUNG = 'vtung',
  // Future: FLUTTERWAVE = 'flutterwave'
}
```

### **5. Response Rule Outcomes**

```typescript
export enum RuleOutcome {
  SUCCESS = 'success',
  FAILED = 'failed',
  PENDING = 'pending',
}
```

### **6. Firestore Collections (Exact Names)**

```
billTransactions
providerConfigs
billRoutingRules
responseRules
responseReviewQueue
wallets (or wallet_balances - keep existing)
walletLedger
zealPointsLedger
beneficiaries
```

### **7. Field Names (Consistent Everywhere)**

```typescript
// Transaction Document
{
  transactionId: string,           // Not: transaction_id, trans_id
  idempotencyKey: string,          // Not: idempotency_key
  userId: string,                  // Not: user_id
  billType: 'airtime' | 'data' | 'power' | 'tv' | 'recharge_pin',
  providerId: 'payscribe' | 'vtung',
  environment: 'sandbox' | 'live',
  amount: number,
  discountAmount: number,          // Not: discount_amount
  payableAmount: number,           // Not: payable_amount
  profitAmount: number,            // Not: profit_amount
  recipient: string,               // Phone/meter/smartcard
  variationCode: string | null,    // Not: variation_code
  status: 'initiated' | 'pending' | 'success' | 'failed',
  needsReview: boolean,            // Not: needs_review
  matchedRuleId: string | null,    // Not: matched_rule_id
  providerReference: string | null,
  rawResponse: object | null,
  errorMessage: string | null,
  pointsEarned: number,
  pointsRedeemed: number,
  createdAt: Timestamp,
  updatedAt: Timestamp,
  completedAt: Timestamp | null,
}
```

---

## 🏗️ New Architecture Overview

### **High-Level Flow**

```
┌──────────────────────────────────────────────────────────────────┐
│                      FLUTTER CLIENT                               │
│  (Thin UI Layer - No Business Logic)                             │
└───────────────────────────┬──────────────────────────────────────┘
                            │
                    Call: processBillPayment()
                            │
                            ▼
┌──────────────────────────────────────────────────────────────────┐
│              ORCHESTRATOR CLOUD FUNCTION                          │
│  (processBillPayment - Main Entry Point)                         │
│                                                                   │
│  1. Load billRoutingRules + providerConfigs                      │
│  2. Route to: payscribeBillFunction OR vtungBillFunction         │
└───────────────────────────┬──────────────────────────────────────┘
                            │
        ┌───────────────────┴───────────────────┐
        │                                       │
        ▼                                       ▼
┌──────────────────┐                 ┌──────────────────┐
│  Payscribe       │                 │  VTU.ng          │
│  Standalone      │                 │  Standalone      │
│  Provider        │                 │  Provider        │
│  Function        │                 │  Function        │
└──────┬───────────┘                 └────────┬─────────┘
       │                                      │
       │  Normalized Provider Result          │
       └─────────────────┬────────────────────┘
                         │
                         ▼
┌──────────────────────────────────────────────────────────────────┐
│              RESPONSE RULE ENGINE                                 │
│  (Evaluate rawResponse against responseRules)                    │
│                                                                   │
│  - Match by: providerId, billType, targetField, pattern          │
│  - Return: success | failed | pending | needsReview              │
└───────────────────────────┬──────────────────────────────────────┘
                            │
                            ▼
┌──────────────────────────────────────────────────────────────────┐
│              SHARED SERVICES (Atomic Operations)                  │
│                                                                   │
│  - Wallet Debit/Refund (Firestore Transactions)                  │
│  - ZealPoints Award/Deduct                                        │
│  - Profit Calculation & Ledger Recording                          │
│  - Transaction Status Updates                                     │
└──────────────────────────────────────────────────────────────────┘
```

---

## 📁 New File Structure

### **Backend (functions/src/)**

```
functions/src/
├── constants/
│   ├── billTypes.ts              # Canonical enums
│   ├── providers.ts              # Provider IDs
│   ├── statuses.ts               # Transaction/rule statuses
│   └── index.ts                  # Re-export all constants
│
├── types/
│   ├── bill.types.ts             # Bill-specific types
│   ├── provider.types.ts         # Provider contract types
│   ├── transaction.types.ts      # Transaction types
│   ├── responseRule.types.ts     # Rule engine types
│   └── index.ts                  # Re-export all types
│
├── config/
│   ├── secretsManager.ts         # Firebase Secret Manager access
│   ├── payscribeSecrets.ts       # Payscribe credential loading
│   └── vtungSecrets.ts           # VTU.ng credential loading
│
├── providers/
│   ├── payscribe/
│   │   ├── payscribeBillFunction.ts       # Standalone Cloud Function
│   │   ├── payscribeClient.ts             # HTTP client
│   │   ├── payscribeMapper.ts             # Request/response mapping
│   │   └── payscribeTypes.ts              # Provider-specific types
│   │
│   └── vtung/
│       ├── vtungBillFunction.ts           # Standalone Cloud Function
│       ├── vtungClient.ts                 # HTTP client
│       ├── vtungMapper.ts                 # Request/response mapping
│       └── vtungTypes.ts                  # Provider-specific types
│
├── core/
│   ├── orchestrator/
│   │   └── processBillPayment.ts          # Main entry point
│   │
│   ├── security/
│   │   ├── authCheck.ts                   # Firebase Auth verification
│   │   ├── pinVerification.ts             # bcrypt PIN + rate limiting
│   │   ├── walletFreezeCheck.ts           # Wallet freeze status
│   │   └── idempotencyCheck.ts            # Duplicate prevention
│   │
│   ├── wallet/
│   │   ├── walletService.ts               # Atomic wallet operations
│   │   ├── walletLedger.ts                # Immutable audit trail
│   │   └── profitCalculation.ts           # Margin calculations
│   │
│   ├── zealpoints/
│   │   ├── zealPointsService.ts           # Award/deduct/calculate
│   │   └── zealPointsLedger.ts            # Immutable audit trail
│   │
│   ├── routing/
│   │   ├── providerRouter.ts              # billRoutingRules evaluation
│   │   └── providerConfigLoader.ts        # Load sandbox/live config
│   │
│   └── responseEngine/
│       ├── ruleEvaluator.ts               # Match response against rules
│       ├── responseParser.ts              # Extract fields from response
│       ├── reviewQueueManager.ts          # Queue unmatched responses
│       └── adminRuleCreator.ts            # Admin rule creation endpoint
│
├── admin/
│   ├── responseReview/
│   │   ├── getPendingResponses.ts         # List queued responses
│   │   ├── testRule.ts                    # Preview rule matching
│   │   ├── createRule.ts                  # Save new rule
│   │   ├── applyRule.ts                   # Resolve queued transaction
│   │   └── updateProviderConfig.ts        # Sandbox/live switching
│   │
│   └── billPaymentAdmin/
│       ├── updateRoutingRules.ts          # Switch providers per billType
│       ├── getProfitSettings.ts
│       └── updateProfitSettings.ts
│
├── billPayment/
│   └── (DEPRECATED - keep for reference during migration)
│
└── index.ts                       # Export all Cloud Functions
```

### **Frontend (lib/features/bill_payments/)**

```
lib/features/bill_payments/
├── constants/
│   ├── bill_types.dart            # Canonical enum (matches backend)
│   ├── transaction_status.dart
│   └── providers.dart
│
├── models/
│   ├── bill_transaction.dart      # Main transaction model
│   ├── provider_config.dart
│   ├── routing_rule.dart
│   ├── response_rule.dart
│   └── beneficiary.dart
│
├── repositories/
│   └── bill_payment_repository.dart   # Firestore + Cloud Functions
│
├── services/
│   └── bill_payment_service.dart      # Business logic (thin)
│
├── screens/
│   ├── bill_categories_screen.dart
│   ├── details/
│   │   ├── airtime_detail_screen.dart
│   │   ├── data_detail_screen.dart
│   │   ├── power_detail_screen.dart
│   │   ├── tv_detail_screen.dart
│   │   └── recharge_pin_detail_screen.dart
│   ├── purchase_summary_screen.dart
│   ├── transaction_receipt_screen.dart
│   └── transaction_history_screen.dart
│
├── providers/
│   └── bill_payment_providers.dart    # Riverpod providers
│
└── widgets/
    ├── pin_entry_widget.dart
    ├── zealpoints_widget.dart
    └── beneficiary_picker.dart
```

---

## 🔧 Detailed Implementation Plan

### **PHASE 1: Foundation & Constants (Week 1)**

#### **Step 1.1: Create Canonical Constants Module**

**File:** `functions/src/constants/billTypes.ts`

```typescript
/**
 * Canonical Bill Type Constants
 * USE THESE EXACT VALUES EVERYWHERE
 */

export enum BillType {
  AIRTIME = 'airtime',
  DATA = 'data',
  POWER = 'power',
  TV = 'tv',
  RECHARGE_PIN = 'recharge_pin',
}

export const BILL_TYPE_DISPLAY_NAMES: Record<BillType, string> = {
  [BillType.AIRTIME]: 'Airtime Top-Up',
  [BillType.DATA]: 'Data Bundle',
  [BillType.POWER]: 'Electricity Payment',
  [BillType.TV]: 'Cable TV Subscription',
  [BillType.RECHARGE_PIN]: 'Recharge Card Printing',
};

// Validation helper
export function isValidBillType(value: string): value is BillType {
  return Object.values(BillType).includes(value as BillType);
}
```

**File:** `functions/src/constants/statuses.ts`

```typescript
export enum TransactionStatus {
  INITIATED = 'initiated',
  PENDING = 'pending',
  SUCCESS = 'success',
  FAILED = 'failed',
}

export enum RuleOutcome {
  SUCCESS = 'success',
  FAILED = 'failed',
  PENDING = 'pending',
}

export enum Environment {
  SANDBOX = 'sandbox',
  LIVE = 'live',
}
```

**File:** `functions/src/constants/providers.ts`

```typescript
export enum ProviderId {
  PAYSCRIBE = 'payscribe',
  VTUNG = 'vtung',
}

export const PROVIDER_DISPLAY_NAMES: Record<ProviderId, string> = {
  [ProviderId.PAYSCRIBE]: 'Payscribe',
  [ProviderId.VTUNG]: 'VTU.ng',
};
```

**File:** `functions/src/constants/collections.ts`

```typescript
/**
 * Canonical Firestore Collection Names
 * NEVER use string literals - import from here
 */

export const COLLECTIONS = {
  BILL_TRANSACTIONS: 'billTransactions',
  PROVIDER_CONFIGS: 'providerConfigs',
  BILL_ROUTING_RULES: 'billRoutingRules',
  RESPONSE_RULES: 'responseRules',
  RESPONSE_REVIEW_QUEUE: 'responseReviewQueue',
  WALLETS: 'wallet_balances',  // Keep existing name
  WALLET_LEDGER: 'walletLedger',
  ZEALPOINTS_LEDGER: 'zealPointsLedger',
  BENEFICIARIES: 'beneficiaries',
} as const;
```

#### **Step 1.2: Create Shared TypeScript Types**

**File:** `functions/src/types/transaction.types.ts`

```typescript
import { BillType, TransactionStatus, Environment, ProviderId } from '../constants';
import { Timestamp } from 'firebase-admin/firestore';

export interface BillTransaction {
  transactionId: string;
  idempotencyKey: string;
  userId: string;
  billType: BillType;
  providerId: ProviderId;
  environment: Environment;
  
  // Amounts
  amount: number;                // Original bill amount
  discountAmount: number;        // ZealPoints discount
  payableAmount: number;         // amount - discountAmount
  profitAmount: number;          // Platform profit
  totalCharged: number;          // payableAmount + profitAmount
  
  // Recipient & Product
  recipient: string;             // Phone/meter/smartcard
  variationCode: string | null;  // Plan/package code
  
  // Status & Response
  status: TransactionStatus;
  needsReview: boolean;
  matchedRuleId: string | null;
  providerReference: string | null;
  rawResponse: Record<string, any> | null;
  errorMessage: string | null;
  
  // ZealPoints
  pointsEarned: number;
  pointsRedeemed: number;
  
  // Metadata
  metadata: Record<string, any>;
  
  // Timestamps
  createdAt: Timestamp;
  updatedAt: Timestamp;
  completedAt: Timestamp | null;
}

export interface CreateTransactionRequest {
  userId: string;
  billType: BillType;
  recipient: string;
  amount: number;
  variationCode?: string | null;
  pointsToRedeem?: number;
  pin: string;
  idempotencyKey: string;
  metadata?: Record<string, any>;
}

export interface ProcessBillPaymentResponse {
  success: boolean;
  transactionId: string;
  status: TransactionStatus;
  message: string;
  needsReview?: boolean;
  error?: string;
}
```

**File:** `functions/src/types/provider.types.ts`

```typescript
import { BillType, Environment, ProviderId } from '../constants';

/**
 * Normalized request sent to provider functions
 */
export interface ProviderBillRequest {
  transactionId: string;
  billType: BillType;
  environment: Environment;
  action: 'validate' | 'purchase' | 'requery';
  
  // Common fields
  recipient: string;
  amount: number;
  variationCode?: string | null;
  
  // Bill-specific fields (use metadata for extras)
  metadata: Record<string, any>;
}

/**
 * Normalized response from provider functions
 */
export interface ProviderBillResponse {
  success: boolean;
  status: 'success' | 'failed' | 'pending' | 'unknown';
  
  // Provider data
  providerReference: string | null;
  providerMessage: string | null;
  
  // Complete raw response for rule matching
  rawResponse: Record<string, any> | string | null;
  
  // Extracted fields (for quick access)
  extractedFields: {
    statusCode?: string | number;
    message?: string;
    transactionId?: string;
    token?: string;  // Electricity token
  };
  
  // HTTP metadata
  httpStatus: number;
  responseTime: number;  // milliseconds
  
  // Error details
  error?: string;
}

/**
 * Provider configuration stored in Firestore
 */
export interface ProviderConfig {
  providerId: ProviderId;
  displayName: string;
  supportedBillTypes: BillType[];
  activeEnvironment: Environment;  // Current: 'sandbox' or 'live'
  enabled: boolean;
  
  // Environment-specific settings
  sandbox: {
    baseUrl: string;
    credentialsPath: string;  // Secret Manager path
  };
  
  live: {
    baseUrl: string;
    credentialsPath: string;  // Secret Manager path
  };
  
  // Metadata
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

/**
 * Routing rule: billType → providerId
 */
export interface BillRoutingRule {
  billType: BillType;
  primaryProviderId: ProviderId;
  fallbackProviderId: ProviderId | null;
  enabled: boolean;
  
  createdAt: Timestamp;
  updatedAt: Timestamp;
}
```

**File:** `functions/src/types/responseRule.types.ts`

```typescript
import { BillType, ProviderId, RuleOutcome } from '../constants';

export type MatchType = 'contains' | 'equals' | 'regex' | 'json_path';
export type TargetField = 
  | 'full_raw_text'      // Stringify entire response
  | 'status'
  | 'message'
  | 'code'
  | 'data.message'
  | string;              // Allow custom JSON paths

export interface ResponseRule {
  ruleId: string;
  providerId: ProviderId;
  billType: BillType | null;  // null = applies to all bill types
  
  // Matching criteria
  targetField: TargetField;
  matchType: MatchType;
  pattern: string;              // String, regex, or JSON path expression
  caseSensitive: boolean;
  
  // Outcome
  resolvedStatus: RuleOutcome;
  
  // Priority & Control
  priority: number;             // Higher = evaluated first
  active: boolean;
  
  // Admin metadata
  description: string;
  createdBy: string;
  createdAt: Timestamp;
  updatedAt: Timestamp;
  lastMatchedAt: Timestamp | null;
  matchCount: number;
}

export interface ResponseReviewQueueEntry {
  queueId: string;
  transactionId: string;
  
  // Context
  providerId: ProviderId;
  billType: BillType;
  environment: Environment;
  userId: string;
  amount: number;
  recipient: string;
  
  // Response data
  rawResponse: Record<string, any> | string;
  httpStatus: number;
  
  // Extracted candidates
  extractedCandidates: {
    possibleStatusFields: Array<{ field: string; value: any }>;
    possibleMessageFields: Array<{ field: string; value: any }>;
  };
  
  // Admin review
  reviewed: boolean;
  reviewedBy: string | null;
  reviewedAt: Timestamp | null;
  resolvedStatus: RuleOutcome | null;
  adminNotes: string | null;
  
  createdAt: Timestamp;
}

export interface CreateRuleRequest {
  providerId: ProviderId;
  billType: BillType | null;
  targetField: TargetField;
  matchType: MatchType;
  pattern: string;
  caseSensitive: boolean;
  resolvedStatus: RuleOutcome;
  priority: number;
  description: string;
}

export interface TestRuleRequest {
  rule: CreateRuleRequest;
  testResponse: Record<string, any> | string;
}

export interface TestRuleResponse {
  matches: boolean;
  extractedValue: any;
  matchDetails: string;
}
```

#### **Step 1.3: Flutter Constants (Matching Backend)**

**File:** `lib/features/bill_payments/constants/bill_types.dart`

```dart
/// Canonical Bill Types (matches backend exactly)
enum BillType {
  airtime,
  data,
  power,
  tv,
  rechargePin,
}

extension BillTypeExtension on BillType {
  String get value {
    switch (this) {
      case BillType.airtime:
        return 'airtime';
      case BillType.data:
        return 'data';
      case BillType.power:
        return 'power';
      case BillType.tv:
        return 'tv';
      case BillType.rechargePin:
        return 'recharge_pin';
    }
  }
  
  String get displayName {
    switch (this) {
      case BillType.airtime:
        return 'Airtime Top-Up';
      case BillType.data:
        return 'Data Bundle';
      case BillType.power:
        return 'Electricity Payment';
      case BillType.tv:
        return 'Cable TV Subscription';
      case BillType.rechargePin:
        return 'Recharge Card Printing';
    }
  }
  
  static BillType? fromString(String value) {
    switch (value) {
      case 'airtime':
        return BillType.airtime;
      case 'data':
        return BillType.data;
      case 'power':
        return BillType.power;
      case 'tv':
        return BillType.tv;
      case 'recharge_pin':
        return BillType.rechargePin;
      default:
        return null;
    }
  }
}
```

**File:** `lib/features/bill_payments/constants/transaction_status.dart`

```dart
enum TransactionStatus {
  initiated,
  pending,
  success,
  failed,
}

extension TransactionStatusExtension on TransactionStatus {
  String get value {
    switch (this) {
      case TransactionStatus.initiated:
        return 'initiated';
      case TransactionStatus.pending:
        return 'pending';
      case TransactionStatus.success:
        return 'success';
      case TransactionStatus.failed:
        return 'failed';
    }
  }
  
  String get displayName {
    switch (this) {
      case TransactionStatus.initiated:
        return 'Initiating...';
      case TransactionStatus.pending:
        return 'Pending Confirmation';
      case TransactionStatus.success:
        return 'Successful';
      case TransactionStatus.failed:
        return 'Failed';
    }
  }
  
  static TransactionStatus? fromString(String value) {
    switch (value) {
      case 'initiated':
        return TransactionStatus.initiated;
      case 'pending':
        return TransactionStatus.pending;
      case 'success':
        return TransactionStatus.success;
      case 'failed':
        return TransactionStatus.failed;
      default:
        return null;
    }
  }
}
```

---

### **PHASE 2: Firebase Secrets & Configuration (Week 1)**

#### **Step 2.1: Setup Firebase Secret Manager**

**File:** `functions/src/config/secretsManager.ts`

```typescript
import { defineSecret } from 'firebase-functions/params';

// Payscribe Sandbox Credentials
export const PAYSCRIBE_SANDBOX_API_KEY = defineSecret('PAYSCRIBE_SANDBOX_API_KEY');
export const PAYSCRIBE_SANDBOX_SECRET_KEY = defineSecret('PAYSCRIBE_SANDBOX_SECRET_KEY');
export const PAYSCRIBE_SANDBOX_PUBLIC_KEY = defineSecret('PAYSCRIBE_SANDBOX_PUBLIC_KEY');

// Payscribe Live Credentials
export const PAYSCRIBE_LIVE_API_KEY = defineSecret('PAYSCRIBE_LIVE_API_KEY');
export const PAYSCRIBE_LIVE_SECRET_KEY = defineSecret('PAYSCRIBE_LIVE_SECRET_KEY');
export const PAYSCRIBE_LIVE_PUBLIC_KEY = defineSecret('PAYSCRIBE_LIVE_PUBLIC_KEY');

// VTU.ng Sandbox Credentials
export const VTUNG_SANDBOX_USERNAME = defineSecret('VTUNG_SANDBOX_USERNAME');
export const VTUNG_SANDBOX_PASSWORD = defineSecret('VTUNG_SANDBOX_PASSWORD');

// VTU.ng Live Credentials
export const VTUNG_LIVE_USERNAME = defineSecret('VTUNG_LIVE_USERNAME');
export const VTUNG_LIVE_PASSWORD = defineSecret('VTUNG_LIVE_PASSWORD');
```

**File:** `functions/src/config/payscribeSecrets.ts`

```typescript
import { Environment } from '../constants';
import {
  PAYSCRIBE_SANDBOX_API_KEY,
  PAYSCRIBE_SANDBOX_SECRET_KEY,
  PAYSCRIBE_SANDBOX_PUBLIC_KEY,
  PAYSCRIBE_LIVE_API_KEY,
  PAYSCRIBE_LIVE_SECRET_KEY,
  PAYSCRIBE_LIVE_PUBLIC_KEY,
} from './secretsManager';

export interface PayscribeCredentials {
  apiKey: string;
  secretKey: string;
  publicKey: string;
  baseUrl: string;
}

export function getPayscribeCredentials(environment: Environment): PayscribeCredentials {
  if (environment === Environment.SANDBOX) {
    return {
      apiKey: PAYSCRIBE_SANDBOX_API_KEY.value(),
      secretKey: PAYSCRIBE_SANDBOX_SECRET_KEY.value(),
      publicKey: PAYSCRIBE_SANDBOX_PUBLIC_KEY.value(),
      baseUrl: 'https://sandbox.payscribe.ng/api/v1',
    };
  } else {
    return {
      apiKey: PAYSCRIBE_LIVE_API_KEY.value(),
      secretKey: PAYSCRIBE_LIVE_SECRET_KEY.value(),
      publicKey: PAYSCRIBE_LIVE_PUBLIC_KEY.value(),
      baseUrl: 'https://api.payscribe.ng/api/v1',
    };
  }
}
```

**File:** `functions/src/config/vtungSecrets.ts`

```typescript
import { Environment } from '../constants';
import {
  VTUNG_SANDBOX_USERNAME,
  VTUNG_SANDBOX_PASSWORD,
  VTUNG_LIVE_USERNAME,
  VTUNG_LIVE_PASSWORD,
} from './secretsManager';

export interface VTUngCredentials {
  username: string;
  password: string;
  baseUrl: string;
}

export function getVTUngCredentials(environment: Environment): VTUngCredentials {
  if (environment === Environment.SANDBOX) {
    return {
      username: VTUNG_SANDBOX_USERNAME.value(),
      password: VTUNG_SANDBOX_PASSWORD.value(),
      baseUrl: 'https://sandbox.vtu.ng/wp-json',
    };
  } else {
    return {
      username: VTUNG_LIVE_USERNAME.value(),
      password: VTUNG_LIVE_PASSWORD.value(),
      baseUrl: 'https://vtu.ng/wp-json',
    };
  }
}
```

#### **Step 2.2: Initialize Firestore Collections**

**Script:** `functions/src/scripts/initializeNewBillSystem.ts`

```typescript
import * as admin from 'firebase-admin';
import { BillType, ProviderId, Environment, RuleOutcome } from '../constants';

admin.initializeApp();
const db = admin.firestore();

async function initializeCollections() {
  console.log('🚀 Initializing new bill payment system...');
  
  // 1. Provider Configs
  await db.collection('providerConfigs').doc('vtung').set({
    providerId: ProviderId.VTUNG,
    displayName: 'VTU.ng',
    supportedBillTypes: [
      BillType.AIRTIME,
      BillType.DATA,
      BillType.POWER,
      BillType.TV,
      BillType.RECHARGE_PIN,
    ],
    activeEnvironment: Environment.SANDBOX,
    enabled: true,
    sandbox: {
      baseUrl: 'https://sandbox.vtu.ng/wp-json',
      credentialsPath: 'secret:VTUNG_SANDBOX',
    },
    live: {
      baseUrl: 'https://vtu.ng/wp-json',
      credentialsPath: 'secret:VTUNG_LIVE',
    },
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  
  await db.collection('providerConfigs').doc('payscribe').set({
    providerId: ProviderId.PAYSCRIBE,
    displayName: 'Payscribe',
    supportedBillTypes: [
      BillType.AIRTIME,
      BillType.DATA,
      BillType.POWER,
      BillType.TV,
    ],
    activeEnvironment: Environment.SANDBOX,
    enabled: false,  // Disabled until ready
    sandbox: {
      baseUrl: 'https://sandbox.payscribe.ng/api/v1',
      credentialsPath: 'secret:PAYSCRIBE_SANDBOX',
    },
    live: {
      baseUrl: 'https://api.payscribe.ng/api/v1',
      credentialsPath: 'secret:PAYSCRIBE_LIVE',
    },
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
  });
  
  // 2. Bill Routing Rules (all to VTU.ng sandbox initially)
  const billTypes = [
    BillType.AIRTIME,
    BillType.DATA,
    BillType.POWER,
    BillType.TV,
    BillType.RECHARGE_PIN,
  ];
  
  for (const billType of billTypes) {
    await db.collection('billRoutingRules').doc(billType).set({
      billType,
      primaryProviderId: ProviderId.VTUNG,
      fallbackProviderId: null,
      enabled: true,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
  }
  
  // 3. Sample Response Rules (VTU.ng patterns)
  await db.collection('responseRules').add({
    providerId: ProviderId.VTUNG,
    billType: null,  // Applies to all bill types
    targetField: 'code',
    matchType: 'equals',
    pattern: '000',
    caseSensitive: false,
    resolvedStatus: RuleOutcome.SUCCESS,
    priority: 100,
    active: true,
    description: 'VTU.ng success code 000',
    createdBy: 'system',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    lastMatchedAt: null,
    matchCount: 0,
  });
  
  await db.collection('responseRules').add({
    providerId: ProviderId.VTUNG,
    billType: null,
    targetField: 'response_description',
    matchType: 'contains',
    pattern: 'success',
    caseSensitive: false,
    resolvedStatus: RuleOutcome.SUCCESS,
    priority: 90,
    active: true,
    description: 'VTU.ng response contains success',
    createdBy: 'system',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    lastMatchedAt: null,
    matchCount: 0,
  });
  
  await db.collection('responseRules').add({
    providerId: ProviderId.VTUNG,
    billType: null,
    targetField: 'response_description',
    matchType: 'contains',
    pattern: 'failed',
    caseSensitive: false,
    resolvedStatus: RuleOutcome.FAILED,
    priority: 90,
    active: true,
    description: 'VTU.ng response contains failed',
    createdBy: 'system',
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    lastMatchedAt: null,
    matchCount: 0,
  });
  
  console.log('✅ Initialization complete');
}

initializeCollections().then(() => process.exit(0)).catch(console.error);
```

---

### **PHASE 3: Core Shared Services (Week 2)**

#### **Step 3.1: Security Layer**

**File:** `functions/src/core/security/authCheck.ts`

```typescript
import * as functions from 'firebase-functions';
import { CallableContext } from 'firebase-functions/v1/https';

export function requireAuth(context: CallableContext): string {
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated to perform this operation'
    );
  }
  return context.auth.uid;
}
```

**File:** `functions/src/core/security/pinVerification.ts`

```typescript
import * as admin from 'firebase-admin';
import * as functions from 'firebase-functions';
import * as bcrypt from 'bcrypt';

const PIN_MAX_ATTEMPTS = 5;
const PIN_LOCK_DURATION_MS = 30 * 60 * 1000;  // 30 minutes

export interface PINVerificationResult {
  valid: boolean;
  locked: boolean;
  attemptsRemaining: number;
  lockedUntil?: Date;
}

export async function verifyPIN(
  userId: string,
  pin: string
): Promise<PINVerificationResult> {
  const db = admin.firestore();
  const userRef = db.collection('users').doc(userId);
  const userDoc = await userRef.get();
  
  if (!userDoc.exists) {
    throw new functions.https.HttpsError('not-found', 'User not found');
  }
  
  const userData = userDoc.data()!;
  
  // Check for hashed PIN (new system)
  if (userData.pin_hash) {
    return verifyHashedPIN(userId, pin, userData, userRef);
  }
  
  // Legacy plain-text PIN fallback
  if (userData.pin || userData.transaction_pin) {
    const storedPin = userData.pin || userData.transaction_pin;
    if (storedPin === pin) {
      return { valid: true, locked: false, attemptsRemaining: PIN_MAX_ATTEMPTS };
    } else {
      return { valid: false, locked: false, attemptsRemaining: 0 };
    }
  }
  
  throw new functions.https.HttpsError(
    'failed-precondition',
    'No PIN set. Please set up your transaction PIN first.'
  );
}

async function verifyHashedPIN(
  userId: string,
  pin: string,
  userData: any,
  userRef: admin.firestore.DocumentReference
): Promise<PINVerificationResult> {
  const failedAttempts = userData.pin_failed_attempts || 0;
  const lockedUntil = userData.pin_locked_until?.toDate();
  
  // Check if locked
  if (lockedUntil && lockedUntil > new Date()) {
    return {
      valid: false,
      locked: true,
      attemptsRemaining: 0,
      lockedUntil,
    };
  }
  
  // Verify PIN hash
  const isValid = await bcrypt.compare(pin, userData.pin_hash);
  
  if (isValid) {
    // Reset failed attempts on success
    await userRef.update({
      pin_failed_attempts: 0,
      pin_locked_until: admin.firestore.FieldValue.delete(),
    });
    
    return { valid: true, locked: false, attemptsRemaining: PIN_MAX_ATTEMPTS };
  } else {
    // Increment failed attempts
    const newFailedAttempts = failedAttempts + 1;
    
    if (newFailedAttempts >= PIN_MAX_ATTEMPTS) {
      // Lock PIN
      const lockUntil = new Date(Date.now() + PIN_LOCK_DURATION_MS);
      await userRef.update({
        pin_failed_attempts: newFailedAttempts,
        pin_locked_until: admin.firestore.Timestamp.fromDate(lockUntil),
      });
      
      return {
        valid: false,
        locked: true,
        attemptsRemaining: 0,
        lockedUntil: lockUntil,
      };
    } else {
      await userRef.update({
        pin_failed_attempts: newFailedAttempts,
      });
      
      return {
        valid: false,
        locked: false,
        attemptsRemaining: PIN_MAX_ATTEMPTS - newFailedAttempts,
      };
    }
  }
}
```

**File:** `functions/src/core/security/walletFreezeCheck.ts`

```typescript
import * as admin from 'firebase-admin';
import * as functions from 'firebase-functions';
import { COLLECTIONS } from '../../constants/collections';

export async function checkWalletNotFrozen(userId: string): Promise<void> {
  const db = admin.firestore();
  const walletDoc = await db.collection(COLLECTIONS.WALLETS).doc(userId).get();
  
  if (!walletDoc.exists) {
    // Wallet doesn't exist yet - not frozen
    return;
  }
  
  const walletData = walletDoc.data()!;
  
  if (walletData.frozen === true) {
    const reason = walletData.freeze_reason || 'Your wallet is currently frozen';
    throw new functions.https.HttpsError('failed-precondition', reason);
  }
}
```

**File:** `functions/src/core/security/idempotencyCheck.ts`

```typescript
import * as admin from 'firebase-admin';
import * as functions from 'firebase-functions';
import { COLLECTIONS } from '../../constants/collections';

export async function checkIdempotency(
  idempotencyKey: string,
  userId: string
): Promise<string | null> {
  const db = admin.firestore();
  
  // Check if transaction with this idempotency key already exists
  const existingTransactions = await db
    .collection(COLLECTIONS.BILL_TRANSACTIONS)
    .where('idempotencyKey', '==', idempotencyKey)
    .where('userId', '==', userId)
    .limit(1)
    .get();
  
  if (!existingTransactions.empty) {
    const existingTransaction = existingTransactions.docs[0];
    return existingTransaction.id;  // Return existing transaction ID
  }
  
  return null;  // No duplicate found
}
```

---

**[CONTINUED IN NEXT RESPONSE DUE TO LENGTH...]**

This is a comprehensive refactoring plan. Would you like me to:
1. Continue with the remaining phases (Provider Functions, Response Engine, Admin Endpoints, Flutter Migration)?
2. Focus on a specific phase for immediate implementation?
3. Create implementation code for any specific module?

The plan covers all requirements including canonical naming, modular providers, response rule engine, Firebase secrets, and admin capabilities.


---

### **PHASE 4: Response Rule Engine (Week 2)**

#### **Step 4.1: Rule Evaluator**

**File:** `functions/src/core/responseEngine/ruleEvaluator.ts`

```typescript
import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';
import {
  ResponseRule,
  MatchType,
  TargetField,
  RuleOutcome,
} from '../../types/responseRule.types';
import { ProviderId, BillType } from '../../constants';

export interface RuleEvaluationResult {
  matched: boolean;
  resolvedStatus: RuleOutcome | null;
  matchedRuleId: string | null;
  needsReview: boolean;
  matchDetails?: string;
}

export async function evaluateResponse(
  providerId: ProviderId,
  billType: BillType,
  rawResponse: Record<string, any> | string
): Promise<RuleEvaluationResult> {
  const db = admin.firestore();
  
  // Load active rules for this provider + billType (sorted by priority DESC)
  const rulesSnapshot = await db
    .collection(COLLECTIONS.RESPONSE_RULES)
    .where('providerId', '==', providerId)
    .where('active', '==', true)
    .orderBy('priority', 'desc')
    .get();
  
  if (rulesSnapshot.empty) {
    console.log(`⚠️ No response rules found for ${providerId}`);
    return {
      matched: false,
      resolvedStatus: null,
      matchedRuleId: null,
      needsReview: true,
    };
  }
  
  // Filter rules: billType-specific rules OR billType=null (global)
  const applicableRules = rulesSnapshot.docs
    .map(doc => ({ ruleId: doc.id, ...doc.data() } as ResponseRule))
    .filter(rule => rule.billType === null || rule.billType === billType);
  
  console.log(`📋 Evaluating ${applicableRules.length} rules for ${providerId}/${billType}`);
  
  // Evaluate rules in priority order
  for (const rule of applicableRules) {
    const matches = evaluateSingleRule(rule, rawResponse);
    
    if (matches) {
      console.log(`✅ Rule matched: ${rule.ruleId} (${rule.description})`);
      
      // Update rule stats
      await db.collection(COLLECTIONS.RESPONSE_RULES).doc(rule.ruleId).update({
        lastMatchedAt: admin.firestore.FieldValue.serverTimestamp(),
        matchCount: admin.firestore.FieldValue.increment(1),
      });
      
      return {
        matched: true,
        resolvedStatus: rule.resolvedStatus,
        matchedRuleId: rule.ruleId,
        needsReview: false,
        matchDetails: `Matched rule: ${rule.description}`,
      };
    }
  }
  
  // No rules matched - needs admin review
  console.log(`⚠️ No matching rule found - flagging for review`);
  return {
    matched: false,
    resolvedStatus: null,
    matchedRuleId: null,
    needsReview: true,
  };
}

function evaluateSingleRule(
  rule: ResponseRule,
  rawResponse: Record<string, any> | string
): boolean {
  // Extract target value from response
  const targetValue = extractFieldValue(rawResponse, rule.targetField);
  
  if (targetValue === null || targetValue === undefined) {
    return false;
  }
  
  // Convert to string for comparison
  let targetStr = String(targetValue);
  let patternStr = rule.pattern;
  
  if (!rule.caseSensitive) {
    targetStr = targetStr.toLowerCase();
    patternStr = patternStr.toLowerCase();
  }
  
  // Apply match type
  switch (rule.matchType) {
    case 'equals':
      return targetStr === patternStr;
      
    case 'contains':
      return targetStr.includes(patternStr);
      
    case 'regex':
      try {
        const regex = new RegExp(patternStr, rule.caseSensitive ? '' : 'i');
        return regex.test(targetStr);
      } catch (error) {
        console.error(`Invalid regex in rule ${rule.ruleId}:`, error);
        return false;
      }
      
    case 'json_path':
      // For JSON path, the extraction already did the work
      // Pattern is the expected value
      return targetStr === patternStr;
      
    default:
      console.error(`Unknown match type: ${rule.matchType}`);
      return false;
  }
}

function extractFieldValue(
  response: Record<string, any> | string,
  targetField: TargetField
): any {
  // Handle full_raw_text
  if (targetField === 'full_raw_text') {
    return typeof response === 'string' ? response : JSON.stringify(response);
  }
  
  // Handle string response (can't extract fields)
  if (typeof response === 'string') {
    return targetField === 'full_raw_text' ? response : null;
  }
  
  // Handle simple field names
  if (!targetField.includes('.')) {
    return response[targetField];
  }
  
  // Handle nested JSON paths (e.g., "data.message", "content.transaction.status")
  const path = targetField.split('.');
  let current: any = response;
  
  for (const key of path) {
    if (current === null || current === undefined || typeof current !== 'object') {
      return null;
    }
    current = current[key];
  }
  
  return current;
}

/**
 * Test a rule against a sample response (for admin preview)
 */
export function testRuleMatch(
  rule: Omit<ResponseRule, 'ruleId' | 'createdAt' | 'updatedAt' | 'lastMatchedAt' | 'matchCount'>,
  testResponse: Record<string, any> | string
): { matches: boolean; extractedValue: any; details: string } {
  const extractedValue = extractFieldValue(testResponse, rule.targetField);
  const matches = evaluateSingleRule(rule as ResponseRule, testResponse);
  
  const details = matches
    ? `✅ Match found: ${rule.targetField} = "${extractedValue}"`
    : `❌ No match: ${rule.targetField} = "${extractedValue}" (expected pattern: "${rule.pattern}")`;
  
  return {
    matches,
    extractedValue,
    details,
  };
}
```

#### **Step 4.2: Review Queue Manager**

**File:** `functions/src/core/responseEngine/reviewQueueManager.ts`

```typescript
import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';
import {
  ResponseReviewQueueEntry,
  RuleOutcome,
} from '../../types/responseRule.types';
import { ProviderId, BillType, Environment } from '../../constants';

export async function queueForReview(params: {
  transactionId: string;
  providerId: ProviderId;
  billType: BillType;
  environment: Environment;
  userId: string;
  amount: number;
  recipient: string;
  rawResponse: Record<string, any> | string;
  httpStatus: number;
}): Promise<string> {
  const db = admin.firestore();
  
  // Extract candidate fields for admin preview
  const extractedCandidates = extractCandidateFields(params.rawResponse);
  
  const queueEntry: Omit<ResponseReviewQueueEntry, 'queueId'> = {
    transactionId: params.transactionId,
    providerId: params.providerId,
    billType: params.billType,
    environment: params.environment,
    userId: params.userId,
    amount: params.amount,
    recipient: params.recipient,
    rawResponse: params.rawResponse,
    httpStatus: params.httpStatus,
    extractedCandidates,
    reviewed: false,
    reviewedBy: null,
    reviewedAt: null,
    resolvedStatus: null,
    adminNotes: null,
    createdAt: admin.firestore.Timestamp.now(),
  };
  
  const docRef = await db.collection(COLLECTIONS.RESPONSE_REVIEW_QUEUE).add(queueEntry);
  
  console.log(`📋 Queued for review: ${docRef.id}`);
  console.log(`   Transaction: ${params.transactionId}`);
  console.log(`   Provider: ${params.providerId}`);
  console.log(`   Bill Type: ${params.billType}`);
  
  // Also update transaction with needsReview flag
  await db.collection(COLLECTIONS.BILL_TRANSACTIONS).doc(params.transactionId).update({
    needsReview: true,
    status: 'pending',  // Safe fallback status
  });
  
  return docRef.id;
}

function extractCandidateFields(
  response: Record<string, any> | string
): {
  possibleStatusFields: Array<{ field: string; value: any }>;
  possibleMessageFields: Array<{ field: string; value: any }>;
} {
  const possibleStatusFields: Array<{ field: string; value: any }> = [];
  const possibleMessageFields: Array<{ field: string; value: any }> = [];
  
  if (typeof response === 'string') {
    possibleMessageFields.push({ field: 'full_raw_text', value: response });
    return { possibleStatusFields, possibleMessageFields };
  }
  
  // Common status field names
  const statusFieldNames = [
    'status',
    'transaction_status',
    'payment_status',
    'code',
    'status_code',
    'response_code',
    'success',
    'transaction_response',
  ];
  
  // Common message field names
  const messageFieldNames = [
    'message',
    'description',
    'response_description',
    'msg',
    'remark',
    'reason',
    'error',
    'error_message',
  ];
  
  // Extract from top level
  for (const field of statusFieldNames) {
    if (response[field] !== undefined) {
      possibleStatusFields.push({ field, value: response[field] });
    }
  }
  
  for (const field of messageFieldNames) {
    if (response[field] !== undefined) {
      possibleMessageFields.push({ field, value: response[field] });
    }
  }
  
  // Extract from nested 'data' object
  if (response.data && typeof response.data === 'object') {
    for (const field of statusFieldNames) {
      if (response.data[field] !== undefined) {
        possibleStatusFields.push({ field: `data.${field}`, value: response.data[field] });
      }
    }
    
    for (const field of messageFieldNames) {
      if (response.data[field] !== undefined) {
        possibleMessageFields.push({ field: `data.${field}`, value: response.data[field] });
      }
    }
  }
  
  return { possibleStatusFields, possibleMessageFields };
}
```

---

### **PHASE 5: Standalone Provider Functions (Week 3)**

#### **Step 5.1: VTU.ng Provider Module**

**File:** `functions/src/providers/vtung/vtungBillFunction.ts`

```typescript
import * as functions from 'firebase-functions';
import { ProviderBillRequest, ProviderBillResponse } from '../../types/provider.types';
import { getVTUngCredentials } from '../../config/vtungSecrets';
import { VTUngClient } from './vtungClient';
import { BillType } from '../../constants';

/**
 * Standalone VTU.ng Provider Cloud Function
 * 
 * Accepts normalized bill request, calls VTU.ng API, returns normalized response
 * 
 * IMPORTANT: This function does NOT handle:
 * - Authentication
 * - PIN verification
 * - Wallet debit
 * - ZealPoints
 * - Response rule evaluation
 * 
 * It ONLY interacts with VTU.ng API
 */
export const vtungBillFunction = functions.https.onCall(
  async (data: ProviderBillRequest): Promise<ProviderBillResponse> => {
    const startTime = Date.now();
    
    console.log('🔵 VTU.ng Provider Function called');
    console.log(`   Transaction ID: ${data.transactionId}`);
    console.log(`   Bill Type: ${data.billType}`);
    console.log(`   Environment: ${data.environment}`);
    console.log(`   Action: ${data.action}`);
    
    try {
      // Load credentials for specified environment
      const credentials = getVTUngCredentials(data.environment);
      const client = new VTUngClient(credentials);
      
      // Route to appropriate VTU.ng endpoint based on billType + action
      let rawResponse: any;
      
      switch (data.action) {
        case 'validate':
          rawResponse = await handleValidation(client, data);
          break;
          
        case 'purchase':
          rawResponse = await handlePurchase(client, data);
          break;
          
        case 'requery':
          rawResponse = await handleRequery(client, data);
          break;
          
        default:
          throw new Error(`Unknown action: ${data.action}`);
      }
      
      const responseTime = Date.now() - startTime;
      
      // Normalize response (do NOT evaluate rules here - orchestrator does that)
      return normalizeVTUngResponse(rawResponse, responseTime);
      
    } catch (error: any) {
      const responseTime = Date.now() - startTime;
      
      console.error('❌ VTU.ng Provider Function error:', error);
      
      return {
        success: false,
        status: 'unknown',
        providerReference: null,
        providerMessage: error.message,
        rawResponse: null,
        extractedFields: {},
        httpStatus: error.response?.status || 500,
        responseTime,
        error: error.message,
      };
    }
  }
);

async function handleValidation(
  client: VTUngClient,
  data: ProviderBillRequest
): Promise<any> {
  switch (data.billType) {
    case BillType.POWER:
      return await client.verifyElectricityMeter({
        meterNumber: data.recipient,
        disco: data.metadata.disco,
        meterType: data.metadata.meterType,
      });
      
    case BillType.TV:
      return await client.verifyCableSmartcard({
        smartcard: data.recipient,
        provider: data.metadata.provider,
      });
      
    default:
      // Airtime, Data, RechargePin don't need validation
      return { success: true, message: 'No validation required' };
  }
}

async function handlePurchase(
  client: VTUngClient,
  data: ProviderBillRequest
): Promise<any> {
  const requestId = data.transactionId;  // Use our transaction ID as VTU.ng request_id
  
  switch (data.billType) {
    case BillType.AIRTIME:
      return await client.purchaseAirtime({
        requestId,
        phone: data.recipient,
        network: data.metadata.network,
        amount: data.amount,
      });
      
    case BillType.DATA:
      return await client.purchaseData({
        requestId,
        phone: data.recipient,
        serviceId: data.metadata.serviceId,
        variationCode: data.variationCode!,
        amount: data.amount,
      });
      
    case BillType.POWER:
      return await client.purchaseElectricity({
        requestId,
        meterNumber: data.recipient,
        disco: data.metadata.disco,
        meterType: data.metadata.meterType,
        amount: data.amount,
        phone: data.metadata.phone,
      });
      
    case BillType.TV:
      return await client.purchaseCableTV({
        requestId,
        smartcard: data.recipient,
        provider: data.metadata.provider,
        variationCode: data.variationCode!,
        amount: data.amount,
        phone: data.metadata.phone,
        subscriptionType: data.metadata.subscriptionType || 'renew',
      });
      
    case BillType.RECHARGE_PIN:
      return await client.purchaseEPINs({
        requestId,
        network: data.metadata.network,
        quantity: data.metadata.quantity,
        amount: data.amount,
      });
      
    default:
      throw new Error(`Unsupported bill type: ${data.billType}`);
  }
}

async function handleRequery(
  client: VTUngClient,
  data: ProviderBillRequest
): Promise<any> {
  return await client.requeryTransaction({
    requestId: data.transactionId,
  });
}

function normalizeVTUngResponse(
  rawResponse: any,
  responseTime: number
): ProviderBillResponse {
  // VTU.ng response structure:
  // { code: '000', response_description: 'Successful', content: {...}, ...}
  
  const code = rawResponse.code;
  const description = rawResponse.response_description || rawResponse.message;
  const content = rawResponse.content || {};
  
  // Determine status (but don't apply rule engine here)
  let status: 'success' | 'failed' | 'pending' | 'unknown' = 'unknown';
  
  if (code === '000' || code === 'success') {
    status = 'success';
  } else if (code === 'pending' || code === 'processing') {
    status = 'pending';
  } else if (['001', '002', '003', 'failed', 'error'].includes(code)) {
    status = 'failed';
  }
  
  return {
    success: status === 'success',
    status,
    providerReference: content.transaction_id || content.trans_id || null,
    providerMessage: description,
    rawResponse,
    extractedFields: {
      statusCode: code,
      message: description,
      transactionId: content.transaction_id || content.trans_id,
      token: content.purchased_code || content.token,  // Electricity token
    },
    httpStatus: 200,  // VTU.ng returns 200 even for errors
    responseTime,
  };
}
```

**File:** `functions/src/providers/vtung/vtungClient.ts`

```typescript
import axios, { AxiosInstance } from 'axios';
import { VTUngCredentials } from '../../config/vtungSecrets';

export class VTUngClient {
  private axios: AxiosInstance;
  private credentials: VTUngCredentials;
  private token: string | null = null;
  private tokenExpiry: Date | null = null;
  
  constructor(credentials: VTUngCredentials) {
    this.credentials = credentials;
    this.axios = axios.create({
      baseURL: credentials.baseUrl,
      timeout: 60000,  // 60 seconds
      headers: {
        'Content-Type': 'application/json',
      },
    });
  }
  
  /**
   * Get or refresh JWT token
   */
  private async getToken(): Promise<string> {
    // Check if cached token is still valid (refresh if < 1 day remaining)
    if (this.token && this.tokenExpiry) {
      const oneDayInMs = 24 * 60 * 60 * 1000;
      if (this.tokenExpiry.getTime() - Date.now() > oneDayInMs) {
        return this.token;
      }
    }
    
    console.log('🔄 Generating new VTU.ng JWT token...');
    
    const response = await this.axios.post('/jwt-auth/v1/token', {
      username: this.credentials.username,
      password: this.credentials.password,
    });
    
    if (!response.data || !response.data.token) {
      throw new Error('Invalid token response from VTU.ng');
    }
    
    this.token = response.data.token;
    this.tokenExpiry = new Date(Date.now() + 6 * 24 * 60 * 60 * 1000);  // 6 days
    
    console.log('✅ VTU.ng token refreshed');
    return this.token;
  }
  
  /**
   * Make authenticated API request
   */
  private async request(endpoint: string, data: any): Promise<any> {
    const token = await this.getToken();
    
    const response = await this.axios.post(endpoint, data, {
      headers: {
        'Authorization': `Bearer ${token}`,
      },
    });
    
    return response.data;
  }
  
  // ============================================================================
  // VALIDATION METHODS
  // ============================================================================
  
  async verifyElectricityMeter(params: {
    meterNumber: string;
    disco: string;
    meterType: 'prepaid' | 'postpaid';
  }): Promise<any> {
    return await this.request('/api/merchant-verify', {
      billersCode: params.meterNumber,
      serviceID: params.disco,
      type: params.meterType,
    });
  }
  
  async verifyCableSmartcard(params: {
    smartcard: string;
    provider: string;
  }): Promise<any> {
    return await this.request('/api/merchant-verify', {
      billersCode: params.smartcard,
      serviceID: params.provider,
    });
  }
  
  // ============================================================================
  // PURCHASE METHODS
  // ============================================================================
  
  async purchaseAirtime(params: {
    requestId: string;
    phone: string;
    network: string;
    amount: number;
  }): Promise<any> {
    return await this.request('/api/pay', {
      request_id: params.requestId,
      serviceID: params.network,
      amount: params.amount,
      phone: params.phone,
    });
  }
  
  async purchaseData(params: {
    requestId: string;
    phone: string;
    serviceId: string;
    variationCode: string;
    amount: number;
  }): Promise<any> {
    return await this.request('/api/pay', {
      request_id: params.requestId,
      serviceID: params.serviceId,
      billersCode: params.phone,
      variation_code: params.variationCode,
      amount: params.amount,
      phone: params.phone,
    });
  }
  
  async purchaseElectricity(params: {
    requestId: string;
    meterNumber: string;
    disco: string;
    meterType: string;
    amount: number;
    phone: string;
  }): Promise<any> {
    return await this.request('/api/pay', {
      request_id: params.requestId,
      serviceID: params.disco,
      billersCode: params.meterNumber,
      variation_code: params.meterType,
      amount: params.amount,
      phone: params.phone,
    });
  }
  
  async purchaseCableTV(params: {
    requestId: string;
    smartcard: string;
    provider: string;
    variationCode: string;
    amount: number;
    phone: string;
    subscriptionType: 'renew' | 'change';
  }): Promise<any> {
    return await this.request('/api/pay', {
      request_id: params.requestId,
      serviceID: params.provider,
      billersCode: params.smartcard,
      variation_code: params.variationCode,
      amount: params.amount,
      phone: params.phone,
      subscription_type: params.subscriptionType,
    });
  }
  
  async purchaseEPINs(params: {
    requestId: string;
    network: string;
    quantity: number;
    amount: number;
  }): Promise<any> {
    return await this.request('/api/epins', {
      request_id: params.requestId,
      serviceID: params.network,
      quantity: params.quantity,
      amount: params.amount,
    });
  }
  
  // ============================================================================
  // REQUERY METHOD
  // ============================================================================
  
  async requeryTransaction(params: {
    requestId: string;
  }): Promise<any> {
    return await this.request('/api/requery', {
      request_id: params.requestId,
    });
  }
}
```

---

### **PHASE 6: Main Orchestrator (Week 3)**

**File:** `functions/src/core/orchestrator/processBillPayment.ts`

```typescript
import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  CreateTransactionRequest,
  ProcessBillPaymentResponse,
  BillTransaction,
} from '../../types/transaction.types';
import { COLLECTIONS } from '../../constants/collections';
import { TransactionStatus } from '../../constants/statuses';
import { requireAuth } from '../security/authCheck';
import { verifyPIN } from '../security/pinVerification';
import { checkWalletNotFrozen } from '../security/walletFreezeCheck';
import { checkIdempotency } from '../security/idempotencyCheck';
import { routeToProvider } from '../routing/providerRouter';
import { evaluateResponse } from '../responseEngine/ruleEvaluator';
import { queueForReview } from '../responseEngine/reviewQueueManager';
import { calculateZealPointDiscount, awardZealPoints, deductZealPoints } from '../zealpoints/zealPointsService';
import { calculateProfit } from '../wallet/profitCalculation';
import { debitWallet, refundWallet } from '../wallet/walletService';

/**
 * Main Orchestrator Cloud Function
 * 
 * This is the ONLY function called by the Flutter client for bill payments
 * 
 * Flow:
 * 1. Security checks (Auth, PIN, Wallet freeze, Idempotency)
 * 2. ZealPoints discount calculation (if requested)
 * 3. Profit calculation & wallet balance check
 * 4. Create transaction record (status: initiated)
 * 5. Deduct ZealPoints (if used)
 * 6. Debit wallet (atomic)
 * 7. Route to provider function (vtung or payscribe)
 * 8. Evaluate response against rules
 * 9. Update transaction status
 * 10. Award ZealPoints (if success) OR refund (if failed)
 * 11. Send notification
 */
export const processBillPayment = functions.https.onCall(
  async (
    data: CreateTransactionRequest,
    context
  ): Promise<ProcessBillPaymentResponse> => {
    const startTime = Date.now();
    
    console.log('═══════════════════════════════════════════════════════════');
    console.log('🎯 processBillPayment() called');
    console.log('═══════════════════════════════════════════════════════════');
    
    try {
      // ========================================================================
      // STEP 1: SECURITY CHECKS
      // ========================================================================
      
      const userId = requireAuth(context);
      console.log(`✅ Authenticated user: ${userId}`);
      
      await checkWalletNotFrozen(userId);
      console.log(`✅ Wallet not frozen`);
      
      const pinResult = await verifyPIN(userId, data.pin);
      if (!pinResult.valid) {
        if (pinResult.locked) {
          throw new functions.https.HttpsError(
            'permission-denied',
            `PIN locked until ${pinResult.lockedUntil?.toLocaleTimeString()}`
          );
        } else {
          throw new functions.https.HttpsError(
            'permission-denied',
            `Invalid PIN. ${pinResult.attemptsRemaining} attempt(s) remaining`
          );
        }
      }
      console.log(`✅ PIN verified`);
      
      const existingTransactionId = await checkIdempotency(data.idempotencyKey, userId);
      if (existingTransactionId) {
        console.log(`⚠️ Duplicate request detected: ${existingTransactionId}`);
        return {
          success: true,
          transactionId: existingTransactionId,
          status: TransactionStatus.PENDING,
          message: 'Transaction already in progress',
        };
      }
      console.log(`✅ Idempotency check passed`);
      
      // ========================================================================
      // STEP 2: ZEALPOINTS DISCOUNT
      // ========================================================================
      
      let zealPointsToUse = 0;
      let discountAmount = 0;
      let finalAmount = data.amount;
      
      if (data.pointsToRedeem && data.pointsToRedeem > 0) {
        const discountResult = await calculateZealPointDiscount(
          userId,
          data.amount,
          data.pointsToRedeem
        );
        
        zealPointsToUse = discountResult.pointsToDeduct;
        discountAmount = discountResult.discountAmount;
        finalAmount = discountResult.finalAmount;
        
        console.log(`💎 ZealPoints: ${zealPointsToUse} points = ₦${discountAmount} discount`);
      }
      
      // ========================================================================
      // STEP 3: PROFIT CALCULATION & BALANCE CHECK
      // ========================================================================
      
      const profitResult = await calculateProfit(data.billType, finalAmount);
      const totalCharged = finalAmount + profitResult.profitAmount;
      
      console.log(`💰 Profit: ₦${profitResult.profitAmount}`);
      console.log(`💰 Total to charge: ₦${totalCharged}`);
      
      // Check wallet balance
      const hasBalance = await checkSufficientBalance(userId, totalCharged);
      if (!hasBalance) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient balance. Required: ₦${totalCharged.toFixed(2)}`
        );
      }
      console.log(`✅ Sufficient balance`);
      
      // ========================================================================
      // STEP 4: CREATE TRANSACTION RECORD
      // ========================================================================
      
      const db = admin.firestore();
      const transactionId = db.collection(COLLECTIONS.BILL_TRANSACTIONS).doc().id;
      
      const transaction: BillTransaction = {
        transactionId,
        idempotencyKey: data.idempotencyKey,
        userId,
        billType: data.billType,
        providerId: '', // Will be set after routing
        environment: '', // Will be set after routing
        amount: data.amount,
        discountAmount,
        payableAmount: finalAmount,
        profitAmount: profitResult.profitAmount,
        totalCharged,
        recipient: data.recipient,
        variationCode: data.variationCode || null,
        status: TransactionStatus.INITIATED,
        needsReview: false,
        matchedRuleId: null,
        providerReference: null,
        rawResponse: null,
        errorMessage: null,
        pointsEarned: 0,
        pointsRedeemed: zealPointsToUse,
        metadata: data.metadata || {},
        createdAt: admin.firestore.Timestamp.now(),
        updatedAt: admin.firestore.Timestamp.now(),
        completedAt: null,
      };
      
      await db.collection(COLLECTIONS.BILL_TRANSACTIONS).doc(transactionId).set(transaction);
      console.log(`📝 Transaction created: ${transactionId}`);
      
      // ========================================================================
      // STEP 5: DEDUCT ZEALPOINTS (if used)
      // ========================================================================
      
      if (zealPointsToUse > 0) {
        await deductZealPoints(userId, zealPointsToUse, data.billType, transactionId, data.amount);
        console.log(`💎 Deducted ${zealPointsToUse} ZealPoints`);
      }
      
      // ========================================================================
      // STEP 6: DEBIT WALLET (ATOMIC)
      // ========================================================================
      
      await debitWallet(userId, totalCharged, transactionId, data.billType);
      console.log(`💸 Wallet debited: ₦${totalCharged}`);
      
      // ========================================================================
      // STEP 7: ROUTE TO PROVIDER
      // ========================================================================
      
      const providerResult = await routeToProvider(transactionId, data);
      
      // Update transaction with provider info
      await db.collection(COLLECTIONS.BILL_TRANSACTIONS).doc(transactionId).update({
        providerId: providerResult.providerId,
        environment: providerResult.environment,
        providerReference: providerResult.response.providerReference,
        rawResponse: providerResult.response.rawResponse,
        updatedAt: admin.firestore.Timestamp.now(),
      });
      
      console.log(`📡 Provider response received from ${providerResult.providerId}`);
      
      // ========================================================================
      // STEP 8: EVALUATE RESPONSE RULES
      // ========================================================================
      
      const ruleEvaluation = await evaluateResponse(
        providerResult.providerId,
        data.billType,
        providerResult.response.rawResponse || {}
      );
      
      let finalStatus: TransactionStatus;
      let needsReview = false;
      
      if (ruleEvaluation.matched) {
        // Rule matched - use resolved status
        finalStatus = ruleEvaluation.resolvedStatus === 'success'
          ? TransactionStatus.SUCCESS
          : ruleEvaluation.resolvedStatus === 'failed'
          ? TransactionStatus.FAILED
          : TransactionStatus.PENDING;
        
        console.log(`✅ Rule matched: ${ruleEvaluation.matchedRuleId}`);
        console.log(`   Resolved status: ${finalStatus}`);
      } else {
        // No rule matched - queue for review
        needsReview = true;
        finalStatus = TransactionStatus.PENDING;
        
        await queueForReview({
          transactionId,
          providerId: providerResult.providerId,
          billType: data.billType,
          environment: providerResult.environment,
          userId,
          amount: data.amount,
          recipient: data.recipient,
          rawResponse: providerResult.response.rawResponse || {},
          httpStatus: providerResult.response.httpStatus,
        });
        
        console.log(`⚠️ No matching rule - queued for admin review`);
      }
      
      // ========================================================================
      // STEP 9: UPDATE TRANSACTION STATUS
      // ========================================================================
      
      await db.collection(COLLECTIONS.BILL_TRANSACTIONS).doc(transactionId).update({
        status: finalStatus,
        needsReview,
        matchedRuleId: ruleEvaluation.matchedRuleId,
        updatedAt: admin.firestore.Timestamp.now(),
        completedAt: finalStatus === TransactionStatus.SUCCESS || finalStatus === TransactionStatus.FAILED
          ? admin.firestore.Timestamp.now()
          : null,
      });
      
      // ========================================================================
      // STEP 10: AWARD ZEALPOINTS (success) OR REFUND (failed)
      // ========================================================================
      
      if (finalStatus === TransactionStatus.SUCCESS) {
        // Award points
        const pointsEarned = await awardZealPoints(userId, finalAmount, data.billType, transactionId);
        
        await db.collection(COLLECTIONS.BILL_TRANSACTIONS).doc(transactionId).update({
          pointsEarned,
        });
        
        console.log(`🎉 Awarded ${pointsEarned} ZealPoints`);
      } else if (finalStatus === TransactionStatus.FAILED) {
        // Refund wallet + zealpoints
        await refundWallet(userId, totalCharged, transactionId, 'Bill payment failed');
        
        if (zealPointsToUse > 0) {
          await refundZealPoints(userId, zealPointsToUse, transactionId);
        }
        
        console.log(`🔄 Refunded wallet and ZealPoints`);
      }
      
      // ========================================================================
      // STEP 11: SEND NOTIFICATION
      // ========================================================================
      
      await sendTransactionNotification(userId, transactionId, finalStatus);
      
      // ========================================================================
      // RETURN RESULT
      // ========================================================================
      
      const responseTime = Date.now() - startTime;
      console.log(`⏱️ Total time: ${responseTime}ms`);
      console.log('═══════════════════════════════════════════════════════════');
      
      return {
        success: finalStatus === TransactionStatus.SUCCESS || finalStatus === TransactionStatus.PENDING,
        transactionId,
        status: finalStatus,
        message: finalStatus === TransactionStatus.SUCCESS
          ? 'Payment successful'
          : finalStatus === TransactionStatus.PENDING
          ? 'Payment is being processed'
          : 'Payment failed',
        needsReview,
      };
      
    } catch (error: any) {
      console.error('❌ processBillPayment error:', error);
      
      // Return user-friendly error
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: error.message || 'An error occurred',
        error: error.message,
      };
    }
  }
);

// Helper functions (implementations in separate files)
async function checkSufficientBalance(userId: string, requiredAmount: number): Promise<boolean> {
  // Implementation in wallet/walletService.ts
  return true;  // Placeholder
}

async function sendTransactionNotification(
  userId: string,
  transactionId: string,
  status: TransactionStatus
): Promise<void> {
  // Implementation in notifications/
  console.log(`📲 Notification sent: ${status}`);
}

async function refundZealPoints(
  userId: string,
  amount: number,
  transactionId: string
): Promise<void> {
  // Implementation in zealpoints/zealPointsService.ts
  console.log(`💎 Refunded ${amount} ZealPoints`);
}
```

---

## 📊 Data Migration Strategy

### **Backward Compatibility Plan**

**Phase 1: Dual-Write Period (2 weeks)**
- New system writes to new collections (billTransactions, etc.)
- Keep writing to old collections (bill_payment_transactions) for read compatibility
- Flutter app reads from BOTH old and new collections (union)

**Phase 2: Migration Script**
- Copy existing transactions from `bill_payment_transactions` → `billTransactions`
- Map old field names to new canonical names
- Map old `BillCategory` values to new `BillType` values:
  - `electricity` → `power`
  - `cable` → `tv`
  - `recharge_pin` stays same

**Phase 3: Cutover (1 week after migration)**
- Stop writing to old collections
- Flutter app reads ONLY from new collections
- Archive old collections

---

## 🧪 Testing Strategy

### **Unit Tests**
- Rule evaluator (all match types: equals, contains, regex)
- Field extraction (nested JSON paths)
- PIN verification (rate limiting, locking)
- Wallet operations (atomic transactions)

### **Integration Tests**
1. **Sandbox Environment Test Suite:**
   - All 5 bill types on VTU.ng sandbox
   - Payscribe sandbox (when ready)
   - Response rule matching
   - Review queue population

2. **Admin Test Suite:**
   - Create response rule
   - Test rule preview
   - Apply rule to queued transaction
   - Switch sandbox → live

### **Load Tests**
- 100 concurrent transactions
- Idempotency under load
- Wallet contention (same user multiple transactions)

---

## 📝 Implementation Checklist

### **Week 1: Foundation**
- [ ] Create constants modules (billTypes, statuses, providers)
- [ ] Create TypeScript types (transaction, provider, responseRule)
- [ ] Create Flutter constants/models (matching backend)
- [ ] Setup Firebase Secret Manager
- [ ] Create secretsManager.ts, payscribeSecrets.ts, vtungSecrets.ts
- [ ] Run initialization script (Firestore collections)

### **Week 2: Core Services**
- [ ] Security layer (authCheck, pinVerification, walletFreezeCheck, idempotencyCheck)
- [ ] Wallet service (debit, refund, ledger)
- [ ] ZealPoints service (calculate, award, deduct)
- [ ] Profit calculation service
- [ ] Rule evaluator + response parser
- [ ] Review queue manager

### **Week 3: Providers & Orchestrator**
- [ ] VTU.ng standalone function (vtungBillFunction)
- [ ] VTU.ng client + mapper
- [ ] Provider router (billRoutingRules evaluation)
- [ ] Main orchestrator (processBillPayment)
- [ ] Admin endpoints (getPendingResponses, testRule, createRule)

### **Week 4: Flutter Migration & Testing**
- [ ] Update Flutter models to match new constants
- [ ] Split bill_detail_screens.dart into separate screens
- [ ] Update repository to call processBillPayment
- [ ] Update UI to show pending/needsReview states
- [ ] Integration tests (sandbox)
- [ ] Load tests

### **Week 5: Deployment & Migration**
- [ ] Deploy to staging
- [ ] Run data migration script
- [ ] Dual-write period (2 weeks)
- [ ] Monitor errors
- [ ] Admin response review (create rules for unmatched patterns)
- [ ] Cutover to new system

---

## 🎯 Success Criteria

### **Technical Goals**
✅ Zero hardcoded provider logic in orchestrator
✅ All credentials in Firebase Secret Manager
✅ 100% rule coverage (no unhandled responses after 1 month)
✅ <2 second average transaction time
✅ Zero duplicate transactions (idempotency working)
✅ Zero wallet balance inconsistencies

### **Business Goals**
✅ Support 100,000+ users
✅ Add new provider in <1 day
✅ Switch provider without code deployment
✅ Admin can resolve unmatched responses in <5 minutes

---

## ⚠️ Breaking Changes & Migration Notes

### **Field Name Changes**
| Old                      | New                |
|--------------------------|--------------------|
| `bill_category`          | `billType`         |
| `transaction_id`         | `transactionId`    |
| `user_id`                | `userId`           |
| `provider_reference`     | `providerReference`|
| `created_at`             | `createdAt`        |
| `BillCategory.ELECTRICITY`| `BillType.POWER`  |
| `BillCategory.CABLE_TV`  | `BillType.TV`      |

### **Status Changes**
| Old                      | New                |
|--------------------------|--------------------|
| `completed`              | `success`          |
| `processing`             | `pending`          |

### **Collection Renames**
| Old                            | New                       |
|--------------------------------|---------------------------|
| `bill_payment_transactions`    | `billTransactions`        |
| (not exist)                    | `providerConfigs`         |
| (not exist)                    | `billRoutingRules`        |
| (not exist)                    | `responseRules`           |
| `unsupported_api_responses`    | `responseReviewQueue`     |

---

## 📚 Documentation Requirements

### **For Developers:**
- Provider integration guide (how to add new provider)
- Response rule creation guide
- Testing guide (sandbox setup)

### **For Admins:**
- Admin panel user guide
- Response review workflow
- Provider switching guide
- Sandbox → Live migration checklist

---

## 🚀 Next Steps

1. **Review & Approve Plan** - Stakeholder sign-off
2. **Setup Firebase Secrets** - Add all sandbox/live credentials
3. **Begin Week 1 Implementation** - Constants & types
4. **Daily Standup** - Track progress against checklist
5. **Weekly Demo** - Show working modules

---

**Document Version:** 1.0  
**Last Updated:** December 3, 2024  
**Author:** AI Assistant (Kiro)  
**Status:** Ready for Implementation

