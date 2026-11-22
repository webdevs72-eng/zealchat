# Supabase to Firebase Migration Summary

## Overview
Successfully migrated 15 Supabase service files to Firebase/Cloud Firestore for the ZealChat Flutter application.

## Files Migrated

### 1. **Category Service** (`lib/features/categories/services/category_service.dart`)
**Changes:**
- Replaced `SupabaseClient` with `FirebaseFirestore.instance`
- `.from('categories').select().eq('is_active', true)` → `.collection('categories').where('is_active', isEqualTo: true)`
- `.order('sort_order')` → `.orderBy('sort_order')`
- Stream operations now use `.snapshots()` instead of `.stream(primaryKey: ['id'])`

### 2. **Coupon Service** (`lib/features/coupons/services/coupon_service.dart`)
**Changes:**
- Firestore queries for case-insensitive code matching
- Replaced `.count(CountOption.exact)` with `.count().get()`
- Multiple where conditions for validation logic
- Timestamp comparisons using `DateTime` objects directly

### 3. **Coupon Repository** (`lib/features/coupons/repositories/coupon_repository.dart`)
**Changes:**
- Replaced `_client.auth.currentUser?.id` with `_auth.currentUser?.uid` (Firebase Auth)
- Updated to use new `CouponService` constructor

### 4. **Follow Service** (`lib/features/follows/services/follow_service.dart`)
**Changes:**
- Subcollection pattern: `merchant_follows` collection
- Document IDs: `${userId}_$merchantId` for follow relationships
- `.count().get()` for follower count queries
- Server-side timestamps with `FieldValue.serverTimestamp()`

### 5. **Review Service** (`lib/features/merchants/services/review_service.dart`)
**Changes:**
- Subcollection structure: reviews under `merchants/{merchantId}/reviews`
- Enhanced user profile fetching for review authors
- Automatic merchant rating calculation with batch updates
- RLS equivalent through Firestore security rules

### 6. **Review Providers** (`lib/features/merchants/providers/review_providers.dart`)
**Changes:**
- Removed `Supabase.instance.client` dependency
- Simplified `ReviewService` instantiation
- Updated provider to work with new Firebase-based service

### 7. **Notification Service** (`lib/features/notifications/services/notification_service.dart`)
**Changes:**
- Subcollection pattern: `users/{userId}/notifications`
- Batch write operations for `markAllAsRead`
- Removed `CountOption.exact` in favor of `.count().get()`
- Stream with automatic id mapping

### 8. **Announcement Providers** (`lib/features/notifications/providers/announcement_providers.dart`)
**Changes:**
- Timestamp handling for Firestore `Timestamp` type
- Direct Firestore queries in provider
- Dynamic timestamp filtering in `.where()` clauses

### 9. **Order Service** (`lib/features/orders/services/order_service.dart`)
**Changes:**
- Offset pagination: `.offset(offset)` for Firestore pagination
- Conditional query building for filters
- `FieldValue.increment()` for status timestamp updates
- Batch write for dispute creation

### 10. **Product Service** (`lib/features/products/services/product_service.dart`)
**Changes:**
- Implemented client-side search fallback (Firestore limitation)
- Removed `.or()` operator - implemented post-fetch filtering
- Streaming merchant products with full document ID mapping

### 11. **Chat Service** (`lib/features/chats/services/chat_service.dart`)
**Changes:**
- Subcollection structure: `conversations/{conversationId}/messages`
- Realtime subscriptions via `.snapshots()` instead of PostgreSQL changes
- File uploads to Firebase Storage with download URL generation
- Member queries with nested profile data fetching
- Batch operations for group conversation creation

### 12. **Admin Providers** (`lib/features/admin/providers/admin_providers.dart`)
**Changes:**
- Custom claims verification via Firebase IdToken
- `.count().get()` for aggregate queries
- `AggregateQuerySnapshot` for count results
- Admin role checking via Firestore document or custom claims

### 13. **Wishlist Service** (`lib/features/wishlist/services/wishlist_service.dart`)
**Changes:**
- Subcollection: `users/{userId}/wishlist`
- Document IDs as product IDs for unique constraints
- Batch delete for `clearWishlist`

### 14. **Address Service** (`lib/features/saved_addresses/services/address_service.dart`)
**Changes:**
- Subcollection: `users/{userId}/addresses`
- Batch operations for setting default address
- Updated `getById` to accept `userId` parameter

### 15. **Wallet Service** (`lib/features/wallet/services/wallet_service.dart`)
**Changes:**
- Subcollection ledger: `wallets/{userId}/ledger`
- Server-side timestamp generation
- Offset pagination for transaction history
- Separate methods for wallet and ledger operations

---

## Key Migration Patterns

### Pattern 1: Query Conversion
```dart
// Supabase
await _client.from('table').select().eq('field', value)

// Firebase
await _firestore.collection('table').where('field', isEqualTo: value).get()
```

### Pattern 2: Realtime Subscriptions
```dart
// Supabase
_client.from('table').stream(primaryKey: ['id'])

// Firebase
_firestore.collection('table').snapshots()
```

### Pattern 3: Timestamp Handling
```dart
// Supabase
DateTime.now().toIso8601String()

// Firebase
FieldValue.serverTimestamp()
```

### Pattern 4: Authentication
```dart
// Supabase
_client.auth.currentUser?.id

// Firebase
_auth.currentUser?.uid
```

### Pattern 5: Subcollections
```dart
// Supabase (separate table)
_client.from('coupon_usages').select().eq('coupon_id', id)

// Firebase (subcollection)
_firestore.collection('coupons').doc(id).collection('usages').get()
```

---

## Dependencies Verified

The following Firebase dependencies are already in `pubspec.yaml`:
- `firebase_core: ^0.24.0` ✓
- `firebase_auth: ^4.15.0` ✓
- `cloud_firestore: ^4.14.0` ✓
- `firebase_storage: ^11.6.0` ✓

**Action Required:** Remove `supabase_flutter` dependency from `pubspec.yaml` if no longer needed.

---

## Firestore Collection Structure

```
users/
  {userId}/
    conversations/
      {conversationId}/
        (metadata)
    notifications/
      {notificationId}/
        (notification data)
    addresses/
      {addressId}/
        (address data)
    wishlist/
      {productId}/
        (wishlist entry)

conversations/
  {conversationId}/
    messages/
      {messageId}/
        reactions/
          {userId}/
        read_receipts/
          {userId}/
    typing_indicators/
      {userId}/
    members/
      {memberId}/

merchants/
  {merchantId}/
    reviews/
      {reviewId}/

coupons/
  {couponId}/
    usages/
      {usageId}/

orders/
  {orderId}/
    (order data)

products/
  {productId}/
    (product data)

wallets/
  {userId}/
    ledger/
      {entryId}/

disputes/
  {disputeId}/
    (dispute data)

system_announcements/
  {announcementId}/
    (announcement data)

withdrawal_requests/
  {requestId}/
    (withdrawal data)

admin_users/
  {userId}/
    role: string

admin_settings/
  default/
    (settings data)
```

---

## Security Considerations

### Firestore Security Rules Required

```javascript
// Users collection
match /users/{userId} {
  allow read, write: if request.auth.uid == userId;
  
  // Subcollections
  match /conversations/{convId} {
    allow read, write: if request.auth.uid == userId;
    match /messages/{msgId} {
      allow read: if request.auth.uid == userId;
      allow create: if request.auth.uid == userId && 
                       request.resource.data.sender_id == request.auth.uid;
    }
  }
}

// Conversations
match /conversations/{convId} {
  allow read: if request.auth.uid in resource.data.participant_ids;
  match /messages/{msgId} {
    allow read: if request.auth.uid in get(/databases/$(database)/documents/conversations/$(convId)).data.participant_ids;
    allow create: if request.auth != null;
  }
}

// Admin access
match /admin_users/{userId} {
  allow read: if request.auth.uid == userId || request.auth.token.admin_role != null;
  allow write: if request.auth.token.admin_role != null;
}
```

---

## Breaking Changes & Migration Steps

### 1. Service Initialization
**Before:**
```dart
final supabaseClient = Supabase.instance.client;
final service = CategoryService(supabaseClient);
```

**After:**
```dart
final service = CategoryService();
```

### 2. Authentication
**Before:**
```dart
final userId = Supabase.instance.client.auth.currentUser?.id;
```

**After:**
```dart
final userId = FirebaseAuth.instance.currentUser?.uid;
```

### 3. Stream Types
**Before:**
```dart
Stream<List<Category>> returns List<Map<String, dynamic>>
```

**After:**
```dart
Stream<List<Category>> returns strongly typed objects
```

---

## Testing Checklist

- [ ] Authentication flow with Firebase Auth
- [ ] Category listing and filtering
- [ ] Coupon validation and usage tracking
- [ ] Follow/unfollow functionality
- [ ] Review creation and rating calculations
- [ ] Notification delivery and read status
- [ ] Order creation and status updates
- [ ] Product search and filtering
- [ ] Chat message sending and receiving
- [ ] Admin dashboard data loading
- [ ] Wishlist operations
- [ ] Address management
- [ ] Wallet transactions and balance updates

---

## Rollback Plan

If issues occur:
1. Keep old Supabase imports in a separate branch
2. Run both services in parallel during transition
3. Maintain data sync between platforms during testing
4. Create Firebase migration scripts for existing data

---

## Notes

- All services now use dependency injection with no-argument constructors
- Firestore uses `SetOptions(merge: true)` for upsert operations
- Batch operations are used for multi-document transactions
- Subcollections are preferred over flat document structures for better scalability
- Timestamps are handled via server-side generation where possible
