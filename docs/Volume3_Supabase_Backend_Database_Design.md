
# ZealChat Documentation — Volume 3: Supabase Backend &amp; Database Design

**Version:** 1.0.0  
**Status:** Active  
**Last Updated:** 10 July 2026

---

## 1. Overview
This document defines the complete Supabase backend architecture for ZealChat, including:
- Logical module design (this section for approval first)
- Database schema &amp; tables
- Row‑Level Security (RLS) policies
- Supabase Auth configuration
- Supabase Storage setup
- Realtime subscriptions
- Edge functions (where needed)
- Database triggers &amp; constraints

---

## 2. Logical Module Design
The Supabase backend is organized into logical, independent modules, each with clear responsibilities, dependencies, and interactions.

---

### 2.1 Core Modules
These are foundational modules required by all other features.

---

#### Module: Auth & Profiles
- **Responsibilities**:
  - User authentication (email/password, phone OTP)
  - Email/phone verification
  - Password reset
  - Session management
  - User profile storage and management
  - Online status/last seen tracking
- **Dependencies**: Supabase Auth, no other feature modules
- **Realtime**: Yes (online status updates)
- **Storage**: Yes (user avatars)
- **Interacts With**: All other modules (provides user identity)

---

#### Module: Categories
- **Responsibilities**:
  - Manage merchant/product categories
  - Category hierarchy (if needed later)
  - Category visibility/activation status
- **Dependencies**: Auth & Profiles
- **Realtime**: No
- **Storage**: Yes (category icons)
- **Interacts With**: Merchants, Products

---

### 2.2 Merchant & Marketplace Modules
These handle merchant onboarding, store management, and product listings.

---

#### Module: Merchants
- **Responsibilities**:
  - Merchant onboarding lifecycle (draft → pending → under review → approved → suspended → rejected → archived)
  - Merchant profile management (business info, contact details, operating hours, vacation mode, delivery settings)
  - Merchant verification document storage
  - Merchant sponsored/featured status
  - Merchant rating/review aggregation
- **Dependencies**: Auth & Profiles, Categories
- **Realtime**: No
- **Storage**: Yes (merchant logos, verification documents)
- **Interacts With**: Products, Orders, Wallet & Balances, Notifications

---

#### Module: Products
- **Responsibilities**:
  - Product CRUD (create, read, update, delete) for merchants
  - Product type management (physical/digital)
  - Product inventory tracking (for physical products)
  - Product images
  - Product tags for search
  - Product featured/active status
  - Product rating/review aggregation
- **Dependencies**: Auth & Profiles, Merchants, Categories
- **Realtime**: No
- **Storage**: Yes (product images)
- **Interacts With**: Orders, Wishlist, Reviews

---

#### Module: Wishlist & Following
- **Responsibilities**:
  - User wishlist management (save/remove products)
  - Merchant following management (follow/unfollow merchants)
- **Dependencies**: Auth & Profiles, Merchants, Products
- **Realtime**: No
- **Storage**: No
- **Interacts With**: Notifications

---

#### Module: Product Reviews
- **Responsibilities**:
  - Verified purchase review submission
  - Review management (edit/delete own reviews)
  - Review images
  - Aggregate product/merchant ratings
- **Dependencies**: Auth & Profiles, Products, Orders
- **Realtime**: No
- **Storage**: Yes (review images)
- **Interacts With**: Products, Merchants

---

### 2.3 Order & Transaction Modules
These handle purchases, payments, and order lifecycle.

---

#### Module: Orders
- **Responsibilities**:
  - Order creation (single-merchant only)
  - Order lifecycle management (payment pending → paid → accepted → preparing → shipped → delivered → completed → cancelled → refunded → disputed)
  - Order item details
  - Shipping address management
  - Order cancellation/refund requests
  - Order tracking
- **Dependencies**: Auth & Profiles, Merchants, Products, Saved Addresses, Coupons
- **Realtime**: Yes (order status updates for customer/merchant)
- **Storage**: No
- **Interacts With**: Wallet & Balances, Disputes, Notifications

---

#### Module: Wallet & Balances
- **Responsibilities**:
  - Customer wallet management (balance tracking, transaction history)
  - Merchant balance management (balance tracking, transaction history)
  - Wallet funding (via Monnify)
  - Wallet deductions (for orders, bill payments)
  - Merchant balance credits (for completed orders)
  - Transaction audit logging
- **Dependencies**: Auth & Profiles, Orders, Bill Payments
- **Realtime**: Yes (balance/transaction updates)
- **Storage**: No
- **Interacts With**: Orders, Bill Payments, Withdrawals, Notifications

---

#### Module: Coupons & Referrals
- **Responsibilities**:
  - Coupon management (create, activate/deactivate, validate, track usage)
  - Coupon types (marketplace, bill payment, referral reward)
  - Referral tracking (referrer → referred user)
  - Referral reward distribution
- **Dependencies**: Auth & Profiles, Orders, Bill Payments
- **Realtime**: No
- **Storage**: No
- **Interacts With**: Orders, Bill Payments, Wallet & Balances, Notifications

---

#### Module: Saved Addresses
- **Responsibilities**:
  - User shipping address CRUD
  - Default address management
- **Dependencies**: Auth & Profiles
- **Realtime**: No
- **Storage**: No
- **Interacts With**: Orders

---

#### Module: Withdrawals
- **Responsibilities**:
  - Merchant withdrawal request creation
  - Withdrawal request validation
  - Withdrawal processing (admin)
  - Withdrawal status tracking
- **Dependencies**: Auth & Profiles, Merchants, Wallet & Balances
- **Realtime**: No
- **Storage**: No
- **Interacts With**: Wallet & Balances, Notifications

---

### 2.4 Messaging & Social Modules
These handle chat, groups, and status updates.

---

#### Module: Chat & Conversations
- **Responsibilities**:
  - Conversation management (direct/group)
  - Message sending/receiving (text, images, videos, files, voice notes)
  - Message replies, forwards, deletion (for self/everyone)
  - Typing indicators
  - Read receipts
  - Message reactions
  - Conversation pinning/archiving
- **Dependencies**: Auth & Profiles
- **Realtime**: Yes (all chat events)
- **Storage**: Yes (chat media: images, videos, files, voice notes)
- **Interacts With**: Notifications

---

#### Module: Status Updates
- **Responsibilities**:
  - Status creation (text, images, videos, colored backgrounds, captions)
  - Status expiration (24 hours)
  - Status views tracking
  - Status reactions
- **Dependencies**: Auth & Profiles
- **Realtime**: Yes (status updates, reactions, views)
- **Storage**: Yes (status media: images, videos)
- **Interacts With**: Notifications

---

### 2.5 Bill Payments Module
- **Responsibilities**:
  - Bill payment creation (airtime, data, electricity, cable TV, water, betting)
  - Bill payment processing (via VTpass)
  - Bill payment status tracking
  - Bill payment history
- **Dependencies**: Auth & Profiles, Wallet & Balances, Coupons
- **Realtime**: No
- **Storage**: No
- **Interacts With**: Wallet & Balances, Notifications

---

### 2.6 Dispute Resolution Module
- **Responsibilities**:
  - Dispute creation (for active/completed orders)
  - Dispute thread messaging (customer ↔ merchant ↔ admin)
  - Dispute attachment storage
  - Dispute status management (open → under review → resolved → closed)
  - Dispute resolution (refund decisions)
- **Dependencies**: Auth & Profiles, Orders
- **Realtime**: Yes (dispute updates, new messages)
- **Storage**: Yes (dispute attachments)
- **Interacts With**: Orders, Wallet & Balances, Notifications

---

### 2.7 Notifications Module
- **Responsibilities**:
  - In-app notification creation and storage
  - Notification read/unread tracking
  - Email notification triggering
  - Notification type handling (new message, order update, wallet update, etc.)
- **Dependencies**: Auth & Profiles, all other modules (to receive events)
- **Realtime**: Yes (new notifications)
- **Storage**: No
- **Interacts With**: All modules (receives events from them to send notifications)

---

### 2.8 System Announcements Module
- **Responsibilities**:
  - Announcement creation (title, body, image, priority, target audience, schedule)
  - Announcement visibility management
  - Announcement expiration
- **Dependencies**: Auth & Profiles
- **Realtime**: Yes (new announcements)
- **Storage**: Yes (announcement images)
- **Interacts With**: Notifications

---

### 2.9 Admin Module
- **Responsibilities**:
  - Admin user management
  - Merchant verification/approval/rejection/suspension
  - Withdrawal processing
  - Dispute resolution
  - Coupon management (platform-wide)
  - Category management
  - System announcement management
  - Platform analytics (later phase)
- **Dependencies**: All other modules
- **Realtime**: No
- **Storage**: No
- **Interacts With**: All modules (admin operations affect all areas)

---

## 3. Module Dependencies Graph
```
Auth & Profiles (core)
├─> Categories
│  └─> Merchants
│     └─> Products
│        ├─> Wishlist & Following
│        └─> Product Reviews
├─> Saved Addresses
├─> Chat & Conversations
├─> Status Updates
├─> Coupons & Referrals
│  ├─> Orders
│  │  ├─> Wallet & Balances
│  │  ├─> Dispute Resolution
│  │  └─> Product Reviews
│  └─> Bill Payments
│     └─> Wallet & Balances
├─> Wallet & Balances
│  ├─> Withdrawals
│  └─> Merchants
├─> Notifications (receives from all modules)
├─> System Announcements
└─> Admin (manages all modules)
```

---

## 4. Database Schema
All tables use `UUID` primary keys. All timestamps use `TIMESTAMPTZ`.

---

### 2.1 Auth Integration (Supabase Auth)
Supabase Auth handles:
- Email/password authentication
- Phone number authentication (OTP)
- Email verification
- Phone verification
- Password reset
- Session management

We use the default `auth.users` table; we will mirror critical user data to `public.profiles`.

---

### 2.2 Public Tables
All tables are in the `public` schema.

---

#### Table: profiles
Stores user profile information (mirrors `auth.users` and extends with ZealChat‑specific fields).

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, REFERENCES auth.users(id) | User ID (matches Supabase Auth ID)                                          |
| `username`           | VARCHAR(50)           | UNIQUE, NOT NULL                     | Unique username                                                             |
| `full_name`          | VARCHAR(100)          | NOT NULL                             | User's full name                                                            |
| `avatar_url`         | TEXT                  | NULLABLE                             | Profile avatar URL (Supabase Storage)                                       |
| `bio`                | TEXT                  | NULLABLE                             | Short bio                                                                   |
| `phone_number`       | VARCHAR(20)           | UNIQUE, NULLABLE                     | Verified phone number (from Supabase Auth)                                  |
| `is_merchant`        | BOOLEAN               | DEFAULT FALSE                        | Whether user is an approved merchant                                        |
| `last_seen_at`       | TIMESTAMPTZ           | DEFAULT NOW()                        | Last time user was active                                                   |
| `is_online`          | BOOLEAN               | DEFAULT FALSE                        | Current online status                                                       |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Profile creation time                                                       |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last profile update time                                                    |

**Indexes:**
- `idx_profiles_username` (username)
- `idx_profiles_is_merchant` (is_merchant)
- `idx_profiles_is_online` (is_online)

**Triggers:**
- `update_profiles_updated_at`: Updates `updated_at` on every change.
- `handle_new_user`: Automatically creates a `profiles` record when a new user signs up (via Supabase Auth hook).

---

#### Table: merchants
Stores merchant‑specific data.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, REFERENCES profiles(id) | Merchant ID (matches profile ID)                                            |
| `business_name`      | VARCHAR(100)          | NOT NULL                             | Business name                                                               |
| `business_description` | TEXT                | NULLABLE                             | Business description                                                        |
| `business_logo_url`  | TEXT                  | NULLABLE                             | Business logo URL                                                           |
| `business_address`   | TEXT                  | NULLABLE                             | Physical business address                                                   |
| `business_email`     | VARCHAR(100)          | NULLABLE                             | Business email                                                              |
| `business_phone`     | VARCHAR(20)          | NULLABLE                             | Business phone number                                                       |
| `status`             | VARCHAR(20)           | DEFAULT 'draft'                      | Merchant status: draft, pending_verification, under_review, approved, suspended, rejected, archived |
| `verification_documents` | JSONB             | NULLABLE                             | URLs to verification documents (Supabase Storage)                           |
| `is_sponsored`       | BOOLEAN               | DEFAULT FALSE                        | Whether merchant is sponsored                                               |
| `is_featured`        | BOOLEAN               | DEFAULT FALSE                        | Whether merchant is featured                                                |
| `category_id`        | UUID                  | NULLABLE, REFERENCES categories(id)  | Merchant category                                                           |
| `operating_hours`    | JSONB                 | NULLABLE                             | Operating hours (e.g., { monday: { open: '09:00', close: '18:00' }, ... })  |
| `is_vacation_mode`   | BOOLEAN               | DEFAULT FALSE                        | Whether merchant is on vacation                                             |
| `vacation_message`   | TEXT                  | NULLABLE                             | Message shown during vacation                                               |
| `delivery_locations` | JSONB                 | NULLABLE                             | Delivery locations and fees (e.g., [ { location: 'Lagos', fee: 500 }, ... ])|
| `rating`             | NUMERIC(3,2)          | DEFAULT 0.00                         | Average merchant rating (0.00‑5.00)                                         |
| `total_reviews`      | INTEGER               | DEFAULT 0                            | Total number of reviews for merchant                                        |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Merchant record creation time                                               |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last merchant record update time                                            |
| `submitted_at`       | TIMESTAMPTZ           | NULLABLE                             | Time merchant submitted for verification                                    |
| `reviewed_at`        | TIMESTAMPTZ           | NULLABLE                             | Time admin reviewed merchant application                                    |
| `reviewed_by`        | UUID                  | NULLABLE, REFERENCES profiles(id)    | Admin who reviewed merchant application                                     |

**Indexes:**
- `idx_merchants_status` (status)
- `idx_merchants_is_sponsored` (is_sponsored)
- `idx_merchants_is_featured` (is_featured)
- `idx_merchants_category_id` (category_id)
- `idx_merchants_rating` (rating)

**Triggers:**
- `update_merchants_updated_at`: Updates `updated_at` on every change.
- `sync_profile_is_merchant`: Updates `profiles.is_merchant` when merchant status changes to approved/revoked.

---

#### Table: categories
Stores merchant/product categories.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Category ID                                                                 |
| `name`               | VARCHAR(50)           | UNIQUE, NOT NULL                     | Category name                                                               |
| `slug`               | VARCHAR(50)           | UNIQUE, NOT NULL                     | URL‑friendly slug                                                           |
| `icon_url`           | TEXT                  | NULLABLE                             | Category icon URL                                                           |
| `description`        | TEXT                  | NULLABLE                             | Category description                                                        |
| `sort_order`         | INTEGER               | DEFAULT 0                            | Sort order for display                                                      |
| `is_active`          | BOOLEAN               | DEFAULT TRUE                         | Whether category is active                                                  |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Category creation time                                                      |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last category update time                                                   |

**Indexes:**
- `idx_categories_slug` (slug)
- `idx_categories_is_active` (is_active)
- `idx_categories_sort_order` (sort_order)

**Triggers:**
- `update_categories_updated_at`: Updates `updated_at` on every change.

---

#### Table: products
Stores merchant products.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Product ID                                                                  |
| `merchant_id`        | UUID                  | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant who owns the product                                               |
| `category_id`        | UUID                  | NULLABLE, REFERENCES categories(id)  | Product category                                                            |
| `name`               | VARCHAR(100)          | NOT NULL                             | Product name                                                                |
| `slug`               | VARCHAR(100)          | NOT NULL                             | URL‑friendly slug (unique per merchant)                                     |
| `description`        | TEXT                  | NULLABLE                             | Product description                                                         |
| `price`              | NUMERIC(12,2)         | NOT NULL                             | Product price (NGN)                                                         |
| `stock_quantity`     | INTEGER               | DEFAULT 0                            | Available stock quantity (0 for digital products)                           |
| `product_type`       | VARCHAR(20)           | NOT NULL, DEFAULT 'physical'         | Product type: physical, digital                                             |
| `is_featured`        | BOOLEAN               | DEFAULT FALSE                        | Whether product is featured                                                 |
| `is_active`          | BOOLEAN               | DEFAULT TRUE                         | Whether product is active                                                   |
| `rating`             | NUMERIC(3,2)          | DEFAULT 0.00                         | Average product rating (0.00‑5.00)                                          |
| `total_reviews`      | INTEGER               | DEFAULT 0                            | Total number of reviews for product                                         |
| `images`             | JSONB                 | DEFAULT '[]'::jsonb                  | Array of product image URLs (Supabase Storage)                              |
| `tags`               | TEXT[]                | DEFAULT '{}'::text[]                 | Product tags for search                                                     |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Product creation time                                                       |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last product update time                                                    |

**Constraints:**
- `UNIQUE(merchant_id, slug)`: Unique slug per merchant.

**Indexes:**
- `idx_products_merchant_id` (merchant_id)
- `idx_products_category_id` (category_id)
- `idx_products_product_type` (product_type)
- `idx_products_is_active` (is_active)
- `idx_products_is_featured` (is_featured)
- `idx_products_tags` (USING GIN(tags))
- `idx_products_name_search` (USING GIN(to_tsvector('english', name || ' ' || description)))

**Triggers:**
- `update_products_updated_at`: Updates `updated_at` on every change.

---

#### Table: saved_addresses
Stores user delivery addresses.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Address ID                                                                  |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who owns the address                                                   |
| `label`              | VARCHAR(50)           | NOT NULL                             | Address label (e.g., Home, Office)                                          |
| `full_name`          | VARCHAR(100)          | NOT NULL                             | Recipient full name                                                         |
| `phone_number`       | VARCHAR(20)           | NOT NULL                             | Recipient phone number                                                      |
| `address_line_1`     | TEXT                  | NOT NULL                             | Address line 1                                                              |
| `address_line_2`     | TEXT                  | NULLABLE                             | Address line 2                                                              |
| `city`               | VARCHAR(50)           | NOT NULL                             | City                                                                        |
| `state`              | VARCHAR(50)           | NOT NULL                             | State                                                                       |
| `country`            | VARCHAR(50)           | DEFAULT 'Nigeria'                    | Country                                                                     |
| `postal_code`        | VARCHAR(20)           | NULLABLE                             | Postal code                                                                 |
| `is_default`         | BOOLEAN               | DEFAULT FALSE                        | Whether this is the user's default address                                  |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Address creation time                                                       |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last address update time                                                    |

**Indexes:**
- `idx_saved_addresses_user_id` (user_id)
- `idx_saved_addresses_is_default` (is_default)

**Triggers:**
- `update_saved_addresses_updated_at`: Updates `updated_at` on every change.
- `ensure_single_default_address`: Ensures only one default address per user.

---

#### Table: wallet_transactions
Stores all customer wallet transactions.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Transaction ID                                                              |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who owns the transaction                                               |
| `type`               | VARCHAR(20)           | NOT NULL                             | Transaction type: fund, purchase, bill_payment, refund, referral_reward, coupon_credit |
| `amount`             | NUMERIC(12,2)         | NOT NULL                             | Transaction amount (positive for credit, negative for debit)                |
| `balance_after`      | NUMERIC(12,2)         | NOT NULL                             | Wallet balance after transaction                                            |
| `reference`          | VARCHAR(100)          | UNIQUE, NOT NULL                     | Unique transaction reference                                                |
| `description`        | TEXT                  | NULLABLE                             | Transaction description                                                     |
| `metadata`           | JSONB                 | DEFAULT '{}'::jsonb                  | Additional transaction metadata (e.g., Monnify reference, order ID)         |
| `status`             | VARCHAR(20)           | DEFAULT 'pending'                    | Transaction status: pending, completed, failed, reversed                    |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Transaction creation time                                                   |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last transaction update time                                                |

**Indexes:**
- `idx_wallet_transactions_user_id` (user_id)
- `idx_wallet_transactions_type` (type)
- `idx_wallet_transactions_status` (status)
- `idx_wallet_transactions_reference` (reference)
- `idx_wallet_transactions_created_at` (created_at)

**Triggers:**
- `update_wallet_transactions_updated_at`: Updates `updated_at` on every change.

---

#### Table: merchant_balance_transactions
Stores all merchant balance transactions.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Transaction ID                                                              |
| `merchant_id`        | UUID                  | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant who owns the transaction                                           |
| `type`               | VARCHAR(20)           | NOT NULL                             | Transaction type: order_credit, refund, withdrawal                          |
| `amount`             | NUMERIC(12,2)         | NOT NULL                             | Transaction amount (positive for credit, negative for debit)                |
| `balance_after`      | NUMERIC(12,2)         | NOT NULL                             | Merchant balance after transaction                                          |
| `reference`          | VARCHAR(100)          | UNIQUE, NOT NULL                     | Unique transaction reference                                                |
| `description`        | TEXT                  | NULLABLE                             | Transaction description                                                     |
| `metadata`           | JSONB                 | DEFAULT '{}'::jsonb                  | Additional transaction metadata                                             |
| `status`             | VARCHAR(20)           | DEFAULT 'pending'                    | Transaction status: pending, completed, failed, reversed                    |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Transaction creation time                                                   |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last transaction update time                                                |

**Indexes:**
- `idx_merchant_balance_transactions_merchant_id` (merchant_id)
- `idx_merchant_balance_transactions_type` (type)
- `idx_merchant_balance_transactions_status` (status)
- `idx_merchant_balance_transactions_reference` (reference)

**Triggers:**
- `update_merchant_balance_transactions_updated_at`: Updates `updated_at` on every change.

---

#### Table: withdrawal_requests
Stores merchant withdrawal requests.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Withdrawal request ID                                                       |
| `merchant_id`        | UUID                  | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant requesting withdrawal                                              |
| `amount`             | NUMERIC(12,2)         | NOT NULL                             | Withdrawal amount                                                           |
| `bank_name`          | VARCHAR(100)          | NOT NULL                             | Bank name                                                                   |
| `bank_account_name`  | VARCHAR(100)          | NOT NULL                             | Bank account name                                                           |
| `bank_account_number`| VARCHAR(20)           | NOT NULL                             | Bank account number                                                         |
| `reference`          | VARCHAR(100)          | UNIQUE, NOT NULL                     | Unique withdrawal reference                                                 |
| `status`             | VARCHAR(20)           | DEFAULT 'pending'                    | Status: pending, approved, processed, rejected                              |
| `notes`              | TEXT                  | NULLABLE                             | Admin notes                                                                 |
| `processed_at`       | TIMESTAMPTZ           | NULLABLE                             | Time request was processed                                                  |
| `processed_by`       | UUID                  | NULLABLE, REFERENCES profiles(id)    | Admin who processed the request                                             |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Request creation time                                                       |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last request update time                                                    |

**Indexes:**
- `idx_withdrawal_requests_merchant_id` (merchant_id)
- `idx_withdrawal_requests_status` (status)
- `idx_withdrawal_requests_reference` (reference)

**Triggers:**
- `update_withdrawal_requests_updated_at`: Updates `updated_at` on every change.

---

#### Table: orders
Stores customer orders.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Order ID                                                                    |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | Customer who placed the order                                               |
| `merchant_id`        | UUID                  | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant fulfilling the order                                               |
| `product_id`         | UUID                  | NOT NULL, REFERENCES products(id)    | Product being ordered                                                       |
| `quantity`           | INTEGER               | NOT NULL, DEFAULT 1                  | Quantity ordered                                                            |
| `unit_price`         | NUMERIC(12,2)         | NOT NULL                             | Unit price at time of order                                                 |
| `total_amount`       | NUMERIC(12,2)         | NOT NULL                             | Total order amount (including delivery fee if applicable)                   |
| `delivery_fee`       | NUMERIC(12,2)         | DEFAULT 0.00                         | Delivery fee (for physical products)                                        |
| `status`             | VARCHAR(20)           | DEFAULT 'payment_pending'            | Order status: payment_pending, payment_failed, paid, accepted, preparing, shipped, delivered, completed, cancelled, refunded, disputed |
| `customer_notes`     | TEXT                  | NULLABLE                             | Notes from customer                                                         |
| `merchant_notes`     | TEXT                  | NULLABLE                             | Notes from merchant                                                         |
| `shipping_address_id`| UUID                  | NULLABLE, REFERENCES saved_addresses(id) | Shipping address (for physical products)                                    |
| `coupon_id`          | UUID                  | NULLABLE, REFERENCES coupons(id)     | Coupon applied to order                                                     |
| `discount_amount`    | NUMERIC(12,2)         | DEFAULT 0.00                         | Discount amount from coupon                                                 |
| `tracking_number`    | VARCHAR(100)          | NULLABLE                             | Shipping tracking number                                                    |
| `paid_at`            | TIMESTAMPTZ           | NULLABLE                             | Time order was paid                                                         |
| `accepted_at`        | TIMESTAMPTZ           | NULLABLE                             | Time merchant accepted order                                                |
| `shipped_at`         | TIMESTAMPTZ           | NULLABLE                             | Time order was shipped                                                      |
| `delivered_at`       | TIMESTAMPTZ           | NULLABLE                             | Time order was delivered                                                    |
| `completed_at`       | TIMESTAMPTZ           | NULLABLE                             | Time order was completed                                                    |
| `cancelled_at`       | TIMESTAMPTZ           | NULLABLE                             | Time order was cancelled                                                    |
| `cancelled_by`       | UUID                  | NULLABLE, REFERENCES profiles(id)    | User who cancelled the order                                                |
| `cancellation_reason`| TEXT                  | NULLABLE                             | Reason for cancellation                                                     |
| `refunded_at`        | TIMESTAMPTZ           | NULLABLE                             | Time order was refunded                                                     |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Order creation time                                                         |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last order update time                                                      |

**Indexes:**
- `idx_orders_user_id` (user_id)
- `idx_orders_merchant_id` (merchant_id)
- `idx_orders_product_id` (product_id)
- `idx_orders_status` (status)
- `idx_orders_created_at` (created_at)

**Triggers:**
- `update_orders_updated_at`: Updates `updated_at` on every change.
- `decrement_product_stock`: Decrements product stock when order is accepted (physical products only).

---

#### Table: coupons
Stores marketplace and bill payment coupons.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Coupon ID                                                                   |
| `code`               | VARCHAR(50)           | UNIQUE, NOT NULL                     | Unique coupon code                                                          |
| `type`               | VARCHAR(20)           | NOT NULL                             | Coupon type: marketplace, bill_payment, referral                            |
| `discount_type`      | VARCHAR(20)           | NOT NULL                             | Discount type: percentage, fixed_amount                                     |
| `discount_value`     | NUMERIC(12,2)         | NOT NULL                             | Discount value                                                              |
| `min_order_amount`   | NUMERIC(12,2)         | NULLABLE                             | Minimum order amount to use coupon                                          |
| `max_discount_amount`| NUMERIC(12,2)         | NULLABLE                             | Maximum discount amount (for percentage coupons)                            |
| `usage_limit`        | INTEGER               | NULLABLE                             | Maximum number of times coupon can be used overall                          |
| `usage_limit_per_user` | INTEGER             | NULLABLE                             | Maximum number of times coupon can be used per user                         |
| `used_count`         | INTEGER               | DEFAULT 0                            | Number of times coupon has been used                                        |
| `is_active`          | BOOLEAN               | DEFAULT TRUE                         | Whether coupon is active                                                    |
| `valid_from`         | TIMESTAMPTZ           | NULLABLE                             | Coupon validity start time                                                  |
| `valid_until`        | TIMESTAMPTZ           | NULLABLE                             | Coupon validity end time                                                    |
| `merchant_id`        | UUID                  | NULLABLE, REFERENCES merchants(id)   | Merchant‑specific coupon (NULL for platform‑wide coupons)                   |
| `created_by`         | UUID                  | NULLABLE, REFERENCES profiles(id)    | Admin who created the coupon                                                |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Coupon creation time                                                        |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last coupon update time                                                     |

**Indexes:**
- `idx_coupons_code` (code)
- `idx_coupons_type` (type)
- `idx_coupons_is_active` (is_active)
- `idx_coupons_merchant_id` (merchant_id)

**Triggers:**
- `update_coupons_updated_at`: Updates `updated_at` on every change.

---

#### Table: coupon_usages
Tracks coupon usage per user.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Usage ID                                                                    |
| `coupon_id`          | UUID                  | NOT NULL, REFERENCES coupons(id) ON DELETE CASCADE | Coupon used                                                                 |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who used the coupon                                                    |
| `order_id`           | UUID                  | NULLABLE, REFERENCES orders(id)      | Order where coupon was used                                                 |
| `amount_saved`       | NUMERIC(12,2)         | NOT NULL                             | Amount saved with coupon                                                    |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Usage time                                                                  |

**Indexes:**
- `idx_coupon_usages_coupon_id` (coupon_id)
- `idx_coupon_usages_user_id` (user_id)
- `idx_coupon_usages_order_id` (order_id)

---

#### Table: referrals
Tracks user referrals.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Referral ID                                                                 |
| `referrer_id`        | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who made the referral                                                  |
| `referred_id`        | UUID                  | UNIQUE, NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who was referred                                                       |
| `coupon_id`          | UUID                  | NULLABLE, REFERENCES coupons(id)     | Referral reward coupon (generated when referral is eligible)                |
| `status`             | VARCHAR(20)           | DEFAULT 'pending'                    | Status: pending, completed, cancelled                                       |
| `completed_at`       | TIMESTAMPTZ           | NULLABLE                             | Time referral was completed (e.g., referred user makes first purchase)       |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Referral creation time                                                      |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last referral update time                                                   |

**Indexes:**
- `idx_referrals_referrer_id` (referrer_id)
- `idx_referrals_referred_id` (referred_id)
- `idx_referrals_status` (status)

**Triggers:**
- `update_referrals_updated_at`: Updates `updated_at` on every change.

---

#### Table: product_reviews
Stores product reviews.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Review ID                                                                   |
| `product_id`         | UUID                  | NOT NULL, REFERENCES products(id) ON DELETE CASCADE | Product being reviewed                                                      |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User writing the review                                                     |
| `order_id`           | UUID                  | NOT NULL, REFERENCES orders(id)      | Verified purchase order                                                     |
| `rating`             | INTEGER               | NOT NULL, CHECK (rating BETWEEN 1 AND 5) | Star rating (1‑5)                                                          |
| `comment`            | TEXT                  | NULLABLE                             | Written review                                                              |
| `images`             | JSONB                 | DEFAULT '[]'::jsonb                  | Review images (Supabase Storage)                                            |
| `is_verified`        | BOOLEAN               | DEFAULT TRUE                         | Whether review is from verified purchase (always true)                      |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Review creation time                                                        |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last review update time                                                     |

**Constraints:**
- `UNIQUE(product_id, user_id)`: One review per product per user.

**Indexes:**
- `idx_product_reviews_product_id` (product_id)
- `idx_product_reviews_user_id` (user_id)
- `idx_product_reviews_order_id` (order_id)
- `idx_product_reviews_rating` (rating)

**Triggers:**
- `update_product_reviews_updated_at`: Updates `updated_at` on every change.
- `update_product_rating`: Updates `products.rating` and `products.total_reviews` when review is added/updated/deleted.

---

#### Table: wishlist_items
Stores user wishlist items.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Wishlist item ID                                                            |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who owns the wishlist item                                             |
| `product_id`         | UUID                  | NOT NULL, REFERENCES products(id) ON DELETE CASCADE | Product in wishlist                                                         |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Item added time                                                             |

**Constraints:**
- `UNIQUE(user_id, product_id)`: No duplicate wishlist items per user.

**Indexes:**
- `idx_wishlist_items_user_id` (user_id)
- `idx_wishlist_items_product_id` (product_id)

---

#### Table: followed_merchants
Stores merchants followed by users.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Follow record ID                                                            |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User following the merchant                                                 |
| `merchant_id`        | UUID                  | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant being followed                                                     |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Follow time                                                                 |

**Constraints:**
- `UNIQUE(user_id, merchant_id)`: No duplicate follows per user‑merchant pair.

**Indexes:**
- `idx_followed_merchants_user_id` (user_id)
- `idx_followed_merchants_merchant_id` (merchant_id)

---

#### Table: conversations
Stores chat conversations (1‑on‑1 or group).

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Conversation ID                                                             |
| `type`               | VARCHAR(20)           | NOT NULL, DEFAULT 'direct'           | Conversation type: direct, group                                            |
| `name`               | VARCHAR(100)          | NULLABLE                             | Group name (NULL for direct conversations)                                  |
| `avatar_url`         | TEXT                  | NULLABLE                             | Group avatar URL (NULL for direct conversations)                            |
| `created_by`         | UUID                  | NOT NULL, REFERENCES profiles(id)    | User who created the conversation                                           |
| `last_message_at`    | TIMESTAMPTZ           | NULLABLE                             | Time of last message in conversation                                        |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Conversation creation time                                                  |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last conversation update time                                               |

**Indexes:**
- `idx_conversations_type` (type)
- `idx_conversations_last_message_at` (last_message_at)

**Triggers:**
- `update_conversations_updated_at`: Updates `updated_at` on every change.

---

#### Table: conversation_participants
Stores participants in conversations.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Participant ID                                                              |
| `conversation_id`    | UUID                  | NOT NULL, REFERENCES conversations(id) ON DELETE CASCADE | Conversation                                                                |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | Participant user                                                            |
| `is_admin`           | BOOLEAN               | DEFAULT FALSE                        | Whether user is group admin (only for group conversations)                  |
| `pinned_at`          | TIMESTAMPTZ           | NULLABLE                             | Time conversation was pinned by user                                        |
| `archived_at`        | TIMESTAMPTZ           | NULLABLE                             | Time conversation was archived by user                                      |
| `last_read_at`       | TIMESTAMPTZ           | NULLABLE                             | Time user last read messages in conversation                                |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Participant added time                                                      |

**Constraints:**
- `UNIQUE(conversation_id, user_id)`: No duplicate participants per conversation.

**Indexes:**
- `idx_conversation_participants_conversation_id` (conversation_id)
- `idx_conversation_participants_user_id` (user_id)

---

#### Table: messages
Stores chat messages.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Message ID                                                                  |
| `conversation_id`    | UUID                  | NOT NULL, REFERENCES conversations(id) ON DELETE CASCADE | Conversation the message belongs to                                         |
| `sender_id`          | UUID                  | NOT NULL, REFERENCES profiles(id)    | User who sent the message                                                   |
| `type`               | VARCHAR(20)           | NOT NULL, DEFAULT 'text'             | Message type: text, image, video, file, voice_note                          |
| `content`            | TEXT                  | NULLABLE                             | Text content (or media URL for media messages)                              |
| `media_metadata`     | JSONB                 | DEFAULT '{}'::jsonb                  | Media metadata (e.g., file size, duration for voice notes, thumbnails)      |
| `reply_to_message_id`| UUID                  | NULLABLE, REFERENCES messages(id)    | Message this is replying to                                                 |
| `is_deleted`         | BOOLEAN               | DEFAULT FALSE                        | Whether message was deleted                                                 |
| `deleted_at`         | TIMESTAMPTZ           | NULLABLE                             | Time message was deleted                                                    |
| `deleted_by`         | UUID                  | NULLABLE, REFERENCES profiles(id)    | User who deleted the message                                                |
| `is_deleted_for_everyone` | BOOLEAN         | DEFAULT FALSE                        | Whether message was deleted for everyone                                    |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Message sent time                                                           |

**Indexes:**
- `idx_messages_conversation_id` (conversation_id)
- `idx_messages_sender_id` (sender_id)
- `idx_messages_created_at` (created_at)

---

#### Table: message_reactions
Stores reactions to messages.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Reaction ID                                                                 |
| `message_id`         | UUID                  | NOT NULL, REFERENCES messages(id) ON DELETE CASCADE | Message being reacted to                                                    |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User reacting                                                               |
| `reaction`           | VARCHAR(20)           | NOT NULL                             | Reaction emoji (e.g., '👍', '❤️')                                          |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Reaction time                                                               |

**Constraints:**
- `UNIQUE(message_id, user_id)`: One reaction per message per user.

**Indexes:**
- `idx_message_reactions_message_id` (message_id)
- `idx_message_reactions_user_id` (user_id)

---

#### Table: message_read_receipts
Stores message read receipts.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Receipt ID                                                                  |
| `message_id`         | UUID                  | NOT NULL, REFERENCES messages(id) ON DELETE CASCADE | Message                                                                     |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who read the message                                                   |
| `read_at`            | TIMESTAMPTZ           | DEFAULT NOW()                        | Time message was read                                                       |

**Constraints:**
- `UNIQUE(message_id, user_id)`: One receipt per message per user.

**Indexes:**
- `idx_message_read_receipts_message_id` (message_id)
- `idx_message_read_receipts_user_id` (user_id)

---

#### Table: typing_indicators
Stores realtime typing indicators (temporary data, cleaned up periodically).

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Indicator ID                                                                |
| `conversation_id`    | UUID                  | NOT NULL, REFERENCES conversations(id) ON DELETE CASCADE | Conversation                                                                |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User typing                                                                 |
| `is_typing`          | BOOLEAN               | DEFAULT TRUE                         | Whether user is typing                                                      |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last update time                                                            |

**Constraints:**
- `UNIQUE(conversation_id, user_id)`: One indicator per user per conversation.

**Indexes:**
- `idx_typing_indicators_conversation_id` (conversation_id)
- `idx_typing_indicators_user_id` (user_id)

---

#### Table: status_updates
Stores user status updates (expire after 24 hours).

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Status ID                                                                   |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who posted the status                                                  |
| `type`               | VARCHAR(20)           | NOT NULL, DEFAULT 'text'             | Status type: text, image, video                                             |
| `content`            | TEXT                  | NULLABLE                             | Text content or media URL                                                   |
| `caption`            | TEXT                  | NULLABLE                             | Caption for media statuses                                                  |
| `background_color`   | VARCHAR(20)           | NULLABLE                             | Background color for text statuses                                          |
| `expires_at`         | TIMESTAMPTZ           | NOT NULL                             | Time status expires (24 hours after creation)                               |
| `is_expired`         | BOOLEAN               | DEFAULT FALSE                        | Whether status has expired (server‑managed)                                 |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Status creation time                                                        |

**Indexes:**
- `idx_status_updates_user_id` (user_id)
- `idx_status_updates_expires_at` (expires_at)
- `idx_status_updates_is_expired` (is_expired)

---

#### Table: status_views
Tracks who viewed a status update.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | View ID                                                                     |
| `status_id`          | UUID                  | NOT NULL, REFERENCES status_updates(id) ON DELETE CASCADE | Status update                                                               |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User who viewed the status                                                  |
| `viewed_at`          | TIMESTAMPTZ           | DEFAULT NOW()                        | View time                                                                   |

**Constraints:**
- `UNIQUE(status_id, user_id)`: One view per user per status.

**Indexes:**
- `idx_status_views_status_id` (status_id)
- `idx_status_views_user_id` (user_id)

---

#### Table: status_reactions
Stores reactions to status updates.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Reaction ID                                                                 |
| `status_id`          | UUID                  | NOT NULL, REFERENCES status_updates(id) ON DELETE CASCADE | Status update                                                               |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User reacting                                                               |
| `reaction`           | VARCHAR(20)           | NOT NULL                             | Reaction emoji                                                              |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Reaction time                                                               |

**Indexes:**
- `idx_status_reactions_status_id` (status_id)
- `idx_status_reactions_user_id` (user_id)

---

#### Table: bill_payments
Stores bill payment transactions.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Bill payment ID                                                             |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User making the payment                                                     |
| `service_type`       | VARCHAR(50)           | NOT NULL                             | Service type: airtime, data, electricity, cable_tv, water, betting          |
| `provider`           | VARCHAR(50)           | NOT NULL                             | Service provider (from VTpass)                                              |
| `customer_id`        | VARCHAR(100)          | NOT NULL                             | Customer ID (phone number for airtime/data, meter number for electricity, etc.) |
| `amount`             | NUMERIC(12,2)         | NOT NULL                             | Payment amount                                                              |
| `reference`          | VARCHAR(100)          | UNIQUE, NOT NULL                     | Unique payment reference                                                    |
| `vtpass_reference`   | VARCHAR(100)          | NULLABLE                             | VTpass transaction reference                                                |
| `status`             | VARCHAR(20)           | DEFAULT 'pending'                    | Status: pending, processing, completed, failed                              |
| `coupon_id`          | UUID                  | NULLABLE, REFERENCES coupons(id)     | Coupon applied to payment                                                   |
| `discount_amount`    | NUMERIC(12,2)         | DEFAULT 0.00                         | Discount from coupon                                                        |
| `metadata`           | JSONB                 | DEFAULT '{}'::jsonb                  | Additional payment metadata                                                 |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Payment creation time                                                       |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last payment update time                                                    |

**Indexes:**
- `idx_bill_payments_user_id` (user_id)
- `idx_bill_payments_service_type` (service_type)
- `idx_bill_payments_status` (status)
- `idx_bill_payments_reference` (reference)

**Triggers:**
- `update_bill_payments_updated_at`: Updates `updated_at` on every change.

---

#### Table: notifications
Stores in‑app notifications.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Notification ID                                                             |
| `user_id`            | UUID                  | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User receiving the notification                                             |
| `type`               | VARCHAR(50)           | NOT NULL                             | Notification type: new_message, order_update, wallet_update, merchant_update, dispute_update, announcement |
| `title`              | VARCHAR(100)          | NOT NULL                             | Notification title                                                          |
| `body`               | TEXT                  | NOT NULL                             | Notification body                                                           |
| `data`               | JSONB                 | DEFAULT '{}'::jsonb                  | Additional notification data (e.g., deep link URLs, IDs)                    |
| `is_read`            | BOOLEAN               | DEFAULT FALSE                        | Whether notification has been read                                          |
| `read_at`            | TIMESTAMPTZ           | NULLABLE                             | Time notification was read                                                  |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Notification creation time                                                  |

**Indexes:**
- `idx_notifications_user_id` (user_id)
- `idx_notifications_is_read` (is_read)
- `idx_notifications_created_at` (created_at)

---

#### Table: disputes
Stores order disputes.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Dispute ID                                                                  |
| `order_id`           | UUID                  | NOT NULL, REFERENCES orders(id) ON DELETE CASCADE | Order in dispute                                                            |
| `opened_by`          | UUID                  | NOT NULL, REFERENCES profiles(id)    | User who opened the dispute                                                 |
| `reason`             | TEXT                  | NOT NULL                             | Reason for dispute                                                          |
| `status`             | VARCHAR(20)           | DEFAULT 'open'                       | Status: open, under_review, resolved, closed                                |
| `resolution`         | VARCHAR(20)           | NULLABLE                             | Resolution: refund_customer, refund_merchant, partial_refund                |
| `resolution_notes`   | TEXT                  | NULLABLE                             | Admin resolution notes                                                      |
| `resolved_at`        | TIMESTAMPTZ           | NULLABLE                             | Time dispute was resolved                                                   |
| `resolved_by`        | UUID                  | NULLABLE, REFERENCES profiles(id)    | Admin who resolved the dispute                                              |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Dispute creation time                                                       |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last dispute update time                                                    |

**Indexes:**
- `idx_disputes_order_id` (order_id)
- `idx_disputes_opened_by` (opened_by)
- `idx_disputes_status` (status)

**Triggers:**
- `update_disputes_updated_at`: Updates `updated_at` on every change.

---

#### Table: dispute_messages
Stores messages in dispute threads.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Message ID                                                                  |
| `dispute_id`         | UUID                  | NOT NULL, REFERENCES disputes(id) ON DELETE CASCADE | Dispute                                                                     |
| `sender_id`          | UUID                  | NOT NULL, REFERENCES profiles(id)    | User sending the message                                                    |
| `content`            | TEXT                  | NOT NULL                             | Message content                                                             |
| `attachments`        | JSONB                 | DEFAULT '[]'::jsonb                  | Attachment URLs (Supabase Storage)                                          |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Message creation time                                                       |

**Indexes:**
- `idx_dispute_messages_dispute_id` (dispute_id)
- `idx_dispute_messages_sender_id` (sender_id)

---

#### Table: system_announcements
Stores platform‑wide announcements.

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, DEFAULT gen_random_uuid() | Announcement ID                                                             |
| `title`              | VARCHAR(100)          | NOT NULL                             | Announcement title                                                          |
| `body`               | TEXT                  | NOT NULL                             | Announcement body                                                           |
| `image_url`          | TEXT                  | NULLABLE                             | Announcement image URL                                                      |
| `priority`           | VARCHAR(20)           | DEFAULT 'normal'                     | Priority: low, normal, high                                                 |
| `target_audience`    | VARCHAR(20)           | DEFAULT 'all'                        | Target audience: all, customers, merchants                                  |
| `start_at`           | TIMESTAMPTZ           | NULLABLE                             | Announcement start time                                                     |
| `end_at`             | TIMESTAMPTZ           | NULLABLE                             | Announcement end time                                                       |
| `is_active`          | BOOLEAN               | DEFAULT TRUE                         | Whether announcement is active                                              |
| `created_by`         | UUID                  | NOT NULL, REFERENCES profiles(id)    | Admin who created the announcement                                          |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Announcement creation time                                                  |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last announcement update time                                               |

**Indexes:**
- `idx_system_announcements_is_active` (is_active)
- `idx_system_announcements_priority` (priority)
- `idx_system_announcements_target_audience` (target_audience)
- `idx_system_announcements_start_at` (start_at)
- `idx_system_announcements_end_at` (end_at)

**Triggers:**
- `update_system_announcements_updated_at`: Updates `updated_at` on every change.

---

#### Table: admin_users
Stores admin users (separate from regular users for security).

| Column               | Type                  | Constraints                          | Description                                                                 |
|----------------------|-----------------------|--------------------------------------|-----------------------------------------------------------------------------|
| `id`                 | UUID                  | PRIMARY KEY, REFERENCES auth.users(id) | Admin ID (matches Supabase Auth ID)                                        |
| `full_name`          | VARCHAR(100)          | NOT NULL                             | Admin full name                                                             |
| `role`               | VARCHAR(20)           | DEFAULT 'admin'                      | Admin role: admin, super_admin                                              |
| `is_active`          | BOOLEAN               | DEFAULT TRUE                         | Whether admin is active                                                     |
| `created_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Admin creation time                                                         |
| `updated_at`         | TIMESTAMPTZ           | DEFAULT NOW()                        | Last admin update time                                                      |

**Triggers:**
- `update_admin_users_updated_at`: Updates `updated_at` on every change.

---

### 2.3 Helper Functions &amp; Triggers (SQL)
Create these in Supabase SQL Editor.

---

#### Function: update_updated_at_column
Updates the `updated_at` column to the current timestamp.
```sql
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
```

---

#### Trigger: Generic updated_at trigger
Apply to all tables with `updated_at`:
```sql
-- Example for profiles table (repeat for all other tables)
CREATE TRIGGER update_profiles_updated_at
BEFORE UPDATE ON profiles
FOR EACH ROW
EXECUTE FUNCTION update_updated_at_column();
```

---

#### Function: handle_new_user
Creates a `profiles` record when a new user signs up.
```sql
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, username, full_name, phone_number)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'username', NEW.email),
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
    NEW.phone
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
AFTER INSERT ON auth.users
FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
```

---

#### Function: sync_profile_is_merchant
Updates `profiles.is_merchant` when merchant status changes.
```sql
CREATE OR REPLACE FUNCTION sync_profile_is_merchant()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE public.profiles
  SET is_merchant = (NEW.status = 'approved')
  WHERE id = NEW.id;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER sync_profile_is_merchant_trigger
AFTER INSERT OR UPDATE OF status ON public.merchants
FOR EACH ROW EXECUTE FUNCTION sync_profile_is_merchant();
```

---

#### Function: update_product_rating
Updates `products.rating` and `total_reviews` when reviews change.
```sql
CREATE OR REPLACE FUNCTION update_product_rating()
RETURNS TRIGGER AS $$
BEGIN
  UPDATE public.products
  SET 
    rating = (
      SELECT COALESCE(AVG(rating), 0.00)
      FROM public.product_reviews
      WHERE product_id = COALESCE(NEW.product_id, OLD.product_id)
    ),
    total_reviews = (
      SELECT COUNT(*)
      FROM public.product_reviews
      WHERE product_id = COALESCE(NEW.product_id, OLD.product_id)
    )
  WHERE id = COALESCE(NEW.product_id, OLD.product_id);
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER update_product_rating_trigger
AFTER INSERT OR UPDATE OR DELETE ON public.product_reviews
FOR EACH ROW EXECUTE FUNCTION update_product_rating();
```

---

#### Function: ensure_single_default_address
Ensures only one default address per user.
```sql
CREATE OR REPLACE FUNCTION ensure_single_default_address()
RETURNS TRIGGER AS $$
BEGIN
  IF NEW.is_default = TRUE THEN
    UPDATE public.saved_addresses
    SET is_default = FALSE
    WHERE user_id = NEW.user_id AND id != NEW.id;
  END IF;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER ensure_single_default_address_trigger
BEFORE INSERT OR UPDATE OF is_default ON public.saved_addresses
FOR EACH ROW EXECUTE FUNCTION ensure_single_default_address();
```

---

#### Function: expire_status_updates
Marks status updates as expired after 24 hours (run periodically via pg_cron).
```sql
CREATE OR REPLACE FUNCTION expire_status_updates()
RETURNS VOID AS $$
BEGIN
  UPDATE public.status_updates
  SET is_expired = TRUE
  WHERE expires_at &lt;= NOW() AND is_expired = FALSE;
END;
$$ LANGUAGE plpgsql;

-- Schedule with pg_cron (runs every hour)
CREATE EXTENSION IF NOT EXISTS pg_cron;
SELECT cron.schedule('expire-status-updates', '0 * * * *', 'SELECT expire_status_updates();');
```

---

## 3. Row‑Level Security (RLS) Policies
Enable RLS on all public tables.

---

### 3.1 RLS for `profiles`
```sql
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;

-- Users can view any profile
CREATE POLICY "Profiles are viewable by everyone"
ON profiles FOR SELECT
USING (true);

-- Users can update their own profile
CREATE POLICY "Users can update their own profile"
ON profiles FOR UPDATE
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Users can't insert or delete profiles (handled by trigger)
CREATE POLICY "Users can't insert profiles directly"
ON profiles FOR INSERT
WITH CHECK (false);

CREATE POLICY "Users can't delete profiles"
ON profiles FOR DELETE
USING (false);
```

---

### 3.2 RLS for `merchants`
```sql
ALTER TABLE merchants ENABLE ROW LEVEL SECURITY;

-- Everyone can view approved merchants
CREATE POLICY "Approved merchants are viewable by everyone"
ON merchants FOR SELECT
USING (status = 'approved' OR auth.uid() = id);

-- Merchants can update their own record
CREATE POLICY "Merchants can update their own record"
ON merchants FOR UPDATE
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);

-- Users can create merchant record for themselves
CREATE POLICY "Users can create their own merchant record"
ON merchants FOR INSERT
WITH CHECK (auth.uid() = id);

-- No deletion
CREATE POLICY "No one can delete merchants"
ON merchants FOR DELETE
USING (false);
```

---

### 3.3 RLS for `categories`
```sql
ALTER TABLE categories ENABLE ROW LEVEL SECURITY;

-- Everyone can view active categories
CREATE POLICY "Active categories are viewable by everyone"
ON categories FOR SELECT
USING (is_active = true);

-- Only admins can modify categories (requires service role)
CREATE POLICY "Only admins can modify categories"
ON categories FOR ALL
USING (false);
```

---

### 3.4 RLS for `products`
```sql
ALTER TABLE products ENABLE ROW LEVEL SECURITY;

-- Everyone can view active products from approved merchants
CREATE POLICY "Active products from approved merchants are viewable"
ON products FOR SELECT
USING (
  is_active = true AND
  EXISTS (
    SELECT 1 FROM merchants
    WHERE merchants.id = products.merchant_id AND merchants.status = 'approved'
  )
);

-- Merchants can modify their own products
CREATE POLICY "Merchants can modify their own products"
ON products FOR ALL
USING (auth.uid() = merchant_id)
WITH CHECK (auth.uid() = merchant_id);
```

---

### 3.5 RLS for `saved_addresses`
```sql
ALTER TABLE saved_addresses ENABLE ROW LEVEL SECURITY;

-- Users can view/modify their own addresses
CREATE POLICY "Users can manage their own addresses"
ON saved_addresses FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.6 RLS for `wallet_transactions`
```sql
ALTER TABLE wallet_transactions ENABLE ROW LEVEL SECURITY;

-- Users can view their own wallet transactions
CREATE POLICY "Users can view their own wallet transactions"
ON wallet_transactions FOR SELECT
USING (auth.uid() = user_id);

-- No direct modification (use edge functions)
CREATE POLICY "No direct modification of wallet transactions"
ON wallet_transactions FOR ALL
USING (false);
```

---

### 3.7 RLS for `merchant_balance_transactions`
```sql
ALTER TABLE merchant_balance_transactions ENABLE ROW LEVEL SECURITY;

-- Merchants can view their own balance transactions
CREATE POLICY "Merchants can view their own balance transactions"
ON merchant_balance_transactions FOR SELECT
USING (EXISTS (
  SELECT 1 FROM merchants WHERE merchants.id = merchant_balance_transactions.merchant_id AND merchants.id = auth.uid()
));

-- No direct modification
CREATE POLICY "No direct modification of merchant balance transactions"
ON merchant_balance_transactions FOR ALL
USING (false);
```

---

### 3.8 RLS for `withdrawal_requests`
```sql
ALTER TABLE withdrawal_requests ENABLE ROW LEVEL SECURITY;

-- Merchants can view/create their own withdrawal requests
CREATE POLICY "Merchants can manage their own withdrawal requests"
ON withdrawal_requests FOR SELECT
USING (EXISTS (
  SELECT 1 FROM merchants WHERE merchants.id = withdrawal_requests.merchant_id AND merchants.id = auth.uid()
));

CREATE POLICY "Merchants can create withdrawal requests"
ON withdrawal_requests FOR INSERT
WITH CHECK (EXISTS (
  SELECT 1 FROM merchants WHERE merchants.id = withdrawal_requests.merchant_id AND merchants.id = auth.uid()
));

-- No update/delete (use edge functions)
CREATE POLICY "No direct update/delete of withdrawal requests"
ON withdrawal_requests FOR UPDATE
USING (false);

CREATE POLICY "No deletion of withdrawal requests"
ON withdrawal_requests FOR DELETE
USING (false);
```

---

### 3.9 RLS for `orders`
```sql
ALTER TABLE orders ENABLE ROW LEVEL SECURITY;

-- Customers can view their own orders
CREATE POLICY "Customers can view their own orders"
ON orders FOR SELECT
USING (auth.uid() = user_id);

-- Merchants can view orders for their store
CREATE POLICY "Merchants can view their store's orders"
ON orders FOR SELECT
USING (auth.uid() = merchant_id);

-- Customers can create orders
CREATE POLICY "Customers can create orders"
ON orders FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- Customers and merchants can update their orders (with restrictions)
CREATE POLICY "Customers can update their orders"
ON orders FOR UPDATE
USING (auth.uid() = user_id);

CREATE POLICY "Merchants can update their store's orders"
ON orders FOR UPDATE
USING (auth.uid() = merchant_id);

-- No deletion
CREATE POLICY "No deletion of orders"
ON orders FOR DELETE
USING (false);
```

---

### 3.10 RLS for `coupons`
```sql
ALTER TABLE coupons ENABLE ROW LEVEL SECURITY;

-- Everyone can view active coupons
CREATE POLICY "Active coupons are viewable by everyone"
ON coupons FOR SELECT
USING (is_active = true);

-- No modification by regular users (use edge functions/admin)
CREATE POLICY "No modification of coupons by regular users"
ON coupons FOR ALL
USING (false);
```

---

### 3.11 RLS for `coupon_usages`
```sql
ALTER TABLE coupon_usages ENABLE ROW LEVEL SECURITY;

-- Users can view their own coupon usages
CREATE POLICY "Users can view their own coupon usages"
ON coupon_usages FOR SELECT
USING (auth.uid() = user_id);

-- No direct modification (use edge functions)
CREATE POLICY "No direct modification of coupon usages"
ON coupon_usages FOR ALL
USING (false);
```

---

### 3.12 RLS for `referrals`
```sql
ALTER TABLE referrals ENABLE ROW LEVEL SECURITY;

-- Users can view their own referrals
CREATE POLICY "Users can view their own referrals"
ON referrals FOR SELECT
USING (auth.uid() = referrer_id OR auth.uid() = referred_id);

-- Users can create referrals (when referring someone)
CREATE POLICY "Users can create referrals"
ON referrals FOR INSERT
WITH CHECK (auth.uid() = referrer_id);

-- No modification (use edge functions)
CREATE POLICY "No modification of referrals"
ON referrals FOR ALL
USING (false);
```

---

### 3.13 RLS for `product_reviews`
```sql
ALTER TABLE product_reviews ENABLE ROW LEVEL SECURITY;

-- Everyone can view reviews
CREATE POLICY "Product reviews are viewable by everyone"
ON product_reviews FOR SELECT
USING (true);

-- Users can create/update/delete their own reviews
CREATE POLICY "Users can manage their own reviews"
ON product_reviews FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.14 RLS for `wishlist_items`
```sql
ALTER TABLE wishlist_items ENABLE ROW LEVEL SECURITY;

-- Users can manage their own wishlist
CREATE POLICY "Users can manage their own wishlist"
ON wishlist_items FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.15 RLS for `followed_merchants`
```sql
ALTER TABLE followed_merchants ENABLE ROW LEVEL SECURITY;

-- Users can manage their followed merchants
CREATE POLICY "Users can manage their followed merchants"
ON followed_merchants FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.16 RLS for `conversations`
```sql
ALTER TABLE conversations ENABLE ROW LEVEL SECURITY;

-- Users can view conversations they're part of
CREATE POLICY "Users can view conversations they're part of"
ON conversations FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM conversation_participants
    WHERE conversation_participants.conversation_id = conversations.id
    AND conversation_participants.user_id = auth.uid()
  )
);

-- Users can create conversations
CREATE POLICY "Users can create conversations"
ON conversations FOR INSERT
WITH CHECK (auth.uid() = created_by);

-- Users can update conversations they're admin of (groups)
CREATE POLICY "Users can update conversations they admin"
ON conversations FOR UPDATE
USING (
  type = 'direct' OR
  EXISTS (
    SELECT 1 FROM conversation_participants
    WHERE conversation_participants.conversation_id = conversations.id
    AND conversation_participants.user_id = auth.uid()
    AND conversation_participants.is_admin = true
  )
);

-- No deletion
CREATE POLICY "No deletion of conversations"
ON conversations FOR DELETE
USING (false);
```

---

### 3.17 RLS for `conversation_participants`
```sql
ALTER TABLE conversation_participants ENABLE ROW LEVEL SECURITY;

-- Users can view participants in their conversations
CREATE POLICY "Users can view participants in their conversations"
ON conversation_participants FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM conversation_participants AS cp
    WHERE cp.conversation_id = conversation_participants.conversation_id
    AND cp.user_id = auth.uid()
  )
);

-- Users can add participants (with restrictions)
CREATE POLICY "Users can manage participants in their conversations"
ON conversation_participants FOR ALL
USING (
  -- For group admin actions
  EXISTS (
    SELECT 1 FROM conversation_participants AS cp
    JOIN conversations AS c ON c.id = cp.conversation_id
    WHERE cp.conversation_id = conversation_participants.conversation_id
    AND cp.user_id = auth.uid()
    AND cp.is_admin = true
  )
  -- For joining/leaving direct conversations
  OR auth.uid() = conversation_participants.user_id
);
```

---

### 3.18 RLS for `messages`
```sql
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- Users can view messages in their conversations
CREATE POLICY "Users can view messages in their conversations"
ON messages FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM conversation_participants
    WHERE conversation_participants.conversation_id = messages.conversation_id
    AND conversation_participants.user_id = auth.uid()
  )
);

-- Users can create messages in their conversations
CREATE POLICY "Users can create messages"
ON messages FOR INSERT
WITH CHECK (
  auth.uid() = sender_id AND
  EXISTS (
    SELECT 1 FROM conversation_participants
    WHERE conversation_participants.conversation_id = messages.conversation_id
    AND conversation_participants.user_id = auth.uid()
  )
);

-- Users can update/delete their own messages
CREATE POLICY "Users can manage their own messages"
ON messages FOR UPDATE
USING (auth.uid() = sender_id)
WITH CHECK (auth.uid() = sender_id);

CREATE POLICY "Users can delete their own messages"
ON messages FOR DELETE
USING (auth.uid() = sender_id);
```

---

### 3.19 RLS for `message_reactions`
```sql
ALTER TABLE message_reactions ENABLE ROW LEVEL SECURITY;

-- Users can view reactions in their conversations
CREATE POLICY "Users can view message reactions"
ON message_reactions FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM conversation_participants
    JOIN messages ON messages.conversation_id = conversation_participants.conversation_id
    WHERE messages.id = message_reactions.message_id
    AND conversation_participants.user_id = auth.uid()
  )
);

-- Users can manage their own reactions
CREATE POLICY "Users can manage their own reactions"
ON message_reactions FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.20 RLS for `message_read_receipts`
```sql
ALTER TABLE message_read_receipts ENABLE ROW LEVEL SECURITY;

-- Users can view read receipts in their conversations
CREATE POLICY "Users can view message read receipts"
ON message_read_receipts FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM conversation_participants
    JOIN messages ON messages.conversation_id = conversation_participants.conversation_id
    WHERE messages.id = message_read_receipts.message_id
    AND conversation_participants.user_id = auth.uid()
  )
);

-- Users can create read receipts for their own reads
CREATE POLICY "Users can create read receipts"
ON message_read_receipts FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- No update/delete
CREATE POLICY "No update/delete of read receipts"
ON message_read_receipts FOR ALL
USING (false);
```

---

### 3.21 RLS for `typing_indicators`
```sql
ALTER TABLE typing_indicators ENABLE ROW LEVEL SECURITY;

-- Users can view typing indicators in their conversations
CREATE POLICY "Users can view typing indicators"
ON typing_indicators FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM conversation_participants
    WHERE conversation_participants.conversation_id = typing_indicators.conversation_id
    AND conversation_participants.user_id = auth.uid()
  )
);

-- Users can manage their own typing indicators
CREATE POLICY "Users can manage their own typing indicators"
ON typing_indicators FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.22 RLS for `status_updates`
```sql
ALTER TABLE status_updates ENABLE ROW LEVEL SECURITY;

-- Users can view non‑expired status updates from anyone
CREATE POLICY "Users can view non‑expired status updates"
ON status_updates FOR SELECT
USING (is_expired = false);

-- Users can create their own status updates
CREATE POLICY "Users can create their own status updates"
ON status_updates FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- No update/delete after creation (except server expiration)
CREATE POLICY "No update/delete of status updates"
ON status_updates FOR ALL
USING (false);
```

---

### 3.23 RLS for `status_views`
```sql
ALTER TABLE status_views ENABLE ROW LEVEL SECURITY;

-- Status owners can view who viewed their status
CREATE POLICY "Status owners can view status views"
ON status_views FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM status_updates
    WHERE status_updates.id = status_views.status_id
    AND status_updates.user_id = auth.uid()
  )
);

-- Users can create views for statuses they've seen
CREATE POLICY "Users can create status views"
ON status_views FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- No update/delete
CREATE POLICY "No update/delete of status views"
ON status_views FOR ALL
USING (false);
```

---

### 3.24 RLS for `status_reactions`
```sql
ALTER TABLE status_reactions ENABLE ROW LEVEL SECURITY;

-- Everyone can view status reactions
CREATE POLICY "Status reactions are viewable by everyone"
ON status_reactions FOR SELECT
USING (true);

-- Users can manage their own status reactions
CREATE POLICY "Users can manage their own status reactions"
ON status_reactions FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);
```

---

### 3.25 RLS for `bill_payments`
```sql
ALTER TABLE bill_payments ENABLE ROW LEVEL SECURITY;

-- Users can view their own bill payments
CREATE POLICY "Users can view their own bill payments"
ON bill_payments FOR SELECT
USING (auth.uid() = user_id);

-- Users can create bill payments
CREATE POLICY "Users can create bill payments"
ON bill_payments FOR INSERT
WITH CHECK (auth.uid() = user_id);

-- No update/delete (use edge functions)
CREATE POLICY "No update/delete of bill payments"
ON bill_payments FOR ALL
USING (false);
```

---

### 3.26 RLS for `notifications`
```sql
ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;

-- Users can view their own notifications
CREATE POLICY "Users can view their own notifications"
ON notifications FOR SELECT
USING (auth.uid() = user_id);

-- Users can update their own notifications (mark as read)
CREATE POLICY "Users can update their own notifications"
ON notifications FOR UPDATE
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- No insert/delete (use edge functions)
CREATE POLICY "No insert/delete of notifications"
ON notifications FOR ALL
USING (false);
```

---

### 3.27 RLS for `disputes`
```sql
ALTER TABLE disputes ENABLE ROW LEVEL SECURITY;

-- Users can view disputes they're part of
CREATE POLICY "Users can view disputes they're part of"
ON disputes FOR SELECT
USING (
  auth.uid() = opened_by OR
  EXISTS (
    SELECT 1 FROM orders
    WHERE orders.id = disputes.order_id
    AND (orders.user_id = auth.uid() OR orders.merchant_id = auth.uid())
  )
);

-- Users can create disputes for their orders
CREATE POLICY "Users can create disputes"
ON disputes FOR INSERT
WITH CHECK (
  auth.uid() = opened_by AND
  EXISTS (
    SELECT 1 FROM orders
    WHERE orders.id = disputes.order_id
    AND (orders.user_id = auth.uid() OR orders.merchant_id = auth.uid())
  )
);

-- Users can update disputes they're part of
CREATE POLICY "Users can update disputes they're part of"
ON disputes FOR UPDATE
USING (
  auth.uid() = opened_by OR
  EXISTS (
    SELECT 1 FROM orders
    WHERE orders.id = disputes.order_id
    AND (orders.user_id = auth.uid() OR orders.merchant_id = auth.uid())
  )
);

-- No deletion
CREATE POLICY "No deletion of disputes"
ON disputes FOR DELETE
USING (false);
```

---

### 3.28 RLS for `dispute_messages`
```sql
ALTER TABLE dispute_messages ENABLE ROW LEVEL SECURITY;

-- Users can view messages in disputes they're part of
CREATE POLICY "Users can view dispute messages"
ON dispute_messages FOR SELECT
USING (
  EXISTS (
    SELECT 1 FROM disputes
    JOIN orders ON orders.id = disputes.order_id
    WHERE disputes.id = dispute_messages.dispute_id
    AND (disputes.opened_by = auth.uid() OR orders.user_id = auth.uid() OR orders.merchant_id = auth.uid())
  )
);

-- Users can create messages in disputes they're part of
CREATE POLICY "Users can create dispute messages"
ON dispute_messages FOR INSERT
WITH CHECK (
  auth.uid() = sender_id AND
  EXISTS (
    SELECT 1 FROM disputes
    JOIN orders ON orders.id = disputes.order_id
    WHERE disputes.id = dispute_messages.dispute_id
    AND (disputes.opened_by = auth.uid() OR orders.user_id = auth.uid() OR orders.merchant_id = auth.uid())
  )
);

-- No update/delete
CREATE POLICY "No update/delete of dispute messages"
ON dispute_messages FOR ALL
USING (false);
```

---

### 3.29 RLS for `system_announcements`
```sql
ALTER TABLE system_announcements ENABLE ROW LEVEL SECURITY;

-- Everyone can view active announcements for their audience
CREATE POLICY "Active announcements are viewable"
ON system_announcements FOR SELECT
USING (
  is_active = true AND
  (start_at IS NULL OR start_at &lt;= NOW()) AND
  (end_at IS NULL OR end_at &gt;= NOW()) AND
  (
    target_audience = 'all' OR
    (target_audience = 'customers' AND true) OR
    (target_audience = 'merchants' AND EXISTS (SELECT 1 FROM merchants WHERE merchants.id = auth.uid() AND merchants.status = 'approved'))
  )
);

-- No modification by regular users
CREATE POLICY "No modification of announcements by regular users"
ON system_announcements FOR ALL
USING (false);
```

---

### 3.30 RLS for `admin_users`
```sql
ALTER TABLE admin_users ENABLE ROW LEVEL SECURITY;

-- Only admins can view admin users (service role only)
CREATE POLICY "Only admins can view admin users"
ON admin_users FOR ALL
USING (false);
```

---

## 4. Supabase Storage
Create the following buckets:

---

### 4.1 Buckets
1.  **avatars**: User profile avatars, merchant logos.
2.  **product_images**: Product images.
3.  **chat_media**: Chat media (images, videos, files, voice notes).
4.  **status_media**: Status update media.
5.  **review_images**: Product review images.
6.  **dispute_attachments**: Dispute attachments.
7.  **merchant_docs**: Merchant verification documents.

---

### 4.2 Storage Policies
Example for `avatars` bucket (apply similar to others):
```sql
-- Allow users to upload their own avatar
CREATE POLICY "Users can upload their own avatar"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (
  bucket_id = 'avatars' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow users to update their own avatar
CREATE POLICY "Users can update their own avatar"
ON storage.objects FOR UPDATE
TO authenticated
USING (
  bucket_id = 'avatars' AND
  (storage.foldername(name))[1] = auth.uid()::text
);

-- Allow public access to view avatars
CREATE POLICY "Avatars are publicly viewable"
ON storage.objects FOR SELECT
TO public
USING (bucket_id = 'avatars');
```

---

## 5. Supabase Realtime
Enable realtime on these tables:
- `messages`
- `message_reactions`
- `message_read_receipts`
- `typing_indicators`
- `conversations`
- `orders`
- `wallet_transactions`
- `merchant_balance_transactions`
- `notifications`
- `disputes`
- `dispute_messages`
- `system_announcements`

---

## 6. Edge Functions
Create the following Edge Functions for sensitive operations (never trust client):

---

### 6.1 Required Edge Functions
- `wallet-fund`: Handle wallet funding via Monnify.
- `process-order-payment`: Process order payments from wallet.
- `process-bill-payment`: Process bill payments via VTpass.
- `request-withdrawal`: Handle merchant withdrawal requests.
- `admin-approve-merchant`: Approve merchant applications (admin only).
- `admin-process-withdrawal`: Process merchant withdrawals (admin only).
- `admin-resolve-dispute`: Resolve disputes (admin only).
- `send-notification`: Send in‑app/email notifications.

---

## 7. Supabase Auth Configuration
- Enable email/password authentication.
- Enable phone authentication (OTP).
- Require email verification.
- Configure custom SMTP if needed.

---

## 8. Environment Variables (Client)
Configure these in your Flutter app:
- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

---

## 9. Environment Variables (Edge Functions)
Configure these in Supabase Edge Functions:
- `MONNIFY_SECRET_KEY`
- `MONNIFY_API_KEY`
- `MONNIFY_BASE_URL`
- `VTPASS_API_KEY`
- `VTPASS_PUBLIC_KEY`
- `VTPASS_BASE_URL`
- `SENDGRID_API_KEY` (for emails)
- `SUPABASE_SERVICE_ROLE_KEY`

