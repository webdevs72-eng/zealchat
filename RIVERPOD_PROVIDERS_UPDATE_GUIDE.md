# Riverpod Providers Update Guide

## Overview
This guide explains how to update all Riverpod providers in the codebase to use Firebase services instead of Supabase. The migration maintains the same provider structure while changing the underlying implementation.

## Key Changes

### Before (Supabase)
```dart
final supabaseClientProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

final authServiceProvider = Provider<AuthService>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return AuthService(client);
});
```

### After (Firebase)
```dart
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final authServiceProvider = Provider<AuthService>((ref) {
  final firebaseAuth = ref.watch(firebaseAuthProvider);
  final firestore = ref.watch(firestoreProvider);
  return AuthService(firebaseAuth: firebaseAuth, firestore: firestore);
});
```

## Provider Update Templates

### 1. Firebase Base Providers

Add to every providers file that needs Firebase:

```dart
// Firebase instances
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final firebaseRealtimeDbProvider = Provider<FirebaseDatabase>((ref) {
  return FirebaseDatabase.instance;
});
```

### 2. Service Providers Pattern

**Template:**
```dart
final myServiceProvider = Provider<MyService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  final storage = ref.watch(firebaseStorageProvider);
  
  return MyService(
    firestore: firestore,
    auth: auth,
    storage: storage,
  );
});
```

### 3. Repository Providers Pattern

**Template:**
```dart
final myRepositoryProvider = Provider<MyRepository>((ref) {
  final service = ref.watch(myServiceProvider);
  return MyRepository(service);
});
```

## Feature-Specific Provider Updates

### Authentication Providers

**File:** `lib/features/authentication/providers/auth_providers.dart`

Already updated to:
```dart
final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final authServiceProvider = Provider<AuthService>((ref) {
  final firebaseAuth = ref.watch(firebaseAuthProvider);
  final firestore = ref.watch(firestoreProvider);
  return AuthService(firebaseAuth: firebaseAuth, firestore: firestore);
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final authService = ref.watch(authServiceProvider);
  final firestore = ref.watch(firestoreProvider);
  return AuthRepository(authService, firestore);
});

final authStateProvider = StreamProvider<User?>((ref) {
  final authService = ref.watch(authServiceProvider);
  return authService.authStateChanges;
});

final currentUserProvider = Provider<User?>((ref) {
  final authState = ref.watch(authStateProvider);
  return authState.valueOrNull;
});
```

### Profile Providers

**File:** `lib/features/profile/providers/profile_providers.dart`

Already updated to use Firebase instances.

### Merchant Providers

**File:** `lib/features/merchants/providers/merchant_providers.dart`

Already updated with:
```dart
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final merchantServiceProvider = Provider<MerchantService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  final storage = ref.watch(firebaseStorageProvider);
  return MerchantService(
    firestore: firestore,
    auth: auth,
    storage: storage,
  );
});
```

### Orders Providers

**File:** `lib/features/orders/providers/order_providers.dart` (TO CREATE)

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../authentication/providers/auth_providers.dart';
import '../services/order_service_firebase.dart';
import '../repositories/order_repository.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final orderServiceProvider = Provider<OrderService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  return OrderService(firestore: firestore, auth: auth);
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final service = ref.watch(orderServiceProvider);
  return OrderRepository(service);
});

final userOrdersProvider = FutureProvider<List<dynamic>>((ref) async {
  final repository = ref.watch(orderRepositoryProvider);
  return await repository.getUserOrders();
});

final orderByIdProvider = FutureProvider.family<dynamic, String>((ref, orderId) async {
  final repository = ref.watch(orderRepositoryProvider);
  return await repository.getOrderById(orderId);
});

final userOrdersStreamProvider = StreamProvider<List<dynamic>>((ref) {
  final service = ref.watch(orderServiceProvider);
  return service.streamUserOrders();
});
```

### Reviews Providers

**File:** `lib/features/reviews/providers/review_providers.dart` (ALREADY EXISTS - UPDATE)

Replace Supabase references with:
```dart
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final reviewServiceProvider = Provider<ReviewService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  return ReviewService(firestore: firestore, auth: auth);
});

final productReviewsProvider =
    StreamProvider.family<List<dynamic>, String>((ref, productId) {
  final service = ref.watch(reviewServiceProvider);
  return service.streamProductReviews(productId);
});

final productRatingSummaryProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, productId) async {
  final service = ref.watch(reviewServiceProvider);
  return await service.getProductRatingSummary(productId);
});
```

### Wallet Providers

**File:** `lib/features/wallet/providers/wallet_providers.dart` (TO CREATE)

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../authentication/providers/auth_providers.dart';
import '../services/wallet_service_firebase.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final walletServiceProvider = Provider<WalletService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  return WalletService(firestore: firestore, auth: auth);
});

final currentUserBalanceProvider = StreamProvider<double>((ref) async* {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    yield 0.0;
    return;
  }
  final service = ref.watch(walletServiceProvider);
  yield* service.streamWalletBalance(user.uid);
});

final walletTransactionsProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final service = ref.watch(walletServiceProvider);
  return await service.getTransactionHistory(user.uid);
});

class AddFundsNotifier extends AutoDisposeAsyncNotifier<void> {
  @override
  Future<void> build() async => null;

  Future<void> addFunds(double amount, String description) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('No user logged in');
      final service = ref.read(walletServiceProvider);
      await service.addFunds(user.uid, amount, description);
    });
    state = result;
    if (result.hasError) throw result.error!;
    // Refresh balance
    ref.invalidate(currentUserBalanceProvider);
    ref.invalidate(walletTransactionsProvider);
  }
}

final addFundsProvider = AutoDisposeAsyncNotifierProvider<AddFundsNotifier, void>(
  AddFundsNotifier.new,
);
```

### Coupon Providers

**File:** `lib/features/coupons/providers/coupon_providers.dart` (TO CREATE)

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/coupon_service_firebase.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final couponServiceProvider = Provider<CouponService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return CouponService(firestore: firestore);
});

final activeCouponsProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  final service = ref.watch(couponServiceProvider);
  return service.streamActiveCoupons();
});

final validateCouponProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, couponCode) {
    final service = ref.watch(couponServiceProvider);
    return service.validateCoupon(couponCode);
  },
);

class CouponValidationNotifier extends AutoDisposeAsyncNotifier<Map<String, dynamic>?> {
  @override
  Future<Map<String, dynamic>?> build() async => null;

  Future<void> validateAndApply(String couponCode) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final service = ref.read(couponServiceProvider);
      final coupon = await service.validateCoupon(couponCode);
      if (coupon == null) throw Exception('Invalid coupon code');
      return coupon;
    });
    state = result;
    if (result.hasError) throw result.error!;
  }
}

final couponValidationProvider =
    AutoDisposeAsyncNotifierProvider<CouponValidationNotifier, Map<String, dynamic>?>(
  CouponValidationNotifier.new,
);
```

### Chat Providers

**File:** `lib/features/chats/providers/chat_providers_firebase.dart`

Already created with Firebase support.

## Best Practices

### 1. Avoid Duplicating Firebase Providers

Instead of defining `firebaseAuthProvider` in every feature file, consider centralizing them:

**File:** `lib/core/providers/firebase_providers.dart`

```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:firebase_database/firebase_database.dart';

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseStorageProvider = Provider<FirebaseStorage>((ref) {
  return FirebaseStorage.instance;
});

final firebaseRealtimeDbProvider = Provider<FirebaseDatabase>((ref) {
  return FirebaseDatabase.instance;
});
```

Then in feature providers:
```dart
import '../../core/providers/firebase_providers.dart';

final myServiceProvider = Provider<MyService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  return MyService(firestore: firestore, auth: auth);
});
```

### 2. Use FamilyModifier for Parameterized Queries

```dart
// Fetch specific document by ID
final documentByIdProvider = FutureProvider.family<Map<String, dynamic>, String>(
  (ref, docId) async {
    final service = ref.watch(myServiceProvider);
    return await service.getDocumentById(docId);
  },
);

// Usage in widget:
final doc = ref.watch(documentByIdProvider('doc123'));
```

### 3. Use StreamProvider for Real-time Data

```dart
// Real-time updates
final realtimeDataProvider = StreamProvider<List<dynamic>>((ref) {
  final service = ref.watch(myServiceProvider);
  return service.watchRealTimeData();
});

// Usage in widget:
final data = ref.watch(realtimeDataProvider);
data.when(
  data: (items) => ListView(children: items.map(...).toList()),
  loading: () => CircularProgressIndicator(),
  error: (err, stack) => Text('Error: $err'),
);
```

### 4. Use AsyncNotifier for State-Modifying Operations

```dart
class CreateItemNotifier extends AutoDisposeAsyncNotifier<Item?> {
  @override
  Future<Item?> build() async => null;

  Future<Item> createItem(String name) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final service = ref.read(myServiceProvider);
      return await service.createItem(name);
    });
    state = result;
    if (result.hasError) throw result.error!;
    // Invalidate related providers
    ref.invalidate(itemsProvider);
    return result.value!;
  }
}

final createItemProvider = AutoDisposeAsyncNotifierProvider<CreateItemNotifier, Item?>(
  CreateItemNotifier.new,
);
```

## Migration Checklist

For each feature providers file:

- [ ] Remove `supabaseClientProvider` reference
- [ ] Add Firebase base providers (or import from centralized location)
- [ ] Update service provider to use Firebase instances
- [ ] Update repository provider signature
- [ ] Update stream providers to use new services
- [ ] Update future providers to use new services
- [ ] Update async notifiers to use new services
- [ ] Test all providers with Firebase backend
- [ ] Verify invalidation/refresh logic
- [ ] Check memory leaks with provider dependencies

## Common Patterns

### Pattern 1: Query with Filters

**Before (Supabase):**
```dart
final filteredProvider = FutureProvider<List>((ref) async {
  final client = ref.watch(supabaseClientProvider);
  return await client
      .from('items')
      .select()
      .eq('user_id', userId)
      .get();
});
```

**After (Firebase):**
```dart
final filteredProvider = FutureProvider.family<List, String>((ref, userId) async {
  final firestore = ref.watch(firestoreProvider);
  final snapshot = await firestore
      .collection('items')
      .where('user_id', isEqualTo: userId)
      .get();
  return snapshot.docs.map((doc) => doc.data()).toList();
});
```

### Pattern 2: Real-time Updates with Filtering

**Before (Supabase):**
```dart
final realtimeProvider = StreamProvider<List>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return client
      .from('items')
      .stream(primaryKey: ['id'])
      .eq('user_id', userId)
      .map((events) => events.map((e) => Item.fromJson(e)).toList());
});
```

**After (Firebase):**
```dart
final realtimeProvider = StreamProvider<List>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  
  return firestore
      .collection('items')
      .where('user_id', isEqualTo: user.uid)
      .snapshots()
      .map((snapshot) => snapshot.docs.map((doc) => Item.fromJson(doc.data())).toList());
});
```

## Testing Providers

```dart
// Test helper
testWidgets('Provider test', (WidgetTester tester) async {
  final container = ProviderContainer();
  
  // Seed Firebase with test data
  // ...
  
  final result = await container.read(myProviderProvider.future);
  expect(result, expectedValue);
});
```

