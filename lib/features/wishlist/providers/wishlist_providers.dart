
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/wishlist_item.dart';
import '../repositories/wishlist_repository.dart';
import '../services/wishlist_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final wishlistServiceProvider = Provider<WishlistService>((ref) {
  return WishlistService();
});

final wishlistRepositoryProvider = Provider<WishlistRepository>((ref) {
  final service = ref.watch(wishlistServiceProvider);
  return WishlistRepository(service);
});

final currentWishlistProvider = StreamProvider<List<WishlistItem>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  final repository = ref.watch(wishlistRepositoryProvider);
  return repository.watchWishlist(user.uid);
});

final currentWishlistAsyncProvider = FutureProvider<List<WishlistItem>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final repository = ref.watch(wishlistRepositoryProvider);
  return await repository.getWishlist(user.uid);
});

final wishlistProductIdsProvider = Provider<Set<String>>((ref) {
  final wishlistAsync = ref.watch(currentWishlistProvider);
  final wishlist = wishlistAsync.valueOrNull ?? [];
  return wishlist.map((item) => item.productId).toSet();
});

final isInWishlistProvider =
    FutureProvider.family<bool, String>((ref, productId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  final ids = ref.watch(wishlistProductIdsProvider);
  if (ids.isNotEmpty) return ids.contains(productId);
  final repository = ref.watch(wishlistRepositoryProvider);
  return await repository.checkInWishlist(user.uid, productId);
});

class WishlistToggleNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> toggle(String productId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) throw Exception('User not authenticated');

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(wishlistRepositoryProvider);
      final isPresent = await repository.checkInWishlist(user.uid, productId);
      if (isPresent) {
        await repository.removeItem(user.uid, productId);
      } else {
        await repository.addItem(user.uid, productId);
      }
      ref.invalidate(currentWishlistProvider);
      ref.invalidate(wishlistProductIdsProvider);
    });
  }

  Future<void> remove(String productId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(wishlistRepositoryProvider);
      await repository.removeItem(user.uid, productId);
      ref.invalidate(currentWishlistProvider);
      ref.invalidate(wishlistProductIdsProvider);
    });
  }
}

final wishlistToggleProvider =
    AsyncNotifierProvider<WishlistToggleNotifier, void>(
        WishlistToggleNotifier.new);
