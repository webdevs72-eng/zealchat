# StroWallet Phase 2 - Testing Guide

**Bill Payment System: Airtime, Data, Cable TV, Electricity**

**Project:** FlutterPay (flutterpay-b3e07)  
**Date:** September 23, 2026  
**Status:** ✅ Deployed & Ready for Testing

---

## Table of Contents

1. [Deployment Summary](#deployment-summary)
2. [Prerequisites](#prerequisites)
3. [Testing Environment Setup](#testing-environment-setup)
4. [Function Testing](#function-testing)
5. [End-to-End Testing](#end-to-end-testing)
6. [Error Scenarios](#error-scenarios)
7. [Monitoring & Logs](#monitoring--logs)
8. [Troubleshooting](#troubleshooting)

---

## Deployment Summary

### ✅ Deployed Functions (11 total)

| Function | Type | Purpose | Status |
|----------|------|---------|--------|
| `syncBillCategories` | Scheduled (Cron) | Sync bill products daily at 2 AM | ✅ Deployed |
| `syncBillCategoriesManual` | Callable | Manual trigger for syncing | ✅ Deployed |
| `getBillProducts` | Callable | Get bill products by category | ✅ Deployed |
| `getBillCategories` | Callable | Get all bill categories | ✅ Deployed |
| `getBillProductById` | Callable | Get specific product details | ✅ Deployed |
| `validateBillCustomer` | Callable | Validate phone/smartcard/meter | ✅ Deployed |
| `purchaseAirtime` | Callable | Buy airtime | ✅ Deployed |
| `purchaseData` | Callable | Buy data bundles | ✅ Deployed |
| `purchaseCableTV` | Callable | Subscribe to cable TV | ✅ Deployed |
| `purchaseElectricity` | Callable | Buy electricity token | ✅ Deployed |
| `getWalletBalance` | Callable | Get user wallet balance | ✅ Phase 1 |

### 📦 New Collections Created

**Firestore:**
- `bill_categories` - Bill category information
- `bill_products` - Cached data/cable plans
- `bill_profit_settings` - Profit configuration
- `bill_payment_transactions` - Bill payment records
- `system_ledger` - Profit tracking

**Realtime Database:**
- `bill_transaction_status/{txnId}` - Real-time transaction status
- `bill_payment_processing/{txnId}` - Processing progress updates

---

## Prerequisites

### 1. Admin Settings (CRITICAL)

Before testing, you MUST add these documents to Firestore:

**Collection:** `admin_settings`

**Document 1:** `strowallet_config`
```json
{
  "public_key": "mptp_f831c912be844f2fbd460565449c5b17_2b1526",
  "environment": "sandbox",
  "default_bank": "nomba",
  "last_updated": <timestamp>,
  "updated_by": "system_init"
}
```

**Document 2:** `bill_payment_settings`
```json
{
  "bill_payment_enabled": true,
  "maintenance_mode": false,
  "minimum_wallet_balance": 100,
  "maximum_transaction_amount": 100000,
  "default_profit_percentage": 5,
  "default_profit_amount": 10,
  "profit_mode": "percentage",
  "transactions_per_minute": 5,
  "transactions_per_hour": 50,
  "max_concurrent_transactions": 3,
  "last_updated": <timestamp>,
  "updated_by": "system_init"
}
```

**Document 3 (Optional):** `bill_profit_settings/{category}`

Example for airtime:
```json
{
  "category": "airtime",
  "profit_mode": "percentage",
  "profit_value": 2,
  "min_profit": 5,
  "max_profit": 100,
  "updated_at": <timestamp>,
  "updated_by": "admin"
}
```

### 2. Test User Setup

Create a test user with wallet:
1. Register user in Firebase Authentication
2. User UID will be used for testing
3. Wallet will be created automatically on first transaction

### 3. Tools Required

- Firebase CLI (already installed)
- Postman or similar API testing tool (optional)
- Firebase Console access
- StroWallet sandbox account

---

## Testing Environment Setup

### Step 1: Verify Deployment

```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase functions:list | Select-String -Pattern "Bill|sync|purchase|validate"
```

**Expected Output:** 11 functions listed

### Step 2: Check Admin Settings

```powershell
# Using Firebase CLI
firebase firestore:get admin_settings/strowallet_config
firebase firestore:get admin_settings/bill_payment_settings
```

Or visit: https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data/admin_settings

### Step 3: Sync Bill Products

Trigger manual sync to populate bill products:

```javascript
// From Flutter app or Firebase console
const functions = getFunctions();
const syncBillCategories = httpsCallable(functions, 'syncBillCategoriesManual');

syncBillCategories().then(result => {
  console.log('Sync result:', result.data);
  // Expected: { success: true, synced_count: X, categories: [...] }
});
```

---

## Function Testing

### Test 1: Get Bill Categories

**Function:** `getBillCategories`

**Request:**
```javascript
const functions = getFunctions();
const getBillCategories = httpsCallable(functions, 'getBillCategories');

getBillCategories().then(result => {
  console.log('Categories:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "categories": [
    {
      "id": "airtime",
      "name": "Airtime Top-up",
      "enabled": true,
      "sort_order": 1,
      "networks": ["mtn", "airtel", "glo", "9mobile"]
    },
    {
      "id": "data",
      "name": "Data Bundles",
      "enabled": true,
      "sort_order": 2
    },
    ...
  ]
}
```

### Test 2: Get Bill Products (Data Plans)

**Function:** `getBillProducts`

**Request:**
```javascript
const getBillProducts = httpsCallable(functions, 'getBillProducts');

getBillProducts({ 
  category: 'data',
  provider: 'mtn-data' // Optional
}).then(result => {
  console.log('Products:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "products": [
    {
      "id": "data_mtn-data_mtn-1gb",
      "category": "data",
      "provider": "mtn-data",
      "name": "1GB Data",
      "variation_code": "mtn-1gb",
      "amount": 300,
      "validity": "30 days",
      "enabled": true
    },
    ...
  ],
  "last_synced": 1695513600000
}
```

### Test 3: Validate Phone Number

**Function:** `validateBillCustomer`

**Request:**
```javascript
const validateBillCustomer = httpsCallable(functions, 'validateBillCustomer');

validateBillCustomer({
  category: 'airtime',
  provider: 'mtn',
  customer_id: '08012345678'
}).then(result => {
  console.log('Validation:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "is_valid": true,
  "customer_details": {
    "phone": "08012345678"
  }
}
```

### Test 4: Validate Smartcard (Cable TV)

**Request:**
```javascript
validateBillCustomer({
  category: 'cable',
  provider: 'dstv',
  customer_id: '1234567890'
}).then(result => {
  console.log('Validation:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "is_valid": true,
  "customer_name": "JOHN DOE",
  "customer_details": {
    "smartcard_number": "1234567890",
    "provider": "dstv"
  }
}
```

### Test 5: Validate Meter Number (Electricity)

**Request:**
```javascript
validateBillCustomer({
  category: 'electricity',
  provider: 'ikeja-electric',
  customer_id: '12345678901',
  meter_type: 'prepaid'
}).then(result => {
  console.log('Validation:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "is_valid": true,
  "customer_name": "JANE DOE",
  "customer_details": {
    "meter_number": "12345678901",
    "customer_address": "123 Main St, Lagos",
    "meter_type": "prepaid",
    "provider": "ikeja-electric"
  }
}
```

### Test 6: Purchase Airtime

**Function:** `purchaseAirtime`

**Prerequisites:**
- User must be authenticated
- User must have sufficient wallet balance

**Request:**
```javascript
const purchaseAirtime = httpsCallable(functions, 'purchaseAirtime');

purchaseAirtime({
  phone: '08012345678',
  amount: 100,
  network: 'mtn'
}).then(result => {
  console.log('Purchase result:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "transaction_id": "txn_abc123",
  "reference": "SW-REF-12345",
  "status": "completed",
  "new_balance": 450
}
```

### Test 7: Purchase Data Bundle

**Function:** `purchaseData`

**Request:**
```javascript
const purchaseData = httpsCallable(functions, 'purchaseData');

purchaseData({
  phone: '08012345678',
  service_id: 'mtn-data',
  variation_code: 'mtn-1gb',
  amount: 300
}).then(result => {
  console.log('Purchase result:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "transaction_id": "txn_def456",
  "reference": "SW-REF-67890",
  "status": "completed",
  "new_balance": 135,
  "plan_name": "1GB Data"
}
```

### Test 8: Purchase Cable TV Subscription

**Function:** `purchaseCableTV`

**Request:**
```javascript
const purchaseCableTV = httpsCallable(functions, 'purchaseCableTV');

purchaseCableTV({
  smartcard_number: '1234567890',
  service_id: 'dstv',
  variation_code: 'dstv-compact',
  amount: 9000,
  phone: '08012345678'
}).then(result => {
  console.log('Purchase result:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "transaction_id": "txn_ghi789",
  "reference": "SW-REF-11111",
  "status": "completed",
  "new_balance": 0,
  "plan_name": "DStv Compact"
}
```

### Test 9: Purchase Electricity

**Function:** `purchaseElectricity`

**Request:**
```javascript
const purchaseElectricity = httpsCallable(functions, 'purchaseElectricity');

purchaseElectricity({
  meter_number: '12345678901',
  service_id: 'ikeja-electric',
  meter_type: 'prepaid',
  amount: 5000,
  phone: '08012345678'
}).then(result => {
  console.log('Purchase result:', result.data);
});
```

**Expected Response:**
```json
{
  "success": true,
  "transaction_id": "txn_jkl012",
  "reference": "SW-REF-22222",
  "token": "1234-5678-9012-3456",
  "status": "completed",
  "new_balance": 0
}
```

---

## End-to-End Testing

### Scenario 1: Complete Airtime Purchase Flow

**Steps:**

1. **Check wallet balance**
```javascript
const getWalletBalance = httpsCallable(functions, 'getWalletBalance');
const balanceResult = await getWalletBalance();
console.log('Balance:', balanceResult.data.balance);
```

2. **Validate phone number**
```javascript
const validateResult = await validateBillCustomer({
  category: 'airtime',
  provider: 'mtn',
  customer_id: '08012345678'
});
console.log('Valid:', validateResult.data.is_valid);
```

3. **Purchase airtime**
```javascript
const purchaseResult = await purchaseAirtime({
  phone: '08012345678',
  amount: 100,
  network: 'mtn'
});
console.log('Transaction ID:', purchaseResult.data.transaction_id);
console.log('New Balance:', purchaseResult.data.new_balance);
```

4. **Verify transaction in Firestore**
```
Collection: bill_payment_transactions/{transaction_id}
Expected fields:
- status: "completed"
- amount: 100
- profit: 5 (or calculated amount)
- total_charged: 105
- strowallet_reference: "SW-REF-..."
```

5. **Verify wallet was debited**
```
Collection: wallets/{userId}
Expected: balance decreased by total_charged
```

6. **Verify transaction record**
```
Collection: wallet_transactions
Expected: debit transaction record exists
```

### Scenario 2: Complete Data Purchase Flow

Similar to airtime but with additional steps:

1. **Get available data plans**
```javascript
const products = await getBillProducts({
  category: 'data',
  provider: 'mtn-data'
});
console.log('Available plans:', products.data.products);
```

2. **Select a plan**
3. **Validate phone**
4. **Purchase data**
5. **Verify transaction**

### Scenario 3: Insufficient Balance Error

**Steps:**

1. Check balance (e.g., 50)
2. Try to purchase 100 airtime
3. **Expected Error:**
```json
{
  "code": "failed-precondition",
  "message": "Insufficient balance. Required: ₦105, Available: ₦50"
}
```

### Scenario 4: Refund on StroWallet Failure

**Simulated by StroWallet API returning error**

**Expected Behavior:**
1. Wallet is debited
2. StroWallet API fails
3. Transaction marked as "failed"
4. Wallet is automatically refunded
5. Refund transaction created

---

## Error Scenarios

### Error 1: Unauthenticated User

**Test:**
```javascript
// Call function without authentication
```

**Expected Response:**
```json
{
  "code": "unauthenticated",
  "message": "User must be authenticated..."
}
```

### Error 2: Invalid Phone Number

**Test:**
```javascript
purchaseAirtime({
  phone: '123',  // Invalid
  amount: 100,
  network: 'mtn'
});
```

**Expected Response:**
```json
{
  "code": "invalid-argument",
  "message": "Invalid phone number format..."
}
```

### Error 3: Insufficient Balance

**Expected Response:**
```json
{
  "code": "failed-precondition",
  "message": "Insufficient balance. Required: ₦105, Available: ₦50"
}
```

### Error 4: Invalid Smartcard

**Test:**
```javascript
validateBillCustomer({
  category: 'cable',
  provider: 'dstv',
  customer_id: 'invalid123'
});
```

**Expected Response:**
```json
{
  "success": false,
  "is_valid": false,
  "error": "Failed to verify smartcard"
}
```

### Error 5: Admin Settings Missing

**Expected Response:**
```json
{
  "code": "internal",
  "message": "Bill payment settings not configured"
}
```

---

## Monitoring & Logs

### View Function Logs

**All Phase 2 functions:**
```powershell
firebase functions:log
```

**Specific function:**
```powershell
firebase functions:log --only purchaseAirtime
firebase functions:log --only syncBillCategories
```

**Filter by time:**
```powershell
firebase functions:log --since 1h
firebase functions:log --since 30m
```

### Monitor Real-time Database

Watch for real-time updates:

1. Open Firebase Console: https://console.firebase.google.com/project/flutterpay-b3e07/database
2. Navigate to:
   - `wallet_balance_updates/{userId}` - Balance changes
   - `bill_transaction_status/{txnId}` - Transaction status
   - `bill_payment_processing/{txnId}` - Processing steps

### Monitor Firestore

Check these collections:

1. **bill_payment_transactions** - All bill payments
2. **wallet_transactions** - All wallet transactions
3. **system_ledger** - Profit tracking
4. **bill_products** - Cached products

### Key Metrics to Monitor

1. **Transaction Success Rate**
   - Query: `bill_payment_transactions` where `status == 'completed'`
   - Target: >95%

2. **Average Transaction Time**
   - Calculate: `completed_at - created_at`
   - Target: <10 seconds

3. **Refund Rate**
   - Query: `wallet_transactions` where `type == 'refund'`
   - Target: <5%

4. **Wallet Balance Accuracy**
   - Compare: Firestore balance vs RTDB balance
   - Target: 100% match

---

## Troubleshooting

### Issue 1: Function Returns "Admin settings not found"

**Cause:** Missing admin_settings documents in Firestore

**Solution:**
1. Go to Firebase Console → Firestore
2. Create `admin_settings` collection
3. Add `strowallet_config` and `bill_payment_settings` documents
4. Retry function call

### Issue 2: "Insufficient balance" but balance shows correct

**Cause:** Profit calculation might be wrong

**Check:**
1. View `bill_profit_settings/{category}` document
2. Check profit calculation in logs
3. Verify: `total_charged = amount + profit`

**Solution:**
```javascript
// Calculate expected charge
const amount = 100;
const profitPercentage = 5; // From settings
const expectedCharge = amount + (amount * profitPercentage / 100);
console.log('Expected charge:', expectedCharge); // Should be 105
```

### Issue 3: "Bill products not found"

**Cause:** Products not synced from StroWallet

**Solution:**
1. Trigger manual sync:
```javascript
const syncBillCategories = httpsCallable(functions, 'syncBillCategoriesManual');
await syncBillCategories();
```

2. Check logs for sync errors
3. Verify StroWallet API key is correct

### Issue 4: Transaction stuck in "processing"

**Cause:** StroWallet API timeout or error not handled

**Check:**
1. View function logs for the transaction
2. Check `bill_payment_transactions/{txnId}` status
3. Look for error_message field

**Solution:**
- If timeout: StroWallet might still process it - check later
- If error: Transaction should auto-refund
- Manual intervention: Update status to "failed" and trigger refund

### Issue 5: Real-time updates not working

**Cause:** RTDB rules or listener not set up correctly

**Check:**
1. Verify RTDB rules allow read for authenticated users
2. Check Flutter app has RTDB listener set up
3. Verify path: `wallet_balance_updates/{userId}`

**Test:**
```javascript
// In Firebase Console → Realtime Database
// Manually update: wallet_balance_updates/{userId}/balance
// App should reflect change immediately
```

---

## Test Checklist

Use this checklist to verify all functionality:

### Setup ✓
- [ ] Admin settings added to Firestore
- [ ] Test user created in Authentication
- [ ] StroWallet webhook configured (Phase 1)
- [ ] Functions deployed successfully

### Sync & Categories ✓
- [ ] Manual sync triggered successfully
- [ ] Bill categories retrieved
- [ ] Data plans retrieved
- [ ] Cable TV plans retrieved

### Validation ✓
- [ ] Phone number validation works
- [ ] Smartcard validation works
- [ ] Meter number validation works
- [ ] Invalid inputs return proper errors

### Purchases ✓
- [ ] Airtime purchase completes
- [ ] Data purchase completes
- [ ] Cable TV purchase completes
- [ ] Electricity purchase completes
- [ ] Wallet balance decreases correctly
- [ ] Transaction records created
- [ ] Profit calculated correctly

### Error Handling ✓
- [ ] Insufficient balance error works
- [ ] Unauthenticated error works
- [ ] Invalid input error works
- [ ] StroWallet API error triggers refund
- [ ] Error messages are clear

### Real-time Updates ✓
- [ ] Wallet balance updates in real-time
- [ ] Transaction status updates in real-time
- [ ] Processing steps visible

### Monitoring ✓
- [ ] Function logs accessible
- [ ] Transaction records queryable
- [ ] System ledger tracks profits
- [ ] Admin activity logged

---

## Next Steps

### Phase 3 Planning

After Phase 2 is fully tested, prepare for:

1. **Flutter UI Components**
   - Bill categories screen
   - Product selection screens
   - Purchase confirmation dialogs
   - Transaction history

2. **Admin Dashboard**
   - View all transactions
   - Manage profit settings
   - View system ledger
   - Generate reports

3. **Analytics & Reporting**
   - Daily transaction reports
   - Profit analysis
   - Popular products
   - User spending patterns

4. **Additional Features**
   - Transaction receipts (PDF/SMS)
   - Favorites (save frequent purchases)
   - Transaction limits per user
   - Promotional discounts

---

## Support & Resources

**Firebase Console:**
- Project: https://console.firebase.google.com/project/flutterpay-b3e07
- Functions: https://console.firebase.google.com/project/flutterpay-b3e07/functions
- Firestore: https://console.firebase.google.com/project/flutterpay-b3e07/firestore
- RTDB: https://console.firebase.google.com/project/flutterpay-b3e07/database
- Logs: https://console.firebase.google.com/project/flutterpay-b3e07/functions/logs

**Documentation:**
- Implementation Plan: `STROWALLET_BILL_PAYMENT_SYSTEM.md`
- Setup Guide: `STROWALLET_SETUP_GUIDE.md`
- Phase 1 Testing: `STROWALLET_TEST_REPORT.md`
- Manual Setup: `MANUAL_SETUP_INSTRUCTIONS.md`

**StroWallet:**
- Dashboard: https://strowallet.com/
- API Docs: https://strowallet.readme.io/
- Sandbox Key: `mptp_f831c912be844f2fbd460565449c5b17_2b1526`

---

**Document Version:** 1.0  
**Last Updated:** September 23, 2026  
**Status:** Ready for Testing  
**Next Review:** After Phase 2 testing completion
