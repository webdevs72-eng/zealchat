
# Administrator Role Flow - Complete Implementation Reference

**Version:** 2.0.0  
**Status:** Spec-Mapped (No Admin UI Implemented Yet)  
**Last Updated:** 26 July 2026

---

## 1. Admin System Overview

### 1.1 Implementation Status

**Important Note:** No admin routes, screens, or Flutter UI currently exist in the codebase. This document maps:
- ✅ **EXISTS:** Database schema, RLS policies, SQL functions, and Edge Function specifications
- ❌ **NOT IMPLEMENTED:** Admin UI screens, GoRouter routes, Riverpod provider scoping
- 📋 **SPECIFIED:** Database tables from [Volume3_Supabase_Backend_Database_Design.md](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/docs/Volume3_Supabase_Backend_Database_Design.md)

### 1.2 Admin Access Model

```
┌──────────────────────────────────────────────────────────────┐
│ Admin Authentication Layer                                    │
│                                                                │
│ Supabase Auth (same user pool):                               │
│   ├── auth.users → existing Supabase account                  │
│   └── admin_users JOIN → role ('admin' | 'super_admin')       │
│                                                                │
│ RLS Policy (from Volume3 Section 3.30):                       │
│   ALTER TABLE admin_users ENABLE ROW LEVEL SECURITY;          │
│   CREATE POLICY "Only admins can view admin users"            │
│     ON admin_users FOR ALL                                    │
│     USING (false);  ← Client-side BLOCKED!                    │
│                                                                │
│ ⚠️ Required: Admin queries MUST use Service Role Key          │
│   → Via Supabase Edge Functions (see Section 7)                │
│   → Client SDK: anon key sees nothing in admin_users table    │
└──────────────────────────────────────────────────────────────┘
```

### 1.3 Admin Role Hierarchy

```
admin_users.role column:
  ├── 'super_admin'
  │   └── Full access:
  │       ├── CRUD other admin accounts (admin_users table)
  │       ├── All admin functions below
  │       └── Platform-wide settings
  │
  └── 'admin'
      └── Standard admin:
          ├── Review merchant apps
          ├── Manage disputes
          ├── Approve withdrawals
          ├── Create coupons, announcements
          ├── View analytics, audit logs
          └── ⛔ Cannot create/delete admin users
```

**admin_users Table Schema** (Volume3 Section 2.2.23):

| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, REFERENCES auth.users(id) | Admin ID matches Supabase Auth |
| `full_name` | VARCHAR(100) | NOT NULL | Admin display name |
| `role` | VARCHAR(20) | DEFAULT 'admin' | 'admin' or 'super_admin' |
| `is_active` | BOOLEAN | DEFAULT TRUE | Soft-disable admin |
| `created_at`, `updated_at` | TIMESTAMPTZ | Auto | Triggers |

---

## 2. Merchant Application Review Flow

### 2.1 Flow Diagram (Full Pipeline)

```
Customer submits application → merchants.status = 'pending', submitted_at = NOW
    ↓
MerchantApplicationScreen._submitApplication() [merchant_application_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/screens/merchant_application_screen.dart#L75-L160)
    ↓
┌────────────────────────────────────────────────────────────┐
│ ADMIN WORKQUEUE (No UI yet — see Section 11)                │
│                                                             │
│ Screen: AdminMerchantReviewScreen (Future)                  │
│ Query:  SELECT * FROM merchants                             │
│         WHERE status IN ('pending','underReview')           │
│         ORDER BY submitted_at ASC                           │
│                                                             │
│ Each review item shows:                                     │
│   ├── business_name, business_description                   │
│   ├── business_logo_url + business_banner_url thumbnails    │
│   ├── business_email, business_phone, business_address      │
│   ├── category → categories.name                            │
│   ├── verification_documents (TEXT[] → Storage URLs)        │
│   ├── submitted_at time (SLA countdown?)                    │
│   └── (profile join) profiles.username, full_name           │
│                                                             │
│ Admin Actions:                                              │
├────────────────────────────────────────────────────────────┤
│                                                             │
│ OPTION A: APPROVE                                           │
│   Edge Function: admin-approve-merchant (Section 7.2)       │
│                                                             │
│   SQL executed:                                             │
│   UPDATE merchants SET                                      │
│     status = 'approved',                                    │
│     reviewed_at = NOW(),                                    │
│     reviewed_by = auth.uid()  ← admin.id                    │
│   WHERE id = $merchantId;                                   │
│                                                             │
│   → Trigger fires: sync_profile_is_merchant_trigger         │
│     (Volume3 Function 2.3.3)                                │
│     UPDATE public.profiles                                  │
│     SET is_merchant = (NEW.status = 'approved')             │
│     WHERE id = NEW.id;                                      │
│                                                             │
│   → Marketplace visibility UNLOCKED                         │
│     (featuredMerchantsProvider filters status='approved')   │
│                                                             │
├────────────────────────────────────────────────────────────┤
│                                                             │
│ OPTION B: REJECT                                            │
│   UI dialog: TextFormField "Rejection Reason" * required    │
│                                                             │
│   UPDATE merchants SET                                      │
│     status = 'rejected',                                    │
│     reviewed_at = NOW(),                                    │
│     reviewed_by = auth.uid(),                               │
│     rejection_reason = $reason ← shown to customer in Red  │
│   WHERE id = $merchantId;                                   │
│                                                             │
│   → Customer Profile Tab shows:                             │
│     "Application Rejected: $rejection_reason" + Reapply CTA │
│     [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L789-L821) │
│                                                             │
├────────────────────────────────────────────────────────────┤
│                                                             │
│ OPTION C: SUSPEND (existing approved merchant)              │
│   status = 'suspended' (hides from marketplace)             │
│   Admin provides reason (internal notes column TBD)         │
│                                                             │
│   Reinstate: status = 'approved' → sync_profile trigger    │
│                                                             │
└────────────────────────────────────────────────────────────┘
```

**MerchantStatus 8-State Lifecycle:**
```
         CREATE                    SUBMIT                   ADMIN
  ┌───────────┐  submitForReview  ┌─────────┐  manual     ┌──────────┐
  │   draft   │ ───────────────▶ │ pending │ ──────────▶ │ approved │ ← LIVE
  └───────────┘                   └─────────┘             └────┬─────┘
                                                                  │ SUSPEND
       ┌────────────────── REVERSE ARROWS ───────────────┐       │
       │    (revert after mistake, re-activate)          │   ┌───▼───┐
  ┌────▼────┐  reapply    ┌──────────┐  set to draft    │   │suspend│
  │ rejected │ ──────────▶ │  draft   │ ◀─────────────── │   └───────┘
  └─────────┘             └──────────┘                    │   ┌──────────┐
                                                          └──▶│ archived │
                                                              └──────────┘
```

---

## 3. Featured & Sponsored Placement Management

### 3.1 Home Feed Booster Toggles

**Note:** Merchant cannot toggle these in `/merchant/store` UI. Only Admin sets these directly on merchants table.

```
merchants.is_featured  (Booleans, set by admin)
merchants.is_sponsored

Home Feed Queries (Customer sees these):
┌───────────────────────────────────────────────────────────────┐
│ Featured Merchants Carousel:                                   │
│   featuredMerchantsProvider → [merchant_providers.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/providers/merchant_providers.dart#L18-L25)
│     onlyFeatured: true, onlyApproved: true                     │
│   → status='approved' AND is_featured=true                     │
│   → ORDER BY rating DESC LIMIT 10                              │
└───────────────────────────────────────────────────────────────┘
┌───────────────────────────────────────────────────────────────┐
│ Featured Products Carousel:                                    │
│   featuredProductsProvider → [product_providers.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/products/providers/product_providers.dart#L26-L33)
│     products.is_featured=true AND products.is_active=true      │
│   → ORDER BY created_at DESC LIMIT 10                          │
└───────────────────────────────────────────────────────────────┘
```

**Admin UI for featured management:**
```
Admin Featured Manager Screen (Future):
├── Merchants table:
│   ├── is_featured Toggle switch per row
│   ├── is_sponsored Toggle (paid placement, higher sort_order weight)
│   └── sort_order number field (TBD custom ordering)
│
├── Products table:
│   └── is_featured Toggle per product row
│
└── Preview button → launches /home with admin user to see carousel
```

---

## 4. Coupon Management (Admin UI Future)

### 4.1 Coupons Table Spec (Volume3 Section 2.2.11)

```sql
Table: coupons
┌─────────────────────────┬──────────────┬─────────────────────────────────────┐
│ Column                  │ Type         │ Values / Constraints                │
├─────────────────────────┼──────────────┼─────────────────────────────────────┤
│ id                      │ UUID         │ PK, auto                            │
│ code (UNIQUE)           │ VARCHAR(50)  │ e.g., "WELCOME10" (user-entered)    │
│ type                    │ VARCHAR(20)  │ marketplace / bill_payment / referra│
│ discount_type           │ VARCHAR(20)  │ percentage / fixed_amount           │
│ discount_value          │ NUMERIC      │ 10 = 10% or 10 = ₦10               │
│ min_order_amount        │ NUMERIC      │ Optional minimum spend              │
│ max_discount_amount     │ NUMERIC      │ Max cap for percentage coupons     │
│ usage_limit             │ INTEGER      │ Max times overall (NULL = unlimited)│
│ usage_limit_per_user    │ INTEGER      │ Max times per user                  │
│ used_count              │ INTEGER      │ Default 0 (auto-inc on coupon_use)  │
│ is_active               │ BOOLEAN      │ Default TRUE (admin toggle off)     │
│ valid_from              │ TIMESTAMPTZ  │ Start date validity                 │
│ valid_until             │ TIMESTAMPTZ  │ Expiration                          │
│ merchant_id             │ UUID         │ NULL = platform-wide, FK = merchant │
│ created_by              │ UUID         │ admin id                            │
└─────────────────────────┴──────────────┴─────────────────────────────────────┘
```

### 4.2 Coupon Admin Create Flow

```
Admin Create Coupon Form (Future Screen):
├── Coupon Code:  [WELCOME10____]   (auto-suggest slug-ify)
├── Type:         Radio [Marketplace / Bill Payment / Referral]
├── Discount Type: [Percentage / Fixed Amount]
├── Discount Value: [ 10 % ] or [ ₦ 500 ]
├── Min Order Amount: ₦ [____] Optional
├── Max Discount Amount: ₦ [____] (percentage coupons only)
├── Usage Limits
│   ├── Overall: [__] (NULL = infinite)
│   └── Per User: [__]
├── Validity Period: [Valid From ] → [Valid Until ]
├── Merchant Scope: [Entire Platform] or [Select Merchant dropdown]
└── [Create Coupon] button → INSERT INTO coupons
                            ↳ created_by = admin_uid

RULE ENFORCEMENT (when coupon applied to order):
┌────────────────────────────────────────────────────────────────┐
│ OrderService.createOrder() → Edge Function process-order-payment│
│                                                                │
│ IF coupon_id provided:                                          │
│  1. coupons.is_active = TRUE                                    │
│  2. NOW() BETWEEN valid_from AND valid_until                   │
│  3. used_count < usage_limit (if not NULL)                      │
│  4. user_history_count < usage_limit_per_user                  │
│  5. order.total_amount >= min_order_amount                      │
│  6. merchant_id = coupons.merchant_id OR NULL = platform       │
│                                                                │
│  discount =                                                    │
│   IF percentage → MIN(order.total * (discount_value/100),      │
│                       max_discount_amount)                      │
│   ELSE fixed_amount → discount_value                           │
│                                                                │
│  UPDATE coupons SET used_count += 1 WHERE id=coupon_id;         │
│  INSERT coupon_usages (coupon_id, user_id, order_id, saved);    │
│  → order.discount_amount = discount, order.coupon_id           │
└────────────────────────────────────────────────────────────────┘
```

**Note:** Client-side coupon UI NOT hooked yet in `checkout_screen.dart`. Coupon_id field exists in Order model but is always NULL currently.

---

## 5. Dispute Resolution Flow (Admin)

### 5.1 Disputes Table (Volume3 Section 2.2.16)

```
Table: disputes
┌──────────────────────┬──────────────┬───────────────────────────────────────┐
│ Column               │ Type         │ Values                                │
├──────────────────────┼──────────────┼───────────────────────────────────────┤
│ id                   │ UUID         │ PK                                    │
│ order_id             │ UUID         │ → orders (disputed order)             │
│ opened_by            │ UUID         │ → profiles (customer or merchant)     │
│ reason               │ TEXT         │ Why dispute opened                    │
│ status               │ VARCHAR(20)  │ open → under_review → resolved/closed │
│ resolution           │ VARCHAR(20)  │ refund_customer / refund_merchant /   │
│                      │              │ partial_refund                        │
│ resolution_notes     │ TEXT         │ Admin explanation (public to parties) │
│ resolved_at          │ TIMESTAMPTZ  │ Timestamp                             │
│ resolved_by          │ UUID         │ → profiles (admin)                    │
└──────────────────────┴──────────────┴───────────────────────────────────────┘

Table: dispute_messages (Volume3 Section 2.2.17)
┌──────────────────────┬──────────────┬───────────────────────────────────────┐
│ dispute_id           │ UUID         │ FK                                    │
│ sender_id            │ UUID         │ Participant: customer/merchant/admin  │
│ content              │ TEXT         │ Message body                          │
│ attachments          │ JSONB        │ Array of Storage URLs ("dispute_atta…")│
└──────────────────────┴──────────────┴───────────────────────────────────────┘
```

### 5.2 Admin Dispute Resolution Full Pipeline

```
Dispute Opened (by customer/merchant on OrderDetailScreen):
  INSERT INTO disputes
    { order_id, opened_by, reason, status='open' }

  ↓ Notifications to opposite party + all admins (Section 8)

Admin Dashboard → Disputes Inbox (filter status!='closed'):
  → Query: disputes.status in ('open','under_review')
    JOIN orders → join users both sides

Dispute Detail Screen (Admin):
┌─────────────────────────────────────────────────────────────┐
│ Order context (at top):                                     │
│   Order #xxxx • status='disputed' • ₦total_amount           │
│   Merchant vs Customer profiles (links to their admin pages)│
│                                                             │
│ Messages + Attachments thread (2-column participant labels):│
│   ├─ Customer (Avatar, name): "Never arrived!"              │
│   │   + attached_photo1.jpg                                 │
│   ├─ Merchant: "Show tracking"                              │
│   └─ Admin comment input → dispute_messages.sender=admin    │
│                                                             │
│ Resolution Decision Section:                                │
│   [Choose Resolution] Radio Buttons:                        │
│   ○ Refund Customer (100% back to customer wallet)         │
│   ○ Refund Merchant (keep payment, dismiss claim)           │
│   ○ Partial Refund: ₦ [5000] (custom amount)               │
│                                                             │
│   Resolution Notes: [TextArea * required]                   │
│     (visible to BOTH parties permanently)                   │
│                                                             │
│   Submit Resolution Button:                                 │
│   └─→ Edge Function: admin-resolve-dispute (Section 7.4)    │
└─────────────────────────────────────────────────────────────┘

Edge Function admin-resolve-dispute performs ATOMICALLY:
┌────────────────────────────────────────────────────────────┐
│ BEGIN TRANSACTION                                           │
│                                                             │
│ ① UPDATE disputes SET                                       │
│      status='resolved',                                     │
│      resolution=$resolution_type,                           │
│      resolution_notes=$notes,                               │
│      resolved_at=NOW(),                                     │
│      resolved_by=auth.uid()                                 │
│    WHERE id=$dispute_id;                                    │
│                                                             │
│ ② (Financial impact based on $resolution):                  │
│    IF refund_customer / partial_refund:                     │
│      ⤷ INSERT wallet_ledger entry_type=refund               │
│        FOR CUSTOMER: +amount (or partial)                   │
│        → balanceAfter = wallets.balance + amount            │
│      ⤷ INSERT wallet_ledger entry_type=merchantPurchase    │
│        FOR MERCHANT: -amount (reverse of their credit)      │
│        → merchantBalanceAfter = wallets.merchantBalance - a │
│      ⤷ UPDATE orders SET status='refunded', refunded_at    │
│                                                             │
│    IF refund_merchant:                                      │
│      ⤷ UPDATE orders SET status='completed' (dismissed)    │
│                                                             │
│ ③ Notifications: send to both parties                       │
│ COMMIT;                                                     │
└────────────────────────────────────────────────────────────┘
```

---

## 6. Withdrawal Approval (Merchant Payout)

### 6.1 Withdrawal Requests Table (Volume3 Section 2.2.8)

```
Table: withdrawal_requests
┌──────────────────────┬──────────────┬───────────────────────────────────────┐
│ merchant_id          │ UUID         │ NOT NULL → merchants.id              │
│ amount               │ NUMERIC(12,2)│ ₦ requested                          │
│ bank_name, bank_     │ VARCHAR      │ Nigeria bank transfer details        │
│ account_name, bank_  │              │                                       │
│ account_number       │              │                                       │
│ reference (UNIQUE)   │ VARCHAR(100) │ Generated by merchant app            │
│ status               │ VARCHAR      │ pending → approved → processed /     │
│                      │              │ rejected (4 states)                  │
│ notes                │ TEXT         │ Admin rejection reason / transfer ref│
│ processed_at         │ TIMESTAMPTZ  │ When admin hit "processed"           │
│ processed_by         │ UUID         │ Admin FK                              │
└──────────────────────┴──────────────┴───────────────────────────────────────┘
```

### 6.2 Full Merchant Withdrawal Pipeline

```
Step 1: MERCHANT REQUESTS WITHDRAWAL (Future UI in WalletScreen)
  Edge Function: request-withdrawal (Section 7.3)
    → Validates merchantBalance >= amount
    → Validates bank details
    → INSERT withdrawal_requests:
        { status='pending', merchant_id, amount, bank_details, reference }
    → Optional: Soft-lock? (No — keep available for disputes)
    → Notification to all admins

Step 2: ADMIN REVIEWS IN WITHDRAWAL QUEUE (Future Screen)
  Query: SELECT * FROM withdrawal_requests
         WHERE status='pending' ORDER BY created_at ASC

  Per-row columns:
    Merchant name + logo, ₦amount, bank details, created_at

  Admin actions per row:
  ┌──────────────────────────────────────────────────────────┐
  │  Action A: REJECT (rejection reason dialog)              │
  │    → UPDATE status='rejected', notes=reason,             │
  │           processed_by, processed_at                     │
  │    → merchant sees rejection in Wallet                   │
  │    → No balance change (was never deducted from request) │
  │                                                           │
  │  Action B: APPROVE (two-step)                            │
  │                                                           │
  │  Step B1. Mark "Approved" (internal state):              │
  │    UPDATE status='approved', processed_by=admin_id       │
  │                                                           │
  │  Step B2. Execute Actual Bank Transfer:                  │
  │    (Integration: Paystack Transfer API / Monnify Transfer│
  │     — out of scope client-side, done in Edge Function)   │
  │                                                           │
  │    Edge Function: admin-process-withdrawal               │
  │                                                           │
  │    ATOMIC Transaction:                                   │
  │    ① UPDATE wallets SET                                  │
  │        merchant_balance = merchant_balance - amount      │
  │      WHERE user_id = merchant_id                         │
  │      AND   merchant_balance >= amount  ← Double-check    │
  │                                                           │
  │    ② INSERT wallet_ledger (IMMUTABLE record):            │
  │       { wallet_id, user_id:merchant_id,                  │
  │         entry_type='withdrawal', amount=(-)amount,       │
  │         merchantBalanceAfter = new_balance,              │
  │         reference=withdrawal_requests.reference,         │
  │         description="Withdrawal to $bank_name",          │
  │         metadata = {                                     │
  │             withdrawal_id,                               │
  │             bank:{name, account_name, number},           │
  │             paystack_transfer_ref: external_ref          │
  │         },                                               │
  │         status='completed' }                             │
  │                                                           │
  │    ③ UPDATE withdrawal_requests SET                      │
  │         status='processed',                              │
  │         notes=paystack_ref,                              │
  │         processed_at=NOW()                               │
  │      WHERE id = request_id;                              │
  │                                                           │
  │    ④ Notification to merchant: "Withdrawal processed"    │
  │    COMMIT; (or rollback if paystack API fails)           │
  └──────────────────────────────────────────────────────────┘
```

---

## 7. Supabase Edge Functions for Admin Operations

**Full Required List (Volume3 Section 6):**

| Edge Function | Admin-only | Key Logic |
|---|---|---|
| `wallet-fund` | ❌ Customer | Call Monnify API → wallet_funding_requests → ledger entry_type=walletFunding |
| `process-order-payment` | ❌ Authenticated | Atomic: DECREMENT customer balance → INCREMENT merchant balance → order status 'paid' → ledger BOTH |
| `process-bill-payment` | ❌ Customer | VTpass Airtime/Electricity integration + walletLedger.billPayment |
| `request-withdrawal` | ❌ Merchant | WithdrawalRequest INSERT |
| **`admin-approve-merchant`** | ✅ Admin | Section 2: merchants.status approved/rejected + reviewed_by/at |
| **`admin-process-withdrawal`** | ✅ Admin | Section 6: Atomic deduct merchantBalance + ledger.withdrawal |
| **`admin-resolve-dispute`** | ✅ Admin | Section 5: Dispute resolved + conditional wallet refund ledger entries (two-sided) |
| `send-notification` | ❌ Worker | Send in-app/email via SendGrid |

### 7.1 Admin Auth Guard in Edge Functions

Every admin-only Edge Function must open with:
```typescript
// supabase/functions/admin-approve-merchant/index.ts
const { data: adminRecord, error: adminErr } = await supabaseAdmin
  .from('admin_users')
  .select('role, is_active')
  .eq('id', user.id)  // user = jwt-validated auth.uid()
  .single();

if (adminErr || !adminRecord || !adminRecord.is_active) {
  return new Response(JSON.stringify({ error: 'Unauthorized' }), { status: 401 });
}

// Super-admin-gated actions (e.g., admin CRUD):
if (action === 'delete_admin' && adminRecord.role !== 'super_admin') {
  return new Response(JSON.stringify({ error: 'Super admin required' }), { status: 403 });
}
```

### 7.2 `admin-approve-merchant` Details

```typescript
Params: { merchantId, decision: 'approve'|'reject', rejectionReason? }
Validates:
  ✓ auth.uid() has admin_users record with is_active
  ✓ merchants.status IN ('pending','underReview','rejected','suspended')
    (not approved/archived unless specific reopen action)

Updates:
  merchants table via Service Role key:
    status: approved / rejected
    reviewed_at: new Date()
    reviewed_by: auth.uid()
    rejection_reason: decision==='reject' ? reason : null

Side effects:
  sync_profile_is_merchant_trigger (auto fired by DB on merchants UPDATE)
    → profiles.is_merchant = true/false

Notification to merchant:
  "Your merchant application has been approved!"
  OR "Rejected: {rejection_reason}" with "Reapply" CTA target
```

### 7.3 `request-withdrawal` Details (Merchant)

```typescript
Params: { amount, bankName, accountName, accountNumber }
Validates:
  ✓ merchant record exists (caller id in merchants + approved)
  ✓ wallets.merchant_balance >= amount
  ✓ bank fields validated (Nigerian format: 10-digit account, bank code list)
  ✓ amount >= minimum withdrawal (e.g., ₦5000)

Inserts:
  withdrawal_requests (status='pending')
    reference = 'WDR-'+UUID().substring(0,13).toUpperCase()

Notification to admins (bulk):
  "New withdrawal request pending review: ₦{amount} by {merchant}"
```

### 7.4 `admin-resolve-dispute` Details

```typescript
Params: { disputeId, resolution, resolutionNotes, partialAmount? }
resolution ∈ ['refund_customer', 'refund_merchant', 'partial_refund']

Validates:
  ✓ disputes.status != 'resolved' (already closed → 400)
  ✓ if resolution=partial_refund → partialAmount ∈ (0, order.total_amount)
  ✓ orders.status = 'disputed'

BEGIN TRANSACTION (pg-safe):
  1. SELECT FOR UPDATE orders, wallets(customer), wallets(merchant), disputes

  2. Apply financials:
     switch(resolution)
       'refund_customer':
         amount = orders.total_amount
       'partial_refund':
         amount = partialAmount
       'refund_merchant':
         amount = 0

  3. IF amount > 0:
     Ledger Customer:
       entry_type='refund', amount=(+)amount, reference='RFND-'+order.id[:8]
       wallet.balanceAfter = wallet.balance + amount
     Ledger Merchant:
       entry_type='refund', amount=(-)amount ← reverse merchantCredit
       wallet.merchantBalanceAfter = mWallet.merchantBalance - amount
       description = 'Dispute #'+disputeId[:8]+' refunded to customer'

  4. UPDATE orders:
       status = resolution=='refund_merchant' ? 'completed' : 'refunded'
       refunded_at = now()

  5. UPDATE disputes:
       status='resolved', resolution, resolution_notes
       resolved_at, resolved_by

  6. INSERT notifications both sides + audit_log INSERT (Section 10)

COMMIT
```

---

## 8. System Announcements

### 8.1 Table (Volume3 Section 2.2.18)

```
system_announcements
┌──────────────────────┬──────────────┬───────────────────────────────────────┐
│ title, body          │ VARCHAR/TEXT │ Rich content? → HTML/Markdown parse   │
│ image_url            │ TEXT         │ Optional banner                       │
│ priority             │ VARCHAR(20)  │ low / normal / high (affects sorting) │
│ target_audience      │ VARCHAR(20)  │ all / customers / merchants          │
│ start_at, end_at     │ TIMESTAMPTZ  │ Time window visible                  │
│ is_active            │ BOOLEAN      │ Hard kill switch                      │
│ created_by           │ UUID         │ Admin FK                              │
└──────────────────────┴──────────────┴───────────────────────────────────────┘
```

### 8.2 Admin Creation UI Flow

```
Announcement Form (Future Screen):
  Title * [Platform Maintenance Notice]
  Body (TextArea *):
    "Scheduled downtime Sat Aug 3 2026 10PM-2AM..."
  [+ Add Image] → Storage bucket 'announcement_media' (TBD)
  Priority: Radio [Low ○  Normal ●  High ○]
  Target Audience: Dropdown [All Users | Customers Only | Merchants Only]
  Visibility:
    [x] Start Immediately  → start_at = NOW()
    [ ] Schedule Start:    → start_at picker
    [ ] Schedule End:      → end_at picker
  [Save as Draft] (is_active=false)   OR   [Publish] (is_active=true)

→ INSERT INTO system_announcements
```

### 8.3 Customer/Merchant Visibility

RLS ensures users only see announcements for their audience AND within date range:
```sql
CREATE POLICY "Active announcements are viewable"
ON system_announcements FOR SELECT
USING (
  is_active = true
  AND (start_at IS NULL OR start_at <= NOW())
  AND (end_at   IS NULL OR end_at   >= NOW())
  AND (
    target_audience = 'all'
    OR (target_audience = 'customers' AND NOT EXISTS(SELECT 1 FROM merchants WHERE id=auth.uid() AND status='approved'))
    OR (target_audience = 'merchants' AND     EXISTS(SELECT 1 FROM merchants WHERE id=auth.uid() AND status='approved'))
  )
);
```

---

## 9. Wallet & Transaction Oversight

### 9.1 Admin Wallet Queries (Read-Only via Service Role)

```
Wallet Admin Dashboard Views (Future Screens):
┌─────────────────────────────────────────────────────────────┐
│ Customer Wallets:                                           │
│  SELECT p.username, p.full_name, w.balance, w.merchant_balance│
│  FROM wallets w JOIN profiles p ON w.user_id = p.id         │
│  ORDER BY w.balance DESC                                    │
│  → Filter: min_balance, max_balance, search by username     │
│                                                             │
│ Per-User Drill Down → wallet_ledger:                        │
│  SELECT entry_type, amount, balanceAfter, reference,        │
│         status, created_at                                  │
│  FROM wallet_ledger WHERE wallet_id = $targetId             │
│  ORDER BY created_at DESC LIMIT 100                         │
│  → Filter by date range, entry_type IN                      │
│      (walletFunding, merchantPurchase, refund, withdrawal,  │
│       billPayment, referralReward, couponReward, merchantCredit) │
│                                                             │
│ Platform Financial Summary (Gauge cards):                   │
│  Total Customer Balance = SUM(wallets.balance)              │
│  Total Merchant Earnings  = SUM(wallets.merchant_balance)   │
│  Monthly Volume: SUM(merchantPurchase & billPayment)        │
│  Monthly Withdrawals: SUM(withdrawal ledger entries)        │
└─────────────────────────────────────────────────────────────┘
```

### 9.2 Direct Wallet Manipulation is PROHIBITED

**Design Rule (Ledger-First):** No admin wallet "top up" or "deduct" direct UI buttons.
- All balance changes MUST route through `wallet_ledger` entries (immutable, auditable).
- Manual adjustments require creating a specific entry_type (e.g., 'admin_manual_adjustment' or extending enum) with:
  - description containing admin's name + ticket #
  - reference = `ADJ-` + UUID short
  - metadata = { adjusted_by_admin_id, reason, ticket_ref }

---

## 10. Referral Program (Admin Oversight)

### 10.1 referrals + coupon_usages Tables

```
referrals (Volume3 Section 2.2.13):
┌─────────────────────────────────────────────────────────────┐
│ referrer_id (U1) → referred_id (U2, UNIQUE per referred)    │
│ coupon_id: Generated 'referral' coupon when U2 makes 1st buy│
│ status: pending → completed → cancelled                     │
│ completed_at: Timestamp when U2 first successful order paid │
└─────────────────────────────────────────────────────────────┘

Admin UI:
┌─────────────────────────────────────────────────────────────┐
│ Referral Program Config (TBD rules table):                   │
│   Reward rule: First order ≥ ₦[5000] triggers reward         │
│   Reward type: Coupon [percentage] [10]% off max [₦2000]     │
│   Referrer gets: [x] Reward + Referred gets: [x] Reward      │
│                                                              │
│ Referral Performance Table:                                  │
│   Username | Total Referrals | Completed | Pending | Paid out│
│   GROUP BY referrer_id                                       │
│                                                              │
│ Audit: individual referral_id → status drilldown             │
└─────────────────────────────────────────────────────────────┘
```

---

## 11. Complete Admin Dashboard Route Map (All Future)

```
GoRouter Routes to Add:
  /admin                                    → AdminLoginScreen → (then check admin_users.is_active + role)
  /admin/dashboard                          → Platform Analytics overview
  /admin/merchants                          → Merchant list + review queue tab
  /admin/merchants/:id                      → Merchant detail (business + products)
  /admin/products                           → All products (is_featured toggle per row)
  /admin/orders                             → All orders + filters (user, merchant, status, date)
  /admin/orders/:id                         → OrderDetailAdmin (escalate to dispute)
  /admin/disputes                           → Disputes queue
  /admin/disputes/:id                       → DisputeResolveScreen (Section 5.2)
  /admin/withdrawals                        → WithdrawalRequests queue
  /admin/coupons                            → Coupon list + create form
  /admin/announcements                      → Announcements list + form
  /admin/users                              → All customers + merchants CRUD (suspend/delete)
  /admin/wallets                            → Global wallet balances
  /admin/transactions                       → wallet_ledger global view
  /admin/referrals                          → Referral program
  /admin/analytics                          → Charts (Revenue, Users, Orders by period)
  /admin/settings                           → Platform config, API keys
  /admin/admins                             → Admin CRUD (super_admin only)
  /admin/audit-logs                         → Audit trail
```

---

## 12. RLS Matrix (Admin Perspective)

**Current Volume3 RLS Policy Status for Admin Tables:**

| Table | Regular User RLS | Admin Access Mechanism |
|---|---|---|
| `admin_users` | `FOR ALL USING (false)` → client sees **nothing** | ✅ Edge Function Service Role key only |
| `coupons` | SELECT active only; FOR ALL insert/update=false | ✅ Edge Functions OR new policy `auth.uid() IN (SELECT id FROM admin_users WHERE is_active=true)` |
| `coupon_usages` | Read own usages only (TBD) | ✅ Service Role |
| `withdrawal_requests` | Read/create own (merchant) | ✅ Service Role for approve/reject UPDATE |
| `disputes` | Read/update own only | ✅ admin-resolve-dispute Edge Function |
| `dispute_messages` | Read/create in own dispute | ✅ Service Role for admin to post to any dispute |
| `system_announcements` | SELECT matching active + audience; FOR ALL USING(false) | ✅ INSERT/UPDATE via Edge Function |
| `merchants` | Self-owned + SELECT all approved | ✅ admin-approve-merchant Edge Function |
| `products` | Merchant-owned, SELECT all active | ✅ is_featured/admin toggle via Service Role |
| `orders` | Own user_id or merchant_id | ✅ Service Role view all for analytics |
| `wallets` | Self-owned SELECT only | ✅ Service Role read; manipulation via ledger Edge Fns |
| `wallet_ledger` | Self-owned SELECT | ✅ Service Role for read + create entries through Edge Fn atomic transactions |
| `profiles` | SELECT anyone, UPDATE self only | ✅ UPDATE any via Service Role (ban, suspend) |

**Recommended RLS Pattern for admin scoped SQL (in Volume3, to be applied in Supabase):**
```sql
-- Add to merchants, products, coupons, orders for admin read/write via client (if not all done via Edge Fns):
-- (Option A: add policy — less recommended; Option B: strict = always Edge Fn)
CREATE POLICY "Admins can manage merchants"
ON merchants FOR ALL
USING (auth.uid() IN (SELECT id FROM admin_users WHERE is_active = true));
```

---

## 13. Audit Trail Requirement

Even though audit_logs not yet defined in Volume3 tables, **every admin action Edge Function** (`admin-approve-merchant`, `admin-process-withdrawal`, `admin-resolve-dispute`, coupon CRUD, announcements CRUD) must log to an audit table.

**Proposed audit_logs Table:**

```sql
CREATE TABLE audit_logs (
  id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
  actor_id UUID NOT NULL REFERENCES admin_users(id),  -- admin who did it
  action VARCHAR(50) NOT NULL,                         -- 'MERCHANT_APPROVE', 'COUPON_CREATE', 'WITHDRAWAL_PROCESS', 'DISPUTE_RESOLVE', etc.
  target_table VARCHAR(50),                            -- 'merchants', 'withdrawal_requests'
  target_id UUID,                                      -- row affected
  old_values JSONB,                                    -- snapshot before
  new_values JSONB,                                    -- snapshot after
  metadata JSONB DEFAULT '{}',                         -- {ip, user_agent, edge_fn_version}
  created_at TIMESTAMPTZ DEFAULT NOW()
);
-- Indexes: actor_id, action, target_table, created_at
```

Admin Audit Logs UI:
```
/admin/audit-logs
  → Filters: date range, actor, action, target_table
  → Columns: Timestamp, Admin Name, Action, Target (table+id), Diff View (old vs new)
  → Read-only, no edits
```
