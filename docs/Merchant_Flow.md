
# Merchant Role Flow - Complete Implementation Reference

**Version:** 2.0.0  
**Status:** Implementation-Mapped  
**Last Updated:** 26 July 2026

---

## 1. Merchant Entry Points (From Customer Flow)

A user becomes a merchant via two code paths:

### Path 1: New Merchant Application
```
Profile Tab → "Apply to Become a Merchant" CTA (when currentMerchantProvider == null)
  → context.go('/merchant/apply')
  → MerchantApplicationScreen
```

### Path 2: Reapply After Rejection
```
Profile Tab → "Rejection Notice" box (when currentMerchantProvider.status == rejected)
  → Shows rejection_reason in red
  → "Reapply" button → context.go('/merchant/apply')
  → Form pre-filled with old data (upsert pattern)
```

**Key Provider:** `currentMerchantProvider` (StreamProvider<Merchant?>)  
- File: [merchant_providers.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/providers/merchant_providers.dart#L26-L31)
- Backend: `_client.from('merchants').stream(primaryKey:['id']).eq('id', userId).limit(1).map((r) => r.isEmpty ? null : Merchant.fromJson(r.first))`

**MerchantStatus Enum (8 States):**  
[merchant.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/models/merchant.dart#L11-L37)
```
draft                  → Initial creation, not submitted
pending/pendingVerification  → Submitted for review (status='pending')
underReview            → Admin reviewing manually
approved               → LIVE in marketplace, profiles.is_merchant=TRUE
suspended              → Admin action, temporarily disabled
rejected               → Admin action, rejection_reason stored
archived               → Soft deleted
```

---

## 2. Merchant Application Screen (Full Pipeline)

**Route:** `/merchant/apply`  
**Screen:** `MerchantApplicationScreen`  
**File:** [merchant_application_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/screens/merchant_application_screen.dart)

```
UI Structure (StatefulWidget):
├── AppBar: "Apply as Merchant"
└── SingleChildScrollView + Form:
    ├── Logo Upload Row:
    │   └── GestureDetector → InkWell CircleAvatar (_logoFile?)
    │         └── onTap: ImagePicker().pickImage(source: gallery) → _logoFile (XFile)
    │
    ├── Banner Upload Card:
    │   └── GestureDetector → Container with _bannerFile or placeholder icon
    │         └── onTap: ImagePicker().pickImage(source: gallery) → _bannerFile
    │
    ├── Business Name (TextFormField, validator required, maxLength 100)
    ├── Business Description (TextFormField, maxLines 3)
    ├── Business Address (TextFormField)
    ├── Business Email (TextFormField, keyboardType: emailAddress)
    ├── Business Phone (TextFormField, keyboardType: phone)
    ├── Category DropdownButtonFormField:
    │   └── items: ref.watch(categoriesAsyncProvider).whenData → list
    │       → DropdownMenuItem<Category>(value: cat)
    └── Submit Button (ElevatedButton with loading state when _isSubmitting)
        → _submitApplication()
```

### 2.1 Submit Application Pipeline (_submitApplication)

```dart
// [merchant_application_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/screens/merchant_application_screen.dart#L75-L160)
Future<void> _submitApplication() async:
  if (!_formKey.currentState!.validate()) return;
  setState(() => _isSubmitting = true);

  Step 1: Create Merchant record
  ├── final merchant = await ref
  │       .read(merchantRepositoryProvider)
  │       .createOrUpdateMerchant(
  │          Merchant(
  │            id: currentUser!.id,
  │            businessName: _businessNameCtrl.text,
  │            businessDescription: _businessDescCtrl.text,
  │            businessAddress: _businessAddrCtrl.text,
  │            businessEmail: _businessEmailCtrl.text,
  │            businessPhone: _businessPhoneCtrl.text,
  │            categoryId: _selectedCategory?.id,
  │            status: MerchantStatus.draft,  ← temporary
  │            createdAt: merchant?.createdAt,
  │          ),
  │          submitForReview: true  ← OVERRIDES status → 'pending' + submitted_at=NOW
  │        );
  │
  └── Underlying call → MerchantService.createOrUpdateMerchant
        → _client.from('merchants').upsert(
            {
              id, business_name, business_description, business_address,
              business_email, business_phone, category_id,
              status: submitForReview ? 'pending' : status,
              submitted_at: submitForReview ? DateTime.now() : null,
            },
            onConflict: 'id'
           ).select().single()

  Step 2: Upload Logo (with Web/Mobile branching)
  ├── if (_logoFile != null)
  │   if (kIsWeb)
  │     bytes = await _logoFile.readAsBytes();
  │     logoUrl = await merchantRepo.uploadBusinessLogoBytes(
  │                       merchant.id, bytes, _logoFile.name);
  │   else
  │     logoUrl = await merchantRepo.uploadBusinessLogo(
  │                       merchant.id, File(_logoFile.path));
  │
  └── Upload path: merchant_media/$merchantId/logo.$ext
        → _client.storage.from('merchant_media').upload(...)
        → _client.storage.from('merchant_media').getPublicUrl(...)

  Step 3: Upload Banner (same pattern as logo)
  └── Upload path: merchant_media/$merchantId/banner.$ext

  Step 4: Update merchant media URLs
  └── await ref.read(merchantRepositoryProvider).updateMerchantMedia(
         merchant.id,
         logoUrl: logoUrl,
         bannerUrl: bannerUrl,
       );
  → _client.from('merchants').update({business_logo_url, business_banner_url}).eq('id', id)

  Step 5: Exit
  ├── Success → context.go('/home'); SnackBar "Application Submitted"
  └── Error → setState(() => _isSubmitting = false); SnackBar error message
```

---

## 3. Merchant Dashboard Screen

**Route:** `/merchant/dashboard`  
**Screen:** `MerchantDashboardScreen`  
**File:** [merchant_dashboard_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/merchants/screens/merchant_dashboard_screen.dart)

```
Navigation access:
├── Profile Tab → currentMerchantProvider.status == approved
│     → "Open Merchant Dashboard" → context.go('/merchant/dashboard')
└── AppBar leading back button → context.pop()

Providers:
├── currentMerchantProvider → Merchant (profile card + store data)
├── currentWalletProvider → Wallet (merchantBalance for stat card)
└── merchantProductsProvider(currentMerchant!.id) (StreamProvider.family)
      → Supabase stream on products.merchant_id
      ORDER BY created_at DESC

UI Layout:
├── Merchant Profile Header Card:
│   ├── business_logo_url (CircleAvatar radius: 36)
│   ├── business_name (title large/bold)
│   ├── business_description (subtitle, 2 max lines)
│   └── status badge: Approved / Vacation Mode (if is_vacation_mode)
│
├── Stats Grid (2×2) - 4 cards:
│   ├── Wallet Balance
│   │   └── Icon(Icons.account_balance_wallet, successColor)
│   │   └── Text("₦${wallet.merchantBalance.toStringAsFixed(2)}")
│   │       → WALLET.merchantBalance (separate from customer balance!)
│   │
│   ├── Product Count
│   │   └── Icon(Icons.inventory_2, infoColor)
│   │   └── Text("${merchantProducts.length}")
│   │
│   ├── Orders (⚠️ HARDCODED = 0 — see Known Issues)
│   │   └── Icon(Icons.shopping_bag, warningColor)
│   │   └── Text("0")
│   │
│   └── Pending (⚠️ HARDCODED = 0)
│       └── Icon(Icons.pending_actions, dangerColor)
│       └── Text("0")
│
├── Quick Actions Row (2 buttons):
│   ├── Edit Store → context.go('/merchant/store')
│   │   └── Icon(Icons.store)
│   └── Add Product → context.go('/merchant/product')
│       └── Icon(Icons.add_shopping_cart)
│
└── Recent Products Section:
    ├── Section Header "Recent Products" + "See All" → context.go('/merchant/store')
    └── merchantProducts.take(5) → ProductCard horizontal ListView
        └── ProductCard onTap → context.go('/merchant/product/${product.id}')
```

---

## 4. Store Management Screen

**Route:** `/merchant/store`  
**Screen:** `MerchantStoreManagementScreen`  
**File:** `lib/features/merchants/screens/merchant_store_management_screen.dart`

```
Purpose: Edit store-wide settings + manage all products (add/archive/edit)

Edit-able Merchant Model Fields:
├── Business details:
│   ├── business_name
│   ├── business_description
│   ├── business_address
│   ├── business_email
│   ├── business_phone
│   └── category_id (drop-down)
│
├── Media:
│   ├── business_logo_url → re-upload widget
│   └── business_banner_url → re-upload widget
│
├── Operational:
│   ├── is_vacation_mode (Switch)
│   │   → toggles store visibility for customers
│   │   → shows vacation_message overlay on /store/:id
│   └── vacation_message (TextFormField, only editable if is_vacation_mode=true)
│
└── operating_hours (JSONB - advanced config, 7 days per week schedule)
    └── saved as nested Map<String, dynamic>:
        {
          "monday": {"open": "09:00", "close": "18:00", "isOpen": true},
          "tuesday": {...}, ...
        }

Product Management Section (below store settings):
├── Floating Action Button → context.go('/merchant/product') (create)
└── merchantProductsProvider(merchantId) → GridView.count of products:
    ├── ProductCard shows thumbnail, name, price, is_active badge
    ├── is_active Switch → toggle product visibility in marketplace
    │   → ProductRepository.toggleProductActiveStatus(productId)
    │       → _client.from('products').update({is_active: !isActive}).eq('id', id)
    └── Tap card → context.go('/merchant/product/${product.id}') (edit)
```

---

## 5. Product CRUD (Merchant-side)

### 5.1 Product Form Screen (Create + Edit)

**Routes:**
- Create: `/merchant/product` (no productId)
- Edit: `/merchant/product/:productId` (has productId)

**Screen:** `ProductFormScreen`  
**File:** [product_form_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/products/screens/product_form_screen.dart)

```
State Initialization:
├── IF productId param exists:
│   └── final product = ref.watch(productByIdProvider(productId));
│       → pre-fill all text controllers from product fields
│       → _slugCtrl.text = product.slug
│       → _existingImages = product.images (existing images list for display with remove buttons)
│       → _selectedCategoryId = product.categoryId
│       → _productType = product.productType
│       → _tagsList = product.tags
│       → _isActive = product.isActive
│
└── ELSE (CREATE):
    ├── all controllers empty
    ├── _isActive = true (default)
    └── _productType = ProductType.physical

Form Fields:
├── Multi-Image Picker:
│   ├── GridView of:
│   │   ├── [Existing Images from product.images]
│   │   │   └── each has X close button → removes from _existingImages
│   │   └── [New Images from XFile picker]
│   │       └── each has X close button → removes from _newImages
│   └── "Add Image" FAB at bottom → ImagePicker().pickMultiImage()
│
├── Product Name * (required)
│   └── onChanged → _slugCtrl = slugify(nameController.text)
│       (auto-generated slug: lowercase, hyphens, no special chars)
│
├── Product Slug (auto-filled, editable)
│   └── UNIQUE CONSTRAINT per merchant_id (DB level: UNIQUE(merchant_id, slug))
│
├── Description (maxLines: 5)
├── Price (currency ₦, keyboard: numberWithOptions(decimal: true))
│   └── NUMERIC(12,2) in DB
├── Stock Quantity (keyboard: number):
│   ├── Physical: typically ≥0
│   └── Digital: set to 0
├── Category Dropdown (from categoriesAsyncProvider)
├── ProductType Radio Buttons:
│   ├── ProductType.physical → requires shipping/delivery
│   └── ProductType.digital → stock=0, no delivery fee logic
├── Tags Input (comma-separated TextFormField):
│   └── onSubmitted → split(',') → trim → addAll → _tagsList.toSet() → unique
├── is_active Switch (default true)
│   └── if false → product won't appear in /store, /home, /category results
│       (Active Products queries: onlyActive: true)
└── Buttons Row:
    ├── (IF EDIT MODE) Delete Button:
    │   └── showDialog Confirmation → "Delete this product?"
    │       → ProductRepository.deleteProduct(productId)
    │       → context.go('/merchant/store')
    │
    └── Save Button (_saveProduct())
        → ref.read(productRepositoryProvider).createProduct(product) OR updateProduct(product)
```

### 5.2 Save Product Pipeline (_saveProduct)

```dart
// [product_form_screen.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/products/screens/product_form_screen.dart#L70-L195)
Future<void> _saveProduct() async:
  if (!_formKey.currentState!.validate()) return;
  setState(() => _isSaving = true);

  final merchant = ref.read(currentMerchantProvider);
  if (merchant == null) throw 'Merchant not found';

  // Build product object
  final product = Product(
    id: widget.productId ?? uuid.v4(),     // new UUID for create
    merchantId: merchant.id,
    name: _nameCtrl.text,
    slug: _slugCtrl.text,
    description: _descCtrl.text,
    price: double.tryParse(_priceCtrl.text) ?? 0.0,
    stockQuantity: int.tryParse(_stockCtrl.text) ?? 0,
    productType: _productType,
    categoryId: _selectedCategoryId,
    tags: _tagsList,
    isActive: _isActive,
    images: [..._existingImages, ...placeholder_URLs],
      // ↑ placeholder URLs only — real URLs filled after upload
    rating: editing ? product.rating : 0.00,
    totalReviews: editing ? product.totalReviews : 0,
    createdAt: editing ? product.createdAt : DateTime.now(),
  );

  ├── IF (editing productId != null):
  │   └── ProductRepository.updateProduct(product)
  │       → _client.from('products').update(product.toJson()).eq('id', id).select().single()
  │
  └── ELSE (CREATE):
      └── ProductRepository.createProduct(product)
          → _client.from('products').insert(product.toJson()).select().single()

  // Upload new images (kIsWeb branching)
  ├── final uploadedUrls = [];
  ├── for each image in _newImages:
  │     kIsWeb → uploadProductImageBytes(productId, bytes, name)
  │     else  → uploadProductImage(productId, File(path))
  │     uploadedUrls.add(url);
  │
  │     Storage path: product_images/$productId/$uuid.$ext
  │       → MerchantService.uploadProductImage / uploadProductImageBytes
  │
  ├── final allImages = [..._existingImages, ...uploadedUrls];
  └── if (allImages != product.images) // optimize: only update if changed
        ProductRepository.updateProductImages(productId, allImages)
        → _client.from('products').update({images: allImages}).eq('id', id)

  → invalidate providers: merchantProductsProvider, allActiveProductsProvider
  → context.go('/merchant/store'); SnackBar success
```

### 5.3 Product Model (Merchant Perspective)

[product.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/products/models/product.dart#L8-L178)
```dart
Product {
  id, merchantId, categoryId,
  name, slug (UNIQUE per merchant),
  description,
  price (NUMERIC 12,2),
  stockQuantity,
  productType: ProductType.physical / ProductType.digital,
  isFeatured (Admin set),
  isActive (Merchant toggle),
  rating (NUMERIC 3,2, default 0.00),
  totalReviews (default 0),
  images: TEXT[] (JSON array),
  tags: TEXT[],
  createdAt, updatedAt
}
```

---

## 6. Merchant Order Management

### 6.1 Orders Flow (Current Implementation)

**Note:** Merchant-side order management UI has not been implemented yet (Orders/Pending stats = hardcoded "0" on dashboard). However the backend infrastructure exists for future screens.

**Order Service Methods for Merchant Scoping:**  
[order_service.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/orders/services/order_service.dart)

```
Merchant-scoped queries (merchantId = currentMerchant!.id):

1. OrderService.fetchOrders(merchantId: merchant.id, status: filter)
   → SELECT * FROM orders
     WHERE merchant_id = $1 [AND status = $2]
     ORDER BY created_at DESC

2. OrderService.listenToMerchantOrders(merchantId) → Realtime stream
   → _client.from('orders').stream(primaryKey:['id'])
        .eq('merchant_id', merchantId)
        .order('created_at', ascending:false)

3. OrderService.updateOrderStatus(orderId, newStatus, {trackingNumber, notes})
   → _client.from('orders').update({
       status: newStatus.toJson(),
       '${newStatus}_at': DateTime.now().toIso8601String(),
       // e.g., status='shipped' + shipped_at + tracking_number
       tracking_number: trackingNumber ?? existing,
     }).eq('id', orderId).select().single()
```

### 6.2 Expected Order State Transitions (Merchant-side)

```
Customer checkout creates: status = 'payment_pending'
  (Note: Wallet debit & status→'paid' transition not implemented in checkout yet)

After payment is confirmed (status='paid'):

Merchant action → status transitions:
├── ACCEPT ORDER: paid → accepted
│   (merchant confirms they can fulfill)
├── START PREPARING: accepted → preparing
│   (preparing_at auto-set)
├── MARK SHIPPED: preparing → shipped
│   └── (requires tracking_number input)
└── (Customer side) DELIVERED → completed
    (customer confirms receipt on OrderDetailScreen)

Special flows:
├── CANCEL BY MERCHANT: paid/accepted/preparing → cancelled
│   → cancelled_by = 'merchant', cancellation_reason (Dialog TextFormField)
│   → (Should trigger: Wallet ledger refund entry + status→refunded — TBD)
└── REFUND PROCESS: completed → refunded
    → refunded_at auto-set
    → (Should debit merchantBalance, credit customer balance via ledger)
```

---

## 7. Merchant Wallet (Dual Balance System)

### 7.1 Balance Separation

From [wallet.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/models/wallet.dart#L1-L64) & [supabase_schema.sql](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/supabase_schema.sql#L119-L157):

```
wallets table:
┌─────────────────┬───────────────────────────────┬───────────────────────┐
│ Column          │ Customer Usage                │ Merchant Usage        │
├─────────────────┼───────────────────────────────┼───────────────────────┤
│ balance         │ ✓ Spendable (fund, buy, etc.) │ ✓ Can also spend      │
│                 │                               │   (as customer)       │
├─────────────────┼───────────────────────────────┼───────────────────────┤
│ merchant_balance│ ✗ NEVER touched for normal    │ ✓ Earnings accumulates│
│                 │   customer transactions       │   here from sales     │
└─────────────────┴───────────────────────────────┴───────────────────────┘

Both balances shown on /wallet screen BalanceCard:
  ├── Available Balance: ₦{balance}
  └── (If merchantBalance > 0) Divider + Merchant Balance: ₦{merchantBalance}
```

### 7.2 Ledger Entry Types for Merchant Earnings

[wallet_transaction_type.dart](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/lib/features/wallet/models/wallet_transaction_type.dart#L3-L22)

```
When a customer pays an order (future implementation):
┌────────────────────────────────────────────────────────────┐
│ Customer wallet:                                            │
│   entryType = merchantPurchase, amount = -(total)          │
│   → balanceAfter = wallet.balance - total                   │
│   reference = order_id, metadata = {merchant_id, product_id}│
│                                                             │
│ Merchant wallet:                                            │
│   entryType = merchantCredit, amount = +(total)             │
│   → merchantBalanceAfter = wallet.merchantBalance + total   │
│   reference = order_id, metadata = {customer_id}            │
└────────────────────────────────────────────────────────────┘

Withdrawal (future implementation):
  entryType = withdrawal, amount = -(merchantBalance)
  → merchantBalanceAfter = wallet.merchantBalance - withdrawalAmount
  → external reference to Monnify/Paystack transfer

Refund (future):
  Customer side: entryType = refund, amount = +(total)
  Merchant side: entryType = merchantPurchase reversal (negative credit)
```

---

## 8. Featured Merchants/Products Visibility

### 8.1 Home Feed Providers (Customer-seen)

```
featuredMerchantsProvider:
→ MerchantService.fetchMerchants(
     onlyApproved: true,   ← status='approved'
     onlyFeatured: true,   ← is_featured=true
     orderBy: 'rating', limit: 10,
  )
→ _client.from('merchants').select()
    .eq('status', 'approved')
    .eq('is_featured', true)
    .order('rating', ascending:false)
    .limit(10)

featuredProductsProvider:
→ ProductService.fetchFeaturedProducts(limit:10)
→ _client.from('products').select()
    .eq('is_active', true)
    .eq('is_featured', true)
    .order('created_at', ascending:false)
    .limit(10)

NOTE: is_featured fields are SET BY ADMIN only (not accessible from merchant screens)
      is_sponsored = same pattern (paid placement booster)
```

---

## 9. Merchant-specific RLS Policies

From [supabase_schema.sql](file:///c:/Project/zeal/ZealChat-main/zealchat_flutter/supabase_schema.sql#L278-L285):

```sql
-- Products management (merchant CRUD only for their own products):
CREATE POLICY "Merchants can manage their own products"
ON public.products FOR ALL
USING (auth.uid() IN (
    SELECT id FROM public.merchants WHERE id = products.merchant_id
))
WITH CHECK (auth.uid() IN (
    SELECT id FROM public.merchants WHERE id = products.merchant_id
));
-- This allows: INSERT (merchant creates new product), UPDATE, DELETE, SELECT own
```

```sql
-- Merchant profile: can only modify own merchant record
CREATE POLICY "Users can create/update their own merchant profile"
ON public.merchants FOR ALL
USING (auth.uid() = id)
WITH CHECK (auth.uid() = id);
```

---

## 10. Complete Merchant Route Map

| Route | Screen | Status Required | Purpose |
|---|---|---|---|
| `/merchant/apply` | MerchantApplicationScreen | `null` / `rejected` | New application / re-apply |
| `/merchant/dashboard` | MerchantDashboardScreen | `approved` | Stats + quick actions |
| `/merchant/store` | MerchantStoreManagementScreen | `approved` | Edit store info + all products |
| `/merchant/product` | ProductFormScreen (CREATE) | `approved` | Add new product |
| `/merchant/product/:productId` | ProductFormScreen (EDIT) | `approved` + own product | Edit existing product |
| `/wallet` | WalletScreen | any (merchantBalance card shown) | See merchant earnings balance |
| `/wallet/transactions` | TransactionHistoryScreen | any | Filter by `entryType=merchantCredit` etc. |

---

## 11. Known Issues & Incomplete Implementations (Merchant-side)

From code analysis, these areas are not yet implemented despite backend models/support existing:

| # | Feature | Implementation Status | Files / Backing |
|---|---|---|---|
| 1 | **Orders management UI** | ❌ Hardcoded 0 on dashboard | `order_service.dart` has listenToMerchantOrders() ready |
| 2 | **Pending orders** | ❌ Hardcoded 0 | Same — OrderStatus enum has 12 states including `paid/accepted/preparing` |
| 3 | **Order status transitions** | ❌ No merchant UI button | updateOrderStatus() exists in OrderService |
| 4 | **Tracking number** | ❌ Not hooked to UI | `tracking_number` column on orders exists |
| 5 | **Wallet debit on checkout** | ❌ No ledger write | Creates `payment_pending` only; no wallet charge |
| 6 | **Order stock decrement** | ❌ Client not triggering | DB has decrement_product_stock trigger in spec |
| 7 | **Product sold count** | ❌ No merchantBalance increments | merchantCredit type exists but never written |
| 8 | **Withdrawal screen** | ❌ Coming Soon | withdrawal type + wallet balance both exist |
| 9 | **Vacation Mode visibility** | ✅ Backend on merchant ✗ Frontend store filter | is_vacation_mode stored but /store/:id doesn't block purchases |
| 10 | **Product rating/reviews** | ❌ No UI + endpoints | rating, totalReviews columns exist on products |
| 11 | **Order disputes** | ❌ No UI | OrderStatus.disputed exists |
| 12 | **Sponsored toggle** | ❌ Merchant can't buy sponsorship | is_sponsored + is_featured = admin only |

---

## 12. State Management Dependency Chain (Merchant-scoped)

```
authStateProvider (Stream<AuthState>)
  → currentUserProvider (User?)

currentUserProvider ───────────────────────────────────┐
  ├─→ currentUserProfileProvider (Stream<UserProfile>) │
  ├─→ currentWalletProvider (Stream<Wallet>)           │
  │   └─→ walletTransactionsProvider (family)          │
  └─→ currentMerchantProvider (Stream<Merchant>)       │ Core Merchant Gate
      ├─→ merchantProductsProvider(merchantId)         │ Product Stream
      ├─→ merchantOrdersStreamProvider(merchantId)     │ (inactive - TBD)
      └─→ featuredMerchantsProvider (global, no auth)  │ Marketplace
            (also used by home screen)                 └───────────┘
```
