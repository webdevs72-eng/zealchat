# ZealChat Admin Platform Management System - Complete Documentation

## Overview

The ZealChat Admin System is a comprehensive platform management suite that provides administrators with complete control over all aspects of the e-commerce and messaging platform. This document outlines all features, workflows, and usage guidelines.

---

## Table of Contents

1. [Architecture & Components](#architecture--components)
2. [Features Overview](#features-overview)
3. [Admin Dashboard](#admin-dashboard)
4. [Management Modules](#management-modules)
5. [Database Schema](#database-schema)
6. [API Reference](#api-reference)
7. [Security & Permissions](#security--permissions)
8. [User Guides](#user-guides)
9. [Troubleshooting](#troubleshooting)

---

## Architecture & Components

### Core Layers

#### 1. **Data Models** (`lib/features/admin/models/admin_models.dart`)
- `AdminMerchant`: Merchant profile with KYC details
- `AdminUser`: User account information and activity
- `AdminOrder`: Order details and status tracking
- `AdminDispute`: Dispute records and resolution data
- `AdminWithdrawal`: Withdrawal requests with bank details
- `AdminAnnouncement`: Platform announcements
- `AdminSettings`: Platform configuration (API keys, services)
- `AdminStats`: Dashboard statistics aggregates

#### 2. **Service Layer** (`lib/features/admin/services/admin_repository.dart`)
Complete CRUD operations for all admin functions:
- Merchant management (approve, reject, suspend)
- User moderation (verify, suspend, unsuspend)
- Order tracking and refunds
- Dispute resolution
- Withdrawal processing
- Product moderation
- Audit logging

#### 3. **State Management** (`lib/features/admin/providers/admin_providers.dart`)
Riverpod providers for:
- Real-time data fetching from Firestore
- Action providers for mutations
- Provider invalidation for UI updates
- Caching and performance optimization

#### 4. **UI Screens** (`lib/features/admin/screens/`)
- `admin_dashboard_enhanced.dart` - Main dashboard with stats
- `admin_merchant_detail_screen.dart` - Merchant KYC approval
- `admin_user_management_screen.dart` - User moderation
- `admin_order_management_screen.dart` - Order control
- `admin_dispute_resolution_screen.dart` - Dispute handling
- `admin_withdrawal_processing_screen.dart` - Withdrawal approval
- `admin_product_moderation_screen.dart` - Product content review

---

## Features Overview

### 1. Dashboard Statistics
**Real-time metrics:**
- Total Users
- Approved Merchants
- Total Orders
- Open Disputes
- Pending Withdrawals
- Pending Merchants

**Visual Indicators:**
- Color-coded status cards
- Badge notifications for urgent items
- Last updated timestamp

### 2. Merchant Management

**Approval Workflow:**
```
New Merchant (Pending)
    ↓
Verify KYC Documents
    ↓
Approve/Reject Decision
    ↓
Approved/Rejected Status
```

**Actions Available:**
- ✅ Approve with optional notes
- ❌ Reject with reason tracking
- 🚫 Suspend for violations
- 🔓 Unsuspend after appeal

**Verification Status:**
- Business Registration
- Tax ID Verification
- Identity Verification

### 3. User Moderation

**User Actions:**
- ✓ Verify unverified users
- 🚫 Suspend users (with reason)
- 🔓 Unsuspend suspended users
- 🔍 View user details (orders, spending, activity)

**Filter Options:**
- All Users
- Merchants Only
- Suspended Users
- Unverified Users

**Search:**
- By full name
- By email address

### 4. Order Management

**Order Status Workflow:**
```
Pending → Confirmed → Shipped → Delivered
    ↓
  Cancelled
    ↓
  Refunded
```

**Refund Processing:**
- Full or partial refunds
- Custom refund amounts
- Reason tracking
- Automatic Firestore recording

**Filter by Status:**
- Pending (Awaiting confirmation)
- Confirmed (Approved by merchant)
- Shipped (In transit)
- Delivered (Completed)
- Cancelled (User cancelled)

### 5. Dispute Resolution

**Resolution Options:**
1. **Buyer Favor** - Issue full refund to buyer
2. **Seller Favor** - Close dispute, no refund
3. **Partial Refund** - Split resolution

**Workflow:**
```
Open Dispute
    ↓
Review Details (reason, amount, parties)
    ↓
Admin Decision
    ↓
Resolution with notes
    ↓
Auto-process refund (if applicable)
```

### 6. Withdrawal Processing

**Workflow:**
```
Pending Withdrawal Request
    ↓
Verify Bank Details
    ↓
Approve with Bank TX ID / Reject with Reason
    ↓
Auto-refund to wallet (if rejected)
```

**Bank Details Captured:**
- Bank Name
- Account Name
- Account Number (masked display)
- Withdrawal Amount
- Reference Number

### 7. Product Moderation

**Actions:**
- 🚩 Flag product (with severity: low/medium/high)
- 🚫 Hide product (with reason)
- 👁️ Unhide product

**Filters:**
- Active Products
- Flagged Products
- Hidden Products
- All Products

**Flag Reasons:**
- Inappropriate content
- Fake/counterfeit product
- Policy violation
- Copyright infringement
- Other

### 8. Announcements Management

**Create Announcements:**
- Title & Body
- Optional Image
- Priority (low/normal/high)
- Target Audience (all/merchants/users/buyers)
- Active/Inactive toggle
- Schedule (start_at/end_at)

### 9. Settings & Configuration

**API Keys Management:**
- Strowallet (Payment Gateway)
  - Public Key
  - Secret Key
- LiveKit (Video Calling)
  - URL
  - API Key

---

## Admin Dashboard

### Main Dashboard Screen

```
┌─────────────────────────────────────────┐
│  ZealChat Admin Dashboard                │
│  Last updated: YYYY-MM-DD HH:MM:SS      │
├─────────────────────────────────────────┤
│ [👥 Users]  [🏪 Merchants] [📦 Orders] │
│ [⚖️ Disputes] [💰 Withdrawals] [📢 Pending] │
├─────────────────────────────────────────┤
│ Management Tools:                        │
│ • User Management                        │
│ • Merchant Management                    │
│ • Order Management                       │
│ • Dispute Resolution                     │
│ • Withdrawal Processing                  │
│ • Announcements                          │
│ • Settings                               │
└─────────────────────────────────────────┘
```

---

## Management Modules

### Module 1: User Management Screen
**Path:** `/admin/users`
**Features:**
- Search by name/email
- Filter by type (all/merchant/suspended/unverified)
- Expand users to see details
- Verify/Suspend/Unsuspend actions
- View order history & spending

### Module 2: Merchant Management Screen
**Path:** `/admin/merchants`
**Features:**
- Filter by approval status (pending/approved/rejected/all)
- View KYC details
- Approve/Reject/Suspend merchants
- Track verification status

### Module 3: Order Management Screen
**Path:** `/admin/orders`
**Features:**
- Filter by order status
- Update order status
- Process refunds
- Cancel orders

### Module 4: Dispute Resolution Screen
**Path:** `/admin/disputes`
**Features:**
- Filter by status (open/resolved)
- View dispute details
- Resolve with decision tracking
- Auto-process refunds

### Module 5: Withdrawal Processing Screen
**Path:** `/admin/withdrawals`
**Features:**
- Filter by status (pending/approved/rejected)
- Approve with bank TX ID
- Reject with reason (auto-refund)
- View bank details

### Module 6: Product Moderation Screen
**Path:** `/admin/products`
**Features:**
- Filter products (active/flagged/hidden)
- Flag with reason & severity
- Hide/Unhide products
- View product details

### Module 7: Announcements Screen
**Path:** `/admin/announcements`
**Features:**
- Create new announcements
- Edit/Delete existing
- Schedule announcements
- Set target audience

### Module 8: Settings Screen
**Path:** `/admin/settings`
**Features:**
- Configure Strowallet keys
- Configure LiveKit settings
- Save settings to Firestore

---

## Database Schema

### Collections

#### Users Collection
```json
{
  "id": "user_id",
  "username": "username",
  "full_name": "Full Name",
  "email": "user@email.com",
  "avatar_url": "https://...",
  "is_merchant": false,
  "is_admin": false,
  "is_suspended": false,
  "is_verified": false,
  "phone_number": "+234...",
  "total_orders": 0,
  "total_spent": 0.00,
  "created_at": "2026-09-09T...",
  "last_active": "2026-09-09T...",
  "suspension_reason": null,
  "suspended_at": null,
  "verified_at": null
}
```

#### Merchants Collection
```json
{
  "id": "merchant_id",
  "user_id": "user_id",
  "business_name": "Business Name",
  "email": "merchant@email.com",
  "description": "Business description",
  "approval_status": "pending|approved|rejected",
  "rejection_reason": null,
  "verified": false,
  "is_suspended": false,
  "suspension_reason": null,
  "logo_url": "https://...",
  "phone": "+234...",
  "business_address": "Address",
  "website": "https://...",
  "business_registration": "REG-123",
  "tax_id": "TAX-123",
  "rating": 4.5,
  "total_products": 50,
  "total_orders": 100,
  "response_rate": 95,
  "created_at": "2026-09-09T...",
  "approved_at": null,
  "approval_notes": null
}
```

#### Orders Collection
```json
{
  "id": "order_id",
  "user_id": "buyer_id",
  "merchant_id": "merchant_id",
  "status": "pending|confirmed|shipped|delivered|cancelled|refunded",
  "total_amount": 50000.00,
  "item_count": 3,
  "tracking_number": "TRK-123",
  "created_at": "2026-09-09T...",
  "delivered_at": null,
  "refund_amount": null,
  "refund_reason": null,
  "refunded_at": null
}
```

#### Disputes Collection
```json
{
  "id": "dispute_id",
  "order_id": "order_id",
  "opened_by": "user_id",
  "reason": "Product not as described",
  "status": "open|resolved",
  "resolution": "buyer_favor|seller_favor|refund",
  "resolution_notes": "Issued full refund",
  "created_at": "2026-09-09T...",
  "resolved_at": null
}
```

#### Withdrawals Collection
```json
{
  "id": "withdrawal_id",
  "merchant_id": "merchant_id",
  "amount": 100000.00,
  "bank_name": "GT Bank",
  "bank_account_name": "Account Name",
  "bank_account_number": "0123456789",
  "reference": "REF-123",
  "status": "pending|approved|rejected",
  "notes": "Withdrawal request",
  "created_at": "2026-09-09T...",
  "approved_at": null,
  "bank_transaction_id": null,
  "rejection_reason": null,
  "rejected_at": null
}
```

#### Products Collection
```json
{
  "id": "product_id",
  "merchant_id": "merchant_id",
  "name": "Product Name",
  "description": "Product description",
  "price": 25000.00,
  "image_url": "https://...",
  "is_active": true,
  "is_flagged": false,
  "flag_reason": null,
  "flag_severity": "low|medium|high",
  "flagged_at": null,
  "hidden_reason": null,
  "hidden_at": null,
  "created_at": "2026-09-09T..."
}
```

#### Admin Settings Collection
```json
{
  "id": "default",
  "strowallet_public_key": "public_key",
  "strowallet_secret_key": "secret_key",
  "livekit_url": "https://...",
  "livekit_api_key": "api_key",
  "updated_at": "2026-09-09T..."
}
```

#### Admin Audit Logs Collection
```json
{
  "id": "log_id",
  "admin_id": "admin_user_id",
  "action": "approve_merchant|reject_merchant|suspend_user|...",
  "target_type": "merchant|user|order|dispute|withdrawal|product",
  "target_id": "target_entity_id",
  "details": { "reason": "...", "notes": "..." },
  "created_at": "2026-09-09T..."
}
```

---

## API Reference

### Admin Repository Methods

#### Merchant Management
```dart
// Get merchants with optional status filter
Future<List<AdminMerchant>> getMerchants({String? statusFilter})

// Approve a merchant
Future<void> approveMerchant(String merchantId, {String? notes})

// Reject a merchant
Future<void> rejectMerchant(String merchantId, String reason)

// Suspend a merchant
Future<void> suspendMerchant(String merchantId, String reason)

// Unsuspend a merchant
Future<void> unsuspendMerchant(String merchantId)
```

#### User Management
```dart
// Get all users
Future<List<AdminUser>> getUsers()

// Suspend a user
Future<void> suspendUser(String userId, String reason)

// Unsuspend a user
Future<void> unsuspendUser(String userId)

// Verify a user
Future<void> verifyUser(String userId)
```

#### Order Management
```dart
// Get orders with optional status filter
Future<List<AdminOrder>> getOrders({String? statusFilter})

// Update order status
Future<void> updateOrderStatus(String orderId, String newStatus)

// Process refund
Future<void> processRefund(String orderId, double amount, String reason)
```

#### Dispute Management
```dart
// Get disputes with optional status filter
Future<List<AdminDispute>> getDisputes({String? statusFilter})

// Resolve a dispute
Future<void> resolveDispute(
  String disputeId,
  String resolution,
  String resolutionNotes
)
```

#### Withdrawal Management
```dart
// Get withdrawals with optional status filter
Future<List<AdminWithdrawal>> getWithdrawals({String? statusFilter})

// Approve withdrawal
Future<void> approveWithdrawal(String withdrawalId, String bankTransactionId)

// Reject withdrawal (auto-refunds to merchant)
Future<void> rejectWithdrawal(String withdrawalId, String reason)
```

#### Product Moderation
```dart
// Flag a product
Future<void> flagProduct(String productId, String reason, String severity)

// Hide a product
Future<void> hideProduct(String productId, String reason)

// Unhide a product
Future<void> unhideProduct(String productId)
```

#### Logging
```dart
// Log admin action
Future<void> logAdminAction(
  String adminId,
  String action,
  String targetType,
  String targetId,
  Map<String, dynamic>? details
)
```

---

## Security & Permissions

### Admin Role Verification
- Checked via `adminRoleProvider`
- Verifies `is_admin` field in Firestore users collection
- Access denied redirects to home screen

### Firestore Security Rules
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    function isAdmin() {
      return request.auth != null && 
             get(/databases/$(database)/documents/users/$(request.auth.uid)).data.is_admin == true;
    }

    match /merchants/{merchantId} {
      allow read, update: if isAdmin();
    }

    match /users/{userId} {
      allow read, update: if isAdmin();
    }

    match /orders/{orderId} {
      allow read, update: if isAdmin();
    }

    match /disputes/{disputeId} {
      allow read, update: if isAdmin();
    }

    match /withdrawals/{withdrawalId} {
      allow read, update: if isAdmin();
    }

    match /products/{productId} {
      allow read, update: if isAdmin();
    }

    match /admin_settings/{document=**} {
      allow read, write: if isAdmin();
    }

    match /admin_audit_logs/{document=**} {
      allow write: if isAdmin();
      allow read: if isAdmin();
    }
  }
}
```

### Permission Model (Future Enhancement)
```json
{
  "admin_permissions": [
    "manage_users",
    "manage_merchants",
    "manage_orders",
    "manage_disputes",
    "manage_withdrawals",
    "manage_products",
    "manage_announcements",
    "manage_settings",
    "view_analytics",
    "manage_permissions"
  ]
}
```

---

## User Guides

### Getting Started as Admin

1. **Login with Admin Account**
   - Navigate to `/login`
   - Use admin credentials
   - System verifies `is_admin` field

2. **Access Admin Dashboard**
   - Navigate to `/admin/dashboard`
   - View platform statistics
   - Access management modules

3. **First Priority Tasks**
   - Review pending merchants
   - Check open disputes
   - Process pending withdrawals
   - Verify new users

### Common Workflows

#### Workflow: Approving a New Merchant
1. Navigate to `/admin/merchants`
2. Filter by "Pending" status
3. Click on merchant name to expand details
4. Review KYC information:
   - Business registration
   - Tax ID
   - Verification documents
5. Click "✅ Approve Merchant"
6. Add optional approval notes
7. Confirm approval
8. System sends notification to merchant

#### Workflow: Resolving a Dispute
1. Navigate to `/admin/disputes`
2. Filter by "Open" status
3. Review dispute details:
   - Reason
   - Order amount
   - Who opened it
4. Choose resolution:
   - **Buyer Favor**: Automatic refund
   - **Seller Favor**: No refund, close dispute
   - **Partial Refund**: Custom amount
5. Add resolution notes
6. Confirm resolution
7. System processes refund (if applicable)

#### Workflow: Processing Withdrawals
1. Navigate to `/admin/withdrawals`
2. Filter by "Pending" status
3. Review bank details:
   - Account name matches merchant
   - Account number is valid
   - Bank is operational
4. Click "✓ Approve & Process"
5. Enter bank transaction ID from your banking system
6. Confirm approval
7. System records transaction

#### Workflow: Moderating Products
1. Navigate to `/admin/products`
2. Review flagged/hidden products
3. For flagged products:
   - Review flag reason
   - Decide: unflag or hide
4. For inappropriate content:
   - Click "🚫 Hide Product"
   - Provide clear reason
   - Notify merchant (future feature)
5. Confirm action

---

## Troubleshooting

### Common Issues

#### 1. "Access Denied" Error
**Problem:** Admin cannot access admin screens
**Solutions:**
- Verify user account has `is_admin: true` in Firestore
- Check user UID matches in users collection
- Refresh page and re-login
- Check Firestore security rules

#### 2. Dashboard Stats Show Zero
**Problem:** All statistics show 0 values
**Solutions:**
- Verify data exists in Firestore collections
- Check Firestore queries in debug console
- Ensure proper document structure matches schema
- Verify admin has read permissions

#### 3. Merchant Approval Not Saving
**Problem:** Approval action doesn't update status
**Solutions:**
- Check network connectivity
- Verify Firebase credentials are loaded
- Ensure Firestore rules allow updates
- Check browser console for errors
- Verify merchant document exists

#### 4. Refund Processing Fails
**Problem:** Refund button unresponsive or error
**Solutions:**
- Verify order exists in Firestore
- Check amount is valid number
- Ensure merchant wallet collection exists
- Verify transaction model structure

#### 5. Real-time Updates Not Showing
**Problem:** Changes don't reflect in UI immediately
**Solutions:**
- Provider invalidation triggers refresh
- Try manual refresh with pull-down
- Check Firestore listener connections
- Verify no duplicate providers

---

## Best Practices

### 1. Daily Admin Checklist
- [ ] Review pending merchants (morning priority)
- [ ] Check open disputes (resolution priority)
- [ ] Process pending withdrawals (timely processing)
- [ ] Flag inappropriate products
- [ ] Send announcements if needed
- [ ] Review audit logs for suspicious activity

### 2. Documentation Best Practices
- Always add resolution notes for disputes
- Include reason when suspending users/merchants
- Document flag reasons with specific violations
- Track all approval reasons

### 3. Security Practices
- Never share admin credentials
- Logout when stepping away
- Review audit logs regularly
- Report suspicious activities
- Keep API keys secure in settings

### 4. Customer Service
- Respond to disputes within 24 hours
- Provide clear rejection reasons
- Be fair in resolution decisions
- Document interactions thoroughly

---

## Version History

- **v1.0.0** (2026-09-09) - Initial Admin System Launch
  - Core CRUD operations
  - All management modules
  - Real-time Firestore integration
  - Audit logging

---

## Support & Contact

For admin system issues or feature requests:
- Check this documentation first
- Review Firestore console for data issues
- Contact development team with detailed issue description
- Include relevant user IDs and timestamps

---

**Last Updated:** 2026-09-09
**Admin System Status:** Production Ready
