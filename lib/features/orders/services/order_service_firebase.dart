import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';

class OrderService {
  final FirebaseFirestore _firestore;
  final FirebaseAuth _auth;

  OrderService({
    FirebaseFirestore? firestore,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _auth = auth ?? FirebaseAuth.instance;

  // Fetch user's orders
  Future<List<Map<String, dynamic>>> fetchUserOrders({
    int limit = 50,
    int offset = 0,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    
    appLogger.i('Fetching orders for user: ${user.uid}');
    final snapshot = await _firestore
        .collection(FirebaseConstants.ordersCollection)
        .where(FirebaseConstants.fieldUserId, isEqualTo: user.uid)
        .orderBy(FirebaseConstants.fieldCreatedAt, descending: true)
        .limit(limit)
        .get();
    
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  // Fetch order by ID
  Future<Map<String, dynamic>> fetchOrderById(String orderId) async {
    appLogger.i('Fetching order: $orderId');
    final doc = await _firestore
        .collection(FirebaseConstants.ordersCollection)
        .doc(orderId)
        .get();
    
    if (!doc.exists) throw Exception('Order not found');
    final data = doc.data();
    if (data == null) throw Exception('Order document exists but has no data');
    return data;
  }

  // Create order
  Future<String> createOrder({
    required String merchantId,
    required List<Map<String, dynamic>> items,
    required double totalAmount,
    required Map<String, dynamic> shippingAddress,
    required String paymentMethod,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('User not authenticated');
    
    appLogger.i('Creating order for user: ${user.uid}');
    
    final orderNumber = 'ORD-${DateTime.now().millisecondsSinceEpoch}';
    final data = <String, dynamic>{
      'user_id': user.uid,
      'merchant_id': merchantId,
      'order_number': orderNumber,
      'status': FirebaseConstants.orderStatusPending,
      'items': items,
      'total_amount': totalAmount,
      'shipping_address': shippingAddress,
      'payment_method': paymentMethod,
      'tracking_number': null,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    
    final doc = await _firestore
        .collection(FirebaseConstants.ordersCollection)
        .add(data);
    
    appLogger.i('Order created: ${doc.id}');
    return doc.id;
  }

  // Update order status
  Future<void> updateOrderStatus(String orderId, String status) async {
    appLogger.i('Updating order $orderId status to: $status');
    await _firestore
        .collection(FirebaseConstants.ordersCollection)
        .doc(orderId)
        .update({
          'status': status,
          'updated_at': FieldValue.serverTimestamp(),
        });
  }

  // Listen to order changes
  Stream<Map<String, dynamic>?> listenToOrder(String orderId) {
    appLogger.i('Listening to order: $orderId');
    return _firestore
        .collection(FirebaseConstants.ordersCollection)
        .doc(orderId)
        .snapshots()
        .map((doc) => doc.exists ? doc.data() : null);
  }

  // Stream user orders
  Stream<List<Map<String, dynamic>>> streamUserOrders() {
    final user = _auth.currentUser;
    if (user == null) return Stream.value([]);
    
    return _firestore
        .collection(FirebaseConstants.ordersCollection)
        .where(FirebaseConstants.fieldUserId, isEqualTo: user.uid)
        .orderBy(FirebaseConstants.fieldCreatedAt, descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}
