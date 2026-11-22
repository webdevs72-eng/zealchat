
# Administrator Role Flow

**Version:** 1.0.0  
**Status:** Active  
**Last Updated:** 22 July 2026

---

## Overview
An Administrator (Admin) manages the entire ZealChat platform, including users, merchants, orders, disputes, announcements, and more.

---

## Administrator Onboarding Flow
1. **Admin Account Creation**:
   - Must be added to `admin_users` table by an existing Super Admin
   - Assigned a role (Admin or Super Admin)
   - Given appropriate permissions

---

## Administrator Feature Flows

### 1. User Management
- **View Users**: See all platform users
- **Edit Users**: Update user profile information
- **Suspend Users**: Temporarily disable user accounts
- **Delete Users**: Permanently remove user accounts (with caution)

### 2. Merchant Management
- **View Merchants**: See all merchants, filter by status
- **Review Applications**:
  - Approve merchant applications
  - Reject merchant applications (with reason)
- **Manage Merchants**:
  - Suspend merchant accounts
  - Reinstate suspended merchants
  - Edit merchant information
  - Mark merchants as sponsored/featured
- **Archived Merchants**: View and manage archived merchants

### 3. Order Management
- **View Orders**: See all platform orders, filter by status, merchant, customer
- **Manage Orders**:
  - View order details
  - Track order status
  - Intervene if necessary

### 4. Dispute Resolution
- **View Disputes**: See all open and closed disputes
- **Review Disputes**:
  - Access dispute thread (messages, evidence)
  - Communicate with customer and merchant
  - Make final decision
  - Resolve disputes (approve/refuse refund, etc.)

### 5. Wallet Operations
- **View Wallets**: Check user wallet balances and merchant balances
- **View Transactions**: See all wallet ledger entries
- **Manage Withdrawals**:
  - Approve withdrawal requests
  - Reject withdrawal requests (with reason)
  - Mark withdrawals as processed

### 6. System Announcements
- **Create Announcements**:
  - Title and body
  - Add image (optional)
  - Set priority (low/normal/high)
  - Select target audience (all/customers/merchants)
  - Set start/end dates
- **Manage Announcements**: Edit, delete, or deactivate announcements

### 7. Coupon Management
- **Create Coupons**:
  - Coupon code
  - Type (marketplace/bill/referral)
  - Discount type (percentage/fixed amount)
  - Discount value
  - Minimum order amount (optional)
  - Maximum discount amount (for percentage, optional)
  - Usage limits (total/per user)
  - Validity dates (optional)
  - Merchant-specific (optional)
- **Manage Coupons**: Edit, delete, or deactivate coupons
- **View Coupon Usage**: See how many times coupons have been used

### 8. Referral Program
- **View Referrals**: See all referral records
- **Manage Rewards**: Configure referral reward rules
- **Track Performance**: Monitor referral program effectiveness

### 9. Bill Services
- **Configure Services**: Set up and manage VTpass bill payment services
- **View Transactions**: See all bill payment transactions

### 10. Analytics
- **Platform Analytics**: View overall platform metrics (users, sales, orders, etc.)
- **Merchant Analytics**: See performance of individual merchants
- **Financial Reports**: Generate financial reports

### 11. Platform Settings
- **General Settings**: Configure platform-wide settings
- **API Configuration**: Manage external API keys and settings
- **Storage Settings**: Configure Supabase Storage settings
- **Realtime Settings**: Manage realtime subscriptions

### 12. Audit Logs
- **View Logs**: See audit trail of admin actions and sensitive operations
- **Filter Logs**: Search logs by action, actor, date, target type, etc.

---

## Admin Roles
- **Admin**: Can manage most platform features
- **Super Admin**: Full access, including managing other admin users

---

## Permissions
- Can manage all users and merchants
- Can review and approve/reject merchant applications
- Can manage all orders and disputes
- Can manage wallet operations and withdrawals
- Can create and manage system announcements
- Can create and manage coupons
- Can manage the referral program
- Can configure bill payment services
- Can view platform analytics
- Can configure platform settings
- Can view audit logs
- (Super Admin only) Can manage other admin users

---

## Notes
- Admins must be added to the `admin_users` table to access admin features.
- All admin actions are logged in the `audit_logs` table for accountability.
