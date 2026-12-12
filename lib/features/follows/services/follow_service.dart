import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/merchant_follow.dart';
import '../../../../core/services/fcm_service.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';

class FollowService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FCMService _fcmService = FCMService();

  FollowService();

  String _getMerchantTopic(String merchantId) => 'merchant_$merchantId';

  Future<List<MerchantFollow>> fetchUserFollows(String userId) async {
    print('🔵 [FOLLOW SERVICE] fetchUserFollows(userId: $userId)');
    appLogger.i('Fetching followed merchants for user: $userId');
    try {
      final snapshot = await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .where('user_id', isEqualTo: userId)
          .orderBy('followed_at', descending: true)
          .get();

      final follows = snapshot.docs
          .map((doc) => MerchantFollow.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      print(
        '🟢 [FOLLOW SERVICE] fetchUserFollows: found ${follows.length} follows for user $userId',
      );
      appLogger.i('User follows ${follows.length} merchants');
      return follows;
    } catch (e) {
      print('🔴 [FOLLOW SERVICE] fetchUserFollows error: $e');
      appLogger.e('Error fetching user follows', error: e);
      rethrow;
    }
  }

  Future<List<MerchantFollow>> fetchMerchantFollowers(String merchantId) async {
    print(
      '🔵 [FOLLOW SERVICE] fetchMerchantFollowers(merchantId: $merchantId)',
    );
    appLogger.i('Fetching followers for merchant: $merchantId');
    try {
      final snapshot = await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .where('merchant_id', isEqualTo: merchantId)
          .orderBy('followed_at', descending: true)
          .get();

      final follows = snapshot.docs
          .map((doc) => MerchantFollow.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      print(
        '🟢 [FOLLOW SERVICE] fetchMerchantFollowers: found ${follows.length} followers for merchant $merchantId',
      );
      return follows;
    } catch (e) {
      print('🔴 [FOLLOW SERVICE] fetchMerchantFollowers error: $e');
      appLogger.e('Error fetching merchant followers', error: e);
      rethrow;
    }
  }

  Future<MerchantFollow> followMerchant(
    String userId,
    String merchantId,
  ) async {
    print(
      '🔔 [FOLLOW SERVICE] followMerchant(userId: $userId, merchantId: $merchantId)',
    );
    appLogger.i('🔔 [FOLLOW] User $userId following merchant $merchantId');
    try {
      final docId = '${userId}_$merchantId';
      final followData = {
        'user_id': userId,
        'merchant_id': merchantId,
        'followed_at': FieldValue.serverTimestamp(),
      };

      print('📝 [FOLLOW SERVICE] Creating follow document: $docId');
      await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .doc(docId)
          .set(followData, SetOptions(merge: true));
      print('✅ [FOLLOW SERVICE] Follow document created: $docId');
      appLogger.i('✅ [FOLLOW] Follow document created: $docId');

      // Subscribe user to merchant's FCM topic
      final topic = 'merchant_$merchantId';
      print('📡 [FOLLOW SERVICE] Subscribing to FCM topic: $topic');
      await _fcmService.subscribeToTopic(topic);
      print(
        '✅ [FOLLOW SERVICE] Subscribed user $userId to merchant topic: $topic',
      );
      appLogger.i(
        '✅ [FOLLOW] Subscribed user $userId to merchant topic: $topic',
      );

      final doc = await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .doc(docId)
          .get();
      final data = doc.data();
      if (data == null)
        throw Exception('Failed to retrieve follow after creation');
      return MerchantFollow.fromJson({...data!, 'id': doc.id});
    } catch (e) {
      print('🔴 [FOLLOW SERVICE] followMerchant error: $e');
      appLogger.e('❌ [FOLLOW] Error following merchant', error: e);
      rethrow;
    }
  }

  Future<void> unfollowMerchant(String userId, String merchantId) async {
    print(
      '🔔 [FOLLOW SERVICE] unfollowMerchant(userId: $userId, merchantId: $merchantId)',
    );
    appLogger.i('🔔 [FOLLOW] User $userId unfollowing merchant $merchantId');
    try {
      final docId = '${userId}_$merchantId';
      print('🗑️ [FOLLOW SERVICE] Deleting follow document: $docId');
      await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .doc(docId)
          .delete();
      print('✅ [FOLLOW SERVICE] Follow document deleted: $docId');
      appLogger.i('✅ [FOLLOW] Follow document deleted: $docId');

      // Unsubscribe user from merchant's FCM topic
      final topic = 'merchant_$merchantId';
      print('📡 [FOLLOW SERVICE] Unsubscribing from FCM topic: $topic');
      await _fcmService.unsubscribeFromTopic(topic);
      print('✅ [FOLLOW SERVICE] Unsubscribed from FCM topic: $topic');
      appLogger.i(
        '✅ [FOLLOW] Unsubscribed user $userId from merchant topic: $topic',
      );
    } catch (e) {
      print('🔴 [FOLLOW SERVICE] unfollowMerchant error: $e');
      appLogger.e('❌ [FOLLOW] Error unfollowing merchant', error: e);
      rethrow;
    }
  }

  Future<bool> isFollowing(String userId, String merchantId) async {
    try {
      final docId = '${userId}_$merchantId';
      print('🔍 [FOLLOW SERVICE] isFollowing check: docId=$docId');
      final doc = await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .doc(docId)
          .get();
      final exists = doc.exists;
      print('🔍 [FOLLOW SERVICE] isFollowing result: $exists (docId: $docId)');
      return exists;
    } catch (e) {
      print('🔴 [FOLLOW SERVICE] isFollowing error: $e');
      appLogger.e('❌ [FOLLOW] Error checking follow status', error: e);
      return false;
    }
  }

  Future<int> getFollowerCount(String merchantId) async {
    try {
      print('📊 [FOLLOW SERVICE] getFollowerCount(merchantId: $merchantId)');
      final snapshot = await _firestore
          .collection(FirebaseConstants.merchantFollowsCollection)
          .where('merchant_id', isEqualTo: merchantId)
          .count()
          .get();
      print('📊 [FOLLOW SERVICE] follower count: ${snapshot.count}');
      return snapshot.count ?? 0;
    } catch (e) {
      print('🔴 [FOLLOW SERVICE] getFollowerCount error: $e');
      appLogger.e('Error getting follower count', error: e);
      return 0;
    }
  }

  Stream<List<MerchantFollow>> listenToUserFollows(String userId) {
    print(
      '📡 [FOLLOW SERVICE] listenToUserFollows starting stream for user: $userId',
    );
    appLogger.i('📡 [FOLLOW STREAM] Starting stream for user: $userId');
    return _firestore
        .collection(FirebaseConstants.merchantFollowsCollection)
        .where('user_id', isEqualTo: userId)
        .orderBy('followed_at', descending: true)
        .snapshots(includeMetadataChanges: true)
        .map((snapshot) {
          print(
            '📡 [FOLLOW STREAM] Snapshot received: ${snapshot.docs.length} docs, pendingWrites: ${snapshot.metadata.hasPendingWrites}, fromCache: ${snapshot.metadata.isFromCache}',
          );
          appLogger.d(
            '📡 [FOLLOW STREAM] Snapshot: ${snapshot.docs.length} docs, pendingWrites: ${snapshot.metadata.hasPendingWrites}',
          );
          return snapshot.docs
              .map(
                (doc) => MerchantFollow.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList();
        });
  }
}
