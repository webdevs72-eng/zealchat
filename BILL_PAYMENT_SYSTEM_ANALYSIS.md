# ZealChat Bill Payment System - Complete Analysis

## 📋 Table of Contents
1. [System Overview](#system-overview)
2. [Architecture](#architecture)
3. [Bill Payment Categories](#bill-payment-categories)
4. [Payment Flow](#payment-flow)
5. [Data Models](#data-models)
6. [Frontend Components](#frontend-components)
7. [Backend (Cloud Functions)](#backend-cloud-functions)
8. [Security & PIN System](#security--pin-system)
9. [Wallet Integration](#wallet-integration)
10. [ZealPoints System](#zealpoints-system)
11. [Transaction Management](#transaction-management)
12. [Provider Integration (VTU.ng)](#provider-integration-vtung)
13. [Error Handling](#error-handling)
14. [Admin Features](#admin-features)

---

## 🎯 System Overview

ZealChat's bill payment system is a comprehensive utility payment platform integrated into the chat application, enabling users to:
- Purchase airtime
- Buy data bundles
- Pay electricity bills
- Subscribe to cable TV
- Print recharge cards
- Fund betting accounts

**Key Features:**
- Real-time wallet balance management
- PIN-secured transactions
- ZealPoints loyalty rewards system
- Profit margin calculation
- Transaction history with receipts
- Saved beneficiaries
- Real-time transaction status tracking

---

## 🏗️ Architecture

### **Tech Stack**
- **Frontend:** Flutter (Dart)
- **Backend:** Firebase Cloud Functions (TypeScript)
- **Database:** Cloud Firestore
- **Real-time DB:** Firebase Realtime Database
- **API Provider:** VTU.ng (Payscribe SDK)
- **State Management:** Riverpod

### **Architecture Pattern**
```
┌─────────────────┐
│  Flutter App    │
│  (User Layer)   │
└────────┬────────┘
         │
         │ Riverpod Providers
         ▼
┌─────────────────┐
│  Bill Payment   │
│    Service      │
└────────┬────────┘
         │
         │ Cloud Functions
         ▼
┌─────────────────┐
│  Firebase       │
│  Functions      │
│  (Business      │
│   Logic)        │
└────────┬────────┘
         │
         ├─── Wallet Balance (Firestore)
         ├─── Transaction Records (Firestore)
         ├─── ZealPoints System (Firestore)
         └─── VTU.ng API (External)
```

---

## 📱 Bill Payment Categories

### **1. Airtime Top-Up**
- **Networks:** MTN, Airtel, Glo, 9Mobile
- **Amount Range:** ₦50 - ₦50,000
- **Features:**
  - Direct phone number recharge
  - Quick amount presets (₦100, ₦500, ₦1000, ₦2000, ₦5000)
  - Support for any Nigerian phone number
- **Profit Margin:** 3-5% (configurable)

### **2. Data Bundles**
- **Networks:** MTN, Airtel, Glo, 9Mobile
- **Features:**
  - Dynamic plan loading from VTU.ng
  - Plans display: Name, Amount, Validity period
  - Network-specific data bundles
  - Price includes 10% profit margin
- **Plans Example:**
  - 500MB - 1 day
  - 1GB - 7 days
  - 2GB - 30 days
  - etc.

### **3. Electricity Payments**
- **Supported DISCOs:**
  - Ikeja Electric (IKEDC)
  - Eko Electric (EKEDC)
  - Abuja Electric (AEDC)
  - Port Harcourt Electric (PHEDC)
  - Ibadan Electric (IBEDC)
  - Enugu Electric (EEDC)
  - Kaduna Electric
  - Kano Electric
  - Jos Electric
  - Aba Electric
  - Benin Electric
- **Meter Types:** Prepaid, Postpaid
- **Features:**
  - Customer validation
  - Meter number verification
  - Token generation (prepaid)
  - Customer name display

### **4. Cable TV Subscriptions**
- **Providers:** DStv, GOtv, StarTimes, Showmax
- **Features:**
  - Smartcard/IUC validation
  - Customer name verification
  - Current subscription status
  - Due date display
  - Bouquet/Plan selection

### **5. Recharge Card Printing**
- **Networks:** MTN, Airtel, Glo, 9Mobile
- **Features:**
  - Bulk printing (1-100 cards)
  - Denominations: ₦100 - ₦10,000
  - Display name customization
  - E-PIN delivery

### **6. Betting Wallet Funding**
- **Supported Platforms:**
  - Bet9ja
  - 1xBet
  - SportyBet
  - Other major betting platforms
- **Features:**
  - Direct account funding
  - Customer ID validation

---

## 🔄 Payment Flow

### **Standard Transaction Flow:**

```
1. User Selects Bill Type
         ↓
2. Enter Details (Phone/Meter/Smartcard)
         ↓
3. [Optional] Customer Validation
         ↓
4. Select Amount/Plan
         ↓
5. Navigate to Purchase Summary Screen
         ↓
6. [Optional] Apply ZealPoints Discount
         ↓
7. Enter 4-Digit Transaction PIN
         ↓
8. PIN Validation
         ↓
9. Balance Check (Firestore wallet_balances)
         ↓
10. Create Transaction Record (status: processing)
         ↓
11. [If ZealPoints Used] Deduct Points
         ↓
12. Debit User Wallet (Firestore)
         ↓
13. Call VTU.ng API
         ↓
14. Process VTU.ng Response
    ├─ Success → Update transaction (status: completed)
    │            Award ZealPoints
    │            Send notification
    │            Show receipt
    │
    ├─ Failure → Update transaction (status: failed)
    │            Refund wallet
    │            Refund ZealPoints (if used)
    │            Send notification
    │
    └─ Processing → Update transaction (status: processing)
                     Queue for status check
                     Send notification
```

### **Key Checkpoints:**
1. **Authentication Check:** Verify user is logged in
2. **PIN Status Check:** Ensure user has set up PIN
3. **PIN Verification:** Validate 4-digit PIN (hashed comparison)
4. **Wallet Freeze Check:** Ensure wallet is not frozen
5. **Balance Validation:** Verify sufficient funds
6. **ZealPoints Validation:** Check if user has enough points (if using)
7. **Provider Validation:** Verify meter/smartcard/phone with VTU.ng
8. **Transaction Creation:** Atomic write to Firestore
9. **API Call:** Execute payment via VTU.ng
10. **Status Update:** Update transaction based on response

---

## 📊 Data Models

### **BillPaymentTransaction**
```dart
class BillPaymentTransaction {
  final String id;                      // Firestore document ID
  final String userId;                  // Owner of transaction
  final BillCategory category;          // airtime, data, cable, electricity
  final String provider;                // Network/DISCO/Cable Provider
  final String recipient;               // Phone/Meter/Smartcard number
  final double amount;                  // Bill amount (after discount)
  final double profit;                  // Platform profit
  final double totalCharged;            // amount + profit
  final String? variationCode;          // Plan/Package code
  final TransactionStatus status;       // pending/processing/completed/failed
  final String? strowalletReference;    // VTU.ng transaction reference
  final String? token;                  // Electricity token (if applicable)
  final String? errorMessage;           // Error details
  final Map<String, dynamic> metadata;  // Additional data
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? completedAt;
}
```

### **BillProduct**
```dart
class BillProduct {
  final String id;
  final BillCategory category;
  final String provider;
  final String name;                    // "1GB Data - 30 Days"
  final String variationCode;           // Plan identifier
  final double amount;                  // Price
  final String? validity;               // "30 days"
  final String? description;
  final bool enabled;
  final DateTime createdAt;
  final DateTime updatedAt;
}
```

### **SavedBeneficiary**
```dart
class SavedBeneficiary {
  final String id;
  final String userId;
  final BillCategory category;
  final String provider;
  final String recipient;              // Phone/Meter/Smartcard
  final String label;                  // "Mom's MTN", "Home DSTV"
  final Map<String, dynamic>? metadata;
  final DateTime createdAt;
  final DateTime lastUsedAt;
}
```

### **Enums**
```dart
enum BillCategory {
  airtime, data, cable, electricity, rechargeCard
}

enum TransactionStatus {
  pending, processing, completed, failed, refunded, timeout
}

enum MobileNetwork {
  mtn, airtel, glo, nineMobile
}

enum MeterType {
  prepaid, postpaid
}
```

---

## 🎨 Frontend Components

### **Screens**

#### **1. Bill Categories Screen**
- **Path:** `/bills`
- **File:** `lib/features/bill_payments/screens/bill_categories_screen.dart`
- **Features:**
  - Grid of bill payment options
  - Quick access to transaction history
  - Wallet balance display
  - Category icons with labels

#### **2. Bill Detail Screens**
- **Airtime Screen:** `lib/features/bill_payments/screens/bill_detail_screens.dart`
  - Network selection (MTN, Airtel, Glo, 9Mobile)
  - Phone number input
  - Amount input with quick presets
  - PIN status check before proceeding

- **Data Purchase Screen:** 
  - Network selection with colored buttons
  - Phone number input
  - Dynamic plan loading from Cloud Function
  - Plan display with validity and price
  - Loading/error states

- **Electricity Purchase Screen:**
  - DISCO selection
  - Meter type selection (Prepaid/Postpaid)
  - Meter number input
  - Customer validation
  - Amount input

- **Cable TV Purchase Screen:**
  - Provider selection (DStv, GOtv, etc.)
  - Smartcard/IUC input
  - Customer validation with current subscription
  - Plan/Bouquet selection
  - Optional phone number

#### **3. Purchase Summary Screen**
- **Path:** `/bills/summary`
- **File:** `lib/features/bill_payments/screens/purchase_summary_screen.dart`
- **Features:**
  - Transaction summary card
  - Service details display
  - Wallet balance check
  - **ZealPoints Redemption Widget:**
    - View available points
    - Calculate discount
    - Apply points to bill
    - Show final amount after discount
  - **4-Digit PIN Entry:**
    - 4 separate input fields
    - Auto-focus next field
    - Obscured text
    - Validation before proceeding
  - Final amount calculation
  - Security notice
  - Confirm Purchase button

#### **4. Transaction Receipt Screen**
- **Path:** `/bills/receipt/:transactionId`
- **File:** `lib/features/bill_payments/screens/transaction_receipt_screen.dart`
- **Features:**
  - Success/Failure status indicator
  - Transaction details
  - Receipt sharing
  - Download/Save receipt
  - Return to home

#### **5. Transaction History Screen**
- **Path:** `/bills/history`
- **File:** `lib/features/bill_payments/screens/transaction_history_screen.dart`
- **Features:**
  - Chronological transaction list
  - Filter by category
  - Search functionality
  - Pull to refresh
  - Tap to view receipt

### **Widgets**

#### **ZealPoint Redemption Widget**
- **File:** `lib/features/zealpoints/widgets/zealpoint_redemption_widget.dart`
- **Features:**
  - Display available points balance
  - Calculate maximum redeemable points
  - Real-time discount calculation
  - Toggle to enable/disable redemption
  - Points input field with validation
  - Conversion rate display (10 points = ₦1)
  - Maximum discount percentage enforcement (50%)

---

## ⚙️ Backend (Cloud Functions)

### **Core Purchase Functions**

#### **1. purchaseAirtime**
- **File:** `functions/src/billPayment/purchaseAirtime.ts`
- **Flow:**
  1. Authenticate user
  2. Validate inputs (phone, amount, network)
  3. Verify PIN (hashed or legacy)
  4. Calculate ZealPoints discount (if applicable)
  5. Calculate profit margin
  6. Check wallet balance
  7. Create transaction record (status: processing)
  8. Deduct ZealPoints (if used)
  9. Debit wallet
  10. Call VTU.ng API
  11. Process response:
      - **Success:** Update transaction, award ZealPoints, record ledger
      - **Failure:** Refund wallet, refund ZealPoints, update transaction
      - **Processing:** Queue for status requery
  12. Send notification
  13. Return result

#### **2. purchaseData**
- **File:** `functions/src/billPayment/purchaseData.ts`
- **Similar flow to purchaseAirtime**
- **Additional:**
  - Plan/variation code validation
  - Service ID mapping (mtn-data, airtel-data, etc.)
  - 10% profit margin on data plans

#### **3. purchaseElectricity**
- **File:** `functions/src/billPayment/purchaseElectricity.ts`
- **Additional Steps:**
  - Customer validation (meter verification)
  - Meter type handling (prepaid/postpaid)
  - Token generation for prepaid meters
  - DISCO service code mapping

#### **4. purchaseCableTV**
- **File:** `functions/src/billPayment/purchaseCableTV.ts`
- **Additional Steps:**
  - Smartcard validation
  - Current subscription check
  - Subscription type handling (new/renew/change)
  - Bouquet/plan validation

#### **5. printRechargePins**
- **Features:**
  - Bulk E-PIN generation
  - Display name customization
  - Multiple network support
  - PIN delivery via email/SMS

#### **6. fundBettingWallet**
- **Features:**
  - Customer ID validation
  - Direct account funding
  - Multiple platform support

### **Supporting Functions**

#### **fetchDataPlans**
```typescript
// Fetches available data plans from VTU.ng
// Caches plans in Firestore for performance
// Returns: { success: boolean, plans: DataPlan[] }
```

#### **validateBillCustomer**
```typescript
// Validates meter numbers, smartcards, etc.
// Calls VTU.ng verification endpoint
// Returns: { success: boolean, customer_name: string, details: {...} }
```

#### **getTransactionStatus**
```typescript
// Queries VTU.ng for transaction status
// Used for processing/unknown transactions
// Updates Firestore based on current status
```

---

## 🔒 Security & PIN System

### **PIN Architecture**

#### **New System (Hashed PINs)**
- **Storage:** `users/{uid}` document
- **Fields:**
  - `pin_hash`: bcrypt hashed PIN (salt rounds: 10)
  - `pin_created_at`: Timestamp
  - `pin_updated_at`: Timestamp
  - `pin_failed_attempts`: Number of failed attempts
  - `pin_locked_until`: Lock expiration timestamp

#### **PIN Verification Flow:**
```typescript
1. Retrieve user's pin_hash from Firestore
2. Check if PIN is locked (too many failed attempts)
3. Compare provided PIN with stored hash using bcrypt
4. If match:
   - Reset failed attempts to 0
   - Proceed with transaction
5. If mismatch:
   - Increment failed attempts
   - If attempts >= 5: Lock PIN for 30 minutes
   - Return error with remaining attempts
```

#### **PIN Setup Flow:**
1. User navigates to `/pin/setup`
2. Enter 4-digit PIN
3. Confirm PIN (re-enter)
4. Backend hashes PIN with bcrypt
5. Store `pin_hash` in Firestore
6. Navigate back to transaction

#### **Legacy Support:**
- System falls back to plain-text PIN comparison if no `pin_hash` exists
- Gradual migration as users perform transactions

### **Security Features**
- ✅ Hashed PIN storage (bcrypt)
- ✅ Rate limiting (5 attempts, 30-minute lockout)
- ✅ No PIN in logs (masked as `****`)
- ✅ HTTPS-only Cloud Functions
- ✅ Firebase Authentication required
- ✅ User ID verification (context.auth.uid)
- ✅ Firestore Security Rules enforcement

---

## 💰 Wallet Integration

### **Wallet Balance Management**

#### **Firestore Collection: `wallet_balances`**
```typescript
{
  userId: string,              // Document ID
  balance: number,             // Current balance
  currency: 'NGN',
  last_updated: Timestamp,
  frozen: boolean,             // Admin can freeze wallet
  freeze_reason: string?,
}
```

#### **Real-time Balance Listening**
```dart
Stream<double> listenToWalletBalance() {
  return _firestore
    .collection('wallet_balances')
    .doc(userId)
    .snapshots()
    .map((snapshot) => snapshot.data()?['balance'] ?? 0.0);
}
```

#### **Wallet Operations**

**Debit Wallet:**
```typescript
async function debitWallet(
  userId: string,
  amount: number,
  reference: string,
  purpose: string,
  metadata: object
): Promise<void> {
  // 1. Start Firestore transaction
  // 2. Check current balance
  // 3. Verify sufficient funds
  // 4. Update balance (balance - amount)
  // 5. Record wallet transaction
  // 6. Update last_updated timestamp
  // 7. Commit transaction
}
```

**Refund Wallet:**
```typescript
async function refundWallet(
  userId: string,
  amount: number,
  originalReference: string,
  reason: string
): Promise<void> {
  // 1. Start Firestore transaction
  // 2. Update balance (balance + amount)
  // 3. Record refund transaction
  // 4. Update last_updated timestamp
  // 5. Commit transaction
}
```

#### **Wallet Transactions Collection: `wallet_transactions`**
```typescript
{
  user_id: string,
  type: 'credit' | 'debit',
  amount: number,
  balance_before: number,
  balance_after: number,
  reference: string,           // Unique transaction reference
  purpose: string,             // 'airtime', 'data', 'refund', etc.
  status: string,              // 'completed', 'pending', 'failed'
  metadata: object,            // Additional details
  created_at: Timestamp,
}
```

#### **Balance Check Before Transaction**
```typescript
async function hasSufficientBalance(
  userId: string,
  requiredAmount: number
): Promise<{ sufficient: boolean, current_balance: number }> {
  const walletDoc = await db.collection('wallet_balances')
    .doc(userId)
    .get();
  
  const currentBalance = walletDoc.data()?.balance || 0;
  
  return {
    sufficient: currentBalance >= requiredAmount,
    current_balance: currentBalance,
  };
}
```

### **Wallet Freeze Feature (Admin)**
- Admins can freeze user wallets
- Frozen wallets cannot perform transactions
- Freeze reason displayed to user
- Unfreeze requires admin action

---

## 🎁 ZealPoints System

### **Overview**
ZealPoints is a loyalty rewards system that allows users to:
- Earn points on successful bill payments
- Redeem points for discounts on future bills
- Track point balance and transaction history
- View earning/spending statistics

### **ZealPoints Settings**
**Firestore: `admin_settings/zealpoint_settings`**
```typescript
{
  system_enabled: boolean,              // Global on/off switch
  allow_earning: boolean,               // Can users earn points?
  allow_redemption: boolean,            // Can users redeem points?
  earning_rate: number,                 // Points per ₦100 spent (default: 10)
  redemption_rate: number,              // Points per ₦1 discount (default: 10)
  min_earning_amount: number,           // Min bill amount to earn (default: ₦100)
  min_redemption_points: number,        // Min points to redeem (default: 100)
  max_discount_percentage: number,      // Max % of bill (default: 50%)
  expiry_days: number | null,           // Points expiration (null = never)
}
```

### **Earning Points**
```typescript
// Formula: (amount / 100) * earning_rate
// Example: ₦1,000 bill × 10 points per ₦100 = 100 points

async function calculatePointsEarned(
  amount: number,
  settings: ZealPointSettings
): Promise<number> {
  if (!settings.system_enabled || !settings.allow_earning) return 0;
  if (amount < settings.min_earning_amount) return 0;
  
  return Math.floor((amount / 100) * settings.earning_rate);
}
```

### **Redeeming Points**
```typescript
// Formula: points_to_use / redemption_rate = discount_amount
// Example: 500 points ÷ 10 = ₦50 discount

async function calculatePointDiscount(
  billAmount: number,
  pointsToUse: number,
  settings: ZealPointSettings
): Promise<{
  points_to_deduct: number,
  discount_amount: number,
  final_bill_amount: number
}> {
  // 1. Calculate discount: pointsToUse / redemption_rate
  const rawDiscount = pointsToUse / settings.redemption_rate;
  
  // 2. Apply max discount percentage limit
  const maxDiscount = billAmount * (settings.max_discount_percentage / 100);
  const cappedDiscount = Math.min(rawDiscount, maxDiscount);
  
  // 3. Calculate actual points to deduct
  const actualPoints = cappedDiscount * settings.redemption_rate;
  
  // 4. Calculate final bill amount
  const finalAmount = billAmount - cappedDiscount;
  
  return {
    points_to_deduct: actualPoints,
    discount_amount: cappedDiscount,
    final_bill_amount: finalAmount,
  };
}
```

### **ZealPoint Balance**
**Firestore: `zealpoint_balances/{userId}`**
```typescript
{
  user_id: string,
  balance: number,                      // Current points balance
  total_earned: number,                 // Lifetime points earned
  total_spent: number,                  // Lifetime points spent
  total_expired: number,                // Expired points
  last_earned_at: Timestamp,
  last_spent_at: Timestamp,
  last_updated: Timestamp,
}
```

### **ZealPoint Transactions**
**Firestore: `zealpoint_transactions`**
```typescript
{
  user_id: string,
  type: 'earned' | 'spent' | 'gift' | 'revoke' | 'expired',
  amount: number,                       // Points
  balance_before: number,
  balance_after: number,
  source: string,                       // 'airtime', 'data', etc.
  reference: string,                    // Bill transaction ID
  bill_amount: number?,                 // Associated bill amount
  created_at: Timestamp,
  metadata: object,
}
```

### **Daily Statistics**
**Firestore: `zealpoint_stats_daily/{YYYY-MM-DD}`**
```typescript
{
  date: string,                         // 'YYYY-MM-DD'
  total_earned: number,
  total_spent: number,
  total_expired: number,
  unique_earners: number,
  unique_spenders: number,
  total_transactions: number,
}
```

---

## 📝 Transaction Management

### **Transaction Lifecycle**

```
┌──────────────┐
│   PENDING    │ ← Initial state (not used in current flow)
└──────┬───────┘
       │
       ▼
┌──────────────┐
│  PROCESSING  │ ← Transaction created, API call in progress
└──────┬───────┘
       │
       ├─────── API Success ────────▶ ┌──────────────┐
       │                               │  COMPLETED   │
       │                               └──────────────┘
       │
       ├─────── API Failure ────────▶ ┌──────────────┐
       │                               │    FAILED    │
       │                               └──────┬───────┘
       │                                      │
       │                                      ▼
       │                               ┌──────────────┐
       │                               │   REFUNDED   │ (wallet refunded)
       │                               └──────────────┘
       │
       └─────── API Timeout ────────▶ ┌──────────────┐
                                       │   TIMEOUT    │
                                       └──────────────┘
```

### **Transaction Collection Structure**

**Firestore: `bill_payment_transactions`**
```typescript
{
  id: string,                           // Auto-generated Firestore ID
  user_id: string,
  category: 'airtime' | 'data' | 'cable' | 'electricity' | 'rechargeCard',
  provider: string,                     // 'mtn', 'ikedc', 'dstv', etc.
  recipient: string,                    // Phone/Meter/Smartcard number
  amount: number,                       // Bill amount (after zealpoint discount)
  profit: number,                       // Platform profit
  total_charged: number,                // amount + profit
  variation_code: string?,              // Plan/package identifier
  status: TransactionStatus,
  strowallet_reference: string?,        // VTU.ng transaction reference
  token: string?,                       // Electricity token (if applicable)
  error_message: string?,
  metadata: {
    network: string?,
    service_id: string?,
    phone: string?,
    plan_name: string?,
    meter_type: string?,
    customer_name: string?,
    original_amount: number?,           // Before zealpoint discount
    zealpoints_used: number?,
    zealpoint_discount: number?,
    points_earned: number?,
  },
  created_at: Timestamp,
  updated_at: Timestamp,
  completed_at: Timestamp?,
}
```

### **Transaction Status Tracking**

**Real-time Database: `bill_transaction_status/{transactionId}`**
```json
{
  "status": "processing",
  "last_updated": 1704067200000,
  "retry_count": 0,
  "next_check": 1704067260000
}
```

**Used for:**
- Real-time status updates to client
- Background status polling
- Automatic refunds for failed transactions

---

## 🔌 Provider Integration (VTU.ng)

### **VTU.ng Client**
**File:** `functions/src/helpers/vtuNgClient.ts`

### **API Endpoints Used**

#### **1. Purchase Airtime**
```typescript
POST /api/pay
{
  "request_id": "unique-id",
  "serviceID": "mtn" | "airtel" | "glo" | "9mobile",
  "amount": 100,
  "phone": "08012345678"
}
```

#### **2. Purchase Data**
```typescript
POST /api/pay
{
  "request_id": "unique-id",
  "serviceID": "mtn-data",
  "billersCode": "08012345678",
  "variation_code": "mtn-10gb-30days",
  "amount": 2500,
  "phone": "08012345678"
}
```

#### **3. Verify Customer (Electricity/Cable)**
```typescript
POST /api/merchant-verify
{
  "billersCode": "1234567890",          // Meter/Smartcard number
  "serviceID": "ikedc" | "dstv" | "gotv",
  "type": "prepaid" | "postpaid"        // For electricity
}

// Response:
{
  "code": "000",
  "content": {
    "Customer_Name": "John Doe",
    "Address": "123 Street",
    "Current_Bouquet": "DStv Compact",    // Cable TV
    "Due_Date": "2024-01-31"              // Cable TV
  }
}
```

#### **4. Purchase Electricity**
```typescript
POST /api/pay
{
  "request_id": "unique-id",
  "serviceID": "ikedc",
  "billersCode": "1234567890",          // Meter number
  "variation_code": "prepaid" | "postpaid",
  "amount": 5000,
  "phone": "08012345678"
}

// Response includes:
{
  "purchased_code": "1234-5678-9012-3456",  // Electricity token
  ...
}
```

#### **5. Purchase Cable TV**
```typescript
POST /api/pay
{
  "request_id": "unique-id",
  "serviceID": "dstv",
  "billersCode": "1234567890",          // Smartcard number
  "variation_code": "dstv-compact",
  "amount": 7900,
  "phone": "08012345678",
  "subscription_type": "renew" | "change"
}
```

#### **6. Get Data Variations**
```typescript
GET /api/service-variations?serviceID=mtn-data

// Response:
{
  "content": {
    "variations": [
      {
        "variation_code": "mtn-10gb-30days",
        "name": "10GB - 30 Days",
        "variation_amount": "2500",
        "fixedPrice": "Yes"
      },
      ...
    ]
  }
}
```

#### **7. Requery Transaction**
```typescript
POST /api/requery
{
  "request_id": "original-request-id"
}

// Returns current transaction status
```

### **Response Status Handling**

#### **Recognized Success Patterns:**
```typescript
function isRecognizedSuccess(response: any): boolean {
  // Response code is '000' or 'success'
  if (response.code === '000' || response.code === 'success') return true;
  
  // Response status is true
  if (response.response_description?.toLowerCase().includes('successful')) return true;
  
  return false;
}
```

#### **Recognized Failure Patterns:**
```typescript
function isRecognizedFailure(response: any): boolean {
  const failureCodes = ['001', '002', '003', 'failed', 'error'];
  if (failureCodes.includes(response.code)) return true;
  
  if (response.response_description?.toLowerCase().includes('failed')) return true;
  if (response.response_description?.toLowerCase().includes('insufficient')) return true;
  
  return false;
}
```

#### **Processing Status:**
```typescript
function isProcessingStatus(response: any): boolean {
  if (response.code === 'pending' || response.code === 'processing') return true;
  if (response.response_description?.toLowerCase().includes('processing')) return true;
  
  return false;
}
```

### **Error Handling**

#### **Insufficient Funds (VTU.ng)**
- Triggers admin alert
- Transaction marked as failed
- User wallet refunded
- Admin receives notification with:
  - User details
  - Transaction amount
  - Current VTU.ng balance estimate

#### **Unknown Response Format**
- Logged to `unsupported_api_responses` collection
- Admin receives alert
- Transaction marked as processing
- Queued for manual review

---

## ⚠️ Error Handling

### **User-Friendly Error Messages**

**File:** `lib/core/utils/error_handler.dart`

```dart
class ErrorHandler {
  static String getUserFriendlyMessage(dynamic error) {
    // Firebase Functions errors
    if (error is FirebaseFunctionsException) {
      switch (error.code) {
        case 'unauthenticated':
          return 'Please log in to continue';
        case 'permission-denied':
          return 'Invalid PIN. Please try again';
        case 'invalid-argument':
          return 'Invalid input. Please check your details';
        case 'failed-precondition':
          return error.message ?? 'Transaction cannot be completed';
        case 'unavailable':
          return 'Service temporarily unavailable. Please try again';
        default:
          return error.message ?? 'An error occurred';
      }
    }
    
    // Network errors
    if (error.toString().contains('SocketException') || 
        error.toString().contains('NetworkException')) {
      return 'No internet connection';
    }
    
    return 'An unexpected error occurred';
  }
  
  static ErrorCategory getErrorCategory(dynamic error) {
    // Returns: network, authentication, validation, server, unknown
  }
}
```

### **Error Categories**

1. **Authentication Errors**
   - User not logged in
   - Session expired
   - Invalid token

2. **Validation Errors**
   - Invalid phone number
   - Invalid amount
   - Invalid meter/smartcard number
   - Customer not found

3. **Business Logic Errors**
   - Insufficient balance
   - Insufficient ZealPoints
   - PIN locked
   - Wallet frozen

4. **Provider Errors**
   - VTU.ng API failure
   - Service unavailable
   - Invalid service ID
   - Customer validation failed

5. **Network Errors**
   - No internet connection
   - Timeout
   - Connection refused

### **Retry Logic**

#### **Transaction Status Polling**
```typescript
async function pollTransactionStatus(transactionId: string): Promise<void> {
  const maxRetries = 5;
  const retryInterval = 60000; // 1 minute
  
  for (let attempt = 1; attempt <= maxRetries; attempt++) {
    await new Promise(resolve => setTimeout(resolve, retryInterval));
    
    const status = await requeryVTUTransaction(transactionId);
    
    if (status === 'completed' || status === 'failed') {
      await updateTransactionStatus(transactionId, status);
      break;
    }
  }
}
```

---

## 👨‍💼 Admin Features

### **Admin Settings**

**Firestore: `admin_settings/bill_payment_settings`**
```typescript
{
  bill_payment_enabled: boolean,        // Global on/off switch
  maintenance_mode: boolean,            // Maintenance mode flag
  min_airtime_amount: number,           // ₦50
  max_airtime_amount: number,           // ₦50,000
  min_data_amount: number,
  max_data_amount: number,
  min_electricity_amount: number,
  max_electricity_amount: number,
  default_profit_percentage: number,    // 5%
  
  profit_settings: {
    airtime: {
      mode: 'percentage' | 'fixed',
      value: 5,
      min_profit: 10,
      max_profit_percentage: 20,
    },
    data: {
      mode: 'percentage',
      value: 10,
    },
    // ... other categories
  },
}
```

### **Profit Configuration**

**Per-Category Profit Modes:**
1. **Percentage Mode:** `profit = amount × (percentage / 100)`
2. **Fixed Mode:** `profit = fixed_amount`
3. **Hybrid Mode:** `profit = max(percentage_profit, min_fixed_amount)`

### **Admin Alerts**

#### **Insufficient VTU.ng Balance**
```typescript
// Triggered when VTU.ng returns insufficient funds error
// Sent to: admin_emails (from admin_settings)
// Contains:
// - Current estimated VTU.ng balance
// - Failed transaction details
// - User information
// - Recommended action
```

#### **Unknown API Response**
```typescript
// Triggered when VTU.ng returns unexpected response format
// Logged to: unsupported_api_responses collection
// Email sent to admins with:
// - API endpoint
// - Request payload
// - Response data
// - Transaction ID for manual processing
```

### **Admin Screens**

#### **Bill Payment Dashboard**
- Total transactions (today/week/month)
- Total revenue (profit)
- Category breakdown
- Success/failure rates
- VTU.ng balance estimate

#### **Transaction Management**
- View all transactions
- Filter by status/category/date
- Manually mark as completed/failed
- Issue refunds
- Download reports

#### **Settings Management**
- Enable/disable bill payments
- Configure profit margins
- Set transaction limits
- Manage ZealPoints settings
- Freeze/unfreeze user wallets

---

## 📊 Key Metrics & Statistics

### **User Statistics**

```dart
// Total spending by category
Future<Map<BillCategory, double>> getSpendingByCategory()

// Recent transaction count
Future<int> getRecentTransactionsCount({int days = 30})

// Saved beneficiaries count
Future<int> getSavedBeneficiariesCount()
```

### **Admin Analytics**

**Firestore: `bill_payment_stats_daily/{YYYY-MM-DD}`**
```typescript
{
  date: string,
  total_transactions: number,
  successful_transactions: number,
  failed_transactions: number,
  total_amount: number,
  total_profit: number,
  
  by_category: {
    airtime: { count: number, amount: number, profit: number },
    data: { count: number, amount: number, profit: number },
    // ... other categories
  },
  
  unique_users: number,
  new_users: number,                    // First-time bill payers
}
```

---

## 🔄 Real-time Features

### **1. Wallet Balance Updates**
```dart
// Listen to real-time balance changes
Stream<double> listenToWalletBalance() {
  return firestore
    .collection('wallet_balances')
    .doc(userId)
    .snapshots()
    .map((doc) => doc.data()?['balance'] ?? 0.0);
}
```

### **2. Transaction Status Updates**
```dart
// Listen to transaction status changes
Stream<TransactionStatus?> listenToTransactionStatus(String transactionId) {
  return realtimeDb
    .ref('bill_transaction_status/$transactionId/status')
    .onValue
    .map((event) => TransactionStatus.fromString(event.snapshot.value));
}
```

### **3. ZealPoints Balance Updates**
```dart
// Listen to ZealPoints balance changes
Stream<ZealPointBalance> listenToZealPointBalance() {
  return firestore
    .collection('zealpoint_balances')
    .doc(userId)
    .snapshots()
    .map((doc) => ZealPointBalance.fromJson(doc.data()));
}
```

---

## 🚀 Performance Optimizations

### **1. Data Plan Caching**
- VTU.ng plans cached in Firestore for 24 hours
- Reduces API calls
- Faster plan loading

### **2. Beneficiary Management**
- Frequently used recipients saved
- Quick access from history
- One-tap recharge

### **3. Batch Operations**
- Multiple transactions processed in parallel (where applicable)
- Atomic Firestore updates

### **4. Lazy Loading**
- Transaction history paginated
- Load more on scroll
- 50 transactions per page

---

## 🛡️ Firestore Security Rules

**Relevant Rules for Bill Payments:**

```javascript
// Bill Payment Transactions
match /bill_payment_transactions/{transactionId} {
  // User can read their own transactions
  allow read: if isAuthenticated() && 
                 resource.data.user_id == request.auth.uid;
  
  // Admin can read all
  allow read: if isAdmin();
  
  // Only Cloud Functions can write
  allow create, update, delete: if false;
}

// Wallet Balances
match /wallet_balances/{userId} {
  // User can read their own balance
  allow read: if isAuthenticated() && request.auth.uid == userId;
  
  // Admin can read all
  allow read: if isAdmin();
  
  // Only Cloud Functions can write
  allow create, update, delete: if false;
}

// ZealPoint Balances
match /zealpoint_balances/{userId} {
  // User can read their own balance
  allow read: if isAuthenticated() && request.auth.uid == userId;
  
  // Admin can read all
  allow read: if isAdmin();
  
  // Only Cloud Functions can write
  allow create, update, delete: if false;
}

// Admin Settings (Read-only for users)
match /admin_settings/{settingId} {
  allow read: if isAuthenticated();
  allow write: if isAdmin();
}
```

---

## 📱 User Experience Flow

### **Example: Airtime Purchase**

1. **User opens bill payments from home screen**
   - Sees wallet balance: ₦5,000
   - Sees ZealPoints: 1,250 points

2. **Selects "Airtime Top-Up"**
   - Navigates to airtime screen

3. **Enters details:**
   - Network: MTN
   - Phone: 08012345678
   - Amount: ₦1,000

4. **Checks PIN status:**
   - If no PIN → Prompt to set up PIN
   - If PIN exists → Proceed

5. **Navigates to Purchase Summary:**
   - Shows:
     - Network: MTN
     - Phone: 08012345678
     - Amount: ₦1,000
     - Wallet Balance: ₦5,000
   
6. **ZealPoints Widget:**
   - Available: 1,250 points
   - Max redeemable for this bill: 500 points (50% of ₦1,000)
   - User enters: 500 points
   - Discount: ₦50
   - New amount: ₦950

7. **Final Amount Calculation:**
   - Original Amount: ₦1,000
   - ZealPoint Discount: -₦50
   - **Amount to Pay: ₦950**
   - Profit (5%): ₦47.50
   - **Total Charged: ₦997.50**

8. **Enters PIN:**
   - 4-digit PIN entry
   - PIN validated

9. **Confirms Purchase:**
   - Backend processes transaction
   - Wallet debited: ₦997.50
   - New balance: ₦4,002.50
   - ZealPoints deducted: 500 points
   - New ZealPoints: 750 points

10. **VTU.ng processes airtime:**
    - Airtime delivered to 08012345678
    - Transaction status: Completed

11. **Points earned:**
    - Earning rate: 10 points per ₦100
    - Amount spent: ₦950 (after discount)
    - Points earned: 95 points
    - New ZealPoints: 845 points

12. **Receipt shown:**
    - Transaction successful
    - Reference number
    - Option to share/download
    - Return to home

---

## 🔧 Configuration Files

### **1. Firestore Indexes**
**File:** `firestore.indexes.json`

```json
{
  "indexes": [
    {
      "collectionGroup": "bill_payment_transactions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "user_id", "order": "ASCENDING" },
        { "fieldPath": "created_at", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "bill_payment_transactions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "user_id", "order": "ASCENDING" },
        { "fieldPath": "category", "order": "ASCENDING" },
        { "fieldPath": "created_at", "order": "DESCENDING" }
      ]
    },
    {
      "collectionGroup": "bill_payment_transactions",
      "queryScope": "COLLECTION",
      "fields": [
        { "fieldPath": "user_id", "order": "ASCENDING" },
        { "fieldPath": "status", "order": "ASCENDING" },
        { "fieldPath": "created_at", "order": "DESCENDING" }
      ]
    }
  ]
}
```

### **2. Environment Variables**
**File:** `functions/.env`

```bash
VTU_NG_API_KEY=your_api_key
VTU_NG_SECRET_KEY=your_secret_key
VTU_NG_PUBLIC_KEY=your_public_key
VTU_NG_BASE_URL=https://vtu.ng/wp-json/api/v1

ADMIN_EMAIL=admin@zealchat.com
ADMIN_PHONE=+2348012345678

FIREBASE_PROJECT_ID=your_project_id
```

---

## 📋 Summary

### **Core Capabilities:**
✅ **5 Bill Payment Categories:** Airtime, Data, Electricity, Cable TV, Recharge Cards
✅ **Secure PIN System:** Hashed PINs with rate limiting
✅ **Wallet Integration:** Real-time balance management
✅ **ZealPoints Loyalty:** Earn and redeem points
✅ **Provider Integration:** VTU.ng API for bill processing
✅ **Transaction Management:** Complete lifecycle tracking
✅ **Admin Controls:** Profit configuration, settings management
✅ **Real-time Updates:** Live balance and status tracking
✅ **Receipt Generation:** Detailed transaction receipts
✅ **Error Handling:** User-friendly messages and automatic refunds

### **Key Strengths:**
- **Security-First:** Hashed PINs, rate limiting, Firestore rules
- **User Experience:** Simple flows, real-time feedback, saved beneficiaries
- **Reliability:** Automatic refunds, status polling, error recovery
- **Profitability:** Configurable profit margins per category
- **Loyalty Program:** Integrated ZealPoints system
- **Scalability:** Cloud Functions, Firestore, Firebase Auth

### **Technology Stack:**
- **Frontend:** Flutter + Riverpod
- **Backend:** Firebase Cloud Functions (TypeScript)
- **Database:** Cloud Firestore + Firebase Realtime Database
- **Authentication:** Firebase Auth
- **API Provider:** VTU.ng (Payscribe SDK)
- **Notifications:** Firebase Cloud Messaging

---

## 📚 File Structure Summary

```
lib/features/bill_payments/
├── models/
│   ├── bill_payment_models.dart          # Main data models
│   ├── bill_models.dart                   # Additional models
│   └── purchase_result.dart               # API response models
├── repositories/
│   ├── bill_payment_repository.dart       # Firestore + Cloud Functions
│   └── bill_repository.dart               # Legacy repository
├── services/
│   ├── bill_payment_service.dart          # Business logic
│   └── strowallet_service.dart            # Legacy service
├── screens/
│   ├── bill_categories_screen.dart        # Main menu
│   ├── bill_detail_screens.dart           # Airtime/Data/Electricity forms
│   ├── purchase_summary_screen.dart       # Confirmation screen
│   ├── transaction_receipt_screen.dart    # Receipt display
│   └── transaction_history_screen.dart    # Transaction list
├── widgets/
│   └── [Various UI components]
├── providers/
│   └── bill_payment_provider.dart         # Riverpod providers
└── utils/
    └── error_formatter.dart               # Error handling

functions/src/billPayment/
├── purchaseAirtime.ts                     # Airtime Cloud Function
├── purchaseData.ts                        # Data Cloud Function
├── purchaseElectricity.ts                 # Electricity Cloud Function
├── purchaseCableTV.ts                     # Cable TV Cloud Function
├── printRechargePins.ts                   # Recharge card Cloud Function
└── fundBettingWallet.ts                   # Betting Cloud Function

functions/src/helpers/
├── vtuNgClient.ts                         # VTU.ng API client
├── transactionHelpers.ts                  # Wallet & transaction utilities
├── pinHelper.ts                           # PIN verification utilities
├── zealpointHelper.ts                     # ZealPoints utilities
└── adminAlerts.ts                         # Admin notification utilities
```

---

**Last Updated:** December 3, 2024
**Version:** 2.0
**Platform:** ZealChat Flutter + Firebase
