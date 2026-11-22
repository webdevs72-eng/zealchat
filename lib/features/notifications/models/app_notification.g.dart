// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AppNotification _$AppNotificationFromJson(Map<String, dynamic> json) =>
    AppNotification(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      type: AppNotification._typeFromJson(json['type'] as String),
      title: json['title'] as String,
      body: json['body'] as String?,
      relatedId: json['related_id'] as String?,
      isRead: json['is_read'] as bool? ?? false,
      metadata: json['metadata'] as Map<String, dynamic>?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$AppNotificationToJson(AppNotification instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'type': AppNotification._typeToJson(instance.type),
      'title': instance.title,
      'body': instance.body,
      'related_id': instance.relatedId,
      'is_read': instance.isRead,
      'metadata': instance.metadata,
      'created_at': instance.createdAt.toIso8601String(),
    };
