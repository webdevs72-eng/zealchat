# 📘 PAYSCRIBE API REFERENCE

## Overview

Quick reference for all Payscribe Cloud Functions and their request/response formats.

---

## 🔐 AUTHENTICATION

All callable functions require Firebase Authentication. The user must be logged in.

```dart
// User must be authenticated
FirebaseAuth.instance.currentUser != null
```

---

## 💳 DEPOSIT FUNCTIONS

### 1. generatePayscribePaymentLink

**Purpose:** Generate a payment link for wallet deposit

**Type:** Callable Cloud Function

**Request:**
```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('generatePayscribePaymentLink')
    .call({
  'amount': 5000,                    // Required: Amount in Naira (₦)
  'email': 'user@example.com',       // Optional: User email
  'phone': '2348012345678',          // Optional: User phone
  'redirectUrl': 'https://...',      // Optional: Redirect after payment
});
```

**Response (Success):**
```json
{
  "success": true,
  "paymentUrl": "https://payscribe.ng/pay/abc123",
  "reference": "ZEAL_CHK_1234567890",
  "transactionId": "firestore_transaction_id"
}
```

**Response (Error):**
```json
{
  "success": false,
  "error": "Amount must be greater than zero"
}
```

**Minimum:** ₦100  
**Maximum:** ₦1,000,000

---

### 2. payscribeVirtualAccountWebhook

**Purpose:** Receive virtual account deposit notifications from Payscribe

**Type:** HTTP POST Webhook

**URL:** `https://YOUR-PROJECT.cloudfunctions.net/payscribeVirtualAccountWebhook`

**Request (from Payscribe):**
```json
{
  "session_id": "sess_abc123",
  "sender_account": "1234567890",
  "sender_name": "John Doe",
  "bank_name": "GTBank",
  "bank_code": "058",
  "amount": 5000,
  "currency": "NGN",
  "account_number": "9999999999",
  "trans_id": "payscribe_trans_123",
  "transaction_hash": "SHA512_HASH",
  "description": "Deposit",
  "date": "2024-12-01 10:00:00"
}
```

**Response:**
```json
{
  "success": true,
  "message": "Deposit processed successfully",
  "data": {
    "user_id": "firebase_user_id",
    "gross_amount": 5000,
    "net_amount": 4950,
    "fees": {
      "payscribe": 0,
      "admin": 50,
      "total": 50
    },
    "new_balance": 10000,
    "transaction_id": "firestore_transaction_id"
  }
}
```

**Webhook Signature Verification:**
```
SHA512(secret_key + sender_account + account_number + bank_code + amount + trans_id)
```

---

### 3. payscribePaymentLinkWebhook

**Purpose:** Receive payment link completion notifications from Payscribe

**Type:** HTTP POST Webhook

**URL:** `https://YOUR-PROJECT.cloudfunctions.net/payscribePaymentLinkWebhook`

**Request (from Payscribe):**
```json
{
  "event": "payment.success",
  "data": {
    "reference": "ZEAL_CHK_1234567890",
    "amount": 5000,
    "currency": "NGN",
    "status": "successful",
    "customer": {
      "email": "user@example.com",
      "name": "John Doe",
      "phone": "2348012345678"
    },
    "paid_at": "2024-12-01T10:00:00Z"
  }
}
```

**Response:**
```json
{
  "success": true,
  "message": "Payment processed successfully",
  "data": {
    "user_id": "firebase_user_id",
    "gross_amount": 5000,
    "net_amount": 4950,
    "deposit_fee": 50,
    "new_balance": 10000,
    "transaction_id": "firestore_transaction_id"
  }
}
```

---

## 👤 CUSTOMER MANAGEMENT FUNCTIONS

### 4. createPayscribeCustomer

**Purpose:** Create a Tier-0 customer (basic account)

**Type:** Callable Cloud Function

**Request:**
```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('createPayscribeCustomer')
    .call({
  'first_name': 'John',              // Required
  'last_name': 'Doe',                // Required
  'email': 'john@example.com',       // Required
  'phone': '2348012345678',          // Required
});
```

**Response (Success):**
```json
{
  "success": true,
  "customer_id": "payscribe_customer_id_123",
  "tier": "tier0"
}
```

**Response (Already Exists):**
```json
{
  "success": true,
  "customer_id": "existing_customer_id",
  "tier": "tier0"
}
```

**Tier-0 Capabilities:**
- Can generate payment links
- Cannot create virtual account
- Cannot do collections

---

### 5. upgradePayscribeToTier1

**Purpose:** Upgrade customer to Tier-1 (enables virtual account)

**Type:** Callable Cloud Function

**Request:**
```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('upgradePayscribeToTier1')
    .call({
  'dob': '1990-01-15',               // Required: YYYY-MM-DD (18+ only)
  'address': {                        // Required
    'street': '123 Main Street',
    'city': 'Lagos',
    'state': 'Lagos',
    'country': 'NG',
    'postal_code': '100001'
  },
  'identification_type': 'BVN',      // Required: 'BVN' | 'NIN' | 'PASSPORT'
  'identification_number': '12345678901', // Required: BVN/NIN number
  'photo_url': 'https://...',        // Optional: Firebase Storage URL
});
```

**Response (Success):**
```json
{
  "success": true,
  "tier": "tier1",
  "virtual_account": {
    "account_number": "9999999999",
    "bank": "9psp",
    "account_name": "John Doe"
  }
}
```

**Response (Invalid BVN):**
```json
{
  "success": false,
  "error": "KYC verification failed: Invalid BVN"
}
```

**Response (Under 18):**
```json
{
  "success": false,
  "error": "User must be at least 18 years old"
}
```

**Tier-1 Capabilities:**
- All Tier-0 features
- Virtual account number
- Can receive transfers
- Can do collections

---

### 6. getVirtualAccountDetails

**Purpose:** Fetch customer's virtual account information

**Type:** Callable Cloud Function

**Request:**
```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('getVirtualAccountDetails')
    .call();
```

**Response (Tier-1 User):**
```json
{
  "success": true,
  "has_virtual_account": true,
  "virtual_account": {
    "account_number": "9999999999",
    "bank": "9psp",
    "account_name": "John Doe",
    "currency": "NGN",
    "status": "active"
  },
  "tier": "tier1"
}
```

**Response (Tier-0 User):**
```json
{
  "success": true,
  "has_virtual_account": false,
  "tier": "tier0"
}
```

---

## 💰 BILL PAYMENT FUNCTIONS (Payscribe Client)

### Internal API Methods (Not Callable)

These are internal methods in `payscribeClient.ts` used by bill payment functions.

#### buyAirtimePayscribe

```typescript
import { buyAirtimePayscribe } from '../helpers/payscribeClient';

const result = await buyAirtimePayscribe(
  '2348012345678',  // phone
  1000,             // amount
  'MTN'             // network: 'MTN' | 'GLO' | 'AIRTEL' | '9MOBILE'
);
```

#### buyDataPayscribe

```typescript
import { buyDataPayscribe } from '../helpers/payscribeClient';

const result = await buyDataPayscribe(
  '2348012345678',  // phone
  'plan_id_123',    // planId
  'MTN'             // network
);
```

#### buyCableTVPayscribe

```typescript
import { buyCableTVPayscribe } from '../helpers/payscribeClient';

const result = await buyCableTVPayscribe(
  '1234567890',     // smartCardNumber
  'plan_id_123',    // planId
  'DSTV'            // provider: 'DSTV' | 'GOTV' | 'STARTIMES'
);
```

#### buyElectricityPayscribe

```typescript
import { buyElectricityPayscribe } from '../helpers/payscribeClient';

const result = await buyElectricityPayscribe(
  '1234567890',     // meterNumber
  5000,             // amount
  'EKEDC',          // disco
  'prepaid'         // meterType: 'prepaid' | 'postpaid'
);
```

#### validateCustomerPayscribe

```typescript
import { validateCustomerPayscribe } from '../helpers/payscribeClient';

const result = await validateCustomerPayscribe(
  '1234567890',     // identifier (smart card or meter number)
  'cabletv',        // serviceType: 'cabletv' | 'electricity'
  'DSTV'            // provider
);

// Response:
{
  valid: true,
  customer_name: 'John Doe',
  customer_address: '123 Main St'
}
```

---

## 🔄 FEATURE FLAG SYSTEM

### Check if Payscribe is Enabled

```typescript
import { shouldUsePayscribe } from '../config/payscribe.config';

const usePayscribe = await shouldUsePayscribe();

if (usePayscribe) {
  // Use Payscribe API
  response = await buyAirtimePayscribe(...);
} else {
  // Use StroWallet API (fallback)
  response = await buyAirtime(...);
}
```

### Firestore Configuration

In `admin_settings/default`:

```json
{
  "use_payscribe": false  // false = StroWallet, true = Payscribe
}
```

---

## 🗄️ FIRESTORE SCHEMA

### users/{userId}

**New Fields Added:**

```typescript
{
  // Onboarding
  has_completed_onboarding: boolean,
  
  // Payscribe Customer
  payscribe_customer_id: string,
  payscribe_tier: 'tier0' | 'tier1' | 'tier2',
  
  // KYC Data (Tier-1)
  dob: string,
  address: {
    street: string,
    city: string,
    state: string,
    country: string,
    postal_code: string
  },
  bvn_verified: boolean,
  photo_url: string,
  
  // Virtual Account (Tier-1)
  payscribe_virtual_account: string,
  payscribe_virtual_account_bank: string,
  payscribe_virtual_account_name: string,
  
  updated_at: Timestamp
}
```

### admin_settings/default

**New Fields Added:**

```typescript
{
  // Payscribe Configuration
  payscribe_public_key: string,
  payscribe_secret_key: string,
  payscribe_base_url: string,
  use_payscribe: boolean,
  
  // Keep StroWallet for backward compatibility
  strowallet_public_key: string,
  strowallet_secret_key: string
}
```

### checkout_transactions/{transactionId}

**New Fields Added:**

```typescript
{
  // Existing fields...
  reference: string,
  user_id: string,
  amount: number,
  status: 'pending' | 'completed' | 'failed',
  
  // Payscribe-specific fields
  payscribe_link_id: string,
  payscribe_slug: string,
  deposit_fee: number,
  deposit_fee_mode: 'percentage' | 'fixed' | 'none',
  deposit_fee_value: number,
  net_amount: number,
  
  created_at: Timestamp,
  completed_at: Timestamp,
  webhook_received_at: Timestamp
}
```

---

## 🔒 SECURITY

### Webhook Signature Verification

**Algorithm:** SHA512

**Formula:**
```
SHA512(secret_key + sender_account + account_number + bank_code + amount + trans_id)
```

**Implementation:**
```typescript
import { verifyWebhookSignature } from '../helpers/payscribeClient';

const isValid = await verifyWebhookSignature(payload);
if (!isValid) {
  throw new Error('Invalid webhook signature');
}
```

### IP Whitelist (Optional)

Payscribe webhook server IP: `162.254.34.78`

```typescript
import { isPayscribeServer } from '../helpers/payscribeClient';

const clientIP = req.ip;
if (!isPayscribeServer(clientIP)) {
  throw new Error('Unauthorized IP');
}
```

---

## ⚠️ ERROR CODES

| Code | Message | Solution |
|------|---------|----------|
| `unauthenticated` | User must be authenticated | User must be logged in |
| `invalid-argument` | Missing required fields | Check request parameters |
| `failed-precondition` | Insufficient balance | User needs to fund wallet |
| `failed-precondition` | No PIN set | User must set transaction PIN |
| `failed-precondition` | Customer must be created first | Call `createPayscribeCustomer` |
| `permission-denied` | Incorrect PIN | PIN verification failed |
| `internal` | Payscribe API request failed | Check Payscribe API status |

---

## 📊 RESPONSE STATUS

### Cloud Function Responses

All callable functions return:

```typescript
{
  success: boolean,
  // ... other fields on success
  error?: string  // Only on failure
}
```

### Webhook Responses

HTTP Status Codes:
- `200` - Success
- `400` - Bad Request (missing fields, invalid data)
- `401` - Unauthorized (invalid signature)
- `403` - Forbidden (invalid IP)
- `404` - Not Found (transaction not found)
- `405` - Method Not Allowed (only POST allowed)
- `500` - Internal Server Error

---

## 🧪 TESTING

### Test Payment Link Generation

```dart
// Minimum amount
final result = await FirebaseFunctions.instance
    .httpsCallable('generatePayscribePaymentLink')
    .call({'amount': 100});

// Maximum amount
final result = await FirebaseFunctions.instance
    .httpsCallable('generatePayscribePaymentLink')
    .call({'amount': 1000000});
```

### Test Virtual Account Webhook

```bash
curl -X POST \
  https://YOUR-PROJECT.cloudfunctions.net/payscribeVirtualAccountWebhook \
  -H 'Content-Type: application/json' \
  -d '{
    "session_id": "test_session",
    "sender_account": "1234567890",
    "sender_name": "Test User",
    "bank_name": "Test Bank",
    "bank_code": "999",
    "amount": 1000,
    "currency": "NGN",
    "account_number": "9999999999",
    "trans_id": "test_trans",
    "transaction_hash": "test_hash",
    "description": "Test",
    "date": "2024-12-01 10:00:00"
  }'
```

---

## 📞 SUPPORT

- **Payscribe Docs:** https://docs.payscribe.co
- **Payscribe Support:** support@payscribe.ng
- **Firebase Docs:** https://firebase.google.com/docs

---

**Last Updated:** December 2024
**Version:** 1.0
