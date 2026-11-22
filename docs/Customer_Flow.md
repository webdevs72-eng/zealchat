
# Customer Role Flow - Complete Implementation Reference

**Version:** 2.0.0  
**Status:** Implementation-Mapped  
**Last Updated:** 26 July 2026

---

## 1. Architecture Overview

ZealChat uses **Feature-First Modular Architecture** with mandatory data flow:
```
Screen → Riverpod Provider → Repository → Service → Supabase
```

**Customer Navigation Tabs (BottomNav - 4 tabs):**
1. Home (`_HomeTabScreen`) - Categories, Featured Merchants, Featured Products
2. Chats (`_PlaceholderScreen`) - Placeholder
3. Store (`StoreTabScreen`) - Marketplace tab
4. Profile (`_ProfileTabScreen`) - User settings, wallet, merchant access

---

## 2. Customer Onboarding Flow (Full Implementation Path)

### 2.1 Registration Flow

```
User Action                          Code Layer               File Reference
─────────────────────────────────────────────────────────────────────────────────
Enter Register Route                 Router                   [router.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/router.dart#L49-L52)
→ /register
─────────────────────────────────────────────────────────────────────────────────
Fill form (Full Name, Username,     Screen                   [register_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/screens/register_screen.dart#L88-L241)
Email, Password, Confirm Password)
  - Validators: email format,
    password ≥6 chars, match
─────────────────────────────────────────────────────────────────────────────────
Tap Register → _register()          Screen (State)           [register_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/screens/register_screen.dart#L34-L86)
─────────────────────────────────────────────────────────────────────────────────
→ AuthService.signUpWithEmail()     Provider (via ref.read)  [auth_providers.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/providers/auth_providers.dart#L13-L16)
  (supabaseClientProvider
   → authServiceProvider)
─────────────────────────────────────────────────────────────────────────────────
→ AuthService.signUpWithEmail()     Service                  [auth_service.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/services/auth_service.dart#L10-L24)
  - _client.auth.signUp(email, pw,
    data:{username, full_name})
─────────────────────────────────────────────────────────────────────────────────
Supabase: auth.users INSERT         Database Trigger
  → TRIGGER on_auth_user_created
    → handle_new_user() function     [supabase_schema.sql](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/supabase_schema.sql#L204-L228)
      INSERT INTO profiles (id, username, full_name)
      INSERT INTO wallets (user_id, balance=0, merchant_balance=0)
─────────────────────────────────────────────────────────────────────────────────
→ Show "Verify Your Email" dialog    Screen (AlertDialog)    [register_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/screens/register_screen.dart#L52-L70)
  → context.go('/login')
```

### 2.2 Login Flow

```
Route: /login                                                [router.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/router.dart#L45-L48)
Screen: LoginScreen                                          [login_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/screens/login_screen.dart#L63-L173)

Flow:
1. Enter email + password (form validation)
2. _login() → ref.read(authRepositoryProvider)               [login_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/screens/login_screen.dart#L29-L60)
   → AuthRepository.signInWithEmail()                        [auth_repository.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/repositories/auth_repository.dart#L37-L54)
     → AuthService.signInWithEmail()                         [auth_service.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/services/auth_service.dart#L26-L37)
        _client.auth.signInWithPassword(email, pw)
   → AuthRepository.fetchUserProfile(user.id)                [auth_repository.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/authentication/repositories/auth_repository.dart#L65-L74)
        _client.from('profiles').select().eq('id', userId)
3. Router redirect: isLoggedIn && isOnAuthRoute → /home     [router.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/router.dart#L24-L39)
```

### 2.3 Router Guard Logic (GoRouter Redirects)

```dart
// [router.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/router.dart#L22-L39)
redirect: (context, state) {
  final session = Supabase.instance.client.auth.currentSession;
  final isLoggedIn = session != null;
  final isOnAuthRoute = ['/login', '/register'].contains(state.uri.path);
  
  if (!isLoggedIn && !isOnAuthRoute && state.uri.path != '/') return '/login';
  if (isLoggedIn && isOnAuthRoute) return '/home';
  return null;
}
```

---

## 3. Home Screen Flow (Customer Landing)

**Screen:** `_HomeTabScreen` (inside MainScreen)  
**File:** [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L23-L411)

### 3.1 Providers Loaded on Home Tab

| UI Section | Provider | Type | Backend Query |
|---|---|---|---|
| Categories | `categoriesAsyncProvider` | FutureProvider | `SELECT * FROM categories` (ordered by sort_order) |
| Featured Merchants | `featuredMerchantsProvider` | FutureProvider | `SELECT * FROM merchants WHERE is_featured=true AND status='approved' ORDER BY rating DESC` |
| Featured Products | `featuredProductsProvider` | FutureProvider | `SELECT * FROM products WHERE is_featured=true AND is_active=true ORDER BY created_at DESC` |

### 3.2 Home Screen Interaction Flows

```
Categories Horizontal List:
  Tap category card → context.push('/category/${category.id}')   [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L193-L196)

Featured Merchants Horizontal List:
  Tap merchant card → context.go('/store/${merchant.id}')        [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L251-L253)

Featured Products Horizontal List:
  Tap product card → context.go('/product/${product.id}')        [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L325-L327)

Pull-to-Refresh:
  onRefresh → ref.invalidate() all 3 providers                   [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L42-L47)
```

### 3.3 Category Detail Flow

**Route:** `/category/:categoryId`  
**Screen:** `CategoryProductsScreen`  
**Provider:** `productsByCategoryProvider` (family: String categoryId)  
**Backend Query:** `SELECT * FROM products WHERE category_id=$1 AND is_active=true`

---

## 4. Merchant Store View (Customer)

**Route:** `/store/:merchantId`  
**Screen:** `MerchantStoreScreen`  
**Provider:** `merchantByIdProvider` (family: String merchantId) → [merchant_providers.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/providers/merchant_providers.dart#L33-L36)

**Merchant Model Fields Displayed:**
- businessName, businessDescription
- businessLogoUrl, businessBannerUrl
- rating (stars: ⭐ x.xx), totalReviews
- MerchantStatus.approved → visible in marketplace
- isVacationMode → show vacation message overlay
- businessAddress, businessEmail, businessPhone
- Products list (via `merchantProductsProvider`)

---

## 5. Product Details & Purchase Flow

### 5.1 Product Detail Screen

**Route:** `/product/:productId`  
**Screen:** `ProductDetailsScreen`  
**File:** [product_details_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/products/screens/product_details_screen.dart#L15-L331)

```
Providers:
├── productByIdProvider(productId) → Product
│   └── ProductRepository.getProductById() → ProductService.fetchProductById()
│       → _client.from('products').select().eq('id', id)
│
└── merchantByIdProvider(product.merchantId) → Merchant
    └── MerchantRepository.getMerchantById() → MerchantService.fetchMerchantById()

UI Sections:
├── Product Image (hero) - images[0] or placeholder
├── Product Name + Price (₦ formatter)
├── Rating row (if totalReviews > 0)
├── Merchant Info Card (logo, name, rating, "View Store" button → /store/:id)
├── Description (if not null)
└── Bottom Fixed CTA: "Buy Now" → context.go('/checkout/${product.id}')
```

### 5.2 Checkout Flow (Order Creation)

**Route:** `/checkout/:productId`  
**Screen:** `CheckoutScreen`  
**File:** [checkout_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/screens/checkout_screen.dart#L14-L518)

```
Full Checkout Pipeline:

1. Load Dependencies:
   ├── productByIdProvider(productId) → Product (unit_price)
   ├── merchantByIdProvider(product.merchantId) → Merchant
   ├── currentWalletProvider → Wallet (balance check)
   └── currentUserProvider → User (userId)

2. User Actions:
   ├── Quantity selector: +/- buttons (min: 1)
   │   → totalPrice = product.price * _quantity
   ├── Notes (optional TextField, maxLines: 3)
   │
   └── Order Summary Card:
       └── Wallet Balance Card:
           ├── balance >= totalPrice → GREEN (ok)
           └── balance <  totalPrice → RED (insufficient)

3. Place Order Button Tap → _placeOrder():
   a) Check user signed in (currentUserProvider != null)
   b) Check wallet.balance >= totalPrice  [checkout_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/screens/checkout_screen.dart#L474-L482)
   c) ref.read(orderRepositoryProvider).createOrder(...)
      │
      ├── OrderRepository.createOrder()                    [order_repository.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/repositories/order_repository.dart#L21-L47)
      │   └── OrderService.createOrder()                   [order_service.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/services/order_service.dart#L41-L69)
      │       └── Supabase INSERT INTO orders
      │           {
      │             user_id, merchant_id, product_id,
      │             quantity, unit_price,
      │             total_amount (= price*qty + delivery),
      │             delivery_fee (default 0),
      │             customer_notes, shipping_address_id,
      │             coupon_id, discount_amount,
      │             status: 'payment_pending'
      │           }
      │
      └── Returns Order object with id
      
   d) Success: SnackBar + context.go('/order/${order.id}')
   e) Failure: SnackBar with error
```

### 5.3 Order Model & Status Enum

**File:** [order.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/models/order.dart#L5-L168)

```dart
enum OrderStatus {
  paymentPending,     // payment_pending
  paymentFailed,      // payment_failed
  paid,               // paid
  accepted,           // accepted (merchant accepted)
  preparing,          // preparing
  shipped,            // shipped (+ tracking_number)
  delivered,          // delivered
  completed,          // completed (customer confirmed)
  cancelled,          // cancelled (cancelled_by + cancellation_reason)
  refunded,           // refunded (+ refunded_at)
  disputed,           // disputed
}
```

### 5.4 Order History & Detail Flow

**Order History Route:** `/orders`  
**Screen:** `OrderHistoryScreen`  
**Provider:** `currentUserOrdersStreamProvider` (StreamProvider) → Supabase stream on `orders.user_id = auth.uid`  
**File:** [order_history_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/screens/order_history_screen.dart#L10-L253)

```
OrderListItem → onTap → context.go('/order/${order.id}')

Each list item shows:
├── Order #${id.substring(0,8)}
├── Status Badge (color-coded):
│   Pending=orange, Paid/Accepted/Shipped=blue,
│   Delivered/Completed=green, Cancelled/Failed/Disputed=red,
│   Refunded=purple, Preparing=orange
├── Date formatter: yMMMd().add_jm()
├── Quantity
└── Total Amount: ₦ formatter
```

**Order Detail Route:** `/order/:orderId`  
**Screen:** `OrderDetailsScreen`  
**Provider:** `orderByIdProvider` (family: String orderId)

---

## 6. Wallet Flow (Customer)

### 6.1 Wallet Screen

**Route:** `/wallet`  
**Screen:** `WalletScreen`  
**File:** [wallet_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/screens/wallet_screen.dart#L16-L487)

```
Providers on WalletScreen:
├── currentWalletProvider (StreamProvider<Wallet?>)
│   │  Implementation: [wallet_providers.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/providers/wallet_providers.dart#L22-L55)
│   │
│   └── Pipeline:
│       1. First: Future fetch (initial load)
│       └── WalletRepository.fetchWallet(userId)
│           → WalletService.fetchWallet(userId)
│               → _client.from('wallets').select().eq('user_id', userId).single()
│               → if not found: createWalletIfNotExists (upsert)
│       2. Then: Stream listenToWallet(userId)
│           → Supabase stream on wallets.user_id = userId
│       3. Fallback: if stream errors → future fetch again
│
├── currentUserProfileProvider (StreamProvider<UserProfile?>)
│   └── Same pattern: Future → Stream → Fallback
│
├── walletTransactionsProvider(10) (StreamProvider.family)
│   └── WalletRepository.listenToTransactions(wallet.id, limit:10)
│       → Supabase stream on wallet_ledger.wallet_id
│
└── walletFundingProvider (placeholder)

UI Sections:
├── Profile Header (avatar, name, @username, Merchant badge if isMerchant)
├── Balance Card (gradient purple):
│   ├── Available Balance: ₦{wallet.balance}
│   └── If merchantBalance > 0 → show Merchant Balance below divider
├── Quick Actions Row:
│   ├── Fund Wallet → AlertDialog: "Monnify integration pending" (Coming Soon)
│   └── History → context.go('/wallet/transactions')
└── Recent Transactions Section:
    └── TransactionListItem[] × 10
        → Widget: [transaction_list_item.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/widgets/transaction_list_item.dart)
```

### 6.2 Wallet Model (Ledger-First Design)

**Wallet Model:** [wallet.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/models/wallet.dart#L1-L64)
```dart
Wallet {
  id, userId,
  balance,            // Customer spendable balance
  merchantBalance,    // Merchant earnings (separate)
  currency: 'NGN',
  isActive,
  lastLedgerEntryId,  // Pointer to last processed ledger entry
  createdAt, updatedAt
}
```

**Wallet Ledger Model (IMMUTABLE - Single Source of Truth):**  
[wallet_ledger.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/models/wallet_ledger.dart#L8-L90)
```dart
WalletLedger {
  id, walletId, userId,
  entryType: WalletTransactionType
    (walletFunding, merchantPurchase, refund, withdrawal,
     billPayment, referralReward, couponReward, merchantCredit),
  amount,                    // +credit / -debit
  balanceAfter,              // wallet balance after this entry
  merchantBalanceAfter,      // merchant balance after (if applicable)
  reference (UNIQUE),        // external reference (Monnify, order_id)
  description,
  metadata (JSONB),          // {order_id, monnify_ref, vtpass_ref, etc}
  status: WalletTransactionStatus (pending, completed, failed, refunded),
  createdAt (IMMUTABLE)      // No UPDATE on wallet_ledger!
}
```

### 6.3 Transaction History Screen

**Route:** `/wallet/transactions`  
**Screen:** `TransactionHistoryScreen`  
**Provider:** `walletTransactionsProvider(50)` or `walletTransactionsAsyncProvider(50)`  
Displays all ledger entries with icons colored by type (green for credits, red for debits).

---

## 7. Profile Management Flow

### 7.1 Profile Tab Screen

**Screen:** `_ProfileTabScreen` inside MainScreen  
**File:** [main_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/main_screen.dart#L434-L872)

```
Providers:
├── currentUserProfileProvider → Profile header (avatar, name, username)
├── currentWalletProvider → Wallet balance preview card
└── currentMerchantProvider → Shows Merchant section dynamically:
    ├── null → "Apply to Become a Merchant" → /merchant/apply
    ├── pending/pendingVerification/underReview → "Merchant Application Pending"
    ├── approved → "Open Merchant Dashboard" → /merchant/dashboard
    └── rejected → "Reapply" button + rejection_reason in red box

Menu Sections:
├── Account:
│   └── Edit Profile → /profile/edit
│
├── Wallet:
│   ├── My Wallet → /wallet
│   ├── Transaction History → /wallet/transactions
│   └── My Orders → /orders
│
├── Merchant (dynamic based on currentMerchantProvider)
│
├── General (placeholders):
│   ├── Settings
│   ├── Help & Support
│   └── About
│
└── Sign Out Button:
    → ref.read(authRepositoryProvider).signOut()
    → context.go('/login')
```

### 7.2 Edit Profile Screen

**Route:** `/profile/edit`  
**Screen:** `EditProfileScreen`  
**Provider:** `profileUpdateProvider` (AutoDisposeAsyncNotifierProvider)

```
Update Flow:
Tap Save → ProfileUpdateNotifier.updateProfile({username, fullName, bio, phoneNumber})
  → ProfileRepository.updateProfile(userId, ...)
    → ProfileService.updateProfile(userId, ...)
      → _client.from('profiles').update(fields).eq('id', userId).select().single()

Avatar Upload:
Pick image → ProfileUpdateNotifier.uploadProfileImage(File)
  → ProfileRepository.uploadProfileImage(userId, file)
    → ProfileService.uploadProfileImage(userId, file)
      → _client.storage.from('avatars').upload('avatars/$userId.$ext', file)
      → _client.storage.from('avatars').getPublicUrl(path)
      → _client.from('profiles').update({avatar_url: url}).eq('id', userId)
  → ref.invalidate(currentUserProfileProvider)
```

---

## 8. Merchant Application Flow (Customer → Merchant)

**Route:** `/merchant/apply`  
**Screen:** `MerchantApplicationScreen`  
**File:** [merchant_application_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/screens/merchant_application_screen.dart#L11-L242)

```
Form Fields:
├── Business Logo (XFile pick → ImagePicker gallery)
├── Business Banner (XFile pick → ImagePicker gallery)
├── Business Name * (required validator)
├── Business Description (TextArea maxLines:3)
├── Business Address
├── Business Email (keyboardType: email)
├── Business Phone (keyboardType: phone)
└── Category Dropdown (from categoriesAsyncProvider)

Submit Flow _submitApplication():
1. ref.read(merchantRepositoryProvider)
   → createOrUpdateMerchant(
       submitForReview: true,  ← sets status='pending', submitted_at=NOW
       ...business fields
     )
   └── MerchantService.createOrUpdateMerchant()
       → _client.from('merchants').upsert(data, onConflict:'id').select().single()
       data: {id: userId, business fields, status: 'pending', submitted_at: now}

2. Upload images if selected (with kIsWeb bytes vs File branching):
   if _logoFile != null:
     kIsWeb → uploadBusinessLogoBytes(merchant.id, bytes, name)
     else  → uploadBusinessLogo(merchant.id, File(path))
   └── Storage bucket: 'merchant_media', path: '$merchantId/logo.$ext'

3. Same for banner → '$merchantId/banner.$ext'

4. updateMerchantMedia(merchantId, logoUrl, bannerUrl)
   → _client.from('merchants').update({business_logo_url, business_banner_url}).eq('id', id)

5. Success → context.go('/home')
   (Profile tab will show "Merchant Application Pending")
```

**Merchant Status Lifecycle (after submission):**
```
Customer creates application → status: 'pending' (draft → pending via submitForReview:true)
                    ↓
          Admin reviews (in Admin Panel)
         ┌────────┴────────┐
    approved           rejected
  → profiles.is_merchant  → rejection_reason stored
    = true (trigger)      → Customer can Reapply from Profile tab
    → Marketplace visible
```

---

## 9. Complete Customer Route Map

All customer-accessible routes from [router.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/app/router.dart#L22-L132):

| Route | Screen | Auth Required | Purpose |
|---|---|---|---|
| `/` | SplashScreen | No | App entry, initialization |
| `/login` | LoginScreen | No (redirects if logged in) | Email/password login |
| `/register` | RegisterScreen | No (redirects if logged in) | New account registration |
| `/home` | MainScreen (4 tabs) | Yes | Landing dashboard |
| `/profile/edit` | EditProfileScreen | Yes | Profile + avatar update |
| `/wallet` | WalletScreen | Yes | Balance + quick actions |
| `/wallet/transactions` | TransactionHistoryScreen | Yes | Ledger history |
| `/merchant/apply` | MerchantApplicationScreen | Yes | Become a merchant |
| `/store/:merchantId` | MerchantStoreScreen | Yes | View merchant storefront |
| `/product/:productId` | ProductDetailsScreen | Yes | Product view + Buy Now |
| `/category/:categoryId` | CategoryProductsScreen | Yes | Filter products by category |
| `/orders` | OrderHistoryScreen | Yes | List of user's orders |
| `/order/:orderId` | OrderDetailsScreen | Yes | Single order detail |
| `/checkout/:productId` | CheckoutScreen | Yes | Create order from product |
| `/merchant/dashboard` | MerchantDashboardScreen | Yes (approved merchant) | Merchant dashboard |
| `/merchant/store` | MerchantStoreManagementScreen | Yes (approved merchant) | Store settings |
| `/merchant/product` | ProductFormScreen | Yes (approved merchant) | Add new product |
| `/merchant/product/:productId` | ProductFormScreen | Yes (approved merchant) | Edit product |

---

## 10. Customer Database Access Permissions (RLS)

From [supabase_schema.sql](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/supabase_schema.sql#L237-L300):

| Table | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `profiles` | Everyone (true) | No | **Only self** (auth.uid() = id) | No |
| `categories` | Everyone | No | No | No |
| `merchants` | Everyone | **Only self** | **Only self** | No |
| `products` | Everyone | **Only their merchant** | **Only their merchant** | **Only their merchant** |
| `wallets` | **Only self** | No | **Only self** | No |
| `wallet_ledger` | **Only self** | No | No | No |

---

## 11. Customer State Providers (Riverpod) Summary

All auth-dependent providers use `currentUserProvider` as base:

```
authStateProvider (Stream<AuthState?>)
  └── onAuthStateChange → currentUserProvider (User?)

currentUserProvider (User?) → used as gate for:
  ├── currentUserProfileProvider (Stream<UserProfile?>)
  │     → ProfileService.listenToProfile(userId)
  │
  ├── currentWalletProvider (Stream<Wallet?>)
  │     → WalletService.listenToWallet(userId)
  │
  ├── currentMerchantProvider (Stream<Merchant?>)
  │     → MerchantService.listenToCurrentMerchant()
  │
  ├── currentUserOrdersProvider / currentUserOrdersStreamProvider
  │     → OrderService.listenToUserOrders(userId)
  │
  ├── walletTransactionsProvider(limit)
  │     → wallet.id → WalletService.listenToTransactions(walletId)
  │
  └── (All future customer-scoped providers)
```

---

## 12. UI/UX Conventions (Customer-Facing)

**Theme Constants:** [app_theme.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/core/constants/app_theme.dart#L1-L75)
- Primary: `0xFF6366F1` (Indigo/Purple gradient on wallet card)
- Secondary: `0xFF8B5CF6`
- Currency formatter: `NumberFormat.currency(symbol: '₦', decimalDigits: 2)`
- All async screens use `.when(loading:, error:, data:)` pattern
- Loading state: `Shimmer.fromColors()` skeleton
- Error state: Error widget with retry button → `ref.invalidate(provider)`
- Lists use `RefreshIndicator` for pull-to-refresh
- Navigation: `context.go()` for absolute paths, `context.push()` for categories
- Images: `CachedNetworkImage` with error/placeholder icons
