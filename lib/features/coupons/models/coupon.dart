
import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'coupon.g.dart';

enum CouponType {
  marketplace,
  billPayment,
  referral,
}

extension CouponTypeExtension on CouponType {
  String toJson() {
    switch (this) {
      case CouponType.marketplace:
        return 'marketplace';
      case CouponType.billPayment:
        return 'bill_payment';
      case CouponType.referral:
        return 'referral';
    }
  }

  static CouponType fromJson(String json) {
    switch (json) {
      case 'marketplace':
        return CouponType.marketplace;
      case 'bill_payment':
        return CouponType.billPayment;
      case 'referral':
        return CouponType.referral;
      default:
        return CouponType.marketplace;
    }
  }
}

enum DiscountType {
  percentage,
  fixedAmount,
}

extension DiscountTypeExtension on DiscountType {
  String toJson() {
    switch (this) {
      case DiscountType.percentage:
        return 'percentage';
      case DiscountType.fixedAmount:
        return 'fixed_amount';
    }
  }

  static DiscountType fromJson(String json) {
    switch (json) {
      case 'percentage':
        return DiscountType.percentage;
      case 'fixed_amount':
        return DiscountType.fixedAmount;
      default:
        return DiscountType.percentage;
    }
  }
}

@JsonSerializable()
class Coupon {
  final String id;
  final String code;
  @JsonKey(name: 'type', fromJson: _typeFromJson, toJson: _typeToJson)
  final CouponType type;
  @JsonKey(name: 'discount_type', fromJson: _discountTypeFromJson, toJson: _discountTypeToJson)
  final DiscountType discountType;
  @JsonKey(name: 'discount_value')
  final double discountValue;
  @JsonKey(name: 'min_order_amount')
  final double minOrderAmount;
  @JsonKey(name: 'max_discount_amount')
  final double maxDiscountAmount;
  @JsonKey(name: 'usage_limit')
  final int usageLimit;
  @JsonKey(name: 'usage_limit_per_user')
  final int usageLimitPerUser;
  @JsonKey(name: 'used_count')
  final int usedCount;
  @JsonKey(name: 'is_active')
  final bool isActive;
  @JsonKey(name: 'valid_from')
  final DateTime validFrom;
  @JsonKey(name: 'valid_until')
  final DateTime validUntil;
  @JsonKey(name: 'merchant_id')
  final String? merchantId;
  @JsonKey(name: 'created_by')
  final String createdBy;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  Coupon({
    required this.id,
    required this.code,
    required this.type,
    required this.discountType,
    required this.discountValue,
    required this.minOrderAmount,
    required this.maxDiscountAmount,
    required this.usageLimit,
    required this.usageLimitPerUser,
    this.usedCount = 0,
    this.isActive = true,
    required this.validFrom,
    required this.validUntil,
    this.merchantId,
    required this.createdBy,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Coupon.fromJson(Map<String, dynamic> json) {
    try {
      return _$CouponFromJson(json);
    } catch (e) {
      return Coupon(
        id: json['id'] as String? ?? '',
        code: json['code'] as String? ?? '',
        type: _typeFromJson(json['type'] as String? ?? 'marketplace'),
        discountType: _discountTypeFromJson(json['discount_type'] as String? ?? 'percentage'),
        discountValue: (json['discount_value'] as num?)?.toDouble() ?? 0.0,
        minOrderAmount: (json['min_order_amount'] as num?)?.toDouble() ?? 0.0,
        maxDiscountAmount: (json['max_discount_amount'] as num?)?.toDouble() ?? 0.0,
        usageLimit: json['usage_limit'] as int? ?? 0,
        usageLimitPerUser: json['usage_limit_per_user'] as int? ?? 0,
        usedCount: json['used_count'] as int? ?? 0,
        isActive: json['is_active'] as bool? ?? true,
        validFrom: FirestoreTimestampConverter.toDateTimeOrNow(json['valid_from']),
        validUntil: FirestoreTimestampConverter.toDateTimeOrNow(json['valid_until']),
        merchantId: json['merchant_id'] as String?,
        createdBy: json['created_by'] as String? ?? '',
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(json['created_at']),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(json['updated_at']),
      );
    }
  }

  Map<String, dynamic> toJson() => _$CouponToJson(this);

  String get displaySummary {
    final buffer = StringBuffer();
    switch (discountType) {
      case DiscountType.percentage:
        buffer.write('${discountValue.toStringAsFixed(0)}% off');
        if (maxDiscountAmount > 0) {
          buffer.write(' (max ₦${maxDiscountAmount.toStringAsFixed(0)})');
        }
        break;
      case DiscountType.fixedAmount:
        buffer.write('₦${discountValue.toStringAsFixed(0)} off');
        break;
    }
    if (minOrderAmount > 0) {
      buffer.write(' - Min order ₦${minOrderAmount.toStringAsFixed(0)}');
    }
    return buffer.toString();
  }

  static CouponType _typeFromJson(String json) =>
      CouponTypeExtension.fromJson(json);

  static String _typeToJson(CouponType type) => type.toJson();

  static DiscountType _discountTypeFromJson(String json) =>
      DiscountTypeExtension.fromJson(json);

  static String _discountTypeToJson(DiscountType type) => type.toJson();
}
