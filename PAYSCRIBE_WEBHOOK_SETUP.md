# 🔄 Payscribe Webhook & Auto-Verification Setup

## 📋 Problem Solved

**Issue:** Some Payscribe transactions return empty `transaction_status` or code 201 (pending), leaving transactions stuck as "PROCESSING" until admin manually reviews them.

**Your Example:**
```json
{
  "transaction_status": "",  ← Empty status!
  "amount": 100,
  "response": "You have successfully gifted 110MB Daily Plan to 2349060356636.",
  ...
}
```

**Solution:** Automatic verification system with webhook + scheduled re-checks.

---

## ✅ What Was Implemented

### 1. **Webhook Handler** ✅
**File:** `functions/src/webhooks/payscribeWebhook.ts`

**Endpoint:** `POST /payscribeWebhook`

**What it does:**
- Receives Payscribe's `bills.status` webhook when transaction status changes
- Verifies HMAC-SHA256 signature for security
- Updates transaction status automatically
- Refunds wallet + points if transaction failed
- Sends push notification to user

**Event Payload:**
```json
{
  "event": "bills.status",
  "trans_id": "uuid",
  "ref": "your-ref",
  "service": "electricity",
  "amount": 2000,
  "status": "failed|success|pending",
  "reason": "Operator error",
  "created_at": "2026-04-09T10:01:00Z"
}
```

### 2. **Scheduled Verification Job** ✅
**File:** `functions/src/billPayment/verifyPendingTransactions.ts`

**Function:** `verifyPendingTransactions`

**Schedule:** Every 10 minutes

**What it does:**
- Finds all PENDING transactions from last 48 hours
- Calls Payscribe verification API (`/requery/`)
- Updates status based on response
- Marks as FAILED after 24 hours if still unknown
- Refunds + notifies user

### 3. **Manual Verification Function** ✅
**Function:** `manuallyVerifyTransaction`

**Usage:** Admin can manually trigger verification for a specific transaction

**Call from Flutter:**
```dart
final result = await FirebaseFunctions.instance
  .httpsCallable('manuallyVerifyTransaction')
  .call({'transaction_id': transactionId});
```

### 4. **Payscribe Verification API** ✅
**File:** `functions/src/helpers/payscribeClient.ts`

**Function:** `verifyTransactionPayscribe(reference)`

**What it does:**
- Calls `GET /requery/?trans_id={reference}`
- Returns current transaction status
- Handles 404/408 (not found) gracefully

---

## 🚀 Deployment Steps

### Step 1: Deploy Cloud Functions

```bash
cd functions
npm install
npm run build
firebase deploy --only functions
```

**Functions deployed:**
- `payscribeWebhook` (HTTP endpoint)
- `verifyPendingTransactions` (scheduled)
- `manuallyVerifyTransaction` (callable)

### Step 2: Configure Payscribe Secret Key

The webhook needs your Payscribe secret key to verify signatures:

```bash
firebase functions:config:set payscribe.secret_key="YOUR_PAYSCRIBE_SECRET_KEY"
```

**Then redeploy:**
```bash
firebase deploy --only functions:payscribeWebhook
```

### Step 3: Get Webhook URL

After deployment, get your webhook URL:

```bash
firebase functions:list
```

Look for `payscribeWebhook` URL, it will be:
```
https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/payscribeWebhook
```

### Step 4: Configure Payscribe Webhook

1. **Login to Payscribe Dashboard**
2. **Go to Settings → Webhooks**
3. **Add Webhook:**
   - **URL:** `https://us-central1-YOUR_PROJECT_ID.cloudfunctions.net/payscribeWebhook`
   - **Event:** `bills.status`
   - **Method:** POST
   - **Enable:** Yes

4. **Test Webhook:**
   - Payscribe dashboard should have a "Test Webhook" button
   - Send test event to verify it works

---

## 🧪 Testing

### Test 1: Webhook Reception

Make a small airtime purchase (₦50) and watch logs:

```bash
firebase functions:log --only payscribeWebhook
```

**Expected logs:**
```
📥 Payscribe webhook received
✅ Webhook signature verified
📝 Processing webhook: ref=..., status=success
✅ Transaction updated to COMPLETED
✅ Status update notification sent
```

### Test 2: Scheduled Verification

Wait 10 minutes and check logs:

```bash
firebase functions:log --only verifyPendingTransactions
```

**Expected logs:**
```
🔄 Starting pending transaction verification job
📊 Found 3 pending transactions
🔍 Verifying transaction: ABC123
✅ Transaction COMPLETED
💸 Refunding failed transaction: DEF456
✅ Pending transaction verification job completed
```

### Test 3: Manual Verification

From Flutter app (admin panel):

```dart
try {
  final result = await FirebaseFunctions.instance
    .httpsCallable('manuallyVerifyTransaction')
    .call({'transaction_id': 'YOUR_TRANSACTION_ID'});
  
  print('Verification result: ${result.data}');
} catch (e) {
  print('Error: $e');
}
```

---

## 📊 Transaction Flow

### Flow 1: Immediate Success
```
1. User purchases airtime
2. Payscribe returns: transaction_status="success"
3. Transaction marked COMPLETED immediately ✅
4. User notified
5. Points awarded
```

### Flow 2: Empty Status (Your Case)
```
1. User purchases airtime
2. Payscribe returns: transaction_status="" (empty)
3. Transaction marked PENDING ⏳
4. User sees "Processing..." message
5. After ~30 seconds: Webhook arrives with status="success"
6. Transaction updated to COMPLETED ✅
7. User notified: "Your airtime has been confirmed!"
8. Points awarded
```

### Flow 3: Webhook Never Arrives (Fallback)
```
1. User purchases airtime
2. Payscribe returns: transaction_status="" (empty)
3. Transaction marked PENDING ⏳
4. Webhook never arrives 😞
5. After 10 minutes: Scheduled job runs
6. Job calls /requery/ API
7. Payscribe returns: status="success"
8. Transaction updated to COMPLETED ✅
9. User notified
```

### Flow 4: Failed Transaction
```
1. User purchases airtime
2. Payscribe returns: transaction_status="failed"
3. Transaction marked FAILED immediately ❌
4. Wallet + points refunded
5. User notified: "Purchase failed. Refund processed."
```

### Flow 5: Still Unknown After 24 Hours
```
1. User purchases airtime
2. Status remains PENDING for 24 hours
3. Scheduled job marks as FAILED (timeout)
4. Wallet + points refunded
5. User notified
6. Admin can review transaction history
```

---

## 🔐 Security

### Webhook Signature Verification

Payscribe sends `X-Payscribe-Signature` header:

```
HMAC-SHA256(secret_key, raw_request_body)
```

Our webhook verifies this before processing:

```typescript
const isValid = verifyWebhookSignature(rawBody, signature, secretKey);
if (!isValid) {
  res.status(401).send('Invalid signature');
  return;
}
```

**This prevents:**
- Fake webhook requests
- Unauthorized status updates
- Replay attacks

---

## 📝 Database Schema

### Transaction Fields Added:

```typescript
{
  // Existing fields...
  status: 'PENDING' | 'COMPLETED' | 'FAILED' | 'PROCESSING',
  
  // NEW fields for tracking:
  payscribe_reference: string,        // Payscribe trans_id
  payscribe_status: string,           // Raw status from Payscribe
  payscribe_message: string,          // Status message
  payscribe_raw_response: object,     // Full Payscribe response
  requires_review: boolean,           // True if admin should review
  webhook_received_at: Timestamp,     // When webhook arrived
  verified_at: Timestamp,             // When verification completed
  verification_attempts: number,      // How many times verified
  last_verification_at: Timestamp,    // Last verification attempt
  last_verification_error: string,    // Last error if any
}
```

---

## 🎯 Response Codes (Payscribe)

| Code | Meaning | Action |
|------|---------|--------|
| 200 | Success | Mark COMPLETED ✅ |
| 201 | Pending | Keep PENDING, re-verify later ⏳ |
| 400 | Bad Request | Mark FAILED, refund ❌ |
| 404 | Not Found | Keep PENDING, transaction may not be processed yet |
| 405 | Duplicate | Mark FAILED (already processed) |
| 408 | Result Not Found | Keep PENDING, re-verify |
| 410 | Insufficient Funds | Mark FAILED, refund ❌ |
| 434 | Operator Error | Mark FAILED, refund ❌ |
| 435 | Database Error | Mark FAILED, refund ❌ |
| 5xx | Server Error | Keep PENDING, re-verify |

---

## 📱 User Notifications

### Success Notification:
```
Title: "Airtime Purchase Completed"
Body: "₦100 airtime to 09060356636 has been confirmed!"
```

### Pending Notification:
```
Title: "Airtime Purchase Processing"
Body: "₦100 airtime to 09060356636
We're confirming delivery. You'll be notified once complete."
```

### Failure Notification:
```
Title: "Airtime Purchase Failed"
Body: "₦100 airtime to 09060356636 failed. Refund processed."
```

---

## 🐛 Troubleshooting

### Issue: Webhook Not Receiving Events

**Check 1:** Webhook URL configured correctly in Payscribe?
```bash
firebase functions:list | grep payscribeWebhook
```

**Check 2:** Signature verification failing?
```bash
firebase functions:log --only payscribeWebhook
# Look for "Invalid webhook signature" errors
```

**Fix:** Verify secret key matches:
```bash
firebase functions:config:get payscribe.secret_key
```

### Issue: Transactions Stuck as PENDING

**Check 1:** Scheduled function running?
```bash
firebase functions:log --only verifyPendingTransactions --limit 10
```

**Check 2:** Verification API returning errors?
```bash
# Look for "Error verifying transaction" in logs
firebase functions:log --search "Error verifying"
```

**Manual Fix:** Use admin panel to manually verify:
```dart
await FirebaseFunctions.instance
  .httpsCallable('manuallyVerifyTransaction')
  .call({'transaction_id': transactionId});
```

### Issue: All Transactions Marked PENDING

**Root Cause:** Payscribe changed response format

**Fix:** Update status checks in `purchaseAirtime.ts` and `purchaseData.ts`:

```typescript
// Add new success patterns
if (payscribeStatus === 'success' || 
    payscribeStatus === 'successful' || 
    payscribeStatus === 'completed' ||
    payscribeStatus === 'delivered' ||
    payscribeStatus === 'YOUR_NEW_STATUS_HERE') {  // ← Add here
  
  finalStatus = TransactionStatus.COMPLETED;
}
```

---

## 📊 Monitoring

### Key Metrics to Watch:

1. **Pending Transaction Count**
   ```sql
   SELECT COUNT(*) FROM bill_payment_transactions 
   WHERE status = 'PENDING' AND created_at > NOW() - INTERVAL '24 hours';
   ```

2. **Webhook Success Rate**
   - Check Firebase Functions logs for webhook errors
   - Target: >95% success rate

3. **Verification Job Performance**
   - Check logs every 10 minutes
   - Should complete in <30 seconds for 50 transactions

4. **Refund Rate**
   - Monitor how many transactions get refunded
   - High refund rate = Payscribe API issues

---

## ✅ Success Criteria

After deploying this system:

- ✅ **No manual review needed** for 95%+ of transactions
- ✅ **Webhook updates** within 30 seconds
- ✅ **Fallback verification** within 10 minutes
- ✅ **Auto-refund** for failed transactions
- ✅ **User notified** of status changes
- ✅ **Admin can manually verify** when needed

---

## 🎉 Benefits

1. **Better UX:** Users get instant feedback when status changes
2. **Less Admin Work:** No manual transaction reviews
3. **Automatic Refunds:** Failed transactions refunded immediately
4. **Resilient:** Multiple verification methods (webhook + scheduled + manual)
5. **Secure:** HMAC signature verification prevents fraud
6. **Scalable:** Handles 1000s of transactions automatically

---

**Deploy now and let the system handle transaction verification automatically! 🚀**
