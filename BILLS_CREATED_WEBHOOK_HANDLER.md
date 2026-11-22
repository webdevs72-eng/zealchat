# bills.created Webhook Handler

## 🎯 Major Discovery!

The `bills.created` webhook from Payscribe **already contains the transaction status** - we don't need to wait for a separate `bills.status` webhook!

---

## Actual Payscribe Payload (bills.created)

```json
{
  "event_type": "bills.created",
  "transaction_status": "success",  // ← STATUS IS HERE!
  "ref": "A1li1gSFnAtO1SDqz6cO",   // ← OUR TRANSACTION ID!
  "trans_id": "c682ce7f-5dae-4bed-83bb-5d4ef78c2ada",  // Payscribe's ID
  "amount": 100,
  "total_charge": 99.5,
  "discount": 0.5,
  "product": "mtn",
  "created_at": "2026-10-10 08:32:41",
  "processed": [
    {
      "amount": 100,
      "number": "09060356636",
      "response": "You have successfully gifted 110MB Daily Plan to 2349060356636.",
      "id": "c682ce7f-5dae-4bed-83bb-5d4ef78c2ada"
    }
  ]
}
```

---

## Key Fields

| Field | Description | Example |
|-------|-------------|---------|
| `event_type` | Always "bills.created" | `"bills.created"` |
| **`transaction_status`** | **Transaction result** | `"success"` / `"failed"` / `""` |
| **`ref`** | **Your transaction ID** | `"A1li1gSFnAtO1SDqz6cO"` |
| `trans_id` | Payscribe's transaction ID | `"c682ce7f-..."` |
| `processed[0].response` | Human-readable result | `"You have successfully..."` |
| `amount` | Transaction amount | `100` |
| `product` | Service type | `"mtn"` / `"airtel"` / etc |

---

## Handler Logic

### 1. Status: "success" ✅
```typescript
if (transaction_status === "success") {
  // ✅ Update transaction to COMPLETED
  // ✅ Send success notification
  // ✅ Receipt screen updates in real-time
}
```

### 2. Status: "failed" ❌
```typescript
if (transaction_status === "failed") {
  // ❌ Update transaction to FAILED
  // 💸 Refund wallet + ZealPoints
  // 📱 Send failure notification with refund info
}
```

### 3. Status: "" (empty) ⏳
```typescript
if (transaction_status === "") {
  // ⏳ Keep as PROCESSING
  // 📝 Save payscribe_reference for verification
  // ⏰ Scheduled function will verify in 10 minutes
}
```

---

## Implementation

### File: `functions/src/checkout/payscribeVirtualAccountWebhook.ts`

### New Handler Function:
```typescript
async function handleBillCreatedEvent(
  req: functions.https.Request,
  res: functions.Response
): Promise<void>
```

### Routing Logic:
```typescript
const eventType = req.body.event_type || req.body.event;

if (eventType === 'bills.created') {
  await handleBillCreatedEvent(req, res);
  return;
}

if (eventType === 'bills.status') {
  await handleBillStatusEvent(req, res); // Kept for compatibility
  return;
}
```

---

## Flow Diagram

### ✅ Success Flow (Instant)
```
User makes purchase
      ↓
Backend calls Payscribe API
      ↓
Transaction marked PROCESSING
      ↓
Payscribe sends bills.created webhook
  transaction_status: "success"
      ↓
Webhook updates to COMPLETED
      ↓
Receipt screen auto-updates ✅
User sees success instantly! 🎉
```

### ⏳ Empty Status Flow (Delayed)
```
User makes purchase
      ↓
Backend calls Payscribe API
      ↓
Transaction marked PROCESSING
      ↓
Payscribe sends bills.created webhook
  transaction_status: ""  (empty!)
      ↓
Webhook keeps as PROCESSING
      ↓
Scheduled function runs (every 10 min)
      ↓
Queries Payscribe API for status
      ↓
Updates to COMPLETED/FAILED
      ↓
Receipt screen auto-updates ✅
```

### ❌ Failure Flow (Instant Refund)
```
User makes purchase
      ↓
Backend calls Payscribe API
      ↓
Transaction marked PROCESSING
      ↓
Payscribe sends bills.created webhook
  transaction_status: "failed"
      ↓
Webhook updates to FAILED
      ↓
Refund wallet + ZealPoints
      ↓
Send failure notification
      ↓
Receipt screen auto-updates ❌
User sees refund notification! 💸
```

---

## Benefits

### Before (Waiting for bills.status):
- ❌ Had to wait for separate webhook
- ❌ bills.status might not come
- ❌ Relied on scheduled verification (10 min delay)
- ❌ Slow user experience

### After (Using bills.created):
- ✅ **Instant status in bills.created webhook**
- ✅ **Immediate success confirmation**
- ✅ **Instant failure + refund**
- ✅ **Fast user experience**
- ✅ Fallback to scheduled verification if status is empty

---

## Edge Cases Handled

### 1. Transaction Not Found
```json
{
  "reason": "transaction_not_found",
  "our_reference": "A1li1gSFnAtO1SDqz6cO"
}
```
→ Saved to `unsupported_webhook_responses`

### 2. Transaction Already Finalized
```
Transaction already COMPLETED/FAILED
→ Return 200, don't override
```

### 3. Empty Status
```
transaction_status: ""
→ Keep as PROCESSING
→ Scheduled function will verify later
```

### 4. Unknown Status
```
transaction_status: "pending" | "unknown"
→ Log warning
→ Keep as PROCESSING
→ Scheduled function handles it
```

---

## Testing

### Test Success Transaction:
1. Make a bill payment (airtime/data)
2. Check webhook logs:
   ```bash
   firebase functions:log --only payscribeVirtualAccountWebhook
   ```
3. Look for: `✅ bills.created confirms SUCCESS`
4. Check Firestore: Transaction status should be COMPLETED
5. Check app: Receipt screen should show success

### Test Failed Transaction:
1. Make a bill payment that will fail (invalid number)
2. Check webhook logs for: `❌ bills.created confirms FAILURE`
3. Check Firestore: Transaction status should be FAILED
4. Check app: Wallet should be refunded

### Test Empty Status:
1. Find a transaction with empty status in webhook
2. Wait 10 minutes
3. Check `verifyPendingTransactions` function logs
4. Transaction should be verified via API

---

## Deployment

✅ **Deployed**: 2026-10-10

**Function**: `payscribeVirtualAccountWebhook`

**URL**: `https://us-central1-flutterpay-b3e07.cloudfunctions.net/payscribeVirtualAccountWebhook`

**Events Handled**:
1. `bills.created` ⭐ NEW - Instant status
2. `bills.status` - Kept for compatibility
3. `customers.update` - Virtual account creation
4. Virtual account deposits

---

## Summary

✅ **bills.created webhook now fully handled**
✅ **Instant transaction confirmation**
✅ **Automatic refunds for failures**
✅ **Real-time receipt screen updates**
✅ **Fallback to scheduled verification for edge cases**

The system now provides instant feedback to users for most transactions! 🚀
