import 'package:json_annotation/json_annotation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

part 'user_profile.g.dart';

/// Converts Firestore Timestamp or ISO string to DateTime
DateTime _timestampFromJson(dynamic json) {
  if (json == null) throw const FormatException('Cannot convert null to DateTime');
  
  if (json is Timestamp) return json.toDate();
  if (json is String) return DateTime.parse(json);
  if (json is int) return DateTime.fromMillisecondsSinceEpoch(json);
  
  throw FormatException('Cannot convert $json to DateTime');
}

/// Converts DateTime to ISO string for JSON serialization
String _timestampToJson(DateTime date) => date.toIso8601String();

/// Converts nullable Firestore Timestamp or ISO string to nullable DateTime
DateTime? _nullableTimestampFromJson(dynamic json) {
  if (json == null) return null;
  
  if (json is Timestamp) return json.toDate();
  if (json is String) return DateTime.parse(json);
  if (json is int) return DateTime.fromMillisecondsSinceEpoch(json);
  
  throw FormatException('Cannot convert $json to DateTime');
}

/// Converts nullable DateTime to nullable ISO string for JSON serialization
String? _nullableTimestampToJson(DateTime? date) => date?.toIso8601String();

@JsonSerializable()
class UserProfile {
  final String id;
  final String username;
  @JsonKey(name: 'full_name')
  final String fullName;
  @JsonKey(name: 'avatar_url')
  final String? avatarUrl;
  final String? bio;
  @JsonKey(name: 'phone_number')
  final String? phoneNumber;
  @JsonKey(name: 'phone_verified')
  final bool phoneVerified;
  @JsonKey(name: 'is_merchant')
  final bool isMerchant;
  @JsonKey(name: 'last_seen_at', fromJson: _nullableTimestampFromJson, toJson: _nullableTimestampToJson)
  final DateTime? lastSeenAt;
  @JsonKey(name: 'is_online')
  final bool isOnline;
  @JsonKey(name: 'fcm_token')
  final String? fcmToken;
  @JsonKey(name: 'created_at', fromJson: _timestampFromJson, toJson: _timestampToJson)
  final DateTime createdAt;
  @JsonKey(name: 'updated_at', fromJson: _timestampFromJson, toJson: _timestampToJson)
  final DateTime updatedAt;

  UserProfile({
    required this.id,
    required this.username,
    required this.fullName,
    this.avatarUrl,
    this.bio,
    this.phoneNumber,
    this.phoneVerified = false,
    this.isMerchant = false,
    this.lastSeenAt,
    this.isOnline = false,
    this.fcmToken,
    required this.createdAt,
    required this.updatedAt,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) =>
      _$UserProfileFromJson(json);

  Map<String, dynamic> toJson() => _$UserProfileToJson(this);

  UserProfile copyWith({
    String? id,
    String? username,
    String? fullName,
    String? avatarUrl,
    String? bio,
    String? phoneNumber,
    bool? phoneVerified,
    bool? isMerchant,
    DateTime? lastSeenAt,
    bool? isOnline,
    String? fcmToken,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bio: bio ?? this.bio,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      phoneVerified: phoneVerified ?? this.phoneVerified,
      isMerchant: isMerchant ?? this.isMerchant,
      lastSeenAt: lastSeenAt ?? this.lastSeenAt,
      isOnline: isOnline ?? this.isOnline,
      fcmToken: fcmToken ?? this.fcmToken,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
