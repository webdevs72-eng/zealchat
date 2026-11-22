// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'status.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Status _$StatusFromJson(Map<String, dynamic> json) => Status(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  type: json['type'] as String,
  content: json['content'] as String?,
  mediaUrl: json['media_url'] as String?,
  backgroundColor: json['background_color'] as String?,
  viewableBy:
      (json['viewable_by'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  createdAt: _timestampFromJson(json['created_at']),
  expiresAt: _timestampFromJson(json['expires_at']),
  viewCount: (json['view_count'] as num?)?.toInt() ?? 0,
  deletedAt: _nullableTimestampFromJson(json['deleted_at']),
  userName: json['user_name'] as String?,
  userAvatar: json['user_avatar'] as String?,
);

Map<String, dynamic> _$StatusToJson(Status instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'type': instance.type,
  'content': instance.content,
  'media_url': instance.mediaUrl,
  'background_color': instance.backgroundColor,
  'viewable_by': instance.viewableBy,
  'created_at': _timestampToJson(instance.createdAt),
  'expires_at': _timestampToJson(instance.expiresAt),
  'view_count': instance.viewCount,
  'deleted_at': _nullableTimestampToJson(instance.deletedAt),
  'user_name': instance.userName,
  'user_avatar': instance.userAvatar,
};

StatusViewer _$StatusViewerFromJson(Map<String, dynamic> json) => StatusViewer(
  userId: json['user_id'] as String,
  name: json['name'] as String,
  avatar: json['avatar'] as String?,
  viewedAt: _timestampMillisFromJson(json['viewed_at']),
);

Map<String, dynamic> _$StatusViewerToJson(StatusViewer instance) =>
    <String, dynamic>{
      'user_id': instance.userId,
      'name': instance.name,
      'avatar': instance.avatar,
      'viewed_at': _timestampMillisToJson(instance.viewedAt),
    };
