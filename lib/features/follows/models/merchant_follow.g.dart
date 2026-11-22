// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'merchant_follow.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

MerchantFollow _$MerchantFollowFromJson(Map<String, dynamic> json) =>
    MerchantFollow(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      merchantId: json['merchant_id'] as String,
      followedAt: DateTime.parse(json['followed_at'] as String),
    );

Map<String, dynamic> _$MerchantFollowToJson(MerchantFollow instance) =>
    <String, dynamic>{
      'id': instance.id,
      'user_id': instance.userId,
      'merchant_id': instance.merchantId,
      'followed_at': instance.followedAt.toIso8601String(),
    };
