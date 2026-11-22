
# ZealChat Project Specification

**Version:** 1.0.0  
**Status:** Active  
**Last Updated:** 11 July 2026

---

## 1. Project Overview
ZealChat is a communication‑first super application that combines messaging, digital commerce, merchant services, bill payments, and a unified digital wallet into one seamless platform for the Nigerian market.

---

## 1.1 Completed Milestones
- **Milestone 1 (Core Infrastructure):** Complete (Feature‑First Modular Architecture, Riverpod, GoRouter, Supabase Auth, Authentication feature)
- **Milestone 2 (User Profile & Wallet):** Complete (User Profile with avatar upload, Wallet overview, Transaction history, Wallet funding architecture placeholder)
  - Implemented: Profile edit/view, Wallet screen, Transaction History, Wallet funding (Monnify placeholder)
  - Integrated: Reactive Riverpod providers, GoRouter navigation, Supabase Storage for avatars
  - Status: Production‑ready core architecture in place

---

---

## 2. Product Vision &amp; Mission
### Vision
To become Nigeria's leading communication‑first digital ecosystem where individuals and businesses connect, communicate, trade, and manage everyday digital services through one trusted platform.

### Mission
Provide users with a simple, secure, and reliable platform that combines communication, commerce, and financial services without unnecessary complexity. Every feature should improve communication, trust, convenience, and business growth.

---

## 3. Core Principles
Every feature must reinforce one or more of:
- **Communication First**: Messaging is the foundation; commerce extends from conversations, never interrupts them
- **Wallet‑Centric Transactions**: Every payment flows through user wallet; no direct customer‑to‑merchant payments
- **Trust &amp; Transparency**: Verified merchants, escrow payments, audit logs, order tracking, transparent history
- **Simplicity**: Clean, intuitive, familiar interface
- **Scalability**: Designed for long‑term growth
- **Reusability**: No duplicate widgets/services/repos/models
- **Performance**: Avoid unnecessary rebuilds, lazy‑load, paginate, cache, optimize offline
- **Maintainability**: Modular, readable, documented, null‑safe, strongly typed, testable code

---

## 4. Technology Stack (Permanent)
- **Frontend**: Flutter Stable (Android &amp; Web)
- **Backend**: Supabase (Firebase is deprecated/removed)
- **Database**: PostgreSQL (via Supabase)
- **Authentication**: Supabase Auth (email + phone number)
- **State Management**: Riverpod (only allowed solution; NO Provider/Bloc/Cubit/GetX/global mutable state)
- **Navigation**: GoRouter (only allowed solution; NO MaterialPageRoute/Navigator.push() for app navigation)
- **Storage**: Supabase Storage
- **Realtime**: Supabase Realtime
- **Local Storage**: Hive CE, Flutter Secure Storage
- **Data Classes**: Simple immutable Dart classes; use json_serializable **only** where JSON serialization is required (no Freezed by default!)
- **Build Tools**: build_runner **only** when needed for code generation (minimize generated files!)
- **HTTP**: Dio (only for custom HTTP requests when required)
- **External Integrations (V1)**:
  - Wallet Funding: Monnify
  - Bill Payments: VTpass
  - Voice Calling: Agora
- **Deferred**: Push notifications, Video calling

---

## 5. Target User Roles
### Customer
- Can create account, manage profile, fund wallet
- Browse verified merchants, purchase physical/digital products/services
- Chat with users, create groups, post status
- Save addresses, leave reviews, use wishlist/follow merchants, use referrals/coupons, open disputes
- Retains all customer functionality even after becoming a merchant

### Merchant
- All customer features plus: merchant dashboard, store/product/inventory/delivery management, order management, analytics, coupons, withdrawals, store settings/hours/vacation mode

### Administrator
- Manage users, merchants (verification/lifecycle), wallet operations, orders, disputes, system announcements, coupons, referrals, bill services, APIs, analytics, platform settings

---

## 6. Platform Modules (V1)
- Authentication
- User Profiles
- Wallet
- Marketplace
- Merchant Dashboard
- Orders
- Chat
- Groups
- Status
- Bill Payments
- Referral System
- Coupon System
- Search
- Notifications (in‑app + email)
- Dispute Resolution
- System Announcements
- Settings
- Admin Panel

---

## 7. Marketplace
Only approved merchants visible to customers (rejected/suspended/pending/archived remain hidden). Home screen shows: system announcements (when active), sponsored merchants, featured merchants, merchant categories, trending/recommended/recently viewed merchants, featured products, newest merchants.

---

## 8. Merchant Stores
Every approved merchant has a dedicated storefront showing: business info, verification/sponsored badges, operating hours, vacation mode, delivery locations/fees, products, ratings/reviews; unique shareable store link.

---

## 9. Products
- **Physical**: Require delivery details
- **Digital**: Require only customer notes when needed; fulfilment via direct merchant‑customer communication after order acceptance

---

## 10. Orders
- Single‑merchant only; no multi‑merchant checkout in V1
- Defined lifecycle stages: payment → acceptance → preparation → delivery → completion → cancellation → refund → dispute
- Payments held securely until completion

---

## 11. Wallet &amp; Balances
- **Customer Wallet**: Used for merchant purchases, bill payments, future services; funded via Monnify; no wallet‑to‑wallet transfers in V1
- **Merchant Balance**: Separate from customer wallet; completed orders credit balance; withdrawals require platform validation; rejected orders trigger refunds

---

## 12. Chat
- Text messages, images, videos, files, voice notes, reactions, replies, forwards, pinned/archived chats, delete for everyone, typing indicators, online status, last seen, delivery/read receipts
- Voice calling included in V1; video calling deferred

---

## 13. Groups
- Create groups, invite members, approve join requests, promote admins, remove members, manage settings
- Can only directly add contacts with whom user has previously chatted

---

## 14. Status
- Supports text, images, videos, captions, colored backgrounds, replies, reactions
- Auto‑expires after 24 hours; expired content permanently removed from storage per retention policies

---

## 15. Bill Payments
- Purchase supported digital services via VTpass using only wallet balance
- Supported categories: airtime, mobile data, electricity, cable TV, water, betting
- Future services can be added without platform redesign

---

## 16. Referral &amp; Coupon Systems
- **Referral System**: Rewards for inviting new users → generates marketplace coupons; coupons only for merchant checkout
- **Coupon System**: Two categories:
  - Marketplace coupons: Only for merchant purchases
  - Bill coupons: Only for bill payments
- Admin defines validity, expiration, usage limits, eligibility, reward conditions

---

## 17. Other Features (V1)
- **Search**: Global search for merchants, products, users, chats, groups (fast, relevant, responsive)
- **Reviews**: Only verified purchasers can review; star rating + written feedback + images; merchants can't review their own products
- **Wishlist &amp; Following**: Save favorite products, follow merchants for notifications/recommendations
- **Saved Addresses**: Maintain multiple delivery addresses
- **Dispute Resolution**: Customers can open disputes for active/completed orders; communication channel with merchant/admin; admin reviews evidence to decide outcome
- **System Announcements**: Admin publishes platform‑wide announcements (text/images, priority, start/end dates, target audience); visible on Home and notification center while active

---

## 18. Merchant Lifecycle
Draft → Pending Verification → Under Review → Approved → Suspended → Rejected → Archived

---

## 19. Success Criteria (V1)
Users can communicate naturally, purchase products securely, pay bills successfully, manage wallet funds, operate merchant stores, resolve disputes fairly, receive important announcements, use platform confidently without confusion.

---

## 20. Future Roadmap
Wallet‑to‑wallet transfers, video calling, merchant business agents, AI‑powered assistance, loyalty rewards, advanced analytics, additional digital services.

---

## 21. Development Rules (Permanent)
- Documentation is single source of truth; no assumptions
- Always inspect existing code before generating new; reuse components
- No hardcoded business logic in UI
- No direct Supabase access from UI; use repositories/services
- Follow Riverpod architecture
- Only production‑ready code; no temp implementations unless explicitly requested
- Every async operation handles loading/success/failure/retry; all user errors have meaningful feedback
- Sensitive operations on trusted backend only; no API secrets in app
- All financial transactions have immutable audit trail
- Offline‑first approach

---

## 22. Architecture Rules (Permanent, Updated with Volume 2.2)
### Project Structure (Feature-First Modular)
```
lib/
├── app/                    # App-level config only (app.dart, router.dart, theme.dart, providers.dart, init; NO business logic)
├── core/                  # Shared across entire app (config, constants, extensions, utils, exceptions; NO feature dependencies; features may depend on Core)
├── shared/                # Reusable UI only (buttons, dialogs, cards, loading/error widgets, avatars, forms; NO feature-specific business logic)
└── features/              # Isolated feature modules (each feature is independent; no cross-feature dependencies except via core/shared)
```

### Feature Structure (Each Feature Exactly This)
```
lib/features/[feature_name]/
├── models/            # Simple immutable Dart models; use json_serializable only when needed
├── providers/         # Riverpod providers for state management
├── repositories/      # Repositories (only concrete implementations; no interfaces!)
├── services/          # Services for external systems (Supabase, Monnify, etc.)
├── screens/           # Feature screens
└── widgets/           # Feature-specific widgets (shared widgets go in lib/shared/)
```

### Application Startup Flow
1. Flutter initialization
2. Hive initialization
3. Flutter Secure Storage initialization
4. Supabase initialization
5. Load local user session
6. Check internet connectivity
7. Restore cached application state
8. Validate Supabase session
9. Initialize realtime services
10. Launch application

*Start as quickly as possible; defer heavy operations until needed!*

### Mandatory Data Flow
`Screen → Provider → Repository → Service → Supabase/external system`

### Provider Rules
- Only use Riverpod (Provider, FutureProvider, StreamProvider, AsyncNotifier, Notifier), simplest possible!
- Allowed: Load data, expose state, handle loading/refresh/pagination state, trigger repository actions
- Prohibited: Call Supabase/Monnify/VTpass directly, perform SQL, contain UI code
- Ownership: Features own their providers; shared providers live in Core/app/providers.dart

### Repository Rules
- Each feature owns its repository!
- Concrete implementations only! No repository interfaces!
- Hide Supabase/external service implementation details!
- Repositories: retrieve/save/cache data, merge local/remote data, handle pagination, normalize responses!

### Service Rules
- Interact with external systems only! Examples: SupabaseService, StorageService, MonnifyService, VTpassService, AgoraService, ConnectivityService, NotificationService
- Single responsibility per service!
- No business logic in services!
- No UI in services!

### Model Rules
- Simple immutable Dart classes only!
- Use `json_serializable` **only** where JSON serialization is required!
- No Freezed by default!
- Strongly typed; avoid dynamic fields!
- All models owned by their feature!

### Local Storage Rules
- **Flutter Secure Storage**: Access tokens, refresh tokens, sensitive credentials
- **Hive**: Cached user profile, chats, messages, merchants, products, settings, recent searches, bill history, wallet history (read‑only cache)
- *Never store sensitive secrets in Hive!*

### Caching Strategy
- **High Priority**: Chats, messages, contacts, user profile, merchant profile, settings
- **Medium Priority**: Products, categories, recent searches, bill history
- **Low Priority**: Notifications, status feed, coupons
- *Cache automatically refreshes when internet is available!*

### Offline Rules
- ZealChat remains useful offline! Users immediately know which features are fully available/read-only/temporarily unavailable!
- **Available Offline**: Read old chats, read downloaded media, browse cached merchants/products, view wallet history/profile/saved addresses/previous orders
- **Unavailable Offline**: Fund wallet, bill payments, merchant withdrawals, remote user search, voice calls, realtime updates
- **Queue Until Connected**: Send messages, upload media, create status, react to messages, order updates, profile edits (auto-sync when connectivity returns!)

### Synchronization Rules
- When internet returns: reconnect Supabase/realtime, upload queued actions, refresh modified records, resolve conflicts (server data ALWAYS authoritative; retrieve newest server version, merge when possible, ask user only when required; never silently overwrite important info!), update providers, notify user if sync fails!

### Realtime Rules
- Use realtime only where necessary!
- **Required**: Chats, typing indicators, online status, last seen, read receipts, message delivery, merchant order updates, wallet updates, disputes, announcements
- **Optional**: Merchant analytics, live counters
- Avoid unnecessary realtime subscriptions!

### Connectivity Rules
- Continuously monitor internet availability! Connectivity changes update UI automatically; users clearly know when offline!

### Pagination Rules
- Use pagination for large collections (products, chats, messages, orders, status, notifications, search results)! Avoid loading large datasets at once!

### Refresh Rules
- Users can manually refresh supported screens! Automatic refresh after important actions, but avoid unnecessary repeated API requests!

### Search Rules
- Search supports debouncing, pagination, cached recent searches, fast local filtering where applicable! Remote search only when necessary!

### Error Handling Rules
- Every repository operation returns meaningful results!
- Expected errors: network unavailable, authentication expired, permission denied, validation failed, resource not found, unexpected server error
- Never expose technical error messages to users!
- Transient failures support retry (temporary network failures, Supabase timeout, media upload interruption); retry never duplicates operations!

### Navigation Rules
- Only GoRouter allowed!
- Named routes consistently; support deep links, store links, profile links, unknown routes!
- Use navigation guards for authenticated/merchant/protected routes!
- Router automatically redirects users based on: authentication, email verification, phone verification, merchant approval status, account suspension, session expiration! No manual navigation around security restrictions!
- NO `MaterialPageRoute` or `Navigator.push()` for app navigation!

### Auth Rules
- Auth state globally available via Riverpod!
- App reacts automatically to login/logout/session restored/token refreshed/merchant approved/rejected/profile updated! UI reacts without manual refreshes!

### Widget & Screen Rules
- Small, composable widgets!
- **NO business logic in widgets/screens!**
- Always check `lib/shared/` before creating new widgets! No duplicates!

### Theme Rules
- All colors/text styles from `app/theme.dart`! NO hardcoded values!
- Consistent spacing! Unified icon style!
- Always support dark mode!

### Form Rules
- Immediate validation where appropriate; clear user-friendly errors!
- Prevent duplicate submissions! Preserve values on failure! Responsive!

### Performance Rules
- Avoid full screen rebuilds! Lazy load!
- Cache frequently accessed data! Dispose unused controllers/subscriptions!
- Avoid nested scroll performance issues! Optimize long chat conversations!

### Media Handling Rules
- Media uploads in background where possible! Large uploads show progress, downloads support caching, image loading optimized, video thumbnails generated!

### Background Operations Rules
- Background tasks: queued message uploads, media uploads, synchronization, cache cleanup, expired status cleanup (server-driven)
- Tasks pause safely if app closes unexpectedly!

### Security Rules
- Never trust client validation alone! Every financial action validated by backend!
- Wallet balance always from server!
- Merchant permissions verified by backend!
- No service keys exposed in client!

### Logging Rules
- Development: Detailed logging enabled!
- Production: Minimal logging; NEVER log sensitive info (passwords, tokens, wallet balances in debug, API secrets!)!
- Errors have enough context for debugging!

### Feature Independence Rules
- Each feature independently maintainable! Adding a new feature requires minimal changes to existing modules; avoid tight coupling!

### Runtime Principles
- Every runtime decision prioritizes: reliability, responsiveness, scalability, maintainability, offline usability, user experience, consistency! Make ZealChat feel fast, dependable, intuitive regardless of network!

### Naming Conventions
- Files/folders: snake_case; folders singular/lowercase!
- Classes: PascalCase! Variables/functions: camelCase!
- Constants: descriptive!

### Code Quality Rules
- Avoid duplicate code! Prefer reusable methods/widgets!
- Single-responsibility functions! Keep files reasonably sized!
- Document complex logic only when needed!

### AI Rules
- Before generating code: search existing implementation; reuse components! NO duplicates!
- When refactoring: preserve working functionality! Continuous improvement over rebuilding!

---

## 23. Complete Supabase Backend Specification
This is the single source of truth for all backend design for ZealChat.

---

### 23.1 Core Design Principles
1. **Ledger-First Wallet**: All financial events are immutable ledger entries; wallet balances are calculated from ledger
2. **UUID Primary Keys**: All tables use UUIDs
3. **Timestamps**: All tables have `created_at` and `updated_at` (TIMESTAMPTZ)
4. **Soft Deletes**: For business-critical tables only (orders, messages, etc.)
5. **Single Schema**: All tables in `public` schema
6. **Realtime**: Only for tables requiring live updates

---

### 23.2 Database Schema

#### Table: profiles
**Purpose**: User profile information (mirrors `auth.users` and extends)
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, REFERENCES auth.users(id) ON DELETE CASCADE | User ID (matches Supabase Auth ID) |
| `username` | VARCHAR(50) | UNIQUE, NOT NULL | Unique username |
| `full_name` | VARCHAR(100) | NOT NULL | Full name |
| `avatar_url` | TEXT | NULLABLE | Avatar URL from Supabase Storage |
| `bio` | TEXT | NULLABLE | User bio |
| `phone_number` | VARCHAR(20) | UNIQUE, NULLABLE | Verified phone number |
| `is_merchant` | BOOLEAN | DEFAULT FALSE | Is user an approved merchant |
| `last_seen_at` | TIMESTAMPTZ | DEFAULT NOW() | Last user activity |
| `is_online` | BOOLEAN | DEFAULT FALSE | Current online status |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Profile created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Last profile update |
**Indexes**: `idx_profiles_username`, `idx_profiles_is_merchant`, `idx_profiles_is_online`
**Triggers**: `handle_new_user` (creates profile on signup), `update_updated_at`

---

#### Table: merchants
**Purpose**: Merchant-specific data
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, REFERENCES profiles(id) ON DELETE CASCADE | Merchant ID (matches user ID) |
| `business_name` | VARCHAR(100) | NOT NULL | Business name |
| `business_description` | TEXT | NULLABLE | Business description |
| `business_logo_url` | TEXT | NULLABLE | Business logo URL |
| `business_banner_url` | TEXT | NULLABLE | Business banner URL |
| `business_address` | TEXT | NULLABLE | Physical business address |
| `business_email` | VARCHAR(100) | NULLABLE | Business email |
| `business_phone` | VARCHAR(20) | NULLABLE | Business phone |
| `status` | VARCHAR(20) | DEFAULT 'draft' | Status: draft, pending_verification, under_review, approved, suspended, rejected, archived |
| `verification_documents` | JSONB | NULLABLE | Array of verification document URLs |
| `is_sponsored` | BOOLEAN | DEFAULT FALSE | Merchant is sponsored |
| `is_featured` | BOOLEAN | DEFAULT FALSE | Merchant is featured |
| `category_id` | UUID | NULLABLE, REFERENCES categories(id) | Merchant category |
| `operating_hours` | JSONB | NULLABLE | Operating hours JSON |
| `is_vacation_mode` | BOOLEAN | DEFAULT FALSE | Merchant on vacation |
| `vacation_message` | TEXT | NULLABLE | Vacation message |
| `delivery_locations` | JSONB | NULLABLE | Array of delivery locations with fees |
| `rating` | NUMERIC(3,2) | DEFAULT 0.00 | Average rating (0-5) |
| `total_reviews` | INTEGER | DEFAULT 0 | Total reviews |
| `submitted_at` | TIMESTAMPTZ | NULLABLE | Application submitted at |
| `reviewed_at` | TIMESTAMPTZ | NULLABLE | Application reviewed at |
| `reviewed_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who reviewed |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_merchants_status`, `idx_merchants_is_sponsored`, `idx_merchants_is_featured`, `idx_merchants_category_id`
**Triggers**: `update_updated_at`, `sync_profile_is_merchant` (sets `profiles.is_merchant` when approved/revoked)

---

#### Table: categories
**Purpose**: Merchant/product categories
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Category ID |
| `name` | VARCHAR(50) | UNIQUE, NOT NULL | Category name |
| `slug` | VARCHAR(50) | UNIQUE, NOT NULL | URL slug |
| `icon_url` | TEXT | NULLABLE | Icon URL |
| `description` | TEXT | NULLABLE | Category description |
| `sort_order` | INTEGER | DEFAULT 0 | Display sort order |
| `is_active` | BOOLEAN | DEFAULT TRUE | Is active |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Triggers**: `update_updated_at`

---

#### Table: products
**Purpose**: Merchant products
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Product ID |
| `merchant_id` | UUID | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant ID |
| `category_id` | UUID | NULLABLE, REFERENCES categories(id) | Category ID |
| `name` | VARCHAR(100) | NOT NULL | Product name |
| `slug` | VARCHAR(100) | NOT NULL | URL slug (unique per merchant) |
| `description` | TEXT | NULLABLE | Product description |
| `price` | NUMERIC(12,2) | NOT NULL | Price (NGN) |
| `stock_quantity` | INTEGER | DEFAULT 0 | Stock quantity (0 for digital) |
| `product_type` | VARCHAR(20) | NOT NULL, DEFAULT 'physical' | Product type: physical, digital |
| `is_featured` | BOOLEAN | DEFAULT FALSE | Is featured |
| `is_active` | BOOLEAN | DEFAULT TRUE | Is active |
| `rating` | NUMERIC(3,2) | DEFAULT 0.00 | Average rating |
| `total_reviews` | INTEGER | DEFAULT 0 | Total reviews |
| `images` | JSONB | DEFAULT '[]'::jsonb | Array of image URLs |
| `tags` | TEXT[] | DEFAULT '{}'::text[] | Search tags |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Constraints**: `UNIQUE(merchant_id, slug)`
**Indexes**: `idx_products_merchant_id`, `idx_products_category_id`, `idx_products_is_active`, `USING GIN(tags)`, `USING GIN(to_tsvector('english', name || ' ' || description))`
**Triggers**: `update_updated_at`

---

#### Table: saved_addresses
**Purpose**: User delivery addresses
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Address ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `label` | VARCHAR(50) | NOT NULL | Address label (Home, Office) |
| `full_name` | VARCHAR(100) | NOT NULL | Recipient full name |
| `phone_number` | VARCHAR(20) | NOT NULL | Recipient phone |
| `address_line_1` | TEXT | NOT NULL | Address line 1 |
| `address_line_2` | TEXT | NULLABLE | Address line 2 |
| `city` | VARCHAR(50) | NOT NULL | City |
| `state` | VARCHAR(50) | NOT NULL | State |
| `country` | VARCHAR(50) | DEFAULT 'Nigeria' | Country |
| `postal_code` | VARCHAR(20) | NULLABLE | Postal code |
| `is_default` | BOOLEAN | DEFAULT FALSE | Is default address |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_saved_addresses_user_id`, `idx_saved_addresses_is_default`
**Triggers**: `update_updated_at`, `ensure_single_default_address`

---

### 23.2.1 Wallet & Ledger (Ledger-First Design)

#### Table: wallets
**Purpose**: User wallet records (balances are snapshots, ledger is source of truth)
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Wallet ID |
| `user_id` | UUID | NOT NULL, UNIQUE, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `balance` | NUMERIC(12,2) | DEFAULT 0.00 | Current wallet balance (NGN) |
| `merchant_balance` | NUMERIC(12,2) | DEFAULT 0.00 | Merchant earnings balance |
| `currency` | VARCHAR(10) | DEFAULT 'NGN' | Currency |
| `is_active` | BOOLEAN | DEFAULT TRUE | Is active |
| `last_ledger_entry_id` | UUID | NULLABLE | Last ledger entry processed |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_wallets_user_id`
**Triggers**: `handle_new_user_wallet` (creates wallet when user signs up), `update_updated_at`

---

#### Table: wallet_ledger
**Purpose**: **Single source of truth** for all wallet transactions (IMMUTABLE)
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Ledger entry ID |
| `wallet_id` | UUID | NOT NULL, REFERENCES wallets(id) ON DELETE CASCADE | Wallet ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `entry_type` | VARCHAR(30) | NOT NULL | Entry type: wallet_fund, merchant_purchase, refund, withdrawal, bill_payment, referral_reward, coupon_reward, merchant_credit |
| `amount` | NUMERIC(12,2) | NOT NULL | Amount (positive=credit, negative=debit) |
| `balance_after` | NUMERIC(12,2) | NOT NULL | Wallet balance after entry |
| `merchant_balance_after` | NUMERIC(12,2) | NULLABLE | Merchant balance after entry (if applicable) |
| `reference` | VARCHAR(100) | UNIQUE, NOT NULL | Unique reference |
| `description` | TEXT | NULLABLE | Description |
| `metadata` | JSONB | DEFAULT '{}'::jsonb | Additional data (order_id, monnify_ref, etc.) |
| `status` | VARCHAR(20) | DEFAULT 'completed' | Status: pending, completed, failed, reversed |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Entry created at (IMMUTABLE) |
**Constraints**: No UPDATE allowed; only INSERT
**Indexes**: `idx_wallet_ledger_wallet_id`, `idx_wallet_ledger_user_id`, `idx_wallet_ledger_entry_type`, `idx_wallet_ledger_reference`, `idx_wallet_ledger_created_at`

---

#### Table: withdrawal_requests
**Purpose**: Merchant withdrawal requests
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Withdrawal request ID |
| `merchant_id` | UUID | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant ID |
| `amount` | NUMERIC(12,2) | NOT NULL | Withdrawal amount |
| `bank_name` | VARCHAR(100) | NOT NULL | Bank name |
| `bank_account_name` | VARCHAR(100) | NOT NULL | Bank account name |
| `bank_account_number` | VARCHAR(20) | NOT NULL | Bank account number |
| `reference` | VARCHAR(100) | UNIQUE, NOT NULL | Unique reference |
| `status` | VARCHAR(20) | DEFAULT 'pending' | Status: pending, approved, processed, rejected |
| `notes` | TEXT | NULLABLE | Admin notes |
| `processed_at` | TIMESTAMPTZ | NULLABLE | Processed at |
| `processed_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who processed |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_withdrawal_requests_merchant_id`, `idx_withdrawal_requests_status`
**Triggers**: `update_updated_at`

---

### 23.2.2 Orders

#### Table: orders
**Purpose**: Customer orders
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Order ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | Customer ID |
| `merchant_id` | UUID | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant ID |
| `product_id` | UUID | NOT NULL, REFERENCES products(id) | Product ID |
| `quantity` | INTEGER | NOT NULL, DEFAULT 1 | Quantity |
| `unit_price` | NUMERIC(12,2) | NOT NULL | Unit price at order time |
| `total_amount` | NUMERIC(12,2) | NOT NULL | Total amount (inc delivery fee) |
| `delivery_fee` | NUMERIC(12,2) | DEFAULT 0.00 | Delivery fee |
| `status` | VARCHAR(30) | DEFAULT 'payment_pending' | Status: payment_pending, payment_failed, paid, accepted, preparing, shipped, delivered, completed, cancelled, refunded, disputed |
| `customer_notes` | TEXT | NULLABLE | Notes from customer |
| `merchant_notes` | TEXT | NULLABLE | Notes from merchant |
| `shipping_address_id` | UUID | NULLABLE, REFERENCES saved_addresses(id) | Shipping address |
| `coupon_id` | UUID | NULLABLE, REFERENCES coupons(id) | Coupon used |
| `discount_amount` | NUMERIC(12,2) | DEFAULT 0.00 | Discount amount |
| `tracking_number` | VARCHAR(100) | NULLABLE | Tracking number |
| `paid_at` | TIMESTAMPTZ | NULLABLE | Paid at |
| `accepted_at` | TIMESTAMPTZ | NULLABLE | Accepted at |
| `shipped_at` | TIMESTAMPTZ | NULLABLE | Shipped at |
| `delivered_at` | TIMESTAMPTZ | NULLABLE | Delivered at |
| `completed_at` | TIMESTAMPTZ | NULLABLE | Completed at |
| `cancelled_at` | TIMESTAMPTZ | NULLABLE | Cancelled at |
| `cancelled_by` | UUID | NULLABLE, REFERENCES profiles(id) | Who cancelled |
| `cancellation_reason` | TEXT | NULLABLE | Cancellation reason |
| `refunded_at` | TIMESTAMPTZ | NULLABLE | Refunded at |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_orders_user_id`, `idx_orders_merchant_id`, `idx_orders_product_id`, `idx_orders_status`, `idx_orders_created_at`
**Triggers**: `update_updated_at`, `decrement_product_stock`

---

#### Table: order_status_history
**Purpose**: Audit log of order status changes
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | History ID |
| `order_id` | UUID | NOT NULL, REFERENCES orders(id) ON DELETE CASCADE | Order ID |
| `old_status` | VARCHAR(30) | NULLABLE | Previous status |
| `new_status` | VARCHAR(30) | NOT NULL | New status |
| `changed_by` | UUID | NULLABLE, REFERENCES profiles(id) | Who changed |
| `notes` | TEXT | NULLABLE | Notes |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Changed at |
**Indexes**: `idx_order_status_history_order_id`

---

### 23.2.3 Coupons & Referrals

#### Table: coupons
**Purpose**: Platform and merchant coupons
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Coupon ID |
| `code` | VARCHAR(50) | UNIQUE, NOT NULL | Coupon code |
| `type` | VARCHAR(20) | NOT NULL | Type: marketplace, bill_payment, referral |
| `discount_type` | VARCHAR(20) | NOT NULL | Discount type: percentage, fixed_amount |
| `discount_value` | NUMERIC(12,2) | NOT NULL | Discount value |
| `min_order_amount` | NUMERIC(12,2) | NULLABLE | Minimum order amount |
| `max_discount_amount` | NUMERIC(12,2) | NULLABLE | Max discount (for percentage) |
| `usage_limit` | INTEGER | NULLABLE | Max total uses |
| `usage_limit_per_user` | INTEGER | NULLABLE | Max uses per user |
| `used_count` | INTEGER | DEFAULT 0 | Total uses |
| `is_active` | BOOLEAN | DEFAULT TRUE | Is active |
| `valid_from` | TIMESTAMPTZ | NULLABLE | Valid from |
| `valid_until` | TIMESTAMPTZ | NULLABLE | Valid until |
| `merchant_id` | UUID | NULLABLE, REFERENCES merchants(id) | Merchant-specific (NULL = platform-wide) |
| `created_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who created |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_coupons_code`, `idx_coupons_type`, `idx_coupons_is_active`
**Triggers**: `update_updated_at`

---

#### Table: coupon_usages
**Purpose**: Track coupon usage
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Usage ID |
| `coupon_id` | UUID | NOT NULL, REFERENCES coupons(id) ON DELETE CASCADE | Coupon ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `order_id` | UUID | NULLABLE, REFERENCES orders(id) | Order ID |
| `bill_payment_id` | UUID | NULLABLE, REFERENCES bill_payments(id) | Bill payment ID |
| `amount_saved` | NUMERIC(12,2) | NOT NULL | Amount saved |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Used at |
**Indexes**: `idx_coupon_usages_coupon_id`, `idx_coupon_usages_user_id`

---

#### Table: referrals
**Purpose**: User referrals
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Referral ID |
| `referrer_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | Referrer ID |
| `referred_id` | UUID | NOT NULL, UNIQUE, REFERENCES profiles(id) ON DELETE CASCADE | Referred user ID |
| `coupon_id` | UUID | NULLABLE, REFERENCES coupons(id) | Reward coupon |
| `status` | VARCHAR(20) | DEFAULT 'pending' | Status: pending, completed, cancelled |
| `completed_at` | TIMESTAMPTZ | NULLABLE | Completed at (when referred user makes first purchase) |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_referrals_referrer_id`, `idx_referrals_referred_id`
**Triggers**: `update_updated_at`

---

#### Table: product_reviews
**Purpose**: Product reviews (verified purchases only)
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Review ID |
| `product_id` | UUID | NOT NULL, REFERENCES products(id) ON DELETE CASCADE | Product ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `order_id` | UUID | NOT NULL, REFERENCES orders(id) | Verified order |
| `rating` | INTEGER | NOT NULL, CHECK (rating BETWEEN 1 AND 5) | Star rating (1-5) |
| `comment` | TEXT | NULLABLE | Written review |
| `images` | JSONB | DEFAULT '[]'::jsonb | Review image URLs |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Constraints**: `UNIQUE(product_id, user_id)` (one review per product per user)
**Indexes**: `idx_product_reviews_product_id`, `idx_product_reviews_user_id`
**Triggers**: `update_updated_at`, `update_product_rating`

---

#### Table: wishlist_items
**Purpose**: User wishlist
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Wishlist item ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `product_id` | UUID | NOT NULL, REFERENCES products(id) ON DELETE CASCADE | Product ID |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Added at |
**Constraints**: `UNIQUE(user_id, product_id)`
**Indexes**: `idx_wishlist_items_user_id`, `idx_wishlist_items_product_id`

---

#### Table: followed_merchants
**Purpose**: Followed merchants
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Follow ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `merchant_id` | UUID | NOT NULL, REFERENCES merchants(id) ON DELETE CASCADE | Merchant ID |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Followed at |
**Constraints**: `UNIQUE(user_id, merchant_id)`
**Indexes**: `idx_followed_merchants_user_id`, `idx_followed_merchants_merchant_id`

---

### 23.2.4 Bill Payments

#### Table: bill_payments
**Purpose**: VTpass bill payment transactions
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Bill payment ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `wallet_id` | UUID | NOT NULL, REFERENCES wallets(id) ON DELETE CASCADE | Wallet ID |
| `bill_type` | VARCHAR(30) | NOT NULL | Type: airtime, data, electricity, cable_tv, water, betting |
| `service_provider` | VARCHAR(100) | NOT NULL | Service provider (e.g., MTN, DStv) |
| `customer_reference` | VARCHAR(100) | NOT NULL | Customer ref (phone number, meter number, smartcard number) |
| `amount` | NUMERIC(12,2) | NOT NULL | Amount |
| `reference` | VARCHAR(100) | UNIQUE, NOT NULL | Unique reference |
| `vtpass_reference` | VARCHAR(100) | NULLABLE | VTpass reference |
| `status` | VARCHAR(20) | DEFAULT 'pending' | Status: pending, completed, failed |
| `metadata` | JSONB | DEFAULT '{}'::jsonb | Additional data |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_bill_payments_user_id`, `idx_bill_payments_reference`
**Triggers**: `update_updated_at`

---

### 23.2.5 Chat & Messaging

#### Table: conversations
**Purpose**: Direct and group conversations
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Conversation ID |
| `type` | VARCHAR(20) | NOT NULL, DEFAULT 'direct' | Type: direct, group |
| `name` | VARCHAR(100) | NULLABLE | Group name |
| `avatar_url` | TEXT | NULLABLE | Group avatar URL |
| `last_message_id` | UUID | NULLABLE, REFERENCES messages(id) | Last message |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_conversations_type`
**Triggers**: `update_updated_at`

---

#### Table: conversation_members
**Purpose**: Members in conversations
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Membership ID |
| `conversation_id` | UUID | NOT NULL, REFERENCES conversations(id) ON DELETE CASCADE | Conversation ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `role` | VARCHAR(20) | DEFAULT 'member' | Role: member, admin, owner |
| `last_read_at` | TIMESTAMPTZ | NULLABLE | Last time user read messages |
| `is_pinned` | BOOLEAN | DEFAULT FALSE | Is conversation pinned by user |
| `is_archived` | BOOLEAN | DEFAULT FALSE | Is conversation archived by user |
| `joined_at` | TIMESTAMPTZ | DEFAULT NOW() | Joined at |
**Constraints**: `UNIQUE(conversation_id, user_id)`
**Indexes**: `idx_conversation_members_conversation_id`, `idx_conversation_members_user_id`

---

#### Table: messages
**Purpose**: Chat messages
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Message ID |
| `conversation_id` | UUID | NOT NULL, REFERENCES conversations(id) ON DELETE CASCADE | Conversation ID |
| `sender_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | Sender ID |
| `reply_to_id` | UUID | NULLABLE, REFERENCES messages(id) | Replied message ID |
| `type` | VARCHAR(20) | NOT NULL, DEFAULT 'text' | Type: text, image, video, file, voice_note |
| `content` | TEXT | NULLABLE | Message text |
| `media_urls` | JSONB | DEFAULT '[]'::jsonb | Media URLs |
| `deleted_by` | JSONB | DEFAULT '[]'::jsonb | Array of user IDs who deleted for themselves |
| `deleted_for_everyone_at` | TIMESTAMPTZ | NULLABLE | Deleted for everyone at |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Sent at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_messages_conversation_id`, `idx_messages_sender_id`, `idx_messages_created_at`
**Triggers**: `update_updated_at`, `update_conversation_last_message`

---

#### Table: message_read_receipts
**Purpose**: Read receipts per message per user
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Receipt ID |
| `message_id` | UUID | NOT NULL, REFERENCES messages(id) ON DELETE CASCADE | Message ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `read_at` | TIMESTAMPTZ | DEFAULT NOW() | Read at |
**Constraints**: `UNIQUE(message_id, user_id)`
**Indexes**: `idx_message_read_receipts_message_id`, `idx_message_read_receipts_user_id`

---

#### Table: message_reactions
**Purpose**: Reactions to messages
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Reaction ID |
| `message_id` | UUID | NOT NULL, REFERENCES messages(id) ON DELETE CASCADE | Message ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `reaction` | VARCHAR(20) | NOT NULL | Reaction emoji |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
**Constraints**: `UNIQUE(message_id, user_id, reaction)`
**Indexes**: `idx_message_reactions_message_id`, `idx_message_reactions_user_id`

---

#### Table: typing_indicators
**Purpose**: Real-time typing status
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Indicator ID |
| `conversation_id` | UUID | NOT NULL, REFERENCES conversations(id) ON DELETE CASCADE | Conversation ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `is_typing` | BOOLEAN | DEFAULT FALSE | Is typing |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Constraints**: `UNIQUE(conversation_id, user_id)`
**Indexes**: `idx_typing_indicators_conversation_id`

---

### 23.2.6 Groups

#### Table: groups
**Purpose**: Group chat metadata
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, REFERENCES conversations(id) ON DELETE CASCADE | Group ID (matches conversation ID) |
| `owner_id` | UUID | NOT NULL, REFERENCES profiles(id) | Owner ID |
| `description` | TEXT | NULLABLE | Group description |
| `is_public` | BOOLEAN | DEFAULT FALSE | Is group public |
| `allow_members_to_invite` | BOOLEAN | DEFAULT TRUE | Allow members to invite |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Triggers**: `update_updated_at`

---

#### Table: group_join_requests
**Purpose**: Join requests for groups
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Request ID |
| `group_id` | UUID | NOT NULL, REFERENCES groups(id) ON DELETE CASCADE | Group ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `status` | VARCHAR(20) | DEFAULT 'pending' | Status: pending, approved, rejected |
| `processed_at` | TIMESTAMPTZ | NULLABLE | Processed at |
| `processed_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who processed |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Constraints**: `UNIQUE(group_id, user_id, status)` where status = 'pending'
**Indexes**: `idx_group_join_requests_group_id`, `idx_group_join_requests_user_id`
**Triggers**: `update_updated_at`

---

### 23.2.7 Status Updates

#### Table: status_updates
**Purpose**: 24-hour status posts
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Status ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `type` | VARCHAR(20) | NOT NULL, DEFAULT 'text' | Type: text, image, video |
| `content` | TEXT | NULLABLE | Text content |
| `media_url` | TEXT | NULLABLE | Media URL |
| `background_color` | VARCHAR(20) | NULLABLE | Background color for text status |
| `expires_at` | TIMESTAMPTZ | NOT NULL | Expires at (24h after created_at) |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_status_updates_user_id`, `idx_status_updates_expires_at`
**Triggers**: `update_updated_at`

---

#### Table: status_views
**Purpose**: Track who viewed a status
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | View ID |
| `status_id` | UUID | NOT NULL, REFERENCES status_updates(id) ON DELETE CASCADE | Status ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | Viewer ID |
| `viewed_at` | TIMESTAMPTZ | DEFAULT NOW() | Viewed at |
**Constraints**: `UNIQUE(status_id, user_id)`
**Indexes**: `idx_status_views_status_id`

---

#### Table: status_replies
**Purpose**: Replies to status updates (sent as DM)
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Reply ID |
| `status_id` | UUID | NOT NULL, REFERENCES status_updates(id) ON DELETE CASCADE | Status ID |
| `message_id` | UUID | NOT NULL, REFERENCES messages(id) ON DELETE CASCADE | Message ID (DM) |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
**Indexes**: `idx_status_replies_status_id`, `idx_status_replies_message_id`

---

### 23.2.8 Notifications

#### Table: notifications
**Purpose**: In-app notifications
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Notification ID |
| `user_id` | UUID | NOT NULL, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `type` | VARCHAR(50) | NOT NULL | Type: new_message, order_update, wallet_update, dispute_update, announcement, referral_reward |
| `title` | VARCHAR(200) | NOT NULL | Notification title |
| `body` | TEXT | NOT NULL | Notification body |
| `data` | JSONB | DEFAULT '{}'::jsonb | Additional data |
| `is_read` | BOOLEAN | DEFAULT FALSE | Is read |
| `read_at` | TIMESTAMPTZ | NULLABLE | Read at |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
**Indexes**: `idx_notifications_user_id`, `idx_notifications_is_read`, `idx_notifications_created_at`

---

### 23.2.9 System Announcements

#### Table: system_announcements
**Purpose**: Admin announcements
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Announcement ID |
| `title` | VARCHAR(200) | NOT NULL | Title |
| `body` | TEXT | NOT NULL | Body |
| `image_url` | TEXT | NULLABLE | Image URL |
| `priority` | VARCHAR(20) | DEFAULT 'normal' | Priority: low, normal, high |
| `target_audience` | VARCHAR(20) | DEFAULT 'all' | Audience: all, customers, merchants |
| `is_active` | BOOLEAN | DEFAULT TRUE | Is active |
| `start_at` | TIMESTAMPTZ | NULLABLE | Start at |
| `end_at` | TIMESTAMPTZ | NULLABLE | End at |
| `created_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who created |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_system_announcements_is_active`, `idx_system_announcements_start_at`
**Triggers**: `update_updated_at`

---

### 23.2.10 Disputes

#### Table: disputes
**Purpose**: Order disputes
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Dispute ID |
| `order_id` | UUID | NOT NULL, REFERENCES orders(id) ON DELETE CASCADE | Order ID |
| `opened_by` | UUID | NOT NULL, REFERENCES profiles(id) | User who opened dispute |
| `reason` | TEXT | NOT NULL | Reason for dispute |
| `status` | VARCHAR(20) | DEFAULT 'open' | Status: open, under_review, resolved, closed |
| `resolution` | TEXT | NULLABLE | Resolution notes |
| `resolved_at` | TIMESTAMPTZ | NULLABLE | Resolved at |
| `resolved_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who resolved |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Indexes**: `idx_disputes_order_id`, `idx_disputes_status`
**Triggers**: `update_updated_at`

---

#### Table: dispute_messages
**Purpose**: Messages in dispute thread
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Message ID |
| `dispute_id` | UUID | NOT NULL, REFERENCES disputes(id) ON DELETE CASCADE | Dispute ID |
| `sender_id` | UUID | NOT NULL, REFERENCES profiles(id) | Sender ID |
| `content` | TEXT | NOT NULL | Message content |
| `attachments` | JSONB | DEFAULT '[]'::jsonb | Array of attachment URLs |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Sent at |
**Indexes**: `idx_dispute_messages_dispute_id`

---

### 23.2.11 Admin & Audit

#### Table: admin_users
**Purpose**: List of admin users
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, REFERENCES profiles(id) ON DELETE CASCADE | Admin ID (user ID) |
| `role` | VARCHAR(20) | NOT NULL, DEFAULT 'admin' | Role: admin, super_admin |
| `permissions` | JSONB | DEFAULT '[]'::jsonb | Array of permissions |
| `created_by` | UUID | NULLABLE, REFERENCES profiles(id) | Admin who created |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Triggers**: `update_updated_at`

---

#### Table: audit_logs
**Purpose**: Audit trail of admin actions and sensitive operations
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Log ID |
| `action` | VARCHAR(100) | NOT NULL | Action performed |
| `actor_id` | UUID | NULLABLE, REFERENCES profiles(id) | Actor ID |
| `target_type` | VARCHAR(50) | NULLABLE | Target type (e.g., order, wallet, merchant) |
| `target_id` | UUID | NULLABLE | Target ID |
| `old_values` | JSONB | NULLABLE | Old values before change |
| `new_values` | JSONB | NULLABLE | New values after change |
| `ip_address` | VARCHAR(50) | NULLABLE | Actor IP address |
| `user_agent` | TEXT | NULLABLE | Actor user agent |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Logged at |
**Indexes**: `idx_audit_logs_actor_id`, `idx_audit_logs_target_type`, `idx_audit_logs_created_at`

---

#### Table: user_settings
**Purpose**: User preferences
| Column | Type | Constraints | Description |
|---|---|---|---|
| `id` | UUID | PRIMARY KEY, DEFAULT gen_random_uuid() | Settings ID |
| `user_id` | UUID | NOT NULL, UNIQUE, REFERENCES profiles(id) ON DELETE CASCADE | User ID |
| `notification_preferences` | JSONB | DEFAULT '{}'::jsonb | Notification preferences |
| `language` | VARCHAR(10) | DEFAULT 'en' | Language |
| `theme` | VARCHAR(20) | DEFAULT 'system' | Theme: light, dark, system |
| `created_at` | TIMESTAMPTZ | DEFAULT NOW() | Created at |
| `updated_at` | TIMESTAMPTZ | DEFAULT NOW() | Updated at |
**Triggers**: `update_updated_at`, `handle_new_user_settings`

---

### 23.3 Storage Buckets
All buckets have RLS policies for security.

| Bucket Name | Purpose | File Types | Max File Size |
|---|---|---|---|
| `avatars` | User profile pictures | images (jpg, png, webp) | 5MB |
| `merchant-media` | Merchant logos, banners, verification docs | images, pdf | 10MB |
| `product-images` | Product photos | images | 10MB |
| `chat-media` | Chat images, videos, files, voice notes | images, videos, audio, files | 50MB |
| `status-media` | Status update media | images, videos | 50MB |
| `dispute-files` | Dispute attachments | images, pdf, files | 20MB |
| `review-images` | Product review images | images | 10MB |
| `announcement-media` | System announcement images | images | 10MB |

---

### 23.4 Realtime Subscriptions
Only these tables have realtime enabled:
- `profiles` (online status only)
- `conversations`
- `messages`
- `message_read_receipts`
- `message_reactions`
- `typing_indicators`
- `wallet_ledger` (user's own entries)
- `wallets` (user's own wallet)
- `orders` (user's own orders, merchant's orders)
- `disputes` (related to user)
- `notifications` (user's own notifications)
- `system_announcements` (active announcements)
- `status_updates` (from followed users)

---

### 23.5 Row-Level Security (Conceptual)
- **Profiles**: Users can read all profiles; update only their own
- **Merchants**: Merchants can update their own merchant record; customers can read approved merchants
- **Products**: Merchants can CRUD their own products; customers can read active products from approved merchants
- **Wallets & Ledger**: Users can only read/write their own wallet and ledger entries
- **Orders**: Customers can read their own orders; merchants can read orders for their store
- **Conversations & Messages**: Users can only access conversations they are members of; send messages only to conversations they're in
- **Disputes**: Users involved in dispute can read/write; admins can access all
- **Admin Tables**: Only admin users can access `admin_users`, `audit_logs`

---

### 23.6 Edge Functions
List of required Supabase Edge Functions:
1. `fund-wallet`: Initialize Monnify payment and create pending ledger entry
2. `verify-wallet-fund`: Verify Monnify payment webhook and mark ledger entry completed
3. `process-order-payment`: Create ledger entries when order is paid
4. `complete-order`: When order is completed, create merchant credit ledger entry
5. `refund-order`: Reverse ledger entries and refund customer wallet
6. `process-merchant-withdrawal`: Process merchant withdrawal requests (admin-initiated)
7. `process-bill-payment`: Call VTpass API and create ledger entries
8. `validate-coupon`: Validate coupon before use
9. `generate-referral-reward`: Generate referral coupon when referred user makes first purchase
10. `create-dispute`: Open dispute and notify relevant parties
11. `resolve-dispute`: Resolve dispute and apply any refunds
12. `send-email-notification`: Send emails via SendGrid
13. `send-push-notification`: Send push notifications (Firebase Cloud Messaging, deferred)
14. `expire-status-updates`: Cron function to delete expired status updates and clean up storage
15. `sync-wallet-balances`: Ensure wallet snapshots are in sync with ledger

---

### 23.7 Indexes
In addition to per-table indexes above, consider:
- `to_tsvector` indexes for full-text search on `products.name/description`, `profiles.full_name/username`, `merchants.business_name`
- Composite indexes for common queries (e.g., `orders(merchant_id, status, created_at)`)

---

### 23.8 Future Expansion Considerations
- Multiple currencies: Add `currency_code` to relevant tables, support multi-currency ledgers
- Merchant staff accounts: Add `merchant_staff` table with roles/permissions
- Video calling: Add tables for Agora channel IDs, call history
- AI features: Add tables for chatbot conversations, AI recommendations
- Additional payment providers: Add `payment_providers` table to abstract Monnify

---

## 24. Milestone 2 Verification Report
*To be completed after running tests*

