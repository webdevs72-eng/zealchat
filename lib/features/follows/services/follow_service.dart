import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/merchant_follow.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  FollowService();

  Future<List<MerchantFollow>> fetchUserFollows(String userId) async {
    appLogger.i('Fetching followed merchants for user: $userId');
    try {
      final snapshot = await _firestore
          .collection('merchant_follows')
          .where('user_id', isEqualTo: userId)
          .orderBy('followed_at', descending: true)
          .get();
      
      final follows = snapshot.docs
          .map((doc) => MerchantFollow.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      appLogger.i('User follows ${follows.length} merchants');
      return follows;
    } catch (e) {
      appLogger.e('Error fetching user follows', error: e);
      rethrow;
    }
  }

  Future<List<MerchantFollow>> fetchMerchantFollowers(String merchantId) async {
    appLogger.i('Fetching followers for merchant: $merchantId');
    try {
      final snapshot = await _firestore
          .collection('merchant_follows')
          .where('merchant_id', isEqualTo: merchantId)
          .orderBy('followed_at', descending: true)
          .get();
      
      final follows = snapshot.docs
          .map((doc) => MerchantFollow.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      return follows;
    } catch (e) {
      appLogger.e('Error fetching merchant followers', error: e);
      rethrow;
    }
  }

  Future<MerchantFollow> followMerchant(String userId, String merchantId) async {
    appLogger.i('User $userId following merchant $merchantId');
    try {
      final docId = '${userId}_$merchantId';
      final followData = {
        'user_id': userId,
        'merchant_id': merchantId,
        'followed_at': FieldValue.serverTimestamp(),
      };
      
      await _firestore.collection('merchant_follows').doc(docId).set(followData, SetOptions(merge: true));
      final doc = await _firestore.collection('merchant_follows').doc(docId).get();
      final data = doc.data();
      if (data == null) throw Exception('Failed to retrieve follow after creation');
      return MerchantFollow.fromJson({...data, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error following merchant', error: e);
      rethrow;
    }
  }

  Future<void> unfollowMerchant(String userId, String merchantId) async {
    appLogger.i('User $userId unfollowing merchant $merchantId');
    try {
      final docId = '${userId}_$merchantId';
      await _firestore.collection('merchant_follows').doc(docId).delete();
    } catch (e) {
      appLogger.e('Error unfollowing merchant', error: e);
      rethrow;
    }
  }

  Future<bool> isFollowing(String userId, String merchantId) async {
    try {
      final docId = '${userId}_$merchantId';
      final doc = await _firestore.collection('merchant_follows').doc(docId).get();
      return doc.exists;
    } catch (e) {
      appLogger.e('Error checking follow status', error: e);
      return false;
    }
  }

  Future<int> getFollowerCount(String merchantId) async {
    try {
      final snapshot = await _firestore
          .collection('merchant_follows')
          .where('merchant_id', isEqualTo: merchantId)
          .count()
          .get();
      return snapshot.count ?? 0;
    } catch (e) {
      appLogger.e('Error getting follower count', error: e);
      return 0;
    }
  }

  Stream<List<MerchantFollow>> listenToUserFollows(String userId) {
    return _firestore
        .collection('merchant_follows')
        .where('user_id', isEqualTo: userId)
        .orderBy('followed_at', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MerchantFollow.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }
}
