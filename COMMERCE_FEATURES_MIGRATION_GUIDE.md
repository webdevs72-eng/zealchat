# Commerce Features Migration Guide

## Overview
This guide documents the migration of commerce features from Supabase to Firebase, including Orders, Reviews, Wallet, Coupons, and Products.

## Files Created

### 1. Order Service
**File:** `lib/features/orders/services/order_service_firebase.dart`

Handles all order-related operations:
- `fetchUserOrders()` - Get paginated user orders
- `fetchOrderById()` - Get specific order
- `createOrder()` - Create new order with items
- `updateOrderStatus()` - Update order status (pending → confirmed → processing → shipped → delivered → completed)
- `listenToOrder()` - Real-time order updates
- `streamUserOrders()` - Real-time stream of user orders

**Key Changes:**
- Replaced Supabase `.from('orders').select()` with Firestore collection queries
- Implemented Firestore transactions for atomic operations
- Order data now stored in `/orders` collection

### 2. Review Service
**File:** `lib/features/reviews/services/review_service_firebase.dart`

Handles product reviews and ratings:
- `fetchProductReviews()` - Get reviews for a product
- `streamProductReviews()` - Real-time product reviews
- `createReview()` - Create new review (triggers rating update)
- `updateReview()` - Update existing review
- `deleteReview()` - Delete review (triggers rating update)
- `getProductRatingSummary()` - Get average rating and distribution
- `getUserReviews()` - Get all reviews by a user

**Key Changes:**
- Reviews stored as subcollection: `/products/{productId}/reviews/{reviewId}`
- Automatic product rating calculation on review changes
- Rating distribution calculated on-demand from subcollection

### 3. Wallet Service
**File:** `lib/features/wallet/services/wallet_service_firebase.dart`

Handles wallet and balance operations:
- `getOrCreateWallet()` - Initialize wallet for user
- `getBalance()` - Get current balance
- `addFunds()` - Credit wallet (uses transactions)
- `deductFunds()` - Debit wallet with balance check (uses transactions)
- `getTransactionHistory()` - Paginated transaction history
- `streamWalletBalance()` - Real-time balance stream

**Key Changes:**
- Firestore transactions ensure atomicity for balance operations
- Transactions stored as subcollection: `/wallet/{userId}/transactions/{txnId}`
- Prevents race conditions with server-side transaction handling

### 4. Coupon Service
**File:** `lib/features/coupons/services/coupon_service_firebase.dart`

Handles coupon management:
- `getActiveCoupons()` - Get all valid coupons
- `validateCoupon()` - Validate coupon code
- `getCouponById()` - Get specific coupon
- `createCoupon()` - Create coupon (admin only)
- `updateCoupon()` - Update coupon settings
- `incrementCouponUsage()` - Track usage (with transaction)
- `deleteCoupon()` - Delete coupon
- `streamActiveCoupons()` - Real-time active coupons

**Key Changes:**
- Coupons stored in `/coupons` collection
- Expiry date compared with `Timestamp.now()` for validity
- Usage counter incremented atomically

## Migration Steps

### Step 1: Update Service Files
1. Replace existing Supabase service implementations with Firebase versions
2. Import Firebase packages and constants
3. Update constructor parameters to accept Firebase instances

### Step 2: Update Providers
Update provider files to inject Firebase instances:

```dart
final orderServiceProvider = Provider<OrderService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  return OrderService(firestore: firestore, auth: auth);
});
```

### Step 3: Update Repositories
No changes needed if repositories abstract the service layer properly.

### Step 4: Test Each Feature
- Orders: Create, update, fetch orders
- Reviews: Create, update, delete reviews; verify rating updates
- Wallet: Add funds, deduct funds, view history
- Coupons: Validate codes, track usage

## Data Model Mappings

### Orders
**Supabase:** `orders` table
**Firebase:** `/orders` collection
```json
{
  "user_id": "uid",
  "merchant_id": "merchant_uid",
  "order_number": "ORD-1234567890",
  "status": "completed",
  "items": [{product_id, quantity, price}],
  "total_amount": 99.99,
  "shipping_address": {...},
  "payment_method": "card",
  "created_at": timestamp,
  "updated_at": timestamp
}
```

### Reviews
**Supabase:** `product_reviews` table
**Firebase:** `/products/{productId}/reviews` subcollection
```json
{
  "product_id": "prod_id",
  "user_id": "uid",
  "merchant_id": "merchant_uid",
  "rating": 5,
  "title": "Great product",
  "comment": "Very satisfied",
  "images": ["url1", "url2"],
  "created_at": timestamp,
  "updated_at": timestamp
}
```

### Wallet
**Supabase:** `wallet` table + `wallet_transactions`
**Firebase:** `/wallet/{userId}` + `/wallet/{userId}/transactions`
```json
{
  "balance": 500.00,
  "currency": "USD",
  "total_earned": 1000.00,
  "total_spent": 500.00,
  "created_at": timestamp
}
```

### Coupons
**Supabase:** `coupons` table
**Firebase:** `/coupons` collection
```json
{
  "code": "SAVE20",
  "discount_percentage": 20.0,
  "discount_amount": null,
  "max_uses": 100,
  "current_uses": 45,
  "expiry_date": timestamp,
  "is_active": true,
  "created_at": timestamp
}
```

## Transaction Handling

### Wallet Operations
Both `addFunds()` and `deductFunds()` use Firestore transactions:

```dart
await _firestore.runTransaction((transaction) async {
  // Read current balance
  final walletDoc = await transaction.get(walletRef);
  
  // Calculate new balance
  final newBalance = currentBalance + amount;
  
  // Update in transaction
  transaction.update(walletRef, {'balance': newBalance});
  
  // Record transaction atomically
  transaction.set(txnRef, transactionData);
});
```

### Coupon Usage
Usage counter incremented atomically:

```dart
transaction.update(couponRef, {
  'current_uses': currentUses + 1,
});
```

## Real-time Features

### Order Updates
```dart
Stream<Map<String, dynamic>?> listenToOrder(String orderId)
```
Allows customers to see live status updates.

### Wallet Balance
```dart
Stream<double> streamWalletBalance(String userId)
```
Real-time balance updates as transactions occur.

### Active Coupons
```dart
Stream<List<Map<String, dynamic>>> streamActiveCoupons()
```
Admin dashboard sees new/expired coupons in real-time.

## Firestore Indexes

These indexes may be automatically created by Firestore or can be manually created:

```
Collection: orders
- Indexes: (user_id, created_at), (merchant_id, status)

Collection: coupons
- Indexes: (is_active, expiry_date), (code, is_active)

Collection: wallet/{userId}/transactions
- Indexes: (timestamp)
```

## Performance Considerations

1. **Pagination:** Use `limit()` and `offset()` for large result sets
2. **Transactions:** Keep transaction scopes small to reduce lock time
3. **Subcollections:** Product reviews as subcollections keep related data together
4. **Indexes:** Create composite indexes for complex queries
5. **Caching:** Use Riverpod FutureProvider for caching

## Error Handling

All services throw appropriate exceptions:
- `Exception('User not authenticated')` - Auth required
- `Exception('Product not found')` - Resource missing
- `Exception('Insufficient wallet balance')` - Validation failed
- `Exception('Coupon not found')` - Invalid coupon

## Testing Checklist

- [ ] Create order with multiple items
- [ ] Update order status through workflow
- [ ] Create review and verify rating updates
- [ ] Add/deduct wallet funds and verify balance
- [ ] Get transaction history
- [ ] Apply valid coupon code
- [ ] Reject invalid/expired coupon
- [ ] Track coupon usage count
- [ ] Test real-time streams (orders, wallet, coupons)

