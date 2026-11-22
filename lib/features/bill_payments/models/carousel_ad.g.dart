// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'carousel_ad.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

CarouselAd _$CarouselAdFromJson(Map<String, dynamic> json) => CarouselAd(
  id: json['id'] as String,
  title: json['title'] as String,
  imageUrl: json['imageUrl'] as String,
  promoText: json['promoText'] as String?,
  targetUrl: json['targetUrl'] as String?,
  isActive: json['isActive'] as bool,
  displayOrder: (json['displayOrder'] as num).toInt(),
  clickCount: (json['clickCount'] as num?)?.toInt() ?? 0,
  impressionCount: (json['impressionCount'] as num?)?.toInt() ?? 0,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$CarouselAdToJson(CarouselAd instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'imageUrl': instance.imageUrl,
      'promoText': instance.promoText,
      'targetUrl': instance.targetUrl,
      'isActive': instance.isActive,
      'displayOrder': instance.displayOrder,
      'clickCount': instance.clickCount,
      'impressionCount': instance.impressionCount,
      'created_at': instance.createdAt.toIso8601String(),
      'updated_at': instance.updatedAt.toIso8601String(),
    };
