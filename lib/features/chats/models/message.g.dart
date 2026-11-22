// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'message.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Message _$MessageFromJson(Map<String, dynamic> json) => Message(
  id: json['id'] as String,
  conversationId: json['conversation_id'] as String?,
  senderId: json['sender_id'] as String,
  replyToId: json['reply_to_id'] as String?,
  type: json['type'] as String,
  content: json['content'] as String?,
  mediaUrls: json['media_urls'] as List<dynamic>? ?? const [],
  audioUrl: json['audio_url'] as String?,
  durationSeconds: (json['duration_seconds'] as num?)?.toInt(),
  uploadStatus: json['upload_status'] as String?,
  callType: json['call_type'] as String?,
  callStatus: json['call_status'] as String?,
  callDuration: (json['call_duration'] as num?)?.toInt(),
  transferType: json['transfer_type'] as String?,
  amount: (json['amount'] as num?)?.toDouble(),
  reference: json['reference'] as String?,
  transactionId: json['transaction_id'] as String?,
  recipientId: json['recipient_id'] as String?,
  recipientName: json['recipient_name'] as String?,
  senderNameTransfer: json['sender_name'] as String?,
  note: json['note'] as String?,
  deletedBy: json['deleted_by'] as List<dynamic>? ?? const [],
  deletedForEveryoneAt: json['deleted_for_everyone_at'] == null
      ? null
      : DateTime.parse(json['deleted_for_everyone_at'] as String),
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: json['updated_at'] == null
      ? null
      : DateTime.parse(json['updated_at'] as String),
  deliveredAt: json['delivered_at'] == null
      ? null
      : DateTime.parse(json['delivered_at'] as String),
  readAt: json['read_at'] == null
      ? null
      : DateTime.parse(json['read_at'] as String),
  readBy: json['read_by'] as List<dynamic>? ?? const [],
);

Map<String, dynamic> _$MessageToJson(Message instance) => <String, dynamic>{
  'id': instance.id,
  'conversation_id': instance.conversationId,
  'sender_id': instance.senderId,
  'reply_to_id': instance.replyToId,
  'type': instance.type,
  'content': instance.content,
  'media_urls': instance.mediaUrls,
  'audio_url': instance.audioUrl,
  'duration_seconds': instance.durationSeconds,
  'upload_status': instance.uploadStatus,
  'call_type': instance.callType,
  'call_status': instance.callStatus,
  'call_duration': instance.callDuration,
  'transfer_type': instance.transferType,
  'amount': instance.amount,
  'reference': instance.reference,
  'transaction_id': instance.transactionId,
  'recipient_id': instance.recipientId,
  'recipient_name': instance.recipientName,
  'sender_name': instance.senderNameTransfer,
  'note': instance.note,
  'deleted_by': instance.deletedBy,
  'deleted_for_everyone_at': instance.deletedForEveryoneAt?.toIso8601String(),
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt?.toIso8601String(),
  'delivered_at': instance.deliveredAt?.toIso8601String(),
  'read_at': instance.readAt?.toIso8601String(),
  'read_by': instance.readBy,
};

MessageReaction _$MessageReactionFromJson(Map<String, dynamic> json) =>
    MessageReaction(
      id: json['id'] as String,
      messageId: json['message_id'] as String,
      userId: json['user_id'] as String,
      reaction: json['reaction'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );

Map<String, dynamic> _$MessageReactionToJson(MessageReaction instance) =>
    <String, dynamic>{
      'id': instance.id,
      'message_id': instance.messageId,
      'user_id': instance.userId,
      'reaction': instance.reaction,
      'created_at': instance.createdAt.toIso8601String(),
    };

TypingIndicator _$TypingIndicatorFromJson(Map<String, dynamic> json) =>
    TypingIndicator(
      id: json['id'] as String,
      conversationId: json['conversation_id'] as String,
      userId: json['user_id'] as String,
      isTyping: json['is_typing'] as bool,
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );

Map<String, dynamic> _$TypingIndicatorToJson(TypingIndicator instance) =>
    <String, dynamic>{
      'id': instance.id,
      'conversation_id': instance.conversationId,
      'user_id': instance.userId,
      'is_typing': instance.isTyping,
      'updated_at': instance.updatedAt.toIso8601String(),
    };
