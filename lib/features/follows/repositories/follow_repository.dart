import '../models/merchant_follow.dart';
import '../services/follow_service.dart';

class FollowRepository {
  final FollowService _followService;

  FollowRepository(this._followService);

  Future<List<MerchantFollow>> getUserFollows(String userId) async {
    print('🔵 [FOLLOW REPO] getUserFollows(userId: $userId)');
    final result = await _followService.fetchUserFollows(userId);
    print('🟢 [FOLLOW REPO] getUserFollows: ${result.length} follows');
    return result;
  }

  Future<List<MerchantFollow>> getMerchantFollowers(String merchantId) async {
    print('🔵 [FOLLOW REPO] getMerchantFollowers(merchantId: $merchantId)');
    return await _followService.fetchMerchantFollowers(merchantId);
  }

  Future<MerchantFollow> follow(String userId, String merchantId) async {
    print('🔔 [FOLLOW REPO] follow(userId: $userId, merchantId: $merchantId)');
    final result = await _followService.followMerchant(userId, merchantId);
    print('🟢 [FOLLOW REPO] follow success: ${result.id}');
    return result;
  }

  Future<void> unfollow(String userId, String merchantId) async {
    print(
      '🔔 [FOLLOW REPO] unfollow(userId: $userId, merchantId: $merchantId)',
    );
    await _followService.unfollowMerchant(userId, merchantId);
    print('🟢 [FOLLOW REPO] unfollow complete');
  }

  Future<bool> checkFollowing(String userId, String merchantId) async {
    print(
      '🔍 [FOLLOW REPO] checkFollowing(userId: $userId, merchantId: $merchantId)',
    );
    final result = await _followService.isFollowing(userId, merchantId);
    print('🔍 [FOLLOW REPO] checkFollowing result: $result');
    return result;
  }

  Future<int> getFollowerCount(String merchantId) async {
    print('📊 [FOLLOW REPO] getFollowerCount(merchantId: $merchantId)');
    return await _followService.getFollowerCount(merchantId);
  }

  Stream<List<MerchantFollow>> watchUserFollows(String userId) {
    print('📡 [FOLLOW REPO] watchUserFollows(userId: $userId)');
    return _followService.listenToUserFollows(userId);
  }
}
