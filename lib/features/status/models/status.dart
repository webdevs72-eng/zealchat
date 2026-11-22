import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/logger.dart';

part 'status.g.dart';

/// Status Update Model
/// 
/// Represents a WhatsApp-style status (24hr ephemeral content)
/// with proper privacy controls and view tracking
@JsonSerializable(explicitToJson: true)
class Status {
  final String id;
  
  @JsonKey(name: 'user_id')
  final String userId;
  
  final String type; // 'text', 'image', 'video'
  
  final String? content;
  
  @JsonKey(name: 'media_url')
  final String? mediaUrl;
  
  @JsonKey(name: 'background_color')
  final String? backgroundColor;
  
  /// Array of user IDs who can see this status (conversation contacts)
  @JsonKey(name: 'viewable_by')
  final List<String> viewableBy;
  
  @JsonKey(name: 'created_at', fromJson: _timestampFromJson, toJson: _timestampToJson)
  final DateTime createdAt;
  
  @JsonKey(name: 'expires_at', fromJson: _timestampFromJson, toJson: _timestampToJson)
  final DateTime expiresAt;
  
  @JsonKey(name: 'view_count')
  final int viewCount;
  
  @JsonKey(name: 'deleted_at', fromJson: _nullableTimestampFromJson, toJson: _nullableTimestampToJson)
  final DateTime? deletedAt;
  
  // User profile data (joined from profiles collection)
  @JsonKey(name: 'user_name')
  final String? userName;
  
  @JsonKey(name: 'user_avatar')
  final String? userAvatar;

  const Status({
    required this.id,
    required this.userId,
    required this.type,
    this.content,
    this.mediaUrl,
    this.backgroundColor,
    this.viewableBy = const [],
    required this.createdAt,
    required this.expiresAt,
    this.viewCount = 0,
    this.deletedAt,
    this.userName,
    this.userAvatar,
  });

  /// Create Status from Firestore document
  factory Status.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    data['id'] = doc.id;
    return Status.fromJson(data);
  }

  /// Create Status from JSON with profile data merged
  factory Status.fromJson(Map<String, dynamic> json) {
    // Merge profile data if present
    final profile = json['profiles'] as Map<String, dynamic>?;
    if (profile != null) {
      json['user_name'] = profile['full_name'];
      json['user_avatar'] = profile['avatar_url'];
    }
    
    return _$StatusFromJson(json);
  }

  /// Convert Status to JSON
  Map<String, dynamic> toJson() => _$StatusToJson(this);

  /// Convert to Firestore document data (without id)
  Map<String, dynamic> toFirestore() {
    final json = toJson();
    json.remove('id');
    json.remove('user_name');
    json.remove('user_avatar');
    return json;
  }

  /// Check if status is expired
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Check if status is deleted
  bool get isDeleted => deletedAt != null;

  /// Check if status is active (not expired and not deleted)
  bool get isActive => !isExpired && !isDeleted;

  /// Time remaining until expiry
  Duration get timeRemaining => expiresAt.difference(DateTime.now());

  /// Progress (0.0 to 1.0) of time elapsed since creation
  double get timeProgress {
    final total = expiresAt.difference(createdAt);
    final elapsed = DateTime.now().difference(createdAt);
    return (elapsed.inMilliseconds / total.inMilliseconds).clamp(0.0, 1.0);
  }

  /// Copy with modifications
  Status copyWith({
    String? id,
    String? userId,
    String? type,
    String? content,
    String? mediaUrl,
    String? backgroundColor,
    List<String>? viewableBy,
    DateTime? createdAt,
    DateTime? expiresAt,
    int? viewCount,
    DateTime? deletedAt,
    String? userName,
    String? userAvatar,
  }) {
    return Status(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      type: type ?? this.type,
      content: content ?? this.content,
      mediaUrl: mediaUrl ?? this.mediaUrl,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      viewableBy: viewableBy ?? this.viewableBy,
      createdAt: createdAt ?? this.createdAt,
      expiresAt: expiresAt ?? this.expiresAt,
      viewCount: viewCount ?? this.viewCount,
      deletedAt: deletedAt ?? this.deletedAt,
      userName: userName ?? this.userName,
      userAvatar: userAvatar ?? this.userAvatar,
    );
  }

  @override
  String toString() {
    return 'Status(id: $id, userId: $userId, type: $type, expired: $isExpired, viewCount: $viewCount)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Status && other.id == id;
  }

  @override
  int get hashCode => id.hashCode;
}

/// Status Viewer Model (from RTDB)
@JsonSerializable()
class StatusViewer {
  @JsonKey(name: 'user_id')
  final String userId;
  
  final String name;
  
  final String? avatar;
  
  @JsonKey(name: 'viewed_at', fromJson: _timestampMillisFromJson, toJson: _timestampMillisToJson)
  final DateTime viewedAt;

  const StatusViewer({
    required this.userId,
    required this.name,
    this.avatar,
    required this.viewedAt,
  });

  factory StatusViewer.fromJson(Map<String, dynamic> json) => _$StatusViewerFromJson(json);
  
  Map<String, dynamic> toJson() => _$StatusViewerToJson(this);

  @override
  String toString() => 'StatusViewer(userId: $userId, name: $name)';
}

// ════════════════════════════════════════════════════════════════════════════
// Timestamp Converters
// ════════════════════════════════════════════════════════════════════════════

/// Convert Firestore Timestamp to DateTime (handles multiple formats)
DateTime _timestampFromJson(dynamic json) {
  if (json == null) return DateTime.now();
  
  // Firestore Timestamp object
  if (json is Timestamp) {
    return json.toDate();
  }
  
  // ISO String
  if (json is String) {
    final parsed = DateTime.tryParse(json);
    if (parsed != null) return parsed;
  }
  
  // Milliseconds since epoch (int)
  if (json is int) {
    return DateTime.fromMillisecondsSinceEpoch(json);
  }
  
  // Timestamp-like map { _seconds, _nanoseconds }
  if (json is Map) {
    final seconds = json['_seconds'] ?? json['seconds'];
    final nanoseconds = json['_nanoseconds'] ?? json['nanoseconds'] ?? 0;
    if (seconds != null) {
      return DateTime.fromMillisecondsSinceEpoch(
        (seconds as int) * 1000 + (nanoseconds as int) ~/ 1000000,
      );
    }
  }
  
  // Fallback
  appLogger.w('⚠️ Unknown timestamp format: $json (${json.runtimeType})');
  return DateTime.now();
}

/// Convert DateTime to Firestore Timestamp
Object _timestampToJson(DateTime dateTime) => Timestamp.fromDate(dateTime);

/// Convert nullable Firestore Timestamp to DateTime
DateTime? _nullableTimestampFromJson(dynamic json) {
  if (json == null) return null;
  return _timestampFromJson(json);
}

/// Convert nullable DateTime to Firestore Timestamp
Object? _nullableTimestampToJson(DateTime? dateTime) {
  if (dateTime == null) return null;
  return Timestamp.fromDate(dateTime);
}

/// Convert milliseconds since epoch to DateTime
DateTime _timestampMillisFromJson(dynamic json) {
  if (json == null) return DateTime.now();
  if (json is int) return DateTime.fromMillisecondsSinceEpoch(json);
  if (json is String) {
    final parsed = int.tryParse(json);
    if (parsed != null) return DateTime.fromMillisecondsSinceEpoch(parsed);
  }
  return DateTime.now();
}

/// Convert DateTime to milliseconds since epoch
int _timestampMillisToJson(DateTime dateTime) => dateTime.millisecondsSinceEpoch;
