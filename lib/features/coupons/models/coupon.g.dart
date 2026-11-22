// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'coupon.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Coupon _$CouponFromJson(Map<String, dynamic> json) => Coupon(
  id: json['id'] as String,
  code: json['code'] as String,
  type: Coupon._typeFromJson(json['type'] as String),
  discountType: Coupon._discountTypeFromJson(json['discount_type'] as String),
  discountValue: (json['discount_value'] as num).toDouble(),
  minOrderAmount: (json['min_order_amount'] as num).toDouble(),
  maxDiscountAmount: (json['max_discount_amount'] as num).toDouble(),
  usageLimit: (json['usage_limit'] as num).toInt(),
  usageLimitPerUser: (json['usage_limit_per_user'] as num).toInt(),
  usedCount: (json['used_count'] as num?)?.toInt() ?? 0,
  isActive: json['is_active'] as bool? ?? true,
  validFrom: DateTime.parse(json['valid_from'] as String),
  validUntil: DateTime.parse(json['valid_until'] as String),
  merchantId: json['merchant_id'] as String?,
  createdBy: json['created_by'] as String,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$CouponToJson(Coupon instance) => <String, dynamic>{
  'id': instance.id,
  'code': instance.code,
  'type': Coupon._typeToJson(instance.type),
  'discount_type': Coupon._discountTypeToJson(instance.discountType),
  'discount_value': instance.discountValue,
  'min_order_amount': instance.minOrderAmount,
  'max_discount_amount': instance.maxDiscountAmount,
  'usage_limit': instance.usageLimit,
  'usage_limit_per_user': instance.usageLimitPerUser,
  'used_count': instance.usedCount,
  'is_active': instance.isActive,
  'valid_from': instance.validFrom.toIso8601String(),
  'valid_until': instance.validUntil.toIso8601String(),
  'merchant_id': instance.merchantId,
  'created_by': instance.createdBy,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
};
