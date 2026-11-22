import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/services/fcm_notification_sender.dart';
import '../models/app_notification.dart';

class NotificationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FCMNotificationSender _fcmSender = FCMNotificationSender();

  NotificationService();

  /// Create a notification for a user
  Future<AppNotification> createNotification({
    required String userId,
    required NotificationType type,
    required String title,
    String? body,
    String? relatedId,
    Map<String, dynamic>? metadata,
    bool sendPush = true, // Control whether to send FCM notification
  }) async {
    appLogger.i('Creating notification for user: $userId');
    try {
      final notificationData = {
        'user_id': userId,
        'type': type.toJson(),
        'title': title,
        'body': body,
        'related_id': relatedId,
        'is_read': false,
        'metadata': metadata,
        'created_at': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .add(notificationData);

      final doc = await docRef.get();
      appLogger.i('Notification created: ${docRef.id}');

      // Send FCM push notification if enabled
      if (sendPush) {
        await _sendFCMForNotification(
          userId: userId,
          type: type,
          title: title,
          body: body,
          relatedId: relatedId,
          metadata: metadata,
        );
      }

      return AppNotification.fromJson({...doc.data()!, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error creating notification', error: e);
      rethrow;
    }
  }

  /// Send FCM notification based on notification type
  Future<void> _sendFCMForNotification({
    required String userId,
    required NotificationType type,
    required String title,
    String? body,
    String? relatedId,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final fcmType = _mapNotificationTypeToFCMType(type);
      
      await _fcmSender.sendToUser(
        userId: userId,
        title: title,
        body: body ?? '',
        type: fcmType,
        data: {
          'type': fcmType,
          'notification_type': type.toJson(),
          'related_id': relatedId,
          ...?metadata,
        },
      );
    } catch (e) {
      appLogger.e('Failed to send FCM notification', error: e);
      // Don't throw - in-app notification was created successfully
    }
  }

  /// Map NotificationType to FCM type
  String _mapNotificationTypeToFCMType(NotificationType type) {
    switch (type) {
      case NotificationType.message:
        return 'message';
      case NotificationType.orderUpdate:
      case NotificationType.wallet:
      case NotificationType.dispute:
      case NotificationType.merchant:
      case NotificationType.review:
      case NotificationType.announcement:
        return 'system';
    }
  }

  Future<List<AppNotification>> fetchUserNotifications(String userId,
      {int limit = 50}) async {
    appLogger.i('Fetching notifications for user: $userId');
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      final notifications = snapshot.docs
          .map((doc) => AppNotification.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      appLogger.i('Fetched ${notifications.length} notifications');
      return notifications;
    } catch (e) {
      appLogger.e('Error fetching notifications', error: e);
      rethrow;
    }
  }

  Future<int> getUnreadCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('is_read', isEqualTo: false)
          .get();
      return snapshot.docs.length;
    } catch (e) {
      appLogger.e('Error getting unread count', error: e);
      return 0;
    }
  }

  Future<void> markAsRead(String notificationId, String userId) async {
    appLogger.i('Marking notification as read: $notificationId');
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .update({'is_read': true});
    } catch (e) {
      appLogger.e('Error marking notification as read', error: e);
      rethrow;
    }
  }

  Future<void> markAllAsRead(String userId) async {
    appLogger.i('Marking all notifications as read for user: $userId');
    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .where('is_read', isEqualTo: false)
          .get();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {'is_read': true});
      }

      await batch.commit();
    } catch (e) {
      appLogger.e('Error marking all as read', error: e);
      rethrow;
    }
  }

  Future<void> deleteNotification(String notificationId, String userId) async {
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('notifications')
          .doc(notificationId)
          .delete();
    } catch (e) {
      appLogger.e('Error deleting notification', error: e);
      rethrow;
    }
  }

  Stream<List<AppNotification>> listenToNotifications(String userId) {
    appLogger.i('Listening to notifications for user: $userId');
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('created_at', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AppNotification.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }
}
