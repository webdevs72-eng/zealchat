# StroWallet Bill Payment System - Comprehensive Implementation Plan

## 📋 Table of Contents
1. [StroWallet API Overview](#strowallet-api-overview)
2. [System Architecture](#system-architecture)
3. [Phase-by-Phase Implementation](#phase-by-phase-implementation)
4. [Database Schema](#database-schema)
5. [API Endpoints Reference](#api-endpoints-reference)
6. [Security & Compliance](#security--compliance)
7. [Testing Strategy](#testing-strategy)

---

## 1. StroWallet API Overview

### 1.1 What is StroWallet?
StroWallet is a Nigerian fintech platform providing:
- **Virtual Bank Accounts** (Nomba MFB, PAGA, Sterling Bank, Fidelity Bank)
- **Bill Payments** (Airtime, Data, Cable TV, Electricity)
- **Card Issuance** (Virtual & Physical cards)
- **Wallet Services** (Sub-accounts, transfers, payroll)
- **SMS & WhatsApp** notifications

### 1.2 Base URLs
- **Production**: `https://strowallet.com/api/`
- **Sandbox**: `https://strowallet.com/api/` (mode=sandbox parameter)

### 1.3 Authentication
**Method**: Public Key Authentication
- StroWallet uses a `public_key` parameter in requests (not OAuth)
- No complex token exchange required
- Keys provided by StroWallet dashboard
- Sandbox keys available for testing

**Format**:
```
Query Parameter: public_key=YOUR_PUBLIC_KEY
OR
Body Parameter: { "public_key": "YOUR_PUBLIC_KEY" }
```

### 1.4 Key Features for Our System

#### ✅ Virtual Bank Accounts
- **Endpoint**: `POST /api/virtual-bank/new-customer/`
- **Purpose**: Create dedicated account numbers for users
- **Banks Available**: Nomba MFB (default), PAGA, Sterling, Fidelity
- **Auto-webhooks**: Real-time payment notifications
- **Deposit flow**: User → Virtual Account → Webhook → Credit Wallet

#### ✅ Bill Payments

**Airtime**:
- `POST /api/buyairtime/request/`
- Networks: MTN, Airtel, Glo, 9mobile
- Instant delivery

**Data Bundles**:
- `GET /api/buydata/plans/` (fetch available plans)
- `POST /api/buydata/request/` (purchase data)
- Networks: MTN, Airtel, Glo, 9mobile, Spectranet, Smile

**Cable TV**:
- `GET /api/cable-subscription/plans/`
- `POST /api/cable-subscription/request/`
- Providers: DSTV, GOtv, Startimes, Showmax
- Smartcard validation included

**Electricity**:
- `POST /api/electricity/request/`
- Discos: AEDC, EKEDC, IKEDC, PHED, JEDC, KAEDCO, KEDCO, IBEDC, EEDC, BEDC, ABA, YOLA
- Meter validation included

#### ✅ Transaction Management
- `GET /api/wallet/balance/NGN` - Check wallet balance
- Webhook notifications for all transactions
- Real-time status updates

---

## 2. System Architecture

### 2.1 High-Level Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Flutter App                               │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │  User Wallet │  │ Bill Payment │  │ Virtual Acct │          │
│  │   Screen     │  │    Screen    │  │   Screen     │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
└─────────────────────────────────────────────────────────────────┘
                              ▲  │
                              │  │ REST API
                              │  ▼
┌─────────────────────────────────────────────────────────────────┐
│                   Firebase Cloud Functions                        │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │ Create Virt  │  │ Process Bill │  │  StroWallet  │          │
│  │   Account    │  │   Payment    │  │   Webhook    │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
│                          │                     ▲                  │
│                          │                     │                  │
│                          ▼                     │                  │
│                  ┌──────────────┐             │                  │
│                  │  StroWallet  │─────────────┘                  │
│                  │   API Client │                                │
│                  └──────────────┘                                │
└─────────────────────────────────────────────────────────────────┘
                              │  ▲
                              │  │
                              ▼  │
┌─────────────────────────────────────────────────────────────────┐
│                   Firebase Firestore                             │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │   Wallets    │  │    Bill      │  │   Virtual    │          │
│  │  Collection  │  │ Transactions │  │   Accounts   │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
└─────────────────────────────────────────────────────────────────┘
                              │  ▲
                              │  │
                              ▼  │
┌─────────────────────────────────────────────────────────────────┐
│                Firebase Realtime Database                        │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │   Wallet     │  │ Transaction  │  │   Payment    │          │
│  │   Balance    │  │    Status    │  │  Processing  │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
└─────────────────────────────────────────────────────────────────┘
                              │
                              ▼
┌─────────────────────────────────────────────────────────────────┐
│                         StroWallet API                           │
│  ┌──────────────┐  ┌──────────────┐  ┌──────────────┐          │
│  │  Virtual Acct│  │ Bill Payment │  │   Balance    │          │
│  │   Creation   │  │   Processing │  │    Check     │          │
│  └──────────────┘  └──────────────┘  └──────────────┘          │
└─────────────────────────────────────────────────────────────────┘
```

### 2.2 User Journey Flow

#### **A. Wallet Funding (Deposits)**
```
1. User requests virtual account creation
   ├─> Cloud Function: createVirtualAccount()
   ├─> StroWallet API: POST /virtual-bank/new-customer/
   ├─> Returns: Account Number (e.g., 6280123456)
   └─> Save to Firestore: virtual_accounts collection

2. User transfers money to virtual account
   ├─> User sends ₦5,000 to account via bank transfer
   ├─> StroWallet processes deposit
   └─> StroWallet sends webhook notification

3. Webhook received
   ├─> Cloud Function: stroWalletWebhook()
   ├─> Verify webhook signature
   ├─> Extract: amount, sessionId, sourceAccount
   ├─> Credit user wallet in Firestore
   ├─> Update RTDB for real-time balance
   └─> Send FCM push notification

4. User sees updated balance immediately
```

#### **B. Bill Payment (Airtime Example)**
```
1. User selects "Buy Airtime"
   ├─> Enters: Phone (08012345678), Amount (₦100), Network (MTN)
   └─> Clicks "Pay"

2. Frontend validation
   ├─> Check wallet balance >= ₦100 + profit margin
   ├─> If insufficient → Show error
   └─> If sufficient → Proceed

3. Cloud Function: processBillPayment()
   ├─> Deduct ₦105 from user wallet (₦100 + ₦5 profit)
   ├─> Create transaction record (status: pending)
   ├─> Update RTDB: transaction_status/{txnId}
   └─> Call StroWallet API: POST /buyairtime/request/

4. StroWallet processes
   ├─> Deducts ₦100 from merchant wallet
   ├─> Sends airtime to 08012345678
   └─> Returns response (success/failed)

5. Update transaction
   ├─> Update Firestore: status = completed/failed
   ├─> Update RTDB for real-time tracking
   ├─> Record ₦5 profit to system_ledger
   ├─> Send FCM notification
   └─> If failed → Refund ₦105 to wallet
```

### 2.3 Ledger System (Profit Tracking)

**Example Calculation**:
- **User Wallet Balance**: ₦10,000
- **Bill Cost (StroWallet)**: ₦1,000
- **Admin Profit Margin**: 5% (₦50)
- **User Charged**: ₦1,050

**Transaction Flow**:
1. Debit user wallet: ₦1,050
2. StroWallet charges merchant: ₦1,000
3. System profit: ₦50 (₦1,050 - ₦1,000)

**Ledger Entry**:
```json
{
  "transaction_id": "txn_123",
  "bill_cost": 1000,
  "user_charged": 1050,
  "profit": 50,
  "profit_type": "percentage",
  "profit_value": 5,
  "timestamp": "2025-01-15T10:30:00Z"
}
```

---

## 3. Phase-by-Phase Implementation

### **PHASE 1: Foundation & Virtual Accounts** (Week 1-2)

#### Objectives:
- Set up StroWallet API integration
- Create virtual accounts for users
- Handle deposit webhooks
- Basic wallet management

#### Deliverables:

**1.1 Admin Settings Configuration**
```typescript
// Firestore: admin_settings/strowallet_config
{
  public_key: string;          // StroWallet public key
  environment: 'sandbox' | 'production';
  webhook_secret?: string;     // Optional webhook verification
  default_bank: 'nomba' | 'paga' | 'sterling' | 'fidelity';
  last_updated: Timestamp;
  updated_by: string;
}

// Firestore: admin_settings/bill_payment_settings
{
  bill_payment_enabled: boolean;
  maintenance_mode: boolean;
  minimum_wallet_balance: number;       // e.g., 100
  maximum_transaction_amount: number;   // e.g., 100000
  default_profit_percentage: number;    // e.g., 5
  default_profit_amount: number;        // e.g., 10 (fixed amount)
  profit_mode: 'percentage' | 'fixed' | 'hybrid';
  transactions_per_minute: number;
  transactions_per_hour: number;
  last_updated: Timestamp;
}
```

**1.2 TypeScript Types**
- File: `functions/src/types/stroWallet.types.ts`
- Interfaces: 40+ types for requests/responses
- Enums: Networks, Bill categories, Transaction statuses

**1.3 Cloud Functions**
```typescript
// functions/src/billPayment/createVirtualAccount.ts
export const createVirtualAccount = functions.https.onCall(async (data, context) => {
  // 1. Verify user is authenticated
  // 2. Check if user already has virtual account
  // 3. Call StroWallet API
  // 4. Save account details to Firestore
  // 5. Return account number
});

// functions/src/billPayment/stroWalletWebhook.ts
export const stroWalletWebhook = functions.https.onRequest(async (req, res) => {
  // 1. Verify webhook signature (if configured)
  // 2. Parse webhook payload
  // 3. Check for duplicate transactions (sessionId)
  // 4. Credit user wallet
  // 5. Send FCM notification
  // 6. Return 200 OK
});

// functions/src/billPayment/getWalletBalance.ts
export const getWalletBalance = functions.https.onCall(async (data, context) => {
  // 1. Verify user authentication
  // 2. Fetch from Firestore: wallets/{userId}
  // 3. Return balance
});
```

**1.4 Firestore Collections**
```
wallets/
  {userId}/
    balance: number
    currency: 'NGN'
    created_at: Timestamp
    updated_at: Timestamp
    last_transaction_id: string
    
virtual_accounts/
  {accountId}/
    user_id: string
    account_number: string
    account_name: string
    bank_name: 'Nomba MFB' | 'PAGA' | 'Sterling' | 'Fidelity'
    status: 'active' | 'suspended'
    created_at: Timestamp
    total_deposits: number
    deposit_count: number
    
wallet_transactions/
  {transactionId}/
    user_id: string
    type: 'deposit' | 'debit' | 'refund'
    amount: number
    balance_before: number
    balance_after: number
    reference: string
    description: string
    source: 'virtual_account' | 'bill_payment' | 'refund'
    metadata: object
    created_at: Timestamp
```

**1.5 RTDB Paths**
```
wallet_balance_updates/
  {userId}/
    balance: number
    last_updated: timestamp
    
deposit_notifications/
  {userId}/
    {sessionId}/
      amount: number
      account_number: string
      source_account: string
      timestamp: timestamp
      status: 'pending' | 'completed'
```

**1.6 Testing Checklist**
- [ ] Create sandbox StroWallet account
- [ ] Generate test public key
- [ ] Deploy Cloud Functions
- [ ] Create test virtual account
- [ ] Simulate deposit via webhook
- [ ] Verify wallet credit
- [ ] Check FCM notification received
- [ ] Verify RTDB real-time updates

---

### **PHASE 2: Bill Categories & Products** (Week 3)

#### Objectives:
- Fetch and cache bill categories
- Sync data plans, cable packages
- Display in Flutter app

#### Deliverables:

**2.1 Cloud Functions**
```typescript
// functions/src/billPayment/syncBillCategories.ts
export const syncBillCategories = functions.pubsub.schedule('every 24 hours').onRun(async (context) => {
  // 1. Fetch data plans from StroWallet
  // 2. Fetch cable TV plans
  // 3. Store in Firestore: bill_products collection
  // 4. Update last_synced timestamp
});

// functions/src/billPayment/getBillProducts.ts
export const getBillProducts = functions.https.onCall(async (data, context) => {
  // 1. Verify user authentication
  // 2. Get category (airtime, data, cable, electricity)
  // 3. Return cached products from Firestore
});
```

**2.2 Firestore Collections**
```
bill_categories/
  airtime/
    name: 'Airtime Top-up'
    enabled: true
    icon_url: string
    sort_order: 1
    
  data/
    name: 'Data Bundles'
    enabled: true
    networks: ['MTN', 'Airtel', 'Glo', '9mobile', 'Spectranet', 'Smile']
    
bill_products/
  data_plans/
    {planId}/
      network: 'MTN'
      name: '1GB Data'
      variation_code: 'mtn-1gb'
      amount: 300
      validity: '30 days'
      enabled: true
      
  cable_plans/
    {planId}/
      provider: 'DSTV'
      name: 'Compact'
      variation_code: 'dstv-compact'
      amount: 9000
      validity: '1 month'
```

**2.3 Profit Settings**
```
bill_profit_settings/
  airtime/
    profit_mode: 'percentage'
    profit_value: 2
    min_profit: 5
    max_profit: 100
    
  data/
    profit_mode: 'fixed'
    profit_value: 10
    networks:
      MTN: { profit: 10 }
      Airtel: { profit: 15 }
```

---

### **PHASE 3: Bill Payment Processing** (Week 4-5)

#### Objectives:
- Process airtime, data, cable, electricity
- Handle transaction lifecycle
- Implement refund mechanism

#### Deliverables:

**3.1 Cloud Functions**
```typescript
// functions/src/billPayment/processBillPayment.ts
export const processBillPayment = functions.https.onCall(async (data, context) => {
  const { category, provider, amount, recipient, variation_code } = data;
  
  // 1. Authenticate user
  // 2. Validate input
  // 3. Calculate total (amount + profit)
  // 4. Check wallet balance
  // 5. Create pending transaction
  // 6. Debit user wallet
  // 7. Call StroWallet API
  // 8. Process response
  // 9. Update transaction status
  // 10. Record profit
  // 11. Send notification
  // 12. Handle refund if failed
});

// functions/src/billPayment/validateBillCustomer.ts
export const validateBillCustomer = functions.https.onCall(async (data, context) => {
  // For cable TV: validate smartcard number
  // For electricity: validate meter number
  // Returns customer name/details
});

// functions/src/billPayment/getTransactionStatus.ts
export const getTransactionStatus = functions.https.onCall(async (data, context) => {
  // Query transaction status from Firestore
  // Return real-time status
});
```

**3.2 Firestore Collections**
```
bill_payment_transactions/
  {transactionId}/
    user_id: string
    category: 'airtime' | 'data' | 'cable' | 'electricity'
    provider: string (e.g., 'MTN', 'DSTV')
    recipient: string (phone/smartcard/meter)
    amount: number
    profit: number
    total_charged: number
    variation_code: string
    status: 'pending' | 'processing' | 'completed' | 'failed' | 'refunded'
    strowallet_reference?: string
    error_message?: string
    metadata: object
    created_at: Timestamp
    completed_at?: Timestamp
    
system_ledger/
  {ledgerId}/
    transaction_id: string
    profit_amount: number
    bill_category: string
    timestamp: Timestamp
```

**3.3 RTDB Paths**
```
bill_transaction_status/
  {transactionId}/
    status: string
    last_updated: timestamp
    progress_percentage: number
    
bill_payment_processing/
  {transactionId}/
    step: 'validating' | 'debiting' | 'processing' | 'completing'
    message: string
    timestamp: timestamp
```

**3.4 Transaction States**
```
pending → processing → completed
             ├─> failed → refunded
             └─> timeout → refunded
```

---

### **PHASE 4: Admin Dashboard** (Week 6-7)

#### Objectives:
- Admin panel for configuration
- Transaction monitoring
- Profit reports
- User management

#### Deliverables:

**4.1 Admin Functions**
```typescript
// functions/src/admin/updateStroWalletConfig.ts
export const updateStroWalletConfig = functions.https.onCall(async (data, context) => {
  // Only admins can call
  // Update: public_key, environment, etc.
});

// functions/src/admin/updateProfitSettings.ts
export const updateProfitSettings = functions.https.onCall(async (data, context) => {
  // Update profit margins per category
});

// functions/src/admin/getTransactionReports.ts
export const getTransactionReports = functions.https.onCall(async (data, context) => {
  // Generate reports: daily, weekly, monthly
  // Total transactions, revenue, profit
});

// functions/src/admin/checkStroWalletBalance.ts
export const checkStroWalletBalance = functions.https.onCall(async (data, context) => {
  // Call StroWallet API: GET /wallet/balance/NGN
  // Return merchant wallet balance
});
```

**4.2 Firestore Collections**
```
admins/
  {adminId}/
    email: string
    role: 'super_admin' | 'admin' | 'support'
    permissions: string[]
    created_at: Timestamp
    
admin_activity_logs/
  {logId}/
    admin_id: string
    action: string
    details: object
    timestamp: Timestamp
```

---

### **PHASE 5: Advanced Features** (Week 8+)

#### Features:
- **Recurring Payments**: Auto-renew subscriptions
- **Bulk Payments**: Pay multiple bills at once
- **Transaction Limits**: Per user, per day
- **KYC Integration**: BVN/NIN verification (StroWallet API)
- **SMS Notifications**: Via StroWallet SMS API
- **WhatsApp Notifications**: Via StroWallet WhatsApp Bot
- **Payroll Integration**: Salary disbursements
- **Card Services**: Virtual card issuance

---

## 4. Database Schema

### 4.1 Firestore Security Rules
```javascript
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    
    // Wallets - users can only read their own
    match /wallets/{userId} {
      allow read: if request.auth != null && request.auth.uid == userId;
      allow write: if false; // Only Cloud Functions can write
    }
    
    // Virtual Accounts
    match /virtual_accounts/{accountId} {
      allow read: if request.auth != null && 
                     resource.data.user_id == request.auth.uid;
      allow write: if false;
    }
    
    // Wallet Transactions
    match /wallet_transactions/{txnId} {
      allow read: if request.auth != null && 
                     resource.data.user_id == request.auth.uid;
      allow write: if false;
    }
    
    // Bill Payment Transactions
    match /bill_payment_transactions/{txnId} {
      allow read: if request.auth != null && 
                     resource.data.user_id == request.auth.uid;
      allow write: if false;
    }
    
    // Bill Products - public read
    match /bill_products/{category}/{productId} {
      allow read: if request.auth != null;
      allow write: if false;
    }
    
    // Admin Settings - read only for authenticated users
    match /admin_settings/{doc} {
      allow read: if request.auth != null;
      allow write: if false;
    }
    
    // Admins - only admins can read
    match /admins/{adminId} {
      allow read: if request.auth != null && 
                     exists(/databases/$(database)/documents/admins/$(request.auth.uid));
      allow write: if false;
    }
  }
}
```

### 4.2 RTDB Security Rules
```json
{
  "rules": {
    "wallet_balance_updates": {
      "$userId": {
        ".read": "$userId === auth.uid",
        ".write": false
      }
    },
    "bill_transaction_status": {
      "$txnId": {
        ".read": "auth != null",
        ".write": false
      }
    },
    "deposit_notifications": {
      "$userId": {
        ".read": "$userId === auth.uid",
        ".write": false
      }
    }
  }
}
```

---

## 5. API Endpoints Reference

### 5.1 StroWallet Bill Payment APIs

#### **Check Balance**
```
GET https://strowallet.com/api/wallet/balance/NGN?public_key=YOUR_KEY

Response:
{
  "status": "success",
  "balance": 50000.00,
  "currency": "NGN"
}
```

#### **Buy Airtime**
```
POST https://strowallet.com/api/buyairtime/request/

Body:
{
  "public_key": "YOUR_KEY",
  "phone": "08012345678",
  "amount": "100",
  "network": "mtn" // mtn, airtel, glo, 9mobile
}

Response:
{
  "status": "success",
  "reference": "REF123456",
  "message": "Airtime purchase successful"
}
```

#### **Get Data Plans**
```
GET https://strowallet.com/api/buydata/plans/?public_key=YOUR_KEY&service_name=mtn-data

Response:
{
  "status": "success",
  "plans": [
    {
      "variation_code": "mtn-1gb",
      "name": "1GB",
      "amount": 300,
      "validity": "30 days"
    }
  ]
}
```

#### **Buy Data**
```
POST https://strowallet.com/api/buydata/request/

Body:
{
  "public_key": "YOUR_KEY",
  "phone": "08012345678",
  "service_id": "mtn-data",
  "variation_code": "mtn-1gb",
  "amount": "300"
}

Response:
{
  "status": "success",
  "reference": "REF123456"
}
```

#### **Get Cable TV Plans**
```
GET https://strowallet.com/api/cable-subscription/plans/?public_key=YOUR_KEY&service_id=dstv

Response:
{
  "status": "success",
  "plans": [
    {
      "variation_code": "dstv-compact",
      "name": "Compact",
      "amount": 9000
    }
  ]
}
```

#### **Subscribe Cable TV**
```
POST https://strowallet.com/api/cable-subscription/request/

Body:
{
  "public_key": "YOUR_KEY",
  "service_id": "dstv",
  "smartcard_number": "7012345678",
  "variation_code": "dstv-compact",
  "amount": "9000",
  "phone": "08012345678"
}

Response:
{
  "status": "success",
  "reference": "REF123456"
}
```

#### **Buy Electricity**
```
POST https://strowallet.com/api/electricity/request/

Body:
{
  "public_key": "YOUR_KEY",
  "meter_number": "12345678901",
  "service_id": "ikeja-electric",
  "variation_code": "prepaid",
  "amount": "5000",
  "phone": "08012345678"
}

Response:
{
  "status": "success",
  "token": "1234-5678-9012-3456",
  "reference": "REF123456"
}
```

### 5.2 StroWallet Virtual Account APIs

#### **Create Virtual Account**
```
POST https://strowallet.com/api/virtual-bank/new-customer/

Body:
{
  "public_key": "YOUR_KEY",
  "email": "user@example.com",
  "account_name": "John Doe",
  "phone": "08012345678",
  "webhook_url": "https://yourapp.com/webhook",
  "mode": "sandbox" // or remove for production
}

Response:
{
  "status": "success",
  "account_number": "6280123456",
  "account_name": "John Doe",
  "bank_name": "Nomba MFB"
}
```

#### **Webhook Payload (Deposits)**
```json
{
  "sessionId": "12345678",
  "accountNumber": "6280123456",
  "tranRemarks": "Transfer from GT Bank",
  "transactionAmount": 5000.00,
  "settledAmount": 4975.00,
  "feeAmount": 25.00,
  "vatAmount": 0.00,
  "currency": "NGN",
  "initiationTranRef": "FT21001234567",
  "settlementId": "SET123",
  "sourceAccountNumber": "0123456789",
  "sourceAccountName": "John Doe",
  "sourceBankName": "GT Bank",
  "channelId": "2",
  "tranDateTime": "2025-01-15 10:30:00"
}
```

---

## 6. Security & Compliance

### 6.1 API Key Management
- Store `public_key` in Firestore `admin_settings`
- Never expose in client-side code
- Rotate keys periodically (every 90 days)
- Use different keys for sandbox/production

### 6.2 Webhook Security
- Verify webhook source (IP whitelist if provided by StroWallet)
- Check `sessionId` for duplicate transactions
- Implement idempotency (don't credit wallet twice for same sessionId)
- Log all webhook payloads for auditing

### 6.3 Transaction Security
- Implement wallet balance locking during transactions
- Use Firestore transactions for atomic operations
- Validate all user inputs server-side
- Rate limiting (5 transactions/minute, 50/hour)
- Implement fraud detection (unusual patterns)

### 6.4 Data Protection
- Encrypt sensitive data at rest
- Use HTTPS for all API calls
- Comply with NDPR (Nigeria Data Protection Regulation)
- Implement data retention policies

---

## 7. Testing Strategy

### 7.1 Unit Tests
```typescript
// Test wallet credit function
describe('creditUserWallet', () => {
  it('should credit wallet and update balance', async () => {
    const userId = 'test_user';
    const amount = 5000;
    const result = await creditUserWallet(userId, amount, 'SESSION123');
    expect(result.new_balance).toBe(5000);
  });
});

// Test profit calculation
describe('calculateProfit', () => {
  it('should calculate 5% profit correctly', () => {
    const profit = calculateProfit(1000, 5, 'percentage');
    expect(profit).toBe(50);
  });
});
```

### 7.2 Integration Tests
- Test StroWallet API calls (sandbox)
- Test webhook processing
- Test transaction flow end-to-end
- Test refund mechanism

### 7.3 Load Tests
- Simulate 100 concurrent bill payments
- Test webhook handling under load
- Monitor Cloud Function performance
- Check database query performance

### 7.4 Security Tests
- Test authentication bypass attempts
- Test SQL injection (Firestore safe by design)
- Test rate limiting
- Test duplicate transaction handling

---

## 8. Deployment Checklist

### Pre-Deployment
- [ ] StroWallet account created
- [ ] Public keys obtained (sandbox + production)
- [ ] Webhook URL configured in StroWallet dashboard
- [ ] Firebase project configured
- [ ] Firestore indexes created
- [ ] RTDB rules deployed
- [ ] Cloud Functions tested locally

### Deployment
- [ ] Deploy Firestore rules
- [ ] Deploy RTDB rules
- [ ] Deploy Cloud Functions
- [ ] Initialize admin settings
- [ ] Test virtual account creation
- [ ] Test deposit webhook
- [ ] Test bill payment (sandbox)
- [ ] Verify FCM notifications

### Post-Deployment
- [ ] Monitor Cloud Function logs
- [ ] Check error rates
- [ ] Verify webhook processing
- [ ] Test production transactions (small amounts)
- [ ] Set up monitoring alerts
- [ ] Document admin procedures

---

## 9. Monitoring & Maintenance

### Metrics to Track
- Transaction success rate
- Average transaction time
- Webhook processing time
- Failed transactions (by category)
- Wallet balance accuracy
- System profit margins
- API error rates

### Logging
```typescript
// Structured logging
console.log(JSON.stringify({
  level: 'info',
  function: 'processBillPayment',
  user_id: userId,
  transaction_id: txnId,
  amount: amount,
  status: 'completed',
  timestamp: new Date().toISOString()
}));
```

### Alerts
- Cloud Function errors (> 5%)
- Transaction failures (> 10%)
- Webhook processing delays (> 30s)
- Low merchant wallet balance (< ₦10,000)
- Unusual transaction patterns

---

## 10. Cost Estimation

### StroWallet Fees
- Virtual Account Creation: **Free**
- Deposits: **₦25 per transaction** (included in webhook data)
- Airtime/Data: **Variable per network**
- Cable TV: **Variable per provider**
- Electricity: **Variable per disco**

### Firebase Costs (Monthly - 10,000 users)
- Firestore Reads: ~500K reads = **$0.36**
- Firestore Writes: ~200K writes = **$0.18**
- Cloud Functions Invocations: ~300K = **$0.40**
- RTDB Storage: ~100MB = **$5**
- RTDB Bandwidth: ~10GB = **$1**
- **Total**: ~**$7/month**

### Revenue Projection (5% profit margin)
- 10,000 users × ₦2,000 avg/month = ₦20M transactions
- 5% profit = **₦1,000,000/month**

---

## 11. Support & Resources

### StroWallet Resources
- **Dashboard**: https://strowallet.com/
- **API Docs**: https://strowallet.readme.io/
- **Support**: Contact via dashboard

### Firebase Resources
- **Console**: https://console.firebase.google.com/
- **Docs**: https://firebase.google.com/docs
- **Cloud Functions**: https://firebase.google.com/docs/functions

---

## 12. Next Steps

### Immediate Actions
1. **Create StroWallet account** (production)
2. **Get API keys** (sandbox for testing)
3. **Set up Firebase project** (if not already done)
4. **Start Phase 1 implementation**
5. **Deploy webhook endpoint**
6. **Test virtual account creation**

### Week 1 Goals
- Complete admin settings setup
- Deploy webhook Cloud Function
- Create first test virtual account
- Test deposit flow
- Verify wallet credit

### Week 2-3 Goals
- Build bill payment processing
- Implement profit calculation
- Add transaction monitoring
- Complete Flutter UI integration

---

## Conclusion

This comprehensive plan provides a complete roadmap for implementing the StroWallet bill payment system. The phased approach ensures:

✅ **Incremental Development**: Build and test in stages
✅ **Risk Mitigation**: Test thoroughly before production
✅ **Scalability**: Architecture supports growth
✅ **Maintainability**: Clean code, proper logging
✅ **Profitability**: Clear profit tracking and reporting

**Ready to start Phase 1!** 🚀
