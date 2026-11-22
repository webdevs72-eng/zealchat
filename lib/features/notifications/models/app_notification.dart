
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'app_notification.g.dart';

enum NotificationType {
  orderUpdate,
  message,
  wallet,
  dispute,
  announcement,
  merchant,
  review,
}

extension NotificationTypeExtension on NotificationType {
  String toJson() {
    switch (this) {
      case NotificationType.orderUpdate:
        return 'order_update';
      case NotificationType.message:
        return 'message';
      case NotificationType.wallet:
        return 'wallet';
      case NotificationType.dispute:
        return 'dispute';
      case NotificationType.announcement:
        return 'announcement';
      case NotificationType.merchant:
        return 'merchant';
      case NotificationType.review:
        return 'review';
    }
  }

  static NotificationType fromJson(String json) {
    switch (json) {
      case 'order_update':
        return NotificationType.orderUpdate;
      case 'message':
        return NotificationType.message;
      case 'wallet':
        return NotificationType.wallet;
      case 'dispute':
        return NotificationType.dispute;
      case 'announcement':
        return NotificationType.announcement;
      case 'merchant':
        return NotificationType.merchant;
      case 'review':
        return NotificationType.review;
      default:
        return NotificationType.orderUpdate;
    }
  }
}

@JsonSerializable()
class AppNotification {
  final String id;
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'type', fromJson: _typeFromJson, toJson: _typeToJson)
  final NotificationType type;
  final String title;
  final String? body;
  @JsonKey(name: 'related_id')
  final String? relatedId;
  @JsonKey(name: 'is_read')
  final bool isRead;
  @JsonKey(name: 'metadata')
  final Map<String, dynamic>? metadata;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  AppNotification({
    required this.id,
    required this.userId,
    required this.type,
    required this.title,
    this.body,
    this.relatedId,
    this.isRead = false,
    this.metadata,
    required this.createdAt,
  });

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    try {
      return _$AppNotificationFromJson(json);
    } catch (e) {
      return AppNotification(
        id: json['id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        type: _typeFromJson(json['type'] as String? ?? 'order_update'),
        title: json['title'] as String? ?? '',
        body: json['body'] as String?,
        relatedId: json['related_id'] as String?,
        isRead: json['is_read'] as bool? ?? false,
        metadata: json['metadata'] as Map<String, dynamic>?,
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$AppNotificationToJson(this);

  static NotificationType _typeFromJson(String json) =>
      NotificationTypeExtension.fromJson(json);
  static String _typeToJson(NotificationType type) => type.toJson();
}
