import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'conversation.g.dart';

@JsonSerializable()
class Conversation {
  final String id;
  final String type; // direct, group
  final String? name;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  @JsonKey(name: 'participant_ids')
  final List<String> participantIds;
  @JsonKey(name: 'last_message_id')
  final String? lastMessageId;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;
  
  // Group-specific fields
  final String? description; // Group description
  @JsonKey(name: 'created_by')
  final String? createdBy; // User ID who created the group (owner)
  @JsonKey(name: 'invite_code')
  final String? inviteCode; // Unique code for joining group via link
  @JsonKey(name: 'send_only_mode')
  final bool sendOnlyMode; // If true, only admins/owner can send messages
  @JsonKey(name: 'muted_members')
  final List<String> mutedMembers; // User IDs who are muted from sending messages

  // Populated by repository (not DB columns)
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? lastMessageContent;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final DateTime? lastMessageAt;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final int unreadCount;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? otherUserName;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? otherUserAvatar;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final String? otherUserId;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool isPinned;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool isArchived;
  @JsonKey(includeFromJson: false, includeToJson: false)
  final bool isBlocked;

  const Conversation({
    required this.id,
    required this.type,
    this.name,
    this.avatarUrl,
    this.participantIds = const [],
    this.lastMessageId,
    required this.createdAt,
    required this.updatedAt,
    this.description,
    this.createdBy,
    this.inviteCode,
    this.sendOnlyMode = false,
    this.mutedMembers = const [],
    this.lastMessageContent,
    this.lastMessageAt,
    this.unreadCount = 0,
    this.otherUserName,
    this.otherUserAvatar,
    this.otherUserId,
    this.isPinned = false,
    this.isArchived = false,
    this.isBlocked = false,
  });

  bool get isGroup => type == 'group';

  String get displayName {
    if (isGroup) return name ?? 'Group';
    return otherUserName ?? 'User';
  }

  String? get displayAvatar => isGroup ? avatarUrl : otherUserAvatar;

  factory Conversation.fromJson(Map<String, dynamic> json) {
    try {
      return _$ConversationFromJson(json);
    } catch (e) {
      return Conversation(
        id: json['id'] as String? ?? '',
        type: json['type'] as String? ?? 'direct',
        name: json['name'] as String?,
        avatarUrl: json['avatar_url'] as String?,
        participantIds: (json['participant_ids'] as List?)?.cast<String>() ?? [],
        lastMessageId: json['last_message_id'] as String?,
        description: json['description'] as String?,
        createdBy: json['created_by'] as String?,
        inviteCode: json['invite_code'] as String?,
        sendOnlyMode: json['send_only_mode'] as bool? ?? false,
        mutedMembers: (json['muted_members'] as List?)?.cast<String>() ?? [],
        // Support both new (last_message string) and old (last_message_id) schema
        lastMessageContent: json['last_message'] as String?,
        lastMessageAt: FirestoreTimestampConverter.toDateTime(json['last_message_at']),
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$ConversationToJson(this);

  Conversation copyWith({
    String? lastMessageContent,
    DateTime? lastMessageAt,
    int? unreadCount,
    String? otherUserName,
    String? otherUserAvatar,
    String? otherUserId,
    bool? isPinned,
    bool? isArchived,
    bool? isBlocked,
  }) {
    return Conversation(
      id: id,
      type: type,
      name: name,
      avatarUrl: avatarUrl,
      participantIds: participantIds,
      lastMessageId: lastMessageId,
      createdAt: createdAt,
      updatedAt: updatedAt,
      lastMessageContent: lastMessageContent ?? this.lastMessageContent,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
      unreadCount: unreadCount ?? this.unreadCount,
      otherUserName: otherUserName ?? this.otherUserName,
      otherUserAvatar: otherUserAvatar ?? this.otherUserAvatar,
      otherUserId: otherUserId ?? this.otherUserId,
      isPinned: isPinned ?? this.isPinned,
      isArchived: isArchived ?? this.isArchived,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }
}

@JsonSerializable()
class ConversationMember {
  final String id;
  @JsonKey(name: 'conversation_id')
  final String conversationId;
  @JsonKey(name: 'user_id')
  final String userId;
  final String role; // member, admin, owner
  @JsonKey(name: 'last_read_at')
  final DateTime? lastReadAt;
  @JsonKey(name: 'is_pinned')
  final bool isPinned;
  @JsonKey(name: 'is_archived')
  final bool isArchived;
  @JsonKey(name: 'joined_at')
  final DateTime joinedAt;
  
  // Mute settings (user-specific)
  @JsonKey(name: 'is_muted')
  final bool isMuted;
  @JsonKey(name: 'muted_until')
  final DateTime? mutedUntil; // null = muted forever

  const ConversationMember({
    required this.id,
    required this.conversationId,
    required this.userId,
    required this.role,
    this.lastReadAt,
    this.isPinned = false,
    this.isArchived = false,
    required this.joinedAt,
    this.isMuted = false,
    this.mutedUntil,
  });

  factory ConversationMember.fromJson(Map<String, dynamic> json) {
    try {
      return _$ConversationMemberFromJson(json);
    } catch (e) {
      return ConversationMember(
        id: json['id'] as String? ?? '',
        conversationId: json['conversation_id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        role: json['role'] as String? ?? 'member',
        lastReadAt: FirestoreTimestampConverter.toDateTime(json['last_read_at']),
        isPinned: json['is_pinned'] as bool? ?? false,
        isArchived: json['is_archived'] as bool? ?? false,
        joinedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['joined_at']),
        isMuted: json['is_muted'] as bool? ?? false,
        mutedUntil: FirestoreTimestampConverter.toDateTime(json['muted_until']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$ConversationMemberToJson(this);
}
