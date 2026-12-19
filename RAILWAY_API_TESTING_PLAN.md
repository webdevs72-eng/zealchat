# Railway API Testing & Completion Plan

## Current Status: ⚠️ INCOMPLETE MIGRATION

The backend currently has:
- ✅ Express server structure
- ✅ Firebase Admin SDK initialization  
- ✅ Authentication middleware
- ✅ Route definitions
- ⚠️ **INCOMPLETE**: Business logic from Cloud Functions not fully integrated
- ❌ **MISSING**: Actual function implementations

---

## What Was Actually Deployed?

### Structure Created:
```
backend/src/
├── app.ts                    ✅ Express app with routes
├── server.ts                 ✅ Server entry point
├── firebase-functions-mock.ts ⚠️ STUB - allows compilation but doesn't execute
├── routes/                   ⚠️ Route handlers exist but incomplete
│   ├── billPayments.ts
│   ├── billPaymentsCallable.ts
│   ├── admin.ts
│   ├── zealPoints.ts
│   ├── transfer.ts
│   ├── wallet.ts
│   ├── calls.ts
│   ├── checkout.ts
│   ├── pin.ts
│   ├── customer.ts
│   ├── notifications.ts
│   └── webhooks.ts
└── [80+ function files]      ⚠️ Still using firebase-functions imports
```

### Critical Issue:
The 80+ Cloud Function files (like `fundBettingWallet.ts`, `purchaseAirtime.ts`, etc.) still have:
```typescript
import * as functions from 'firebase-functions'; // ❌ This is now a mock
export const myFunction = functions.https.onCall(...); // ❌ Not wired to Express
```

**They need to be refactored to:**
```typescript
export async function myFunction(data: any, context: any) {
  // Business logic
}
```

And then imported into route handlers.

---

## Testing Plan: Endpoint-by-Endpoint Verification

### Method: cURL Testing from Terminal

We'll test each endpoint by sending HTTP requests matching what the Flutter app sends.

### Setup:
```bash
# Set Railway URL
export RAILWAY_URL="https://your-railway-app.up.railway.app"

# Get Firebase Auth token (from Flutter app or Firebase console)
export AUTH_TOKEN="eyJhbGciOiJSUzI1NiIsImtpZCI6Ij..."
```

---

## 1. Bill Payment Endpoints

### A. Purchase Airtime
**Flutter Call:**
```dart
await _api.call('bills/purchaseAirtime', data: {
  'phoneNumber': '08012345678',
  'amount': 100,
  'network': 'mtn',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/purchaseAirtime" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "phoneNumber": "08012345678",
    "amount": 100,
    "network": "mtn",
    "userId": "user123"
  }'
```

**Expected Response:**
```json
{
  "success": true,
  "transactionId": "txn_xxx",
  "status": "completed",
  "message": "Airtime purchase successful"
}
```

**Current Status:** ❌ NOT IMPLEMENTED
**Route:** `/api/v1/bills/purchaseAirtime`
**Handler:** `backend/src/routes/billPaymentsCallable.ts`
**Function:** `backend/src/billPayment/purchaseAirtime.ts`

---

### B. Purchase Data
**Flutter Call:**
```dart
await _api.call('bills/purchaseData', data: {
  'phoneNumber': '08012345678',
  'amount': 500,
  'network': 'mtn',
  'planId': 'mtn-1gb-30days',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/purchaseData" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "phoneNumber": "08012345678",
    "amount": 500,
    "network": "mtn",
    "planId": "mtn-1gb-30days",
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### C. Purchase Electricity
**Flutter Call:**
```dart
await _api.call('bills/purchaseElectricity', data: {
  'meterNumber': '12345678901',
  'disco': 'ekedc',
  'amount': 2000,
  'meterType': 'prepaid',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/purchaseElectricity" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "meterNumber": "12345678901",
    "disco": "ekedc",
    "amount": 2000,
    "meterType": "prepaid",
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### D. Purchase Cable TV
**Flutter Call:**
```dart
await _api.call('bills/purchaseCableTV', data: {
  'smartcardNumber': '1234567890',
  'provider': 'dstv',
  'package': 'compact',
  'amount': 7900,
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/purchaseCableTV" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "smartcardNumber": "1234567890",
    "provider": "dstv",
    "package": "compact",
    "amount": 7900,
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### E. Fund Betting Wallet
**Flutter Call:**
```dart
await _api.call('bills/fundBettingWallet', data: {
  'customerId': 'BET12345',
  'provider': 'bet9ja',
  'amount': 5000,
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/fundBettingWallet" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "customerId": "BET12345",
    "provider": "bet9ja",
    "amount": 5000,
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### F. Validate Bill Customer
**Flutter Call:**
```dart
await _api.call('bills/validateBillCustomer', data: {
  'billType': 'electricity',
  'customerId': '12345678901',
  'serviceType': 'ekedc',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/validateBillCustomer" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "billType": "electricity",
    "customerId": "12345678901",
    "serviceType": "ekedc"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### G. Print Recharge Pins
**Flutter Call:**
```dart
await _api.call('bills/printRechargePins', data: {
  'network': 'mtn',
  'amount': 500,
  'quantity': 5,
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/bills/printRechargePins" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "network": "mtn",
    "amount": 500,
    "quantity": 5,
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## 2. ZealPoints Endpoints

### A. Get ZealPoints Balance
**Flutter Call:**
```dart
await _api.call('zealpoints/getBalance');
```

**cURL Test:**
```bash
curl -X GET "$RAILWAY_URL/api/v1/zealpoints/getBalance" \
  -H "Authorization: Bearer $AUTH_TOKEN"
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### B. Gift ZealPoints
**Flutter Call:**
```dart
await _api.call('zealpoints/gift', data: {
  'recipientId': 'user456',
  'points': 100,
  'message': 'Thanks!',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/zealpoints/gift" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "recipientId": "user456",
    "points": 100,
    "message": "Thanks!"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## 3. Transfer Endpoints

### A. List Banks
**Flutter Call:**
```dart
await _api.call('transfers/listBanks');
```

**cURL Test:**
```bash
curl -X GET "$RAILWAY_URL/api/v1/transfer/listBanks" \
  -H "Authorization: Bearer $AUTH_TOKEN"
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### B. Resolve Account
**Flutter Call:**
```dart
await _api.call('transfers/resolveAccount', data: {
  'accountNumber': '0123456789',
  'bankCode': '058',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/transfer/resolveAccount" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "accountNumber": "0123456789",
    "bankCode": "058"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### C. Initiate Transfer
**Flutter Call:**
```dart
await _api.call('transfers/initiate', data: {
  'accountNumber': '0123456789',
  'bankCode': '058',
  'amount': 5000,
  'narration': 'Test payment',
  'pin': '1234',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/transfer/initiate" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "accountNumber": "0123456789",
    "bankCode": "058",
    "amount": 5000,
    "narration": "Test payment",
    "pin": "1234",
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## 4. Wallet Endpoints

### A. Generate Payment Link
**Flutter Call:**
```dart
await _api.call('wallet/generatePaymentLink', data: {
  'amount': 1000,
  'email': 'user@example.com',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/wallet/generatePaymentLink" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "amount": 1000,
    "email": "user@example.com",
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## 5. Admin Endpoints

### A. Get Dashboard Stats
**Flutter Call:**
```dart
await _api.call('admin/getDashboardStats');
```

**cURL Test:**
```bash
curl -X GET "$RAILWAY_URL/api/v1/admin/getDashboardStats" \
  -H "Authorization: Bearer $AUTH_TOKEN"
```

**Current Status:** ❌ NOT IMPLEMENTED

---

### B. Check StroWallet Balance
**Flutter Call:**
```dart
await _api.call('admin/checkStroWalletBalance');
```

**cURL Test:**
```bash
curl -X GET "$RAILWAY_URL/api/v1/admin/checkStroWalletBalance" \
  -H "Authorization: Bearer $AUTH_TOKEN"
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## 6. PIN Endpoints

### A. Set PIN
**Flutter Call:**
```dart
await _api.call('pin/set', data: {
  'pin': '1234',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/pin/set" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "pin": "1234",
    "userId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## 7. Call Endpoints

### A. Create Call
**Flutter Call:**
```dart
await _api.call('calls/create', data: {
  'calleeId': 'user456',
  'callType': 'audio',
});
```

**cURL Test:**
```bash
curl -X POST "$RAILWAY_URL/api/v1/calls/create" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "calleeId": "user456",
    "callType": "audio",
    "callerId": "user123"
  }'
```

**Current Status:** ❌ NOT IMPLEMENTED

---

## Completion Priority

### Phase 1: Critical Business Functions (Week 1)
1. ✅ Authentication middleware
2. ❌ Bill payment orchestrator
3. ❌ Purchase airtime
4. ❌ Purchase data
5. ❌ Wallet funding
6. ❌ PIN management

### Phase 2: Core Features (Week 2)
7. ❌ ZealPoints system
8. ❌ Bank transfers
9. ❌ Electricity bills
10. ❌ Cable TV bills

### Phase 3: Advanced Features (Week 3)
11. ❌ Betting wallet funding
12. ❌ Recharge pin printing
13. ❌ Admin dashboard
14. ❌ Call system

### Phase 4: Webhooks & Background (Week 4)
15. ❌ StroWallet webhook
16. ❌ Payscribe webhook
17. ❌ Transaction verification scheduler
18. ❌ Status cleanup scheduler

---

## Next Steps

### Immediate Actions:
1. **Refactor Cloud Functions** → Remove `functions.https.onCall` wrappers
2. **Wire Business Logic to Routes** → Import functions into route handlers
3. **Test Each Endpoint** → Use cURL from this document
4. **Fix Errors** → Debug and iterate
5. **Update Flutter App** → Set correct Railway URL

### Testing Script:
```bash
# Save this as test-railway-api.sh
#!/bin/bash

RAILWAY_URL="https://your-app.up.railway.app"
AUTH_TOKEN="your-firebase-token"

echo "Testing Railway API..."

# Test health
echo "1. Health check..."
curl -s "$RAILWAY_URL/health" | jq

# Test airtime (will fail until implemented)
echo "2. Purchase airtime..."
curl -s -X POST "$RAILWAY_URL/api/v1/bills/purchaseAirtime" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer $AUTH_TOKEN" \
  -d '{
    "phoneNumber": "08012345678",
    "amount": 100,
    "network": "mtn"
  }' | jq

# Add more tests...
```

---

## Summary

**Current State:**
- Backend structure: ✅ Complete
- Route definitions: ✅ Complete  
- Business logic integration: ❌ **0% Complete**
- Flutter app connectivity: ⚠️ Ready but APIs will return errors

**Reality Check:**
The backend compiles and runs, but **none of the actual business logic is functional**. Each of the 80+ functions needs to be:
1. Refactored to remove Firebase Cloud Functions wrapper
2. Wired into Express route handlers
3. Tested with real payloads
4. Debugged and fixed

**Estimated Completion Time:**
- With full focus: 2-4 weeks
- One endpoint at a time: Testable as we go

Would you like me to start with **one complete endpoint** (like Purchase Airtime) so we can establish the pattern and test it end-to-end?
