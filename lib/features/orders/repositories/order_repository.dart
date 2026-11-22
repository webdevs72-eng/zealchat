import '../models/order.dart';
import '../services/order_service.dart';

class OrderRepository {
  final OrderService _orderService;

  OrderRepository(this._orderService);

  Future<List<Order>> getUserOrders(String userId) async {
    return await _orderService.fetchOrders(userId: userId);
  }

  Future<List<Order>> getMerchantOrders(String merchantId) async {
    return await _orderService.fetchOrders(merchantId: merchantId);
  }

  Future<Order> getOrderById(String id) async {
    return await _orderService.fetchOrderById(id);
  }

  Future<Order> createOrder({
    required String userId,
    required String merchantId,
    required String productId,
    required int quantity,
    required double unitPrice,
    required double totalAmount,
    double deliveryFee = 0.0,
    String? customerNotes,
    String? shippingAddressId,
    String? couponId,
    double discountAmount = 0.0,
  }) async {
    return await _orderService.createOrder(
      userId: userId,
      merchantId: merchantId,
      productId: productId,
      quantity: quantity,
      unitPrice: unitPrice,
      totalAmount: totalAmount,
      deliveryFee: deliveryFee,
      customerNotes: customerNotes,
      shippingAddressId: shippingAddressId,
      couponId: couponId,
      discountAmount: discountAmount,
    );
  }

  Future<Order> updateOrderStatus(String orderId, OrderStatus status) async {
    return await _orderService.updateOrderStatus(orderId, status);
  }

  Future<Order> cancelOrder({
    required String orderId,
    required String userId,
    required String cancellationReason,
  }) async {
    return await _orderService.cancelOrder(
      orderId: orderId,
      userId: userId,
      cancellationReason: cancellationReason,
    );
  }

  Future<Order> setOrderTracking(String orderId, String trackingNumber) async {
    return await _orderService.setOrderTracking(orderId, trackingNumber);
  }

  Future<Order> markAsShipped(
    String orderId, {
    String? trackingNumber,
    required DateTime estimatedDeliveryDate,
    required DateTime autoCompleteDate,
  }) async {
    return await _orderService.markAsShipped(
      orderId,
      trackingNumber: trackingNumber,
      estimatedDeliveryDate: estimatedDeliveryDate,
      autoCompleteDate: autoCompleteDate,
    );
  }

  Future<List<Map<String, dynamic>>> openDispute({
    required String orderId,
    required String openedBy,
    required String reason,
  }) async {
    return await _orderService.openDispute(
      orderId: orderId,
      openedBy: openedBy,
      reason: reason,
    );
  }

  Stream<Order> watchOrderById(String orderId) {
    return _orderService.watchOrderById(orderId);
  }

  Stream<List<Order>> watchUserOrders(String userId) {
    return _orderService.listenToUserOrders(userId);
  }

  Stream<List<Order>> watchMerchantOrders(String merchantId) {
    return _orderService.listenToMerchantOrders(merchantId);
  }
}
