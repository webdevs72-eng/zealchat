# Webhook System V2 - Unified Architecture

**Created:** December 10, 2026  
**Status:** Test Version (Ready for testing before replacing V1)

---

## 🎯 Overview

A clean, maintainable webhook system with a unified router that automatically directs webhooks to the correct handler based on the provider.

### **Architecture**

```
External Provider (Payscribe/StroWallet/VTung)
            ↓
POST https://your-domain.com/webhooks/unified
            ↓
Master Webhook Router (masterWebhook.ts)
  - Identifies provider
  - Routes to handler
            ↓
Provider Handler (payscribeHandler.ts / strowalletHandler.ts / vtungHandler.ts)
  - Verifies signature
  - Processes event
  - Updates database
  - Sends notifications
  - Returns response
```

---

## 📁 File Structure

```
functions/src/webhooks/
├── masterWebhook.ts              # Master router (single entry point)
├── handlers/
│   ├── payscribeHandler.ts       # Payscribe bill payments
│   ├── strowalletHandler.ts      # StroWallet virtual account funding
│   └── vtungHandler.ts           # VTung (future)
└── [old files]                    # Keep old files until migration complete
    ├── payscribeWebhook.ts        # Old Payscribe handler (V1)
    └── strowalletWebhook.ts       # Old StroWallet handler (V1)
```

---

## 🚀 Deployment

### **1. Deploy Functions**

```bash
# Deploy all webhooks
firebase deploy --only functions:unifiedWebhook

# Or deploy individually
firebase deploy --only functions:unifiedWebhook,functions:payscribeWebhook,functions:strowalletWebhook
```

### **2. Configure Webhook URLs**

Update webhook URLs in provider dashboards:

**Payscribe:**
```
https://your-project.cloudfunctions.net/unifiedWebhook/payscribe
OR
https://your-project.cloudfunctions.net/payscribeWebhook (legacy)
```

**StroWallet:**
```
https://your-project.cloudfunctions.net/unifiedWebhook/strowallet
OR
https://your-project.cloudfunctions.net/strowalletWebhook (legacy)
```

**VTung (future):**
```
https://your-project.cloudfunctions.net/unifiedWebhook/vtung
```

---

## 🔍 Provider Identification

The master webhook uses multiple methods to identify the provider:

### **1. URL Path (Recommended)**
```
POST /webhooks/unified/payscribe
POST /webhooks/unified/strowallet
POST /webhooks/unified/vtung
```

### **2. HTTP Header**
```
X-Webhook-Provider: payscribe
X-Webhook-Provider: strowallet
```

### **3. Signature Header Pattern**
- `X-Payscribe-Signature` → payscribe
- `X-StroWallet-Signature` → strowallet

### **4. Payload Structure**
- `{event: "bills.*"}` → payscribe
- `{account_number: "...", reference: "..."}` → strowallet

---

## 📋 Payscribe Handler

### **Events Handled**

1. **bills.payment.success** - Payment completed successfully
2. **bills.status** - Payment status update (success/failed)

### **Payload Structure**

```json
{
  "event": "bills.payment.success",
  "trans_id": "uuid",
  "ref": "your-ref",
  "service": "dstv",
  "amount": 5000,
  "currency": "NGN",
  "status": "success",
  "created_at": "2026-04-09T10:00:00Z"
}
```

### **Status Mapping**

| Webhook Status | Our Status | Action |
|----------------|------------|--------|
| success, successful, completed | COMPLETED | Send notification |
| failed, failure, error | FAILED | Refund wallet + ZealPoints, Send notification |
| pending, processing | PENDING | Wait for final status |

### **Security**

- **Signature Verification:** HMAC-SHA256(secret_key, raw_body)
- **Header:** `X-Payscribe-Signature`
- **Secret:** Stored in Firebase config (`payscribe.secret_key`)

### **Features**

✅ Signature verification  
✅ Duplicate prevention (checks `webhook_logs`)  
✅ Transaction lookup (by ref or payscribe_id)  
✅ Automatic refunds on failure  
✅ ZealPoints refund  
✅ Push notifications  
✅ Comprehensive logging  

---

## 📋 StroWallet Handler

### **Events Handled**

1. **Virtual Account Credit** - Bank transfer received

### **Payload Structure**

```json
{
  "account_number": "1234567890",
  "amount": 5000,
  "reference": "STW_12345",
  "customer_name": "Sender Name",
  "transaction_date": "2024-01-01T12:00:00Z",
  "status": "success",
  "bank_name": "GTBank",
  "narration": "Payment description"
}
```

### **User Lookup**

Checks multiple locations:
1. `virtual_accounts` collection (old system)
2. `users` collection (`payscribe_virtual_account` field)

### **Features**

✅ Multiple user lookup methods  
✅ Duplicate prevention  
✅ Wallet credit transaction  
✅ Push notifications  
✅ Comprehensive logging  

---

## 🧪 Testing

### **1. Test with curl**

**Payscribe (success):**
```powershell
$body = @{
    event = "bills.payment.success"
    trans_id = "test-123"
    ref = "YOUR_TRANSACTION_REF"
    service = "airtime"
    amount = 100
    currency = "NGN"
    status = "success"
    created_at = "2026-12-10T10:00:00Z"
} | ConvertTo-Json

$headers = @{
    "Content-Type" = "application/json"
    "X-Webhook-Provider" = "payscribe"
    "X-Payscribe-Signature" = "test-signature"
}

Invoke-RestMethod -Uri "http://localhost:5001/YOUR_PROJECT/us-central1/unifiedWebhook" `
    -Method POST `
    -Body $body `
    -Headers $headers
```

**StroWallet (virtual account):**
```powershell
$body = @{
    account_number = "1234567890"
    amount = 5000
    reference = "TEST_STROWALLET_123"
    customer_name = "Test User"
    transaction_date = "2026-12-10T10:00:00Z"
    status = "success"
    bank_name = "GTBank"
    narration = "Test funding"
} | ConvertTo-Json

$headers = @{
    "Content-Type" = "application/json"
    "X-Webhook-Provider" = "strowallet"
}

Invoke-RestMethod -Uri "http://localhost:5001/YOUR_PROJECT/us-central1/unifiedWebhook" `
    -Method POST `
    -Body $body `
    -Headers $headers
```

### **2. Test with Firebase Emulator**

```bash
# Start emulator
firebase emulators:start

# Send test webhook
curl -X POST http://localhost:5001/YOUR_PROJECT/us-central1/unifiedWebhook \
  -H "Content-Type: application/json" \
  -H "X-Webhook-Provider: payscribe" \
  -d '{
    "event": "bills.payment.success",
    "trans_id": "test-123",
    "ref": "TEST_REF",
    "service": "airtime",
    "amount": 100,
    "currency": "NGN",
    "status": "success"
  }'
```

### **3. Check Logs**

```bash
# View function logs
firebase functions:log --only unifiedWebhook

# Or in Firebase Console
# Functions → unifiedWebhook → Logs
```

### **4. Verify Database**

Check these collections after webhook:
- `webhook_master_logs` - Master router logs
- `webhook_logs` - Provider-specific logs
- `bill_payment_transactions` - Transaction status updates
- `wallet_transactions` - Refunds
- `wallet_balances` - Balance updates

---

## 📊 Monitoring

### **Webhook Master Logs**

```typescript
// Collection: webhook_master_logs
{
  provider: 'payscribe' | 'strowallet' | null,
  method: 'POST',
  path: '/webhooks/unified/payscribe',
  headers: {...},
  payload_sample: {...},
  success: boolean,
  error?: string,
  created_at: Timestamp
}
```

### **Provider Logs**

```typescript
// Collection: webhook_logs  
{
  provider: 'payscribe',
  event: 'bills.payment.success',
  payscribe_trans_id: 'uuid',
  our_reference: 'TEST_REF',
  transaction_id: 'doc-id',
  status: 'success',
  service: 'airtime',
  amount: 100,
  success: true,
  payload: {...},
  created_at: Timestamp
}
```

---

## 🔄 Migration Plan

### **Phase 1: Deploy V2 (Parallel)**
1. Deploy V2 functions alongside V1
2. Keep V1 as primary in provider dashboards
3. Test V2 with manual webhook calls

### **Phase 2: Test V2**
1. Create test transactions
2. Send webhooks to V2 endpoint manually
3. Verify all scenarios:
   - Success
   - Failure
   - Duplicates
   - Missing fields
   - Invalid signatures

### **Phase 3: Switch Primary (Gradual)**
1. Update ONE provider to V2 (e.g., Payscribe)
2. Monitor for 1 week
3. If stable, update StroWallet
4. Monitor for 1 week

### **Phase 4: Deprecate V1**
1. After 1 month of stable V2
2. Remove V1 functions
3. Clean up old code

---

## ⚠️ Important Notes

### **DON'T Break Virtual Account Webhook!**

The StroWallet webhook handles virtual account funding - this is **critical** for users to fund their wallets. Test thoroughly before switching.

### **Signature Verification**

- Payscribe: `HMAC-SHA256(secret_key, raw_body)`
- Store secret in: `firebase functions:config:set payscribe.secret_key="your-key"`

### **Idempotency**

Both handlers check for duplicates before processing. This prevents double-crediting if Payscribe retries.

### **Error Handling**

- Return 2xx for acknowledged webhooks (even if skipped)
- Return 4xx for client errors (bad request, missing fields)
- Return 5xx for server errors (triggers Payscribe retry)

---

## 🐛 Troubleshooting

### **Provider Not Identified**

**Check:**
1. Is `X-Webhook-Provider` header present?
2. Is URL path correct? (`/webhooks/unified/payscribe`)
3. Check `webhook_master_logs` for identification method used

### **Signature Verification Failed**

**Check:**
1. Is secret key configured? `firebase functions:config:get`
2. Is header name correct? (`X-Payscribe-Signature`)
3. Is raw body being hashed (not parsed JSON)?

### **Transaction Not Found**

**Check:**
1. Does transaction exist in `bill_payment_transactions`?
2. Is `ref` field correct?
3. Is `payscribe_reference` field set?

### **Duplicate Webhook**

**Expected behavior** - check `webhook_logs` to see if already processed. Returns 200 with "Already processed".

### **Wallet Not Credited**

**Check:**
1. `wallet_transactions` - is transaction recorded?
2. `wallet_balances` - is balance updated?
3. Is user found by account number?
4. Check `webhook_logs` for errors

---

## 📝 Adding New Provider

### **1. Create Handler**

```typescript
// functions/src/webhooks/handlers/newProviderHandler.ts
export async function newProviderWebhookHandler(
  req: functions.https.Request,
  res: functions.Response
): Promise<void> {
  // Your handler logic
}
```

### **2. Register in Master**

```typescript
// In masterWebhook.ts
import { newProviderWebhookHandler } from './handlers/newProviderHandler';

const WEBHOOK_HANDLERS: Record<WebhookProvider, WebhookHandler> = {
  payscribe: payscribeWebhookHandler,
  strowallet: strowalletWebhookHandler,
  newprovider: newProviderWebhookHandler, // Add here
};
```

### **3. Update Types**

```typescript
// In masterWebhook.ts
export type WebhookProvider = 'payscribe' | 'strowallet' | 'newprovider';
```

### **4. Add Identification**

```typescript
// In identifyProvider() function
const newProviderSignature = req.get('X-NewProvider-Signature');
if (newProviderSignature) {
  return { provider: 'newprovider', confidence: 'medium', method: 'signature' };
}
```

---

## ✅ Checklist Before Migration

- [ ] V2 functions deployed
- [ ] All endpoints tested with curl
- [ ] Signature verification tested
- [ ] Duplicate prevention tested
- [ ] Transaction lookup tested
- [ ] Refund logic tested
- [ ] Notifications tested
- [ ] Logs verified in Firestore
- [ ] Error scenarios tested
- [ ] V1 still running as backup
- [ ] Rollback plan ready

---

## 🎉 Benefits of V2

✅ **Single Entry Point** - One URL for all providers  
✅ **Easy to Test** - Each handler is standalone  
✅ **Easy to Add Providers** - Just create new handler  
✅ **Better Logging** - Master + Provider logs  
✅ **Clean Code** - Each handler focused on one provider  
✅ **Type-Safe** - Full TypeScript types  
✅ **Maintainable** - Clear separation of concerns  
✅ **Backward Compatible** - Legacy endpoints still work  

---

**Next Steps:**
1. Deploy V2 functions
2. Test with manual webhooks
3. Monitor logs
4. Gradually migrate providers
5. Document any issues
6. After 1 month of stability, deprecate V1

---

**Documentation Version:** 1.0  
**Last Updated:** December 10, 2026  
**Status:** Ready for Testing 🧪
