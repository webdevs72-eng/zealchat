# 24-Hour Pending Transaction Policy

## ✅ Changed from Auto-Refund to Admin Review

### Previous Behavior (REMOVED):
- ❌ After 24 hours of pending status → Auto-mark as FAILED
- ❌ Automatically refund wallet + ZealPoints
- ❌ Send "failed" notification to user

### New Behavior (CURRENT):
- ✅ After 24 hours of pending status → Flag for admin review
- ✅ Set `requires_review: true` with reason
- ✅ Send notification to admins (not users)
- ✅ **Transaction stays PENDING** until admin manually handles it

---

## How It Works Now

### Scheduled Verification (Every 10 Minutes)
`verifyPendingTransactions` Cloud Function checks all PENDING/PROCESSING transactions:

1. **Query Payscribe API** for transaction status
2. **If Completed** → Update to COMPLETED, send success notification
3. **If Failed** → Update to FAILED, refund wallet + ZealPoints
4. **If Still Pending:**
   - **< 24 hours** → Log and retry later
   - **≥ 24 hours** → **Flag for admin review** (NEW!)

### After 24 Hours:

#### Firestore Update:
```typescript
{
  requires_review: true,
  review_reason: "Pending for 24.3 hours without status update",
  flagged_at: Timestamp(now),
  verification_attempts: increment(1),
  last_verification_at: Timestamp(now)
}
```

#### Admin Notification:
- **Title**: "⚠️ Transaction Needs Review"
- **Body**: "John Doe's Airtime payment (₦100) has been pending for 24 hours"
- **Type**: `system_alerts_notifications_enabled`
- **Data Payload**:
  ```json
  {
    "user_id": "...",
    "user_name": "John Doe",
    "transaction_id": "...",
    "category": "Airtime",
    "amount": "100",
    "recipient": "08012345678",
    "hours_pending": "24.3",
    "payscribe_reference": "...",
    "created_at": "2026-10-10T12:00:00Z",
    "reason": "long_pending"
  }
  ```

---

## Admin Actions

Admins can then manually:

1. **Check Payscribe Dashboard** for actual transaction status
2. **Contact Service Provider** if needed
3. **Manually Update Transaction** in admin dashboard:
   - Mark as COMPLETED (if service was delivered)
   - Mark as FAILED and refund (if service wasn't delivered)
   - Keep as PENDING and add notes (if still investigating)

---

## Why This Change?

### Problems with Auto-Refund:
- ❌ Service might have been delivered despite Payscribe not updating status
- ❌ User gets refund but also gets the service = double benefit
- ❌ No way to verify actual service delivery before refunding

### Benefits of Admin Review:
- ✅ Admin can verify with service provider directly
- ✅ Prevents false refunds when service was actually delivered
- ✅ Gives time to investigate edge cases
- ✅ Admin has full context to make informed decision

---

## Function Updated

**File**: `functions/src/billPayment/verifyPendingTransactions.ts`

**Deployed**: ✅ Successfully deployed

**Schedule**: Every 10 minutes (Cloud Scheduler)

**Notification Type**: `system_alerts_notifications_enabled`

---

## Summary

| Scenario | Old Behavior | New Behavior |
|----------|--------------|--------------|
| Pending < 24h | Retry verification | Retry verification ✅ |
| Pending ≥ 24h | Auto-FAILED + refund ❌ | Flag for admin review ✅ |
| User notification | "Transaction failed" ❌ | None (stays pending) ✅ |
| Admin notification | None ❌ | "Transaction needs review" ✅ |
| Wallet refund | Automatic ❌ | Manual by admin ✅ |
