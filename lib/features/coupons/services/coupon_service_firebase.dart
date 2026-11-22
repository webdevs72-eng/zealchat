import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';

class CouponService {
  final FirebaseFirestore _firestore;

  CouponService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  // Get all active coupons
  Future<List<Map<String, dynamic>>> getActiveCoupons() async {
    appLogger.i('Fetching active coupons');
    
    final snapshot = await _firestore
        .collection(FirebaseConstants.couponsCollection)
        .where(FirebaseConstants.fieldIsActive, isEqualTo: true)
        .where('expiry_date', isGreaterThan: Timestamp.now())
        .orderBy('expiry_date', descending: true)
        .get();
    
    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  // Validate coupon code
  Future<Map<String, dynamic>?> validateCoupon(String code) async {
    appLogger.i('Validating coupon code: $code');
    
    final snapshot = await _firestore
        .collection(FirebaseConstants.couponsCollection)
        .where('code', isEqualTo: code)
        .where(FirebaseConstants.fieldIsActive, isEqualTo: true)
        .where('expiry_date', isGreaterThan: Timestamp.now())
        .limit(1)
        .get();
    
    if (snapshot.docs.isEmpty) {
      appLogger.i('Coupon not found or expired: $code');
      return null;
    }
    
    return snapshot.docs.first.data();
  }

  // Get coupon by ID
  Future<Map<String, dynamic>> getCouponById(String couponId) async {
    appLogger.i('Fetching coupon: $couponId');
    
    final doc = await _firestore
        .collection(FirebaseConstants.couponsCollection)
        .doc(couponId)
        .get();
    
    if (!doc.exists) throw Exception('Coupon not found');
    final data = doc.data();
    if (data == null) throw Exception('Coupon document exists but has no data');
    return data;
  }

  // Create coupon (admin only)
  Future<String> createCoupon({
    required String code,
    required double discountPercentage,
    double? discountAmount,
    required int maxUses,
    required DateTime expiryDate,
    List<String> applicableCategories = const [],
    double minOrderValue = 0.0,
  }) async {
    appLogger.i('Creating coupon: $code');
    
    final data = <String, dynamic>{
      'code': code,
      'discount_percentage': discountPercentage,
      'discount_amount': discountAmount,
      'max_uses': maxUses,
      'current_uses': 0,
      'expiry_date': Timestamp.fromDate(expiryDate),
      'applicable_categories': applicableCategories,
      'minimum_order_value': minOrderValue,
      'is_active': true,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
    };
    
    final doc = await _firestore
        .collection(FirebaseConstants.couponsCollection)
        .add(data);
    
    appLogger.i('Coupon created: ${doc.id}');
    return doc.id;
  }

  // Update coupon (admin only)
  Future<void> updateCoupon(
    String couponId, {
    bool? isActive,
    int? maxUses,
    DateTime? expiryDate,
  }) async {
    appLogger.i('Updating coupon: $couponId');
    
    final data = <String, dynamic>{
      'updated_at': FieldValue.serverTimestamp(),
    };
    
    if (isActive != null) data['is_active'] = isActive;
    if (maxUses != null) data['max_uses'] = maxUses;
    if (expiryDate != null) data['expiry_date'] = Timestamp.fromDate(expiryDate);
    
    await _firestore
        .collection(FirebaseConstants.couponsCollection)
        .doc(couponId)
        .update(data);
  }

  // Increment coupon usage
  Future<void> incrementCouponUsage(String couponId) async {
    appLogger.i('Incrementing usage for coupon: $couponId');
    
    await _firestore.runTransaction((transaction) async {
      final couponRef = _firestore
          .collection(FirebaseConstants.couponsCollection)
          .doc(couponId);
      
      final couponDoc = await transaction.get(couponRef);
      final currentUses = (couponDoc.data()?['current_uses'] as int?) ?? 0;
      
      transaction.update(couponRef, {
        'current_uses': currentUses + 1,
      });
    });
  }

  // Delete coupon (admin only)
  Future<void> deleteCoupon(String couponId) async {
    appLogger.i('Deleting coupon: $couponId');
    await _firestore
        .collection(FirebaseConstants.couponsCollection)
        .doc(couponId)
        .delete();
  }

  // Stream active coupons
  Stream<List<Map<String, dynamic>>> streamActiveCoupons() {
    appLogger.i('Streaming active coupons');
    return _firestore
        .collection(FirebaseConstants.couponsCollection)
        .where(FirebaseConstants.fieldIsActive, isEqualTo: true)
        .where('expiry_date', isGreaterThan: Timestamp.now())
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}
