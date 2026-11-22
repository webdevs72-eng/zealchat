
import '../models/merchant_follow.dart';
import '../services/follow_service.dart';

class FollowRepository {
  final FollowService _followService;

  FollowRepository(this._followService);

  Future<List<MerchantFollow>> getUserFollows(String userId) async {
    return await _followService.fetchUserFollows(userId);
  }

  Future<List<MerchantFollow>> getMerchantFollowers(String merchantId) async {
    return await _followService.fetchMerchantFollowers(merchantId);
  }

  Future<MerchantFollow> follow(String userId, String merchantId) async {
    return await _followService.followMerchant(userId, merchantId);
  }

  Future<void> unfollow(String userId, String merchantId) async {
    await _followService.unfollowMerchant(userId, merchantId);
  }

  Future<bool> checkFollowing(String userId, String merchantId) async {
    return await _followService.isFollowing(userId, merchantId);
  }

  Future<int> getFollowerCount(String merchantId) async {
    return await _followService.getFollowerCount(merchantId);
  }

  Stream<List<MerchantFollow>> watchUserFollows(String userId) {
    return _followService.listenToUserFollows(userId);
  }
}
