
import '../models/app_notification.dart';
import '../services/notification_service.dart';

class NotificationRepository {
  final NotificationService _notificationService;

  NotificationRepository(this._notificationService);

  Future<AppNotification> createNotification({
    required String userId,
    required NotificationType type,
    required String title,
    String? body,
    String? relatedId,
    Map<String, dynamic>? metadata,
  }) async {
    return await _notificationService.createNotification(
      userId: userId,
      type: type,
      title: title,
      body: body,
      relatedId: relatedId,
      metadata: metadata,
    );
  }

  Future<List<AppNotification>> getUserNotifications(String userId,
      {int limit = 50}) async {
    return await _notificationService.fetchUserNotifications(userId,
        limit: limit);
  }

  Future<int> getUnreadCount(String userId) async {
    return await _notificationService.getUnreadCount(userId);
  }

  Future<void> markAsRead(String notificationId, String userId) async {
    await _notificationService.markAsRead(notificationId, userId);
  }

  Future<void> markAllAsRead(String userId) async {
    await _notificationService.markAllAsRead(userId);
  }

  Future<void> deleteNotification(String notificationId, String userId) async {
    await _notificationService.deleteNotification(notificationId, userId);
  }

  Stream<List<AppNotification>> watchNotifications(String userId) {
    return _notificationService.listenToNotifications(userId);
  }
}
