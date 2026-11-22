import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/order.dart' as order_model;

class OrderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  OrderService();

  Future<List<order_model.Order>> fetchOrders({
    String? userId,
    String? merchantId,
    order_model.OrderStatus? status,
    int limit = 50,
    int offset = 0,
  }) async {
    appLogger.i('Fetching orders');
    try {
      Query query = _firestore.collection('orders');
      
      if (userId != null) {
        query = query.where('user_id', isEqualTo: userId);
      }
      if (merchantId != null) {
        query = query.where('merchant_id', isEqualTo: merchantId);
      }
      if (status != null) {
        query = query.where('status', isEqualTo: status.toJson());
      }
      
      query = query
          .orderBy('created_at', descending: true)
          .limit(limit);

      final snapshot = await query.get();
      final orders = snapshot.docs
          .map((doc) => order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id}))
          .toList();
      appLogger.i('Fetched ${orders.length} orders');
      return orders;
    } catch (e) {
      appLogger.e('Error fetching orders', error: e);
      rethrow;
    }
  }

  Future<order_model.Order> fetchOrderById(String id) async {
    appLogger.i('Fetching order by id: $id');
    try {
      final doc = await _firestore.collection('orders').doc(id).get();
      if (!doc.exists) {
        throw Exception('Order not found');
      }
      return order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error fetching order', error: e);
      rethrow;
    }
  }

  Future<order_model.Order> createOrder({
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
    appLogger.i('Creating order');
    try {
      final orderData = {
        'user_id': userId,
        'merchant_id': merchantId,
        'product_id': productId,
        'quantity': quantity,
        'unit_price': unitPrice,
        'total_amount': totalAmount,
        'delivery_fee': deliveryFee,
        'customer_notes': customerNotes,
        'shipping_address_id': shippingAddressId,
        'coupon_id': couponId,
        'discount_amount': discountAmount,
        'status': 'pending',
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('orders').add(orderData);
      final doc = await docRef.get();
      return order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error creating order', error: e);
      rethrow;
    }
  }

  Future<order_model.Order> updateOrderStatus(String orderId, order_model.OrderStatus status) async {
    appLogger.i('Updating order status to ${status.toJson()} for order: $orderId');
    try {
      final updates = <String, dynamic>{
        'status': status.toJson(),
        'updated_at': FieldValue.serverTimestamp(),
      };
      
      switch (status) {
        case order_model.OrderStatus.paid:
          updates['paid_at'] = FieldValue.serverTimestamp();
          break;
        case order_model.OrderStatus.accepted:
          updates['accepted_at'] = FieldValue.serverTimestamp();
          break;
        case order_model.OrderStatus.preparing:
          break;
        case order_model.OrderStatus.shipped:
          updates['shipped_at'] = FieldValue.serverTimestamp();
          break;
        case order_model.OrderStatus.delivered:
          updates['delivered_at'] = FieldValue.serverTimestamp();
          break;
        case order_model.OrderStatus.completed:
          updates['completed_at'] = FieldValue.serverTimestamp();
          break;
        case order_model.OrderStatus.cancelled:
          updates['cancelled_at'] = FieldValue.serverTimestamp();
          break;
        case order_model.OrderStatus.refunded:
          updates['refunded_at'] = FieldValue.serverTimestamp();
          break;
        default:
          break;
      }
      
      await _firestore.collection('orders').doc(orderId).update(updates);
      final doc = await _firestore.collection('orders').doc(orderId).get();
      return order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error updating order status', error: e);
      rethrow;
    }
  }

  Future<order_model.Order> cancelOrder({
    required String orderId,
    required String userId,
    required String cancellationReason,
  }) async {
    appLogger.i('Cancelling order: $orderId');
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'status': order_model.OrderStatus.cancelled.toJson(),
        'cancelled_at': FieldValue.serverTimestamp(),
        'cancelled_by': userId,
        'cancellation_reason': cancellationReason,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      final doc = await _firestore.collection('orders').doc(orderId).get();
      return order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error cancelling order', error: e);
      rethrow;
    }
  }

  Future<order_model.Order> setOrderTracking(String orderId, String trackingNumber) async {
    appLogger.i('Setting tracking for order: $orderId');
    try {
      await _firestore.collection('orders').doc(orderId).update({
        'tracking_number': trackingNumber,
        'status': order_model.OrderStatus.shipped.toJson(),
        'shipped_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      final doc = await _firestore.collection('orders').doc(orderId).get();
      return order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error setting tracking', error: e);
      rethrow;
    }
  }

  Future<order_model.Order> markAsShipped(
    String orderId, {
    String? trackingNumber,
    required DateTime estimatedDeliveryDate,
    required DateTime autoCompleteDate,
  }) async {
    appLogger.i('Marking order as shipped: $orderId');
    try {
      final updates = <String, dynamic>{
        'status': order_model.OrderStatus.shipped.toJson(),
        'shipped_at': FieldValue.serverTimestamp(),
        'estimated_delivery_date': Timestamp.fromDate(estimatedDeliveryDate),
        'auto_complete_date': Timestamp.fromDate(autoCompleteDate),
        'updated_at': FieldValue.serverTimestamp(),
      };
      
      if (trackingNumber != null && trackingNumber.isNotEmpty) {
        updates['tracking_number'] = trackingNumber;
      }
      
      await _firestore.collection('orders').doc(orderId).update(updates);
      
      final doc = await _firestore.collection('orders').doc(orderId).get();
      return order_model.Order.fromJson({...doc.data() as Map<String, dynamic>, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error marking order as shipped', error: e);
      rethrow;
    }
  }

  Future<List<Map<String, dynamic>>> openDispute({
    required String orderId,
    required String openedBy,
    required String reason,
  }) async {
    appLogger.i('Opening dispute for order: $orderId');
    try {
      final disputeData = {
        'order_id': orderId,
        'opened_by': openedBy,
        'reason': reason,
        'status': 'open',
        'created_at': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore.collection('disputes').add(disputeData);
      final doc = await docRef.get();

      await _firestore.collection('orders').doc(orderId).update({
        'status': order_model.OrderStatus.disputed.toJson(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      return [{...doc.data() as Map<String, dynamic>, 'id': doc.id}];
    } catch (e) {
      appLogger.e('Error opening dispute', error: e);
      rethrow;
    }
  }

  Stream<order_model.Order> watchOrderById(String orderId) {
    appLogger.i('Watching order: $orderId');
    return _firestore
        .collection('orders')
        .doc(orderId)
        .snapshots()
        .where((doc) => doc.exists)
        .map((doc) => order_model.Order.fromJson({...doc.data()!, 'id': doc.id}));
  }

  Stream<List<order_model.Order>> listenToUserOrders(String userId) {
    appLogger.i('Listening to user orders for user: $userId');
    return _firestore
        .collection('orders')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => order_model.Order.fromJson({...doc.data(), 'id': doc.id}))
              .toList();
          // Client-side filter
          return orders.where((order) => order.userId == userId).toList();
        });
  }

  Stream<List<order_model.Order>> listenToMerchantOrders(String merchantId) {
    appLogger.i('Listening to merchant orders for merchant: $merchantId');
    return _firestore
        .collection('orders')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
          final orders = snapshot.docs
              .map((doc) => order_model.Order.fromJson({...doc.data(), 'id': doc.id}))
              .toList();
          // Client-side filter
          return orders.where((order) => order.merchantId == merchantId).toList();
        });
  }
}
