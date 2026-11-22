import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/coupon.dart';

class CouponService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CouponService();

  Future<Coupon> fetchCouponByCode(String code) async {
    appLogger.i('Fetching coupon by code: $code');
    try {
      final snapshot = await _firestore
          .collection('coupons')
          .where('code', isEqualTo: code.toUpperCase())
          .limit(1)
          .get();
      
      if (snapshot.docs.isEmpty) {
        throw Exception('Coupon not found');
      }
      
      final doc = snapshot.docs.first;
      return Coupon.fromJson({...doc.data(), 'id': doc.id});
    } catch (e) {
      appLogger.e('Error fetching coupon', error: e);
      rethrow;
    }
  }

  Future<Coupon> validateCoupon(
    String code, {
    required String userId,
    double subtotal = 0,
  }) async {
    appLogger.i('Validating coupon: $code for user: $userId');
    Coupon coupon;
    try {
      coupon = await fetchCouponByCode(code);
    } catch (_) {
      throw Exception('Coupon not found');
    }

    if (!coupon.isActive) {
      throw Exception('Coupon is inactive');
    }

    final now = DateTime.now();
    if (now.isBefore(coupon.validFrom) || now.isAfter(coupon.validUntil)) {
      throw Exception('Coupon expired');
    }

    if (coupon.usedCount >= coupon.usageLimit) {
      throw Exception('Coupon usage limit reached');
    }

    final userUsageSnapshot = await _firestore
        .collection('coupon_usages')
        .where('coupon_id', isEqualTo: coupon.id)
        .where('user_id', isEqualTo: userId)
        .get();
    
    if (userUsageSnapshot.docs.length >= coupon.usageLimitPerUser) {
      throw Exception('Coupon already used by user');
    }

    if (subtotal < coupon.minOrderAmount) {
      throw Exception(
          'Order below minimum ₦${coupon.minOrderAmount.toStringAsFixed(0)}');
    }

    return coupon;
  }

  Future<List<Coupon>> fetchAllActive() async {
    appLogger.i('Fetching all active coupons');
    try {
      final now = DateTime.now();
      final snapshot = await _firestore
          .collection('coupons')
          .where('is_active', isEqualTo: true)
          .where('valid_from', isLessThanOrEqualTo: now)
          .where('valid_until', isGreaterThanOrEqualTo: now)
          .orderBy('created_at', descending: true)
          .get();
      
      final coupons = snapshot.docs
          .map((doc) => Coupon.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      appLogger.i('Fetched ${coupons.length} active coupons');
      return coupons;
    } catch (e) {
      appLogger.e('Error fetching active coupons', error: e);
      rethrow;
    }
  }

  Future<List<Coupon>> fetchByMerchant(String merchantId) async {
    appLogger.i('Fetching coupons for merchant: $merchantId');
    try {
      final snapshot = await _firestore
          .collection('coupons')
          .where('merchant_id', isEqualTo: merchantId)
          .orderBy('created_at', descending: true)
          .get();
      
      final coupons = snapshot.docs
          .map((doc) => Coupon.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      appLogger.i('Fetched ${coupons.length} coupons for merchant');
      return coupons;
    } catch (e) {
      appLogger.e('Error fetching merchant coupons', error: e);
      rethrow;
    }
  }
}
