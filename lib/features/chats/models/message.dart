import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'message.g.dart';

@JsonSerializable()
class Message {
  final String id;
  @JsonKey(name: 'conversation_id')
  final String? conversationId;  // Made optional since it's not in Firestore
  @JsonKey(name: 'sender_id')
  final String senderId;
  @JsonKey(name: 'reply_to_id')
  final String? replyToId;
  final String type; // text, image, video, file, voice, call
  final String? content;
  @JsonKey(name: 'media_urls')
  final List<dynamic> mediaUrls;
  @JsonKey(name: 'audio_url')
  final String? audioUrl; // For voice messages
  @JsonKey(name: 'duration_seconds')
  final int? durationSeconds; // Voice message duration
  @JsonKey(name: 'upload_status')
  final String? uploadStatus; // 'uploading', 'completed', 'failed', 'cancelled'
  
  // Call message metadata (when type = 'call')
  @JsonKey(name: 'call_type')
  final String? callType; // 'voice' or 'video'
  @JsonKey(name: 'call_status')
  final String? callStatus; // 'missed', 'declined', 'answered', 'no_answer'
  @JsonKey(name: 'call_duration')
  final int? callDuration; // Duration in seconds (only for answered calls)
  
  // Transfer message metadata (when type = 'transfer')
  @JsonKey(name: 'transfer_type')
  final String? transferType; // 'sent' or 'received'
  final double? amount;
  final String? reference;
  @JsonKey(name: 'transaction_id')
  final String? transactionId;
  @JsonKey(name: 'recipient_id')
  final String? recipientId;
  @JsonKey(name: 'recipient_name')
  final String? recipientName;
  @JsonKey(name: 'sender_name')
  final String? senderNameTransfer; // Different from senderName to avoid conflict
  final String? note;
  
  @JsonKey(name: 'deleted_by')
  final List<dynamic> deletedBy;
  @JsonKey(name: 'deleted_for_everyone_at')
  final DateTime? deletedForEveryoneAt;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime? updatedAt;  // Made optional since it's not in Firestore
  @JsonKey(name: 'delivered_at')
  final DateTime? deliveredAt;  // When message reached recipient's device
  @JsonKey(name: 'read_at')
  final DateTime? readAt;  // When recipient opened and viewed the message
  @JsonKey(name: 'read_by')
  final List<dynamic> readBy;  // List of user IDs who read (for groups)

  // Populated by repository
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? senderName;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? senderAvatar;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool isRead;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final List<MessageReaction> reactions;

  const Message({
    required this.id,
    this.conversationId,  // Made optional
    required this.senderId,
    this.replyToId,
    required this.type,
    this.content,
    this.mediaUrls = const [],
    this.audioUrl,
    this.durationSeconds,
    this.uploadStatus,
    this.callType,
    this.callStatus,
    this.callDuration,
    this.transferType,
    this.amount,
    this.reference,
    this.transactionId,
    this.recipientId,
    this.recipientName,
    this.senderNameTransfer,
    this.note,
    this.deletedBy = const [],
    this.deletedForEveryoneAt,
    required this.createdAt,
    this.updatedAt,  // Made optional
    this.deliveredAt,
    this.readAt,
    this.readBy = const [],
    this.senderName,
    this.senderAvatar,
    this.isRead = false,
    this.reactions = const [],
  });

  bool get isDeleted => deletedForEveryoneAt != null;

  bool isDeletedFor(String userId) =>
      isDeleted || deletedBy.contains(userId);

  factory Message.fromJson(Map<String, dynamic> json) {
    try {
      return _$MessageFromJson(json);
    } catch (e) {
      // Fallback manual parsing with safe defaults
      return Message(
        id: json['id'] as String? ?? '',
        conversationId: json['conversation_id'] as String? ?? json['conversationId'] as String?,
        senderId: json['sender_id'] as String? ?? json['senderId'] as String? ?? '',
        replyToId: json['reply_to_id'] as String? ?? json['replyToId'] as String?,
        type: json['type'] as String? ?? 'text',
        content: json['content'] as String?,
        // Support single media_url (new schema) and media_urls list (old schema)
        mediaUrls: json['media_urls'] as List<dynamic>? ??
            json['mediaUrls'] as List<dynamic>? ??
            (json['media_url'] != null ? [json['media_url']] : []),
        audioUrl: json['audio_url'] as String? ?? json['audioUrl'] as String?,
        durationSeconds: json['duration_seconds'] as int? ?? json['durationSeconds'] as int?,
        callType: json['call_type'] as String? ?? json['callType'] as String?,
        callStatus: json['call_status'] as String? ?? json['callStatus'] as String?,
        callDuration: json['call_duration'] as int? ?? json['callDuration'] as int?,
        transferType: json['transfer_type'] as String? ?? json['transferType'] as String?,
        amount: (json['amount'] as num?)?.toDouble(),
        reference: json['reference'] as String?,
        transactionId: json['transaction_id'] as String? ?? json['transactionId'] as String?,
        recipientId: json['recipient_id'] as String? ?? json['recipientId'] as String?,
        recipientName: json['recipient_name'] as String? ?? json['recipientName'] as String?,
        senderNameTransfer: json['sender_name'] as String? ?? json['senderName'] as String?,
        note: json['note'] as String?,
        deletedBy: json['deleted_by'] as List<dynamic>? ??
            json['deletedBy'] as List<dynamic>? ?? [],
        deletedForEveryoneAt: FirestoreTimestampConverter.toDateTime(
          json['deleted_for_everyone_at'] ?? json['deletedForEveryoneAt'] ?? json['deleted_at']
        ),
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(
          json['created_at'] ?? json['createdAt']
        ),
        updatedAt: FirestoreTimestampConverter.toDateTime(
          json['updated_at'] ?? json['updatedAt'] ?? json['created_at'] ?? json['createdAt']
        ),
        deliveredAt: FirestoreTimestampConverter.toDateTime(
          json['delivered_at'] ?? json['deliveredAt']
        ),
        readAt: FirestoreTimestampConverter.toDateTime(
          json['read_at'] ?? json['readAt']
        ),
        readBy: json['read_by'] as List<dynamic>? ?? json['readBy'] as List<dynamic>? ?? [],
      );
    }
  }

  Map<String, dynamic> toJson() => _$MessageToJson(this);
}

@JsonSerializable()
class MessageReaction {
  final String id;
  @JsonKey(name: 'message_id')
  final String messageId;
  @JsonKey(name: 'user_id')
  final String userId;
  final String reaction;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;

  const MessageReaction({
    required this.id,
    required this.messageId,
    required this.userId,
    required this.reaction,
    required this.createdAt,
  });

  factory MessageReaction.fromJson(Map<String, dynamic> json) {
    try {
      return _$MessageReactionFromJson(json);
    } catch (e) {
      return MessageReaction(
        id: json['id'] as String? ?? '',
        messageId: json['message_id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        reaction: json['reaction'] as String? ?? '',
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$MessageReactionToJson(this);
}

@JsonSerializable()
class TypingIndicator {
  final String id;
  @JsonKey(name: 'conversation_id')
  final String conversationId;
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'is_typing')
  final bool isTyping;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  const TypingIndicator({
    required this.id,
    required this.conversationId,
    required this.userId,
    required this.isTyping,
    required this.updatedAt,
  });

  factory TypingIndicator.fromJson(Map<String, dynamic> json) {
    try {
      return _$TypingIndicatorFromJson(json);
    } catch (e) {
      return TypingIndicator(
        id: json['id'] as String? ?? '',
        conversationId: json['conversation_id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        isTyping: json['is_typing'] as bool? ?? false,
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$TypingIndicatorToJson(this);
}
