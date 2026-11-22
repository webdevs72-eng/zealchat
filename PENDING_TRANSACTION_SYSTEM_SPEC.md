# Pending Transaction Review System - Specification

## Problem Statement

Currently, bill payment transactions assume binary outcomes (success/fail), but Payscribe API may return:
- Unknown statuses (pending, processing, on-hold, etc.)
- Ambiguous responses
- Network timeouts that leave status unclear

**Risk:** Users exploit these gaps to drain API credits while getting refunds.

## Solution: Pending Transaction Review System

### Core Principle
**"Don't refund what you're not sure about"**

Transactions with unclear status are held PENDING until:
1. Status becomes clear (auto-resolve via webhook/polling)
2. Admin manually reviews and resolves

---

## Implementation Details

### 1. Status Handling Logic

```typescript
// Known SUCCESS statuses
if (status === 'success' || status === 'successful' || status === 'completed') {
  → Mark COMPLETED
  → Send user notification
  → Award ZealPoints
  → Record ledger entry
  → DON'T refund
}

// Known FAILURE statuses  
else if (status === 'failed' || status === 'failure' || status === 'error') {
  → Mark FAILED
  → Refund wallet
  → Refund ZealPoints
  → DON'T award points
  → DON'T send success notification
}

// UNKNOWN/PENDING statuses (anything else)
else {
  → Mark PENDING
  → Set requires_review = true
  → Store Payscribe raw response
  → DON'T refund (money stays debited)
  → DON'T refund ZealPoints
  → Notify user: "Transaction processing, will update shortly"
  → Alert admin for review
}
```

### 2. Database Schema Changes

**Add to bill_payment_transactions:**
```typescript
{
  // Existing fields...
  
  // New fields for pending handling
  requires_review: boolean,           // Flag for admin queue
  payscribe_status: string,           // Raw status from Payscribe
  payscribe_message: string,          // Raw message from Payscribe
  payscribe_raw_response: object,     // Full response for investigation
  admin_reviewed_by: string?,         // Admin who resolved
  admin_reviewed_at: timestamp?,      // When resolved
  admin_resolution_note: string?,     // Admin's notes
  resolution_method: string?,         // 'auto' | 'manual' | 'webhook'
}
```

### 3. Admin Review Queue

**Location:** Admin Dashboard → Bill Payments → Pending Review

**Features:**
- List all transactions with `requires_review = true`
- Filter by:
  - Date range
  - Category (airtime, data, electricity, etc.)
  - User
  - Amount range
- Sort by: date, amount, category

**Display per transaction:**
- Transaction ID
- User (name, phone, ID)
- Category & Provider
- Amount & Phone/Account
- Payscribe Status & Message
- Raw Response (expandable JSON)
- Timestamp
- Quick Actions

### 4. Admin Quick Actions

For each pending transaction, admin can:

**Option 1: APPROVE (Mark as Successful)**
```
- Confirms delivery successful
- Marks transaction COMPLETED
- Awards ZealPoints
- Sends success notification to user
- Records ledger entry
- Money stays debited (correct)
```

**Option 2: REJECT (Mark as Failed)**
```
- Confirms delivery failed
- Marks transaction FAILED
- Refunds wallet balance
- Refunds ZealPoints
- Sends refund notification to user
- Adds refund transaction record
```

**Option 3: INVESTIGATE (Request More Info)**
```
- Keeps status PENDING
- Adds admin note
- Optionally contacts Payscribe support
- Sets reminder/follow-up date
```

**Option 4: QUERY PAYSCRIBE**
```
- Auto-fetches latest status from Payscribe API
- Uses transaction reference to query
- Updates status based on response
- If still unclear, stays PENDING
```

### 5. UI/UX for Admin

**Pending Transactions Screen:**
```
┌─────────────────────────────────────────────────────────────┐
│ Pending Bill Payment Transactions (23)            🔄 Refresh │
├─────────────────────────────────────────────────────────────┤
│ Filters: [All Categories ▼] [Last 7 Days ▼] [Search...]    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│ ┌───────────────────────────────────────────────────────┐  │
│ │ TXN-20261009-1234 • DATA PURCHASE    ⚠️ NEEDS REVIEW  │  │
│ │ User: John Doe (+2348012345678)                        │  │
│ │ MTN Data - 08107760478 • ₦100                         │  │
│ │ Status: "processing" • 2 hours ago                    │  │
│ │                                                         │  │
│ │ [▼ View Details]                                       │  │
│ │                                                         │  │
│ │ Actions:                                               │  │
│ │ [✅ Approve] [❌ Reject] [🔍 Investigate] [🔄 Query]   │  │
│ └───────────────────────────────────────────────────────┘  │
│                                                               │
│ ┌───────────────────────────────────────────────────────┐  │
│ │ TXN-20261009-5678 • AIRTIME TOP-UP  ⚠️ NEEDS REVIEW   │  │
│ │ ...                                                     │  │
│ └───────────────────────────────────────────────────────┘  │
│                                                               │
└─────────────────────────────────────────────────────────────┘
```

**Detail Modal (when clicking transaction):**
```
┌─────────────────────────────────────────────────────────────┐
│ Transaction Details - TXN-20261009-1234         [✕ Close]   │
├─────────────────────────────────────────────────────────────┤
│ Basic Info:                                                  │
│ • User: John Doe (UID: abc123, +2348012345678)              │
│ • Category: Data Purchase                                    │
│ • Provider: MTN                                              │
│ • Recipient: 08107760478                                     │
│ • Amount: ₦100                                               │
│ • Wallet Debited: ₦100                                       │
│ • ZealPoints Used: 0                                         │
│ • Created: 2026-10-09 14:23:45                               │
│                                                              │
│ Payscribe Response:                                          │
│ • Status: "processing"                                       │
│ • Message: "Transaction is being processed"                  │
│ • Reference: PSC-123-456-789                                 │
│                                                              │
│ [📋 View Raw JSON Response]                                  │
│                                                              │
│ Admin Actions:                                               │
│ ┌────────────────────────────────────────────────────────┐  │
│ │ Resolution Notes (optional):                            │  │
│ │ ┌────────────────────────────────────────────────────┐  │  │
│ │ │ Verified with Payscribe - delivery successful     │  │  │
│ │ └────────────────────────────────────────────────────┘  │  │
│ │                                                          │  │
│ │ [✅ Approve & Complete] [❌ Reject & Refund]             │  │
│ │ [🔍 Mark for Investigation] [🔄 Query Payscribe Now]    │  │
│ └────────────────────────────────────────────────────────┘  │
└─────────────────────────────────────────────────────────────┘
```

### 6. User Experience

**When transaction is PENDING:**

User sees in their transaction history:
```
⏳ Data Purchase - Processing
   110MB MTN Data
   08107760478
   ₦100 • Oct 9, 2:23 PM
   
   Status: Being processed
   We're confirming delivery with our provider.
   You'll be notified once complete.
```

**Notification when resolved:**
- If APPROVED: "Your data purchase is complete! 110MB delivered to 08107760478"
- If REJECTED: "Your data purchase failed. ₦100 refunded to your wallet."

### 7. Auto-Resolution (Future Enhancement)

**Webhook Integration:**
- Payscribe sends webhook when status updates
- System auto-resolves PENDING → COMPLETED/FAILED
- Reduces manual admin work

**Polling Service:**
- Background job checks PENDING transactions > 1 hour old
- Queries Payscribe API for latest status
- Auto-resolves if status is now clear

---

## Implementation Phases

### Phase 1: Backend Status Handling ✅
- Update `purchaseData.ts` with status logic
- Update `purchaseAirtime.ts` with status logic
- Add `requires_review`, `payscribe_status`, etc. fields
- Deploy functions

### Phase 2: Admin Review Queue UI
- Create `lib/features/admin/screens/pending_transactions_screen.dart`
- Add to admin dashboard navigation
- List view with filters
- Detail modal with actions

### Phase 3: Admin Resolution Actions
- Create Cloud Functions:
  - `approveTransaction(transactionId, adminId, notes)`
  - `rejectTransaction(transactionId, adminId, notes)`
  - `queryPayscribeStatus(transactionId)`
- Wire up to UI buttons

### Phase 4: User-Facing Updates
- Update transaction history to show PENDING status
- Add status badges/colors
- Show appropriate messages

### Phase 5: Auto-Resolution (Optional)
- Webhook endpoint for Payscribe
- Polling background job
- Auto-resolve logic

---

## Files to Create/Modify

**Backend:**
- ✅ `functions/src/billPayment/purchaseData.ts` - Add status logic
- ✅ `functions/src/billPayment/purchaseAirtime.ts` - Add status logic
- 🆕 `functions/src/admin/approveTransaction.ts` - Approve action
- 🆕 `functions/src/admin/rejectTransaction.ts` - Reject action
- 🆕 `functions/src/admin/queryTransactionStatus.ts` - Query Payscribe
- 📝 `functions/src/types/stroWallet.types.ts` - Add new fields to types

**Frontend:**
- 🆕 `lib/features/admin/screens/pending_transactions_screen.dart`
- 🆕 `lib/features/admin/widgets/transaction_detail_modal.dart`
- 🆕 `lib/features/admin/widgets/resolution_action_buttons.dart`
- 🆕 `lib/features/admin/services/transaction_review_service.dart`
- 📝 `lib/features/bill_payments/models/bill_payment_models.dart` - Add status enum
- 📝 `lib/features/bill_payments/screens/transaction_receipt_screen.dart` - Show PENDING status

---

## Testing Scenarios

1. **Payscribe returns "processing"** → Transaction marked PENDING
2. **Admin approves** → User gets success notification, points awarded
3. **Admin rejects** → User refunded, points refunded
4. **Payscribe returns "success"** → Auto-complete (no admin needed)
5. **Payscribe returns "failed"** → Auto-refund (no admin needed)
6. **Network timeout** → Treated as PENDING

---

## Security Considerations

- Only admins can approve/reject transactions
- All admin actions logged with:
  - Admin ID
  - Timestamp  
  - IP address
  - Resolution notes
- Prevent double-resolution (check status before allowing action)
- Rate limit resolution actions (prevent abuse)

---

## Next Steps

1. Review this spec
2. Confirm approach
3. Implement Phase 1 (backend status handling)
4. Test with real Payscribe responses
5. Build admin UI (Phase 2-3)
6. Deploy and monitor

**Estimated Time:**
- Phase 1: 2-3 hours
- Phase 2-3: 4-6 hours
- Phase 4: 2 hours
- Total: ~10-15 hours of development

Would you like me to proceed with Phase 1 implementation?
