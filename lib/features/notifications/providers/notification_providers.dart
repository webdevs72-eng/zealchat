
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/app_notification.dart';
import '../repositories/notification_repository.dart';
import '../services/notification_service.dart';
import '../services/notification_helper.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService();
});

final notificationHelperProvider = Provider<NotificationHelper>((ref) {
  return NotificationHelper();
});

final notificationRepositoryProvider = Provider<NotificationRepository>((ref) {
  final service = ref.watch(notificationServiceProvider);
  return NotificationRepository(service);
});

final userNotificationsProvider =
    StreamProvider<List<AppNotification>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  final repository = ref.watch(notificationRepositoryProvider);
  return repository.watchNotifications(user.uid);
});

final unreadNotificationsCountProvider = FutureProvider<int>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return 0;
  final notificationsAsync = ref.watch(userNotificationsProvider);
  final notifications = notificationsAsync.valueOrNull;
  if (notifications != null) {
    return notifications.where((n) => !n.isRead).length;
  }
  final repository = ref.watch(notificationRepositoryProvider);
  return await repository.getUnreadCount(user.uid);
});
