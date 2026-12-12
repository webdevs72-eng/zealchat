import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/merchant_follow.dart';
import '../repositories/follow_repository.dart';
import '../services/follow_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  print('📦 [FOLLOW PROVIDERS] firestoreProvider created');
  return FirebaseFirestore.instance;
});

final followServiceProvider = Provider<FollowService>((ref) {
  print('📦 [FOLLOW PROVIDERS] followServiceProvider created');
  return FollowService();
});

final followRepositoryProvider = Provider<FollowRepository>((ref) {
  print('📦 [FOLLOW PROVIDERS] followRepositoryProvider created');
  final service = ref.watch(followServiceProvider);
  return FollowRepository(service);
});

final userFollowsProvider = StreamProvider<List<MerchantFollow>>((ref) {
  print('📡 [FOLLOW PROVIDERS] userFollowsProvider: creating stream');
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    print(
      '📡 [FOLLOW PROVIDERS] userFollowsProvider: no user, returning empty stream',
    );
    return Stream.value([]);
  }
  final repository = ref.watch(followRepositoryProvider);
  print('📡 [FOLLOW PROVIDERS] userFollowsProvider: watching user ${user.uid}');
  return repository.watchUserFollows(user.uid);
});

final followedMerchantIdsProvider = Provider<Set<String>>((ref) {
  print('🔵 [FOLLOW PROVIDERS] followedMerchantIdsProvider: computing');
  final followsAsync = ref.watch(userFollowsProvider);
  final follows = followsAsync.valueOrNull ?? [];
  final ids = follows.map((f) => f.merchantId).toSet();
  print('🔵 [FOLLOW PROVIDERS] followedMerchantIdsProvider: $ids');
  return ids;
});

final isFollowingMerchantProvider = FutureProvider.family<bool, String>((
  ref,
  merchantId,
) async {
  print(
    '🔍 [FOLLOW PROVIDERS] isFollowingMerchantProvider($merchantId): checking',
  );
  final user = ref.watch(currentUserProvider);
  if (user == null) return false;
  final ids = ref.watch(followedMerchantIdsProvider);
  if (ids.isNotEmpty) {
    final result = ids.contains(merchantId);
    print(
      '🔍 [FOLLOW PROVIDERS] isFollowingMerchantProvider($merchantId): $result (from stream)',
    );
    return result;
  }
  final repository = ref.watch(followRepositoryProvider);
  print(
    '🔍 [FOLLOW PROVIDERS] isFollowingMerchantProvider($merchantId): fallback to repo',
  );
  return await repository.checkFollowing(user.uid, merchantId);
});

final merchantFollowerCountProvider = FutureProvider.family<int, String>((
  ref,
  merchantId,
) async {
  print('📊 [FOLLOW PROVIDERS] merchantFollowerCountProvider($merchantId)');
  final repository = ref.watch(followRepositoryProvider);
  return await repository.getFollowerCount(merchantId);
});

class FollowToggleNotifier extends AsyncNotifier<void> {
  @override
  Future<void> build() async {}

  Future<void> toggle(String merchantId) async {
    final user = ref.read(currentUserProvider);
    if (user == null) throw Exception('User not authenticated');

    // Use stream-based followed IDs for accurate current state
    final followedIds = ref.read(followedMerchantIdsProvider);
    final isFollowing = followedIds.contains(merchantId);

    print(
      '🔔 [FOLLOW TOGGLE] toggle(merchantId: $merchantId) for user ${user.uid}, isFollowing: $isFollowing',
    );
    appLogger.i(
      '🔔 [UI] Follow toggle: user=${user.uid} merchant=$merchantId isFollowing=$isFollowing',
    );
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(followRepositoryProvider);
      if (isFollowing) {
        print('🔔 [FOLLOW TOGGLE] unfollowing...');
        appLogger.i('🔔 [UI] Unfollowing...');
        await repository.unfollow(user.uid, merchantId);
      } else {
        print('🔔 [FOLLOW TOGGLE] following...');
        appLogger.i('🔔 [UI] Following...');
        await repository.follow(user.uid, merchantId);
      }
      print('🔔 [FOLLOW TOGGLE] action complete, invalidating providers');
      appLogger.i('🔔 [UI] Follow action complete, invalidating providers');
      ref.invalidate(userFollowsProvider);
      ref.invalidate(followedMerchantIdsProvider);
      ref.invalidate(isFollowingMerchantProvider(merchantId));
    });
    if (state.hasError) {
      print('🔴 [FOLLOW TOGGLE] error: ${state.error}');
      appLogger.e('❌ [UI] Follow toggle error: ${state.error}');
    } else {
      print('✅ [FOLLOW TOGGLE] successful');
      appLogger.i('✅ [UI] Follow toggle successful');
    }
  }
}

final followToggleProvider = AsyncNotifierProvider<FollowToggleNotifier, void>(
  FollowToggleNotifier.new,
);
