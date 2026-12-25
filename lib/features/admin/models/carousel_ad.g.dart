// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'carousel_ad.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_$CarouselAdImpl _$$CarouselAdImplFromJson(Map<String, dynamic> json) =>
    _$CarouselAdImpl(
      id: json['id'] as String,
      imageUrl: json['imageUrl'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      promoText: json['promoText'] as String?,
      actionUrl: json['actionUrl'] as String?,
      actionType: json['actionType'] as String?,
      isActive: json['isActive'] as bool? ?? true,
      displayOrder: (json['displayOrder'] as num?)?.toInt() ?? 0,
      impressionCount: (json['impressionCount'] as num?)?.toInt() ?? 0,
      clickCount: (json['clickCount'] as num?)?.toInt() ?? 0,
      startDate: json['startDate'] == null
          ? null
          : DateTime.parse(json['startDate'] as String),
      endDate: json['endDate'] == null
          ? null
          : DateTime.parse(json['endDate'] as String),
      createdAt: json['createdAt'] == null
          ? null
          : DateTime.parse(json['createdAt'] as String),
      updatedAt: json['updatedAt'] == null
          ? null
          : DateTime.parse(json['updatedAt'] as String),
    );

Map<String, dynamic> _$$CarouselAdImplToJson(_$CarouselAdImpl instance) =>
    <String, dynamic>{
      'id': instance.id,
      'imageUrl': instance.imageUrl,
      'title': instance.title,
      'description': instance.description,
      'promoText': instance.promoText,
      'actionUrl': instance.actionUrl,
      'actionType': instance.actionType,
      'isActive': instance.isActive,
      'displayOrder': instance.displayOrder,
      'impressionCount': instance.impressionCount,
      'clickCount': instance.clickCount,
      'startDate': instance.startDate?.toIso8601String(),
      'endDate': instance.endDate?.toIso8601String(),
      'createdAt': instance.createdAt?.toIso8601String(),
      'updatedAt': instance.updatedAt?.toIso8601String(),
    };
