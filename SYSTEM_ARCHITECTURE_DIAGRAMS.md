# ZealChat System Architecture & Diagrams

---

## 1. COMPLETE SYSTEM ARCHITECTURE

```
┌──────────────────────────────────────────────────────────────────────┐
│                         ZEALCHAT PLATFORM                            │
├──────────────────────────────────────────────────────────────────────┤
│                                                                      │
│  ┌──────────────────────┐                ┌──────────────────────┐  │
│  │   MOBILE APP         │                │   WEB DASHBOARD      │  │
│  │   (Flutter)          │                │   (Admin Settings)   │  │
│  │                      │                │                      │  │
│  │ • Authentication     │                │ • Configuration      │  │
│  │ • Store              │                │ • Analytics          │  │
│  │ • Cart               │                │ • User Management    │  │
│  │ • Chat               │                │ • Payment Settings   │  │
│  │ • Wallet             │                │ • Bill Management    │  │
│  │ • Bills              │                └──────────────────────┘  │
│  └──────────┬───────────┘                                           │
│             │                                                       │
│             ├──── REST/Realtime ────────┐                           │
│             │                            │                          │
│  ┌──────────▼──────────────────────────────────────┐               │
│  │        SUPABASE BACKEND                         │               │
│  │  (PostgreSQL + Real-time + Edge Functions)      │               │
│  │                                                 │               │
│  │  ┌─────────────────────────────────────────┐  │               │
│  │  │  DATABASES                              │  │               │
│  │  │ • profiles                              │  │               │
│  │  │ • wallets                               │  │               │
│  │  │ • wallet_ledger                         │  │               │
│  │  │ • bill_payments                         │  │               │
│  │  │ • conversations                         │  │               │
│  │  │ • messages                              │  │               │
│  │  │ • orders                                │  │               │
│  │  │ • products                              │  │               │
│  │  │ • admin_settings ← NEW (Monnify keys)  │  │               │
│  │  └─────────────────────────────────────────┘  │               │
│  │                                                 │               │
│  │  ┌─────────────────────────────────────────┐  │               │
│  │  │  RPC FUNCTIONS                          │  │               │
│  │  │ • record_bill_payment()                 │  │               │
│  │  │ • record_failed_bill_payment()          │  │               │
│  │  │ • get_admin_settings()                  │  │               │
│  │  └─────────────────────────────────────────┘  │               │
│  │                                                 │               │
│  │  ┌─────────────────────────────────────────┐  │               │
│  │  │  EDGE FUNCTIONS                         │  │               │
│  │  │ • wallet-fund ← NEW (Monnify)          │  │               │
│  │  │ • wallet-fund-webhook ← NEW            │  │               │
│  │  │ • [other functions]                    │  │               │
│  │  └──────┬──────────────────┬──────────────┘  │               │
│  │         │                  │                  │               │
│  └─────────┼──────────────────┼──────────────────┘               │
│            │                  │                                  │
│    ┌───────▼────┐        ┌────▼──────┐                           │
│    │  MONNIFY   │        │ STROWALLET│                           │
│    │  API       │        │  API      │                           │
│    │            │        │           │                           │
│    │ • Payment  │        │ • Airtime │                           │
│    │   Portal   │        │ • Data    │                           │
│    │ • Webhook  │        │ • Cable   │                           │
│    │            │        │ • Utilities                           │
│    └──────┬─────┘        └────┬──────┘                           │
│           │                   │                                  │
│    ┌──────▼──────────────────────┐                              │
│    │  EXTERNAL SERVICES          │                              │
│    │  Payment Processors         │                              │
│    │  (Monnify, Strowallet)      │                              │
│    └─────────────────────────────┘                              │
└──────────────────────────────────────────────────────────────────┘
```

---

## 2. WALLET FUNDING FLOW (Monnify)

```
CUSTOMER JOURNEY:
═══════════════════════════════════════════════════════════════════

[1] User Opens Wallet
    │
    ├─ Current Balance: ₦0
    │
    └─ "Fund Wallet" Button
                │
    ┌───────────▼──────────────┐
    │  Enter Amount            │
    │  • Presets: ₦1k, ₦5k,.. │
    │  • Custom: ₦___          │
    │  Minimum: ₦100           │
    └───────────┬──────────────┘
                │
    ┌───────────▼──────────────────────────┐
    │  "Fund Wallet via Monnify (₦5,000)"  │
    │  [BUTTON]                            │
    └───────────┬──────────────────────────┘
                │
┌───────────────┴────────────────────────────────┐
│                                                 │
│         BACKEND PROCESSING                     │
│                                                 │
│  1. MonnifyService.initiateFunding()           │
│     ├─ Create unique reference                │
│     ├─ Call wallet-fund edge function         │
│     └─ Receive paymentLink from Monnify       │
│                                                 │
│  2. _launchPaymentLink(url)                   │
│     ├─ Verify URL valid                       │
│     ├─ Open in external browser               │
│     └─ "Redirecting to payment portal..."     │
│                                                 │
└───────────────┬────────────────────────────────┘
                │
    ┌───────────▼──────────────┐
    │  MONNIFY PAYMENT PORTAL  │
    │  (External Browser)      │
    │                          │
    │  • Customer sees form    │
    │  • Amount: ₦5,000        │
    │  • Enter card details    │
    │  • Authenticate payment  │
    │  • Confirm               │
    └───────────┬──────────────┘
                │
    ┌───────────▼──────────────────────┐
    │  PAYMENT PROCESSING              │
    │  at Monnify                      │
    │  • Charges customer              │
    │  • Updates merchant account      │
    │  • Prepares webhook notification │
    └───────────┬──────────────────────┘
                │
    ┌───────────▼──────────────────────┐
    │  MONNIFY WEBHOOK                 │
    │  to wallet-fund-webhook          │
    │  ✓ Reference: REF-xxx            │
    │  ✓ Amount: ₦5,000                │
    │  ✓ Status: successful            │
    │  ✓ Signature: HMAC-SHA512        │
    └───────────┬──────────────────────┘
                │
┌───────────────┴────────────────────────────────┐
│                                                 │
│  BACKEND WEBHOOK HANDLER                      │
│                                                 │
│  1. Verify Signature                          │
│     ├─ Hash payload with secret key           │
│     ├─ Compare with header signature          │
│     └─ ✓ Valid or ✗ Rejected                  │
│                                                 │
│  2. Atomic Transaction                        │
│     ├─ BEGIN TRANSACTION                      │
│     ├─ wallet.balance += ₦5,000               │
│     ├─ CREATE wallet_ledger entry             │
│     │  ├─ type: wallet_funding                │
│     │  ├─ amount: ₦5,000                      │
│     │  ├─ reference: REF-xxx                  │
│     │  └─ status: completed                   │
│     ├─ COMMIT TRANSACTION                     │
│     └─ Return HTTP 200 (ACK)                  │
│                                                 │
└───────────────┬────────────────────────────────┘
                │
    ┌───────────▼────────────────────┐
    │  MOBILE APP REFRESH             │
    │  (Auto-refresh subscriptions)   │
    │                                 │
    │  ✓ New Balance: ₦5,000          │
    │  ✓ Transaction in History       │
    │  ✓ Success Notification         │
    └─────────────────────────────────┘

SUCCESS! ✓ Wallet funded
═══════════════════════════════════════════════════════════════════
```

---

## 3. BILL PAYMENT FLOW (Airtime, Data, Cable, Electricity)

```
[1] Customer Opens Bills Tab
    │
    ├─ Select Category (Airtime)
    │  │
    │  ├─ Select Provider (MTN)
    │  │
    │  ├─ Enter Meter/Account Number
    │  │
    │  ├─ Select Amount (₦500)
    │  │
    │  └─ "Pay Bill" Button
    │
└────────────────────────┬──────────────────────┐
                         │                      │
        ┌────────────────▼───────────────┐      │
        │ WALLET BALANCE CHECK           │      │
        │                               │      │
        │ Current: ₦5,000               │      │
        │ Amount: ₦500                  │      │
        │ ✓ Sufficient Balance          │      │
        └────────────┬────────────────────┘      │
                     │                           │
        ┌────────────▼────────────────────┐     │
        │ BILL PAYMENT SERVICE            │     │
        │ processAirtimePayment()          │     │
        │                                 │     │
        │ 1. Call RPC: record_bill...    │     │
        │    ├─ Deduct ₦500 from wallet   │     │
        │    ├─ Create ledger entry       │     │
        │    └─ Store payment record      │     │
        │                                 │     │
        │ 2. Call Strowallet API          │     │
        │    ├─ Provider: MTN             │     │
        │    ├─ Beneficiary: 09060001... │     │
        │    ├─ Amount: ₦500              │     │
        │    └─ Get transaction ID        │     │
        │                                 │     │
        │ 3. Return Result                │     │
        │    ├─ Success → Show message    │     │
        │    └─ Failed → Show error       │     │
        └────────────┬────────────────────┘     │
                     │                           │
        ┌────────────▼───────────────┐          │
        │  WALLET UPDATED             │          │
        │                             │          │
        │  Old Balance: ₦5,000        │          │
        │  New Balance: ₦4,500        │          │
        │  ✓ Ledger Entry Created     │          │
        │  ✓ History Updated          │          │
        └────────────┬────────────────┘          │
                     │                           │
        ┌────────────▼──────────────────────┐   │
        │  USER SEES SUCCESS                │   │
        │                                   │   │
        │  ✓ "Bill paid successfully"       │   │
        │  ✓ Transaction in history         │   │
        │  ✓ Updated balance                │   │
        │  ✓ Reference: STR-xxx             │   │
        └───────────────────────────────────┘   │
                                                 │
SUPPORTED BILL TYPES:
├─ Airtime (MTN, Airtel, Glo, 9Mobile)
├─ Data (All carriers)
├─ Cable (DSTV, GOtv, Startimes)
├─ Electricity (Ikeja, Abuja, Port Harcourt, etc.)
├─ Water (VTpass - ready)
└─ Betting (VTpass - ready)
```

---

## 4. CHAT SYSTEM FLOW

```
CONVERSATION CREATION:
═══════════════════════════════════════════

[1] User Initiates Chat
    │
    ├─ Create Conversation
    │  ├─ user_id: customer123
    │  ├─ merchant_id: merchant456
    │  ├─ type: 'customer_support'
    │  └─ created_at: NOW()
    │
    └─ conversationByIdProvider
       │
       ├─ Fetch conversation by ID
       │  ├─ Query: SELECT * FROM conversations WHERE id = ?
       │  └─ Wait 500ms for propagation
       │
       └─ Navigates to chat screen
          │
          ├─ Fetch messages
          │  ├─ Query: SELECT * FROM messages WHERE conversation_id = ?
          │  └─ Order by created_at DESC
          │
          └─ Display chat UI
             ├─ Message list
             ├─ User input field
             └─ Send button

MESSAGE FLOW:
═══════════════════════════════════════════

SENDER:                    RECEIVER:
┌──────────────┐           
│ Type message │─ Create Message Record
├──────────────┤          ┌──────────────────┐
│ Send Message ├──────→   │ Message inserted │
└──────────────┘          │ in messages table│
                          └────────┬─────────┘
                                   │
                              ┌────▼──────────┐
                              │ Real-time     │
                              │ subscription  │
                              │ fires         │
                              └────┬──────────┘
                                   │
                              ┌────▼────────────┐
                              │ Message appears │
                              │ in receiver's   │
                              │ chat            │
                              └─────────────────┘
```

---

## 5. ADMIN SETTINGS CONFIGURATION

```
ADMIN DASHBOARD:
═══════════════════════════════════════════

┌──────────────────────────────────────┐
│        ADMIN SETTINGS SCREEN         │
│                                      │
│  ┌──────────────────────────────┐   │
│  │ STROWALLET CONFIGURATION     │   │
│  ├──────────────────────────────┤   │
│  │ Public Key:  [__________]    │   │
│  │ Secret Key:  [__________]    │   │
│  └──────────────────────────────┘   │
│                                      │
│  ┌──────────────────────────────┐   │
│  │ MONNIFY CONFIGURATION (NEW)  │   │
│  ├──────────────────────────────┤   │
│  │ Public Key:   [__________]   │   │
│  │ Secret Key:   [__________]   │   │
│  │ Contract Code:[__________]   │   │
│  └──────────────────────────────┘   │
│                                      │
│  ┌──────────────────────────────┐   │
│  │ PLATFORM SETTINGS            │   │
│  ├──────────────────────────────┤   │
│  │ Commission:     5.0%         │   │
│  │ Min Withdrawal: ₦1,000       │   │
│  │ Max Withdrawal: ₦1,000,000   │   │
│  │ Maintenance:    OFF          │   │
│  └──────────────────────────────┘   │
│                                      │
│                    [SAVE CHANGES]    │
│                                      │
└──────────────────────────────────────┘
           │
           ├─ Validate inputs
           │
           ├─ Encrypt sensitive data
           │
           ├─ Update admin_settings table
           │  └─ WHERE id = '00000...'
           │
           └─ Success message
              "Settings saved successfully"

PAYMENT PROVIDERS ENABLED:
═══════════════════════════════════════════

Monnify:
  ✓ Wallet funding
  ✓ Real-time payments
  ✓ Webhook verification
  ✓ Atomic transactions

Strowallet:
  ✓ Bill payments (airtime, data, cable, utilities)
  ✓ Instant processing
  ✓ Provider routing

VTpass: (Deferred, ready for integration)
  ~ Water bills
  ~ Betting payments
```

---

## 6. DATABASE SCHEMA (Wallet + Billing)

```
┌─────────────────────────────────────────────────────────┐
│              WALLET MANAGEMENT SCHEMA                   │
└─────────────────────────────────────────────────────────┘

wallets
├─ id (PK)
├─ user_id (FK → profiles)
├─ balance (₦)
├─ merchant_balance (₦)
├─ last_ledger_entry_id
└─ timestamps

wallet_ledger
├─ id (PK)
├─ wallet_id (FK)
├─ user_id (FK)
├─ entry_type (enum: wallet_funding, bill_payment, etc)
├─ amount (₦)
├─ balance_after (₦)
├─ reference (unique)
├─ description
├─ metadata (JSONB)
├─ status (pending, completed, failed)
└─ timestamps

┌─────────────────────────────────────────────────────────┐
│              BILLING SCHEMA                             │
└─────────────────────────────────────────────────────────┘

bill_payments
├─ id (PK)
├─ user_id (FK)
├─ wallet_id (FK)
├─ bill_type (airtime|data|cable|electricity|water|betting)
├─ provider (MTN, DSTV, etc)
├─ provider_code
├─ amount (₦)
├─ metadata (JSONB)
├─ status (pending, processing, success, failed)
├─ strowallet_transaction_id
├─ strowallet_response (JSONB)
├─ error_message
├─ ledger_entry_id (FK → wallet_ledger)
└─ timestamps

┌─────────────────────────────────────────────────────────┐
│              ADMIN SETTINGS SCHEMA (NEW)                │
└─────────────────────────────────────────────────────────┘

admin_settings (Single row: id = 'uuid-123')
├─ strowallet_public_key
├─ strowallet_secret_key
├─ monnify_public_key        ← NEW
├─ monnify_secret_key        ← NEW
├─ monnify_contract_code     ← NEW
├─ platform_commission_percentage
├─ min_withdrawal_amount
├─ max_withdrawal_amount
├─ is_maintenance_mode
├─ maintenance_message
├─ updated_by (FK → profiles)
└─ timestamps
```

---

## 7. SECURITY ARCHITECTURE

```
┌───────────────────────────────────────────────────────┐
│           SECURITY LAYERS                             │
└───────────────────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 1. AUTHENTICATION                        │
│ • Supabase Auth (JWTs)                  │
│ • User sessions verified per request    │
│ • Refresh tokens for long-lived access  │
└─────────────────────────────────────────┘
           │
           ├─ Mobile App
           ├─ Each request includes JWT
           └─ Verified by Supabase

┌─────────────────────────────────────────┐
│ 2. ROW LEVEL SECURITY (RLS)             │
│ • Users see only their data             │
│ • Admins can see all data               │
│ • Payments verified via user_id         │
└─────────────────────────────────────────┘
           │
           ├─ wallets RLS
           │  └─ Only user's own wallet
           │
           ├─ wallet_ledger RLS
           │  └─ Only own transactions
           │
           ├─ bill_payments RLS
           │  └─ Only own payments
           │
           └─ admin_settings RLS
              └─ Admin-only access

┌─────────────────────────────────────────┐
│ 3. SECURITY DEFINER FUNCTIONS           │
│ • RPC functions bypass RLS              │
│ • Sensitive operations in functions     │
│ • Atomic transactions guaranteed        │
└─────────────────────────────────────────┘
           │
           ├─ record_bill_payment()
           │  ├─ Deduct wallet (atomic)
           │  ├─ Create ledger
           │  └─ Record payment
           │
           ├─ record_failed_bill_payment()
           │  └─ Log failed payment
           │
           └─ get_admin_settings()
              └─ Bypass RLS for backend

┌─────────────────────────────────────────┐
│ 4. WEBHOOK SECURITY                     │
│ • HMAC-SHA512 signature verification    │
│ • Signature from Monnify header         │
│ • Compare with computed hash            │
│ • Reject unsigned/invalid webhooks      │
└─────────────────────────────────────────┘
           │
           ├─ Receive webhook payload
           ├─ Extract signature header
           ├─ Compute HMAC-SHA512
           ├─ Compare signatures
           └─ Process only if valid

┌─────────────────────────────────────────┐
│ 5. DATA ENCRYPTION                      │
│ • API keys stored encrypted             │
│ • HTTPS for all communications          │
│ • Sensitive data in JSONB metadata      │
│ • No passwords in logs                  │
└─────────────────────────────────────────┘

┌─────────────────────────────────────────┐
│ 6. TRANSACTION INTEGRITY                │
│ • BEGIN TRANSACTION                     │
│ • Multiple operations in single TX      │
│ • COMMIT or ROLLBACK (atomic)           │
│ • No partial updates                    │
└─────────────────────────────────────────┘
           │
           ├─ Wallet update
           ├─ Ledger creation
           ├─ Payment record
           └─ All succeed or all fail
```

---

## 8. DEPLOYMENT PIPELINE

```
CODE COMMIT
    ↓
┌─────────────────────────┐
│ 1. CODE REVIEW          │
│ • Peer review           │
│ • Security check        │
│ • Performance review    │
└─────────────────────────┘
    ↓
┌─────────────────────────┐
│ 2. AUTOMATED TESTS      │
│ • flutter analyze       │
│ • Unit tests            │
│ • Integration tests     │
└─────────────────────────┘
    ↓
┌─────────────────────────┐
│ 3. STAGING DEPLOYMENT   │
│ • Deploy to staging     │
│ • Run E2E tests         │
│ • Manual QA testing     │
└─────────────────────────┘
    ↓
┌─────────────────────────┐
│ 4. PRODUCTION DEPLOY    │
│ • Build release APK/IPA │
│ • Deploy to app stores  │
│ • Monitor for errors    │
└─────────────────────────┘
    ↓
┌─────────────────────────┐
│ 5. MONITORING           │
│ • Watch webhook logs    │
│ • Monitor payment flow  │
│ • Track error rates     │
└─────────────────────────┘
```

---

## 9. COMPLETE USER JOURNEY

```
DAY 1: CUSTOMER REGISTRATION
═════════════════════════════════════════════════════════

[Register] → [Login] → [Profile Setup] → [Wallet Created (₦0)]

DAY 2: SHOPPING & PAYMENT
═════════════════════════════════════════════════════════

[Browse Store] → [Add to Cart] → [Checkout] 
    ↓
[Select Wallet Payment] → [Insufficient Balance Error] ✗
    ↓
[Go to Wallet] → [Fund Wallet] 
    ↓
[Enter ₦5,000] → [Monnify Portal] 
    ↓
[Pay] → [Webhook Confirmation] → [Balance: ₦5,000] ✓
    ↓
[Return to Checkout] → [Wallet Payment ₦2,500] 
    ↓
[Order Confirmed] → [Balance: ₦2,500] ✓

DAY 3: BILL PAYMENT
═════════════════════════════════════════════════════════

[Go to Bills] → [Select Electricity] 
    ↓
[Enter Meter: 12345678] → [Amount: ₦1,500]
    ↓
[Pay Bill] → [Deduct from wallet] 
    ↓
[Balance: ₦1,000] ✓
    ↓
[Transaction in History] ✓

DAY 4: VIEW HISTORY
═════════════════════════════════════════════════════════

[Wallet History] shows:
├─ Monnify Funding: +₦5,000 (Credit)
├─ Product Purchase: -₦2,500 (Debit)
└─ Electricity Bill: -₦1,500 (Debit)

Balance: ₦1,000 ✓

═════════════════════════════════════════════════════════
```

---

**System Architecture Last Updated:** July 27, 2026  
**Version:** 1.0 Production-Ready
