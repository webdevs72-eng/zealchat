// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'conversation.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Conversation _$ConversationFromJson(Map<String, dynamic> json) => Conversation(
  id: json['id'] as String,
  type: json['type'] as String,
  name: json['name'] as String?,
  avatarUrl: json['avatar_url'] as String?,
  participantIds:
      (json['participant_ids'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  lastMessageId: json['last_message_id'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
  description: json['description'] as String?,
  createdBy: json['created_by'] as String?,
  inviteCode: json['invite_code'] as String?,
  sendOnlyMode: json['send_only_mode'] as bool? ?? false,
  mutedMembers:
      (json['muted_members'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
);

Map<String, dynamic> _$ConversationToJson(Conversation instance) =>
    <String, dynamic>{
      'id': instance.id,
      'type': instance.type,
      'name': instance.name,
      'avatar_url': instance.avatarUrl,
      'participant_ids': instance.participantIds,
      'last_message_id': instance.lastMessageId,
      'created_at': instance.createdAt.toIso8601String(),
      'updated_at': instance.updatedAt.toIso8601String(),
      'description': instance.description,
      'created_by': instance.createdBy,
      'invite_code': instance.inviteCode,
      'send_only_mode': instance.sendOnlyMode,
      'muted_members': instance.mutedMembers,
    };

ConversationMember _$ConversationMemberFromJson(Map<String, dynamic> json) =>
    ConversationMember(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      userId: json['user_id'] as String,
      role: json['role'] as String,
      lastReadAt: json['last_read_at'] == null
          ? null
          : DateTime.parse(json['last_read_at'] as String),
      isPinned: json['is_pinned'] as bool? ?? false,
      isArchived: json['is_archived'] as bool? ?? false,
      joinedAt: DateTime.parse(json['joined_at'] as String),
      isMuted: json['is_muted'] as bool? ?? false,
      mutedUntil: json['muted_until'] == null
          ? null
          : DateTime.parse(json['muted_until'] as String),
    );

Map<String, dynamic> _$ConversationMemberToJson(ConversationMember instance) =>
    <String, dynamic>{
      'id': instance.id,
      'conversation_id': instance.conversationId,
      'user_id': instance.userId,
      'role': instance.role,
      'last_read_at': instance.lastReadAt?.toIso8601String(),
      'is_pinned': instance.isPinned,
      'is_archived': instance.isArchived,
      'joined_at': instance.joinedAt.toIso8601String(),
      'is_muted': instance.isMuted,
      'muted_until': instance.mutedUntil?.toIso8601String(),
    };
