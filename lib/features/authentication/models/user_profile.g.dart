// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user_profile.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

UserProfile _$UserProfileFromJson(Map<String, dynamic> json) => UserProfile(
  id: json['id'] as String,
  username: json['username'] as String,
  fullName: json['full_name'] as String,
  avatarUrl: json['avatar_url'] as String?,
  bio: json['bio'] as String?,
  phoneNumber: json['phone_number'] as String?,
  phoneVerified: json['phone_verified'] as bool? ?? false,
  isMerchant: json['is_merchant'] as bool? ?? false,
  lastSeenAt: _nullableTimestampFromJson(json['last_seen_at']),
  isOnline: json['is_online'] as bool? ?? false,
  fcmToken: json['fcm_token'] as String?,
  createdAt: _timestampFromJson(json['created_at']),
  updatedAt: _timestampFromJson(json['updated_at']),
);

Map<String, dynamic> _$UserProfileToJson(UserProfile instance) =>
    <String, dynamic>{
      'id': instance.id,
      'username': instance.username,
      'full_name': instance.fullName,
      'avatar_url': instance.avatarUrl,
      'bio': instance.bio,
      'phone_number': instance.phoneNumber,
      'phone_verified': instance.phoneVerified,
      'is_merchant': instance.isMerchant,
      'last_seen_at': _nullableTimestampToJson(instance.lastSeenAt),
      'is_online': instance.isOnline,
      'fcm_token': instance.fcmToken,
      'created_at': _timestampToJson(instance.createdAt),
      'updated_at': _timestampToJson(instance.updatedAt),
    };
