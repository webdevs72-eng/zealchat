import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/logger.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../products/providers/product_providers.dart';
import '../../notifications/providers/notification_providers.dart';
import '../models/order.dart' as order_model;
import '../repositories/order_repository.dart';
import '../services/order_service.dart';
import '../services/order_auto_complete_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final orderServiceProvider = Provider<OrderService>((ref) {
  return OrderService();
});

final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  final orderService = ref.watch(orderServiceProvider);
  return OrderRepository(orderService);
});

final orderAutoCompleteServiceProvider = Provider<OrderAutoCompleteService>((ref) {
  return OrderAutoCompleteService();
});

/// Stream of current user's orders
final currentUserOrdersStreamProvider = StreamProvider.autoDispose<List<order_model.Order>>((ref) async* {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    yield [];
    return;
  }

  try {
    yield* FirebaseFirestore.instance
        .collection('orders')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => order_model.Order.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    });
  } catch (e) {
    appLogger.e('Error fetching user orders', error: e);
    yield [];
  }
});

/// FutureProvider for current user's orders
final currentUserOrdersProvider = FutureProvider.autoDispose<List<order_model.Order>>((ref) async {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) return [];

  try {
    final snapshot = await FirebaseFirestore.instance
        .collection('orders')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .get();

    return snapshot.docs
        .map((doc) => order_model.Order.fromJson({...doc.data(), 'id': doc.id}))
        .toList();
  } catch (e) {
    appLogger.e('Error fetching user orders', error: e);
    return [];
  }
});

/// Stream of merchant's orders
final merchantOrdersStreamProvider = StreamProvider.autoDispose<List<order_model.Order>>((ref) async* {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    yield [];
    return;
  }

  try {
    yield* FirebaseFirestore.instance
        .collection('orders')
        .where('merchant_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => order_model.Order.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    });
  } catch (e) {
    appLogger.e('Error fetching merchant orders', error: e);
    yield [];
  }
});

/// Provider to fetch a single order by ID
final orderByIdProvider = FutureProvider.autoDispose.family<order_model.Order?, String>((ref, orderId) async {
  try {
    final doc = await FirebaseFirestore.instance
        .collection('orders')
        .doc(orderId)
        .get();
    
    if (!doc.exists) return null;
    
    return order_model.Order.fromJson({...doc.data()!, 'id': doc.id});
  } catch (e) {
    appLogger.e('Error fetching order by ID', error: e);
    return null;
  }
});

class OrderPaymentNotifier extends AsyncNotifier<order_model.Order?> {
  @override
  Future<order_model.Order?> build() async {
    return null;
  }

  Future<order_model.Order> placeOrderAndPay(PlaceOrderPayload payload) async {
    state = const AsyncValue.loading();
    final orderRepo = ref.read(orderRepositoryProvider);

    try {
      // Create order
      final order = await orderRepo.createOrder(
        userId: payload.userId,
        merchantId: payload.merchantId,
        productId: payload.productId,
        quantity: payload.quantity,
        unitPrice: payload.unitPrice,
        totalAmount: payload.totalAmount,
        deliveryFee: payload.deliveryFee,
        customerNotes: payload.customerNotes,
        shippingAddressId: payload.shippingAddressId,
        couponId: payload.couponId,
        discountAmount: payload.discountAmount,
      );

      // Mark order as paid
      final paidOrder = await orderRepo.updateOrderStatus(order.id, order_model.OrderStatus.paid);

      // Send notifications
      try {
        final notificationHelper = ref.read(notificationHelperProvider);
        // TODO: Implement order placed notification
      } catch (e) {
        appLogger.e('Failed to send order notifications', error: e);
        // Don't fail the order if notifications fail
      }

      ref.invalidate(currentUserOrdersProvider);
      ref.invalidate(currentUserOrdersStreamProvider);
      state = AsyncData(paidOrder);
      return paidOrder;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  Future<order_model.Order> retryExistingOrderPayment(order_model.Order order) async {
    state = const AsyncValue.loading();
    final orderRepo = ref.read(orderRepositoryProvider);

    try {
      // Retry marking order as paid
      final paidOrder = await orderRepo.updateOrderStatus(order.id, order_model.OrderStatus.paid);

      ref.invalidate(currentUserOrdersProvider);
      ref.invalidate(currentUserOrdersStreamProvider);
      state = AsyncData(paidOrder);
      return paidOrder;
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Mark order as delivered and release funds
  Future<void> markOrderDelivered(order_model.Order order) async {
    final orderRepo = ref.read(orderRepositoryProvider);

    try {
      appLogger.i('Marking order as delivered: ${order.id}');

      await orderRepo.updateOrderStatus(order.id, order_model.OrderStatus.delivered);

      // Send delivery notification
      try {
        // TODO: Implement order delivered notification
      } catch (e) {
        appLogger.e('Failed to send delivery notification', error: e);
      }

      ref.invalidate(currentUserOrdersProvider);
      ref.invalidate(currentUserOrdersStreamProvider);
      appLogger.i('Order marked as delivered: ${order.id}');
    } catch (e, stack) {
      appLogger.e('Failed to mark order as delivered', error: e, stackTrace: stack);
      rethrow;
    }
  }

  /// Cancel an order
  Future<void> cancelOrder(order_model.Order order, String reason) async {
    final orderRepo = ref.read(orderRepositoryProvider);

    try {
      appLogger.i('Cancelling order: ${order.id}');

      await orderRepo.updateOrderStatus(order.id, order_model.OrderStatus.cancelled);

      // Send cancellation notification
      try {
        // TODO: Implement order cancelled notification
      } catch (e) {
        appLogger.e('Failed to send cancellation notification', error: e);
      }

      ref.invalidate(currentUserOrdersProvider);
      ref.invalidate(currentUserOrdersStreamProvider);
      appLogger.i('Order cancelled: ${order.id}');
    } catch (e, stack) {
      appLogger.e('Failed to cancel order', error: e, stackTrace: stack);
      rethrow;
    }
  }
}

final orderPaymentNotifierProvider = AsyncNotifierProvider<OrderPaymentNotifier, order_model.Order?>(() {
  return OrderPaymentNotifier();
});

// Models
class PlaceOrderPayload {
  final String userId;
  final String merchantId;
  final String productId;
  final int quantity;
  final double unitPrice;
  final double totalAmount;
  final double deliveryFee;
  final String customerNotes;
  final String shippingAddressId;
  final String? couponId;
  final double discountAmount;

  PlaceOrderPayload({
    required this.userId,
    required this.merchantId,
    required this.productId,
    required this.quantity,
    required this.unitPrice,
    required this.totalAmount,
    required this.deliveryFee,
    required this.customerNotes,
    required this.shippingAddressId,
    this.couponId,
    required this.discountAmount,
  });
}

// Helper for getting current user ID
final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(currentUserProvider)?.uid;
});
