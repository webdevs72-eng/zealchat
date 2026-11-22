import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';
import 'fcm_service.dart';
import '../../features/admin/services/announcement_service.dart';

/// Notification Subscription Service
/// 
/// Manages FCM topic subscriptions for users.
/// All users are automatically subscribed to announcement topics based on their type:
/// - All users: subscribed to 'announcements' topic
/// - Merchants: also subscribed to 'announcements_merchants'
/// - Customers: also subscribed to 'announcements_customers'
/// 
/// This ensures all users receive platform announcements even when the app is closed.
class NotificationSubscriptionService {
  static final NotificationSubscriptionService _instance =
      NotificationSubscriptionService._internal();
  factory NotificationSubscriptionService() => _instance;
  NotificationSubscriptionService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FCMService _fcmService = FCMService();

  /// Subscribe user to announcement topics based on their type
  /// 
  /// Call this when:
  /// - User logs in
  /// - User's merchant status changes
  /// - App initializes
  /// 
  /// Parameters:
  /// - [userId]: User ID (optional, uses current user if not provided)
  /// - [isMerchant]: Whether user is a merchant
  Future<void> subscribeUserToTopics({
    String? userId,
    required bool isMerchant,
  }) async {
    try {
      final targetUserId = userId ?? _auth.currentUser?.uid;
      if (targetUserId == null) {
        appLogger.w('Not authenticated, skipping topic subscription');
        return;
      }

      appLogger.i('🔔 Subscribing user to announcement topics...');
      appLogger.d('User ID: $targetUserId, isMerchant: $isMerchant');

      // Get topics for this user
      final topics = AnnouncementService.getTopicsForUser(
        isMerchant: isMerchant,
        subscribeToAll: true,
      );

      appLogger.i('📬 Topics to subscribe to: $topics');

      // Subscribe to each topic via FCM
      for (final topic in topics) {
        try {
          await _subscribeTopic(topic);
        } catch (e) {
          appLogger.e('Failed to subscribe to topic: $topic', error: e);
          // Continue with other topics even if one fails
        }
      }

      // Save subscription info to Firestore for tracking
      await _firestore.collection('users').doc(targetUserId).update({
        'subscribed_topics': topics,
        'topics_subscribed_at': FieldValue.serverTimestamp(),
        'topics_user_type': isMerchant ? 'merchant' : 'customer',
      });

      appLogger.i('✅ User subscribed to ${topics.length} announcement topics');
    } catch (e, stackTrace) {
      appLogger.e('Failed to subscribe user to topics',
          error: e, stackTrace: stackTrace);
      // Don't throw - allow app to continue even if subscription fails
    }
  }

  /// Subscribe to a single topic
  /// 
  /// This uses the FCMService instance to subscribe
  Future<void> _subscribeTopic(String topic) async {
    try {
      appLogger.i('📬 Subscribing to topic: $topic');
      await _fcmService.subscribeToTopic(topic);
      appLogger.i('✅ Subscribed to topic: $topic');
    } catch (e) {
      appLogger.e('Failed to subscribe to topic: $topic', error: e);
      rethrow;
    }
  }

  /// Unsubscribe user from announcement topics
  /// 
  /// Call this when:
  /// - User logs out
  /// - User deletes account
  Future<void> unsubscribeUserFromTopics({
    String? userId,
  }) async {
    try {
      final targetUserId = userId ?? _auth.currentUser?.uid;
      if (targetUserId == null) {
        appLogger.w('Not authenticated, skipping topic unsubscription');
        return;
      }

      appLogger.i('🔔 Unsubscribing user from announcement topics...');

      // Get all announcement topics
      const topics = [
        AnnouncementService.announcementsTopic,
        AnnouncementService.merchantAnnouncementsTopic,
        AnnouncementService.customerAnnouncementsTopic,
      ];

      // Unsubscribe from each topic
      for (final topic in topics) {
        try {
          await _unsubscribeTopic(topic);
        } catch (e) {
          appLogger.e('Failed to unsubscribe from topic: $topic', error: e);
          // Continue with other topics even if one fails
        }
      }

      // Clear subscription info from Firestore
      await _firestore.collection('users').doc(targetUserId).update({
        'subscribed_topics': FieldValue.delete(),
        'topics_subscribed_at': FieldValue.delete(),
        'topics_user_type': FieldValue.delete(),
      });

      appLogger.i('✅ User unsubscribed from all announcement topics');
    } catch (e, stackTrace) {
      appLogger.e('Failed to unsubscribe user from topics',
          error: e, stackTrace: stackTrace);
      // Don't throw - allow logout to continue
    }
  }

  /// Unsubscribe from a single topic
  Future<void> _unsubscribeTopic(String topic) async {
    try {
      appLogger.i('📬 Unsubscribing from topic: $topic');
      await _fcmService.unsubscribeFromTopic(topic);
      appLogger.i('✅ Unsubscribed from topic: $topic');
    } catch (e) {
      appLogger.e('Failed to unsubscribe from topic: $topic', error: e);
      rethrow;
    }
  }

  /// Update subscriptions when user's merchant status changes
  /// 
  /// Call this when a user becomes/stops being a merchant
  Future<void> updateSubscriptionsForMerchantStatusChange({
    required String userId,
    required bool isNowMerchant,
  }) async {
    try {
      appLogger.i('🔄 Updating subscription for merchant status change...');
      appLogger.d('User: $userId, isNowMerchant: $isNowMerchant');

      // Unsubscribe from old topics
      const oldTopics = [
        AnnouncementService.announcementsTopic,
        AnnouncementService.merchantAnnouncementsTopic,
        AnnouncementService.customerAnnouncementsTopic,
      ];

      for (final topic in oldTopics) {
        try {
          await _unsubscribeTopic(topic);
        } catch (e) {
          appLogger.e('Failed to unsubscribe from old topic: $topic', error: e);
        }
      }

      // Subscribe to new topics
      await subscribeUserToTopics(
        userId: userId,
        isMerchant: isNowMerchant,
      );

      appLogger.i('✅ Subscriptions updated for merchant status change');
    } catch (e, stackTrace) {
      appLogger.e('Failed to update merchant status subscriptions',
          error: e, stackTrace: stackTrace);
      // Don't throw - status change should continue
    }
  }

  /// Get user's current topic subscriptions
  Future<List<String>?> getUserSubscribedTopics(String userId) async {
    try {
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final topics = userDoc.data()?['subscribed_topics'] as List<dynamic>?;
      return topics?.cast<String>();
    } catch (e) {
      appLogger.e('Failed to get user subscribed topics', error: e);
      return null;
    }
  }

  /// Check if user is subscribed to a topic
  Future<bool> isSubscribedToTopic(String userId, String topic) async {
    try {
      final topics = await getUserSubscribedTopics(userId);
      return topics?.contains(topic) ?? false;
    } catch (e) {
      appLogger.e('Failed to check topic subscription', error: e);
      return false;
    }
  }
}
