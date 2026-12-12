// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'order.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

Order _$OrderFromJson(Map<String, dynamic> json) => Order(
  id: json['id'] as String,
  userId: json['user_id'] as String,
  merchantId: json['merchant_id'] as String,
  productId: json['product_id'] as String,
  quantity: (json['quantity'] as num?)?.toInt() ?? 1,
  unitPrice: (json['unit_price'] as num).toDouble(),
  totalAmount: (json['total_amount'] as num).toDouble(),
  deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0.0,
  status: json['status'] == null
      ? OrderStatus.paymentPending
      : Order._statusFromJson(json['status'] as String),
  customerNotes: json['customer_notes'] as String?,
  merchantNotes: json['merchant_notes'] as String?,
  shippingAddressId: json['shipping_address_id'] as String?,
  couponId: json['coupon_id'] as String?,
  discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
  trackingNumber: json['tracking_number'] as String?,
  paidAt: json['paid_at'] == null
      ? null
      : DateTime.parse(json['paid_at'] as String),
  acceptedAt: json['accepted_at'] == null
      ? null
      : DateTime.parse(json['accepted_at'] as String),
  preparingAt: json['preparing_at'] == null
      ? null
      : DateTime.parse(json['preparing_at'] as String),
  shippedAt: json['shipped_at'] == null
      ? null
      : DateTime.parse(json['shipped_at'] as String),
  estimatedDeliveryDate: json['estimated_delivery_date'] == null
      ? null
      : DateTime.parse(json['estimated_delivery_date'] as String),
  autoCompleteDate: json['auto_complete_date'] == null
      ? null
      : DateTime.parse(json['auto_complete_date'] as String),
  deliveredAt: json['delivered_at'] == null
      ? null
      : DateTime.parse(json['delivered_at'] as String),
  completedAt: json['completed_at'] == null
      ? null
      : DateTime.parse(json['completed_at'] as String),
  cancelledAt: json['cancelled_at'] == null
      ? null
      : DateTime.parse(json['cancelled_at'] as String),
  cancelledBy: json['cancelled_by'] as String?,
  cancellationReason: json['cancellation_reason'] as String?,
  refundedAt: json['refunded_at'] == null
      ? null
      : DateTime.parse(json['refunded_at'] as String),
  frozenAt: json['frozen_at'] == null
      ? null
      : DateTime.parse(json['frozen_at'] as String),
  frozenReason: json['frozen_reason'] as String?,
  deliveryTimeframe: json['delivery_timeframe'] as String?,
  createdAt: DateTime.parse(json['created_at'] as String),
  updatedAt: DateTime.parse(json['updated_at'] as String),
);

Map<String, dynamic> _$OrderToJson(Order instance) => <String, dynamic>{
  'id': instance.id,
  'user_id': instance.userId,
  'merchant_id': instance.merchantId,
  'product_id': instance.productId,
  'quantity': instance.quantity,
  'unit_price': instance.unitPrice,
  'total_amount': instance.totalAmount,
  'delivery_fee': instance.deliveryFee,
  'status': Order._statusToJson(instance.status),
  'customer_notes': instance.customerNotes,
  'merchant_notes': instance.merchantNotes,
  'shipping_address_id': instance.shippingAddressId,
  'coupon_id': instance.couponId,
  'discount_amount': instance.discountAmount,
  'tracking_number': instance.trackingNumber,
  'paid_at': instance.paidAt?.toIso8601String(),
  'accepted_at': instance.acceptedAt?.toIso8601String(),
  'preparing_at': instance.preparingAt?.toIso8601String(),
  'shipped_at': instance.shippedAt?.toIso8601String(),
  'estimated_delivery_date': instance.estimatedDeliveryDate?.toIso8601String(),
  'auto_complete_date': instance.autoCompleteDate?.toIso8601String(),
  'delivered_at': instance.deliveredAt?.toIso8601String(),
  'completed_at': instance.completedAt?.toIso8601String(),
  'cancelled_at': instance.cancelledAt?.toIso8601String(),
  'cancelled_by': instance.cancelledBy,
  'cancellation_reason': instance.cancellationReason,
  'refunded_at': instance.refundedAt?.toIso8601String(),
  'frozen_at': instance.frozenAt?.toIso8601String(),
  'frozen_reason': instance.frozenReason,
  'delivery_timeframe': instance.deliveryTimeframe,
  'created_at': instance.createdAt.toIso8601String(),
  'updated_at': instance.updatedAt.toIso8601String(),
};
