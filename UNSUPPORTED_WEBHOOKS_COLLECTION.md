# Unsupported Webhook Responses Collection

## Overview

All Payscribe webhooks that cannot be processed (missing fields, unrecognized format, errors) are now automatically saved to the `unsupported_webhook_responses` Firestore collection for analysis and debugging.

---

## Collection: `unsupported_webhook_responses`

### Purpose
Capture unrecognized or failed webhooks so admins can:
1. Identify missing/new webhook event types
2. Debug field name mismatches
3. Understand Payscribe webhook changes
4. Improve webhook handling logic

---

## Document Structure

```typescript
{
  webhook_type: string;              // 'payscribe_virtual_account' | 'payscribe_bills_status'
  event_type: string;                // e.g., 'bills.created', 'bills.status', 'unknown'
  reason: string;                    // Why webhook was not processed
  received_at: Timestamp;            // Server timestamp
  client_ip: string;                 // IP address of webhook sender
  
  // Full webhook data
  payload: object;                   // Complete req.body
  headers: {                         // Relevant headers
    'x-payscribe-event': string;
    'x-payscribe-event-id': string;
    'x-payscribe-signature': string;
    'x-payscribe-timestamp': string;
  };
  
  // Reason-specific fields (optional)
  missing_fields?: {                 // For 'missing_required_fields'
    account_number: boolean;
    amount: boolean;
    trans_id: boolean;
  };
  error_message?: string;            // For 'processing_error'
  error_stack?: string;              // For 'processing_error'
  payscribe_transaction_id?: string; // For 'transaction_not_found'
  transaction_status?: string;       // For 'transaction_not_found'
  remark?: string;                   // For 'transaction_not_found'
}
```

---

## Reason Types

### 1. `missing_required_fields`
**When**: Webhook is missing required fields for virtual account deposits
**Common Cause**: `bills.created` event (which doesn't have `account_number`)

**Example**:
```json
{
  "webhook_type": "payscribe_virtual_account",
  "event_type": "bills.created",
  "reason": "missing_required_fields",
  "missing_fields": {
    "account_number": true,  // Missing
    "amount": false,          // Present
    "trans_id": false         // Present
  },
  "payload": {
    "event_type": "bills.created",
    "amount": 100,
    "trans_id": "a90e1c7c-5d99-4ec9-88f4-6d1f857f46a7"
  }
}
```

### 2. `transaction_not_found`
**When**: `bills.status` webhook received but transaction doesn't exist in Firestore
**Common Cause**: 
- Transaction was deleted
- Webhook sent for wrong environment (test vs production)
- Payscribe sent duplicate webhook

**Example**:
```json
{
  "webhook_type": "payscribe_bills_status",
  "event_type": "bills.status",
  "reason": "transaction_not_found",
  "payscribe_transaction_id": "4ff27eea-1eb0-4628-8142-491c68bec65a",
  "transaction_status": "success",
  "remark": "Transaction completed successfully",
  "payload": {
    "transaction_id": "4ff27eea-1eb0-4628-8142-491c68bec65a",
    "transaction_status": "success",
    "remark": "Transaction completed successfully",
    "event_type": "bills.status"
  }
}
```

### 3. `processing_error`
**When**: Exception thrown while processing webhook
**Common Cause**: 
- Unexpected field format
- Database error
- Network timeout
- Code bug

**Example**:
```json
{
  "webhook_type": "payscribe_virtual_account",
  "event_type": "accounts.payment.status",
  "reason": "processing_error",
  "error_message": "Cannot read property 'amount' of undefined",
  "error_stack": "TypeError: Cannot read property...",
  "payload": { /* full webhook body */ }
}
```

---

## How to Use This Collection

### 1. Monitor New Webhook Types
Check for unrecognized `event_type` values:
```javascript
// Firestore query
db.collection('unsupported_webhook_responses')
  .where('reason', '==', 'missing_required_fields')
  .orderBy('received_at', 'desc')
  .limit(20)
```

### 2. Debug Field Mismatches
Compare `payload` structure with your code expectations:
- Check field names (e.g., `trans_id` vs `transaction_id`)
- Check nested object structure
- Identify new/changed fields

### 3. Identify Payscribe API Changes
If many recent webhooks fail with same reason:
- Payscribe may have changed their webhook format
- Update webhook handler code accordingly

### 4. Test Fixes
After updating webhook handler:
1. Find failed webhook in collection
2. Copy `payload` data
3. Create test webhook request
4. Verify it now processes correctly
5. Delete old unsupported webhook documents

---

## Firestore Security Rules ✅ DEPLOYED

**Status**: ✅ Rules deployed successfully

```javascript
match /webhook_events/{eventId} {
  allow read: if isAdmin();
  allow write: if false; // Only Cloud Functions can write
}

match /unsupported_webhook_responses/{docId} {
  allow read: if isAdmin(); // Only admins can read
  allow write: if false; // Only Cloud Functions can write
}
```

**Access Control**:
- **Read**: Only authenticated admins (via `isAdmin()` helper)
- **Write**: Only Cloud Functions (users cannot write)
- **List/Query**: Admins can query for analysis

---

## Webhook Handler Locations

### Saves to Collection:
1. **Missing required fields** (virtual account deposits)
   - File: `functions/src/checkout/payscribeVirtualAccountWebhook.ts`
   - Line: ~375

2. **Transaction not found** (bills.status)
   - File: `functions/src/checkout/payscribeVirtualAccountWebhook.ts`
   - Line: ~50

3. **Processing error** (catch block)
   - File: `functions/src/checkout/payscribeVirtualAccountWebhook.ts`
   - Line: ~750

---

## Example Use Case: bills.created

**Problem**: `bills.created` webhooks keep failing with "missing required fields"

**Investigation**:
1. Query collection for `event_type: 'bills.created'`
2. Check `payload` structure:
   ```json
   {
     "event_type": "bills.created",
     "amount": 100,
     "trans_id": "..."
   }
   ```
3. **Realize**: This event doesn't have `account_number` (it's for bill payments, not deposits)

**Solution**: Add handler for `bills.created` to log/ignore it (not an error), or handle separately if needed.

---

## Cleanup Strategy

### Auto-cleanup (Recommended)
Create scheduled function to delete old documents:
```typescript
// Delete documents older than 30 days
exports.cleanupOldUnsupportedWebhooks = functions.pubsub
  .schedule('every 24 hours')
  .onRun(async () => {
    const db = admin.firestore();
    const thirtyDaysAgo = new Date();
    thirtyDaysAgo.setDate(thirtyDaysAgo.getDate() - 30);
    
    const snapshot = await db.collection('unsupported_webhook_responses')
      .where('received_at', '<', thirtyDaysAgo)
      .get();
    
    const batch = db.batch();
    snapshot.docs.forEach(doc => batch.delete(doc.ref));
    await batch.commit();
    
    console.log(`Deleted ${snapshot.size} old unsupported webhooks`);
  });
```

### Manual Cleanup
After fixing webhook issues, delete resolved documents via Firebase Console or script.

---

## Summary

✅ **All unrecognized webhooks are now saved**
✅ **Full payload + headers preserved**
✅ **Reason for failure documented**
✅ **Admins can query and analyze**
✅ **Helps improve webhook handling over time**

This collection acts as a safety net to ensure no webhook data is lost, even if the system doesn't know how to handle it yet!
