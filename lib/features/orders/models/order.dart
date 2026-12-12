import 'package:json_annotation/json_annotation.dart';
import '../../../core/utils/firestore_timestamp_converter.dart';

part 'order.g.dart';

enum OrderStatus {
  paymentPending,
  paymentFailed,
  paid,
  accepted,
  preparing,
  shipped,
  delivered,
  completed,
  cancelled,
  refunded,
  disputed,
}

extension OrderStatusExtension on OrderStatus {
  String toJson() {
    switch (this) {
      case OrderStatus.paymentPending:
        return 'payment_pending';
      case OrderStatus.paymentFailed:
        return 'payment_failed';
      case OrderStatus.paid:
        return 'paid';
      case OrderStatus.accepted:
        return 'accepted';
      case OrderStatus.preparing:
        return 'preparing';
      case OrderStatus.shipped:
        return 'shipped';
      case OrderStatus.delivered:
        return 'delivered';
      case OrderStatus.completed:
        return 'completed';
      case OrderStatus.cancelled:
        return 'cancelled';
      case OrderStatus.refunded:
        return 'refunded';
      case OrderStatus.disputed:
        return 'disputed';
    }
  }

  static OrderStatus fromJson(String json) {
    switch (json) {
      case 'payment_pending':
        return OrderStatus.paymentPending;
      case 'payment_failed':
        return OrderStatus.paymentFailed;
      case 'paid':
        return OrderStatus.paid;
      case 'accepted':
        return OrderStatus.accepted;
      case 'preparing':
        return OrderStatus.preparing;
      case 'shipped':
        return OrderStatus.shipped;
      case 'delivered':
        return OrderStatus.delivered;
      case 'completed':
        return OrderStatus.completed;
      case 'cancelled':
        return OrderStatus.cancelled;
      case 'refunded':
        return OrderStatus.refunded;
      case 'disputed':
        return OrderStatus.disputed;
      default:
        return OrderStatus.paymentPending;
    }
  }
}

@JsonSerializable()
class Order {
  final String id;
  @JsonKey(name: 'user_id')
  final String userId;
  @JsonKey(name: 'merchant_id')
  final String merchantId;
  @JsonKey(name: 'product_id')
  final String productId;
  final int quantity;
  @JsonKey(name: 'unit_price')
  final double unitPrice;
  @JsonKey(name: 'total_amount')
  final double totalAmount;
  @JsonKey(name: 'delivery_fee')
  final double deliveryFee;
  @JsonKey(name: 'status', fromJson: _statusFromJson, toJson: _statusToJson)
  final OrderStatus status;
  @JsonKey(name: 'customer_notes')
  final String? customerNotes;
  @JsonKey(name: 'merchant_notes')
  final String? merchantNotes;
  @JsonKey(name: 'shipping_address_id')
  final String? shippingAddressId;
  @JsonKey(name: 'coupon_id')
  final String? couponId;
  @JsonKey(name: 'discount_amount')
  final double discountAmount;
  @JsonKey(name: 'tracking_number')
  final String? trackingNumber;
  @JsonKey(name: 'paid_at')
  final DateTime? paidAt;
  @JsonKey(name: 'accepted_at')
  final DateTime? acceptedAt;
  @JsonKey(name: 'preparing_at')
  final DateTime? preparingAt;
  @JsonKey(name: 'shipped_at')
  final DateTime? shippedAt;
  @JsonKey(name: 'estimated_delivery_date')
  final DateTime? estimatedDeliveryDate;
  @JsonKey(name: 'auto_complete_date')
  final DateTime? autoCompleteDate;
  @JsonKey(name: 'delivered_at')
  final DateTime? deliveredAt;
  @JsonKey(name: 'completed_at')
  final DateTime? completedAt;
  @JsonKey(name: 'cancelled_at')
  final DateTime? cancelledAt;
  @JsonKey(name: 'cancelled_by')
  final String? cancelledBy;
  @JsonKey(name: 'cancellation_reason')
  final String? cancellationReason;
  @JsonKey(name: 'refunded_at')
  final DateTime? refundedAt;
  @JsonKey(name: 'frozen_at')
  final DateTime? frozenAt;
  @JsonKey(name: 'frozen_reason')
  final String? frozenReason;
  @JsonKey(name: 'delivery_timeframe')
  final String? deliveryTimeframe;
  @JsonKey(name: 'created_at')
  final DateTime createdAt;
  @JsonKey(name: 'updated_at')
  final DateTime updatedAt;

  Order({
    required this.id,
    required this.userId,
    required this.merchantId,
    required this.productId,
    this.quantity = 1,
    required this.unitPrice,
    required this.totalAmount,
    this.deliveryFee = 0.0,
    this.status = OrderStatus.paymentPending,
    this.customerNotes,
    this.merchantNotes,
    this.shippingAddressId,
    this.couponId,
    this.discountAmount = 0.0,
    this.trackingNumber,
    this.paidAt,
    this.acceptedAt,
    this.preparingAt,
    this.shippedAt,
    this.estimatedDeliveryDate,
    this.autoCompleteDate,
    this.deliveredAt,
    this.completedAt,
    this.cancelledAt,
    this.cancelledBy,
    this.cancellationReason,
    this.refundedAt,
    this.frozenAt,
    this.frozenReason,
    this.deliveryTimeframe,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Order.fromJson(Map<String, dynamic> json) {
    try {
      return _$OrderFromJson(json);
    } catch (e) {
      // Fallback with proper timestamp handling
      return Order(
        id: json['id'] as String? ?? '',
        userId: json['user_id'] as String? ?? '',
        merchantId: json['merchant_id'] as String? ?? '',
        productId: json['product_id'] as String? ?? '',
        quantity: json['quantity'] as int? ?? 1,
        unitPrice: (json['unit_price'] as num?)?.toDouble() ?? 0.0,
        totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0.0,
        deliveryFee: (json['delivery_fee'] as num?)?.toDouble() ?? 0.0,
        status: _statusFromJson(json['status'] as String? ?? 'payment_pending'),
        customerNotes: json['customer_notes'] as String?,
        merchantNotes: json['merchant_notes'] as String?,
        shippingAddressId: json['shipping_address_id'] as String?,
        couponId: json['coupon_id'] as String?,
        discountAmount: (json['discount_amount'] as num?)?.toDouble() ?? 0.0,
        trackingNumber: json['tracking_number'] as String?,
        paidAt: FirestoreTimestampConverter.toDateTime(json['paid_at']),
        acceptedAt: FirestoreTimestampConverter.toDateTime(json['accepted_at']),
        preparingAt: FirestoreTimestampConverter.toDateTime(
          json['preparing_at'],
        ),
        shippedAt: FirestoreTimestampConverter.toDateTime(json['shipped_at']),
        deliveredAt: FirestoreTimestampConverter.toDateTime(
          json['delivered_at'],
        ),
        completedAt: FirestoreTimestampConverter.toDateTime(
          json['completed_at'],
        ),
        cancelledAt: FirestoreTimestampConverter.toDateTime(
          json['cancelled_at'],
        ),
        cancelledBy: json['cancelled_by'] as String?,
        cancellationReason: json['cancellation_reason'] as String?,
        refundedAt: FirestoreTimestampConverter.toDateTime(json['refunded_at']),
        frozenAt: FirestoreTimestampConverter.toDateTime(json['frozen_at']),
        frozenReason: json['frozen_reason'] as String?,
        deliveryTimeframe: json['delivery_timeframe'] as String?,
        createdAt: FirestoreTimestampConverter.toDateTimeOrNow(
          json['created_at'],
        ),
        updatedAt: FirestoreTimestampConverter.toDateTimeOrNow(
          json['updated_at'],
        ),
      );
    }
  }

  Map<String, dynamic> toJson() => _$OrderToJson(this);

  static OrderStatus _statusFromJson(String json) =>
      OrderStatusExtension.fromJson(json);

  static String _statusToJson(OrderStatus type) => type.toJson();
}
