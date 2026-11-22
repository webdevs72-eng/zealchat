
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/merchant_follow.dart';
import '../repositories/follow_repository.dart';
import '../services/follow_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final followServiceProvider = Provider<FollowService>((ref) {
  return FollowService();
});

final followRepositoryProvider = Provider<FollowRepository>((ref) {
  final service = ref.watch(followServiceProvider);
  return FollowRepository(service);
});

final userFollowsProvider = StreamProvider<List<MerchantFollow>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  final repository = ref.watch(followRepositoryProvider);
  return repository.watchUserFollows(user.uid);
});

final followedMerchantIdsProvider = Provider<Set<String>>((ref) {
  final followsAsync = ref.watch(userFollowsProvider);
  final follows = followsAsync.valueOrNull ?? [];
  return follows.map((f) => f.merchantId).toSet();
});

final isFollowingMerchantProvider =
    FutureProvider.family<bool, String>((ref, merchantId) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  final ids = ref.watch(followedMerchantIdsProvider);
  if (ids.isNotEmpty) return ids.contains(merchantId);
  final repository = ref.watch(followRepositoryProvider);
  return await repository.checkFollowing(user.uid, merchantId);
});

final merchantFollowerCountProvider =
    FutureProvider.family<int, String>((ref, merchantId) async {
  final repository = ref.watch(followRepositoryProvider);
  return await repository.getFollowerCount(merchantId);
});

class FollowToggleNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> toggle(String merchantId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) throw Exception('User not authenticated');

    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(followRepositoryProvider);
      final isFollowing = await repository.checkFollowing(user.uid, merchantId);
      if (isFollowing) {
        await repository.unfollow(user.uid, merchantId);
      } else {
        await repository.follow(user.uid, merchantId);
      }
      ref.invalidate(userFollowsProvider);
      ref.invalidate(followedMerchantIdsProvider);
      ref.invalidate(isFollowingMerchantProvider(merchantId));
    });
  }
}

final followToggleProvider =
    AsyncNotifierProvider<FollowToggleNotifier, void>(
        FollowToggleNotifier.new);
