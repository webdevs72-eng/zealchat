# Payscribe Webhook Analysis

## Actual Webhook Received (2026-10-10 05:10:06 UTC)

### Headers:
```json
{
  "x-payscribe-event": "bills.created",
  "x-payscribe-event-id": "c86a67a0-f303-44d5-a27f-b35ee04fdd7e",
  "x-payscribe-timestamp": "1791609006",
  "x-payscribe-signature": "v1=e5430282e40e2e49d0e713911294c224ae4993002c64675ac93ce60a88f7d1aa",
  "user-agent": "GuzzleHttp/7",
  "content-type": "application/json"
}
```

### Event Type Detected:
- **Header**: `x-payscribe-event: "bills.created"`
- **Body `event_type`**: `"bills.created"`

### Webhook Body (Partial - from logs):
```json
{
  "amount": 50,
  "trans_id": "c86a67a0-f303-44d5-a27f-b35ee04fdd7e",
  "event_type": "bills.created"
  // account_number: undefined (missing)
}
```

## ❌ ISSUE FOUND:

### Our Code Expects (from documentation):
```json
{
  "event": "bills.status",  // ← We're looking for THIS
  "trans_id": "uuid",
  "ref": "your-ref",
  "service": "electricity",
  "amount": 2000,
  "status": "failed",
  "reason": "Operator error",
  "created_at": "2026-04-09T10:01:00Z"
}
```

### What Payscribe Actually Sends:
```json
{
  "event_type": "bills.created",  // ← They send THIS instead
  "amount": 50,
  "trans_id": "c86a67a0-f303-44d5-a27f-b35ee04fdd7e"
}
```

## Problems:

1. **Event Name Mismatch**:
   - **Expected**: `bills.status`
   - **Received**: `bills.created`
   
2. **Event Field Name**:
   - **Expected**: `event` or `event_type`
   - **Our code checks**: `req.body.event_type || req.body.event` ✅ (this part works)

3. **Missing Fields in `bills.created` event**:
   - No `status` field
   - No `ref` field  
   - No `reason` field
   - Missing `account_number`

## Analysis:

### `bills.created` vs `bills.status`
Payscribe appears to send **TWO different webhook events** for bill payments:

1. **`bills.created`** - Fires immediately when bill payment is initiated
   - Contains: `trans_id`, `amount`
   - Does NOT contain: `status`, `ref`, `reason`
   
2. **`bills.status`** - Fires later when bill status changes (success/failed/pending)
   - Contains: `trans_id`, `ref`, `status`, `reason`, `service`

## ✅ Our Current Implementation:

```typescript
// Line 237 in payscribeVirtualAccountWebhook.ts
const eventType = req.body.event_type || req.body.event;

// Handle bill payment status updates
if (eventType === 'bills.status') {
  await handleBillStatusEvent(req, res);
  return;
}
```

**Status**: ✅ **Code is correct**! We're properly checking for `bills.status`.

## Next Steps Required:

### You Need to Configure Payscribe Dashboard:

In your Payscribe webhook settings, ensure you've subscribed to the **`bills.status`** event, not just `bills.created`.

The webhook we received was `bills.created` (initial creation), but our code correctly waits for `bills.status` (status update).

### Events to Enable in Payscribe Dashboard:
1. ✅ `customers.update` (for virtual account creation) - ALREADY WORKING
2. ✅ `bills.created` (optional - for bill creation notification)
3. ⚠️ **`bills.status`** ← **THIS IS THE CRITICAL ONE** for auto-verification
4. ✅ `accounts.payment.status` (for virtual account deposits) - ALREADY WORKING

## Webhook URL (same for all events):
```
https://us-central1-flutterpay-b3e07.cloudfunctions.net/payscribeVirtualAccountWebhook
```

## Summary:

- ✅ Your webhook function is deployed and receiving calls
- ✅ The code logic is correct
- ❌ You're only receiving `bills.created` events, not `bills.status` events
- ⚠️ **Action Required**: Subscribe to `bills.status` event in Payscribe dashboard

Once `bills.status` is enabled, when a pending bill payment completes/fails, Payscribe will send:
```json
{
  "event": "bills.status",
  "trans_id": "uuid",
  "ref": "your_transaction_id",
  "status": "success" | "failed",
  "reason": "reason if failed",
  "service": "airtime" | "data" | etc
}
```

And our webhook will:
1. Find the transaction in Firestore
2. Update status to COMPLETED or FAILED
3. Refund wallet if failed
4. Send push notification to user
5. Update receipt screen in real-time (via Firestore stream)
