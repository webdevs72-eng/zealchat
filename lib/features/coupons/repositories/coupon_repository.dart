import 'package:firebase_auth/firebase_auth.dart';
import '../../../../core/utils/logger.dart';
import '../models/coupon.dart';
import '../services/coupon_service.dart';

class CouponRepository {
  final CouponService _couponService;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CouponRepository(this._couponService);

  Future<Coupon> validateCouponByCode(
    String code, {
    double? subtotal,
  }) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }
      return await _couponService.validateCoupon(
        code,
        userId: userId,
        subtotal: subtotal ?? 0,
      );
    } catch (e) {
      appLogger.e('Validate coupon failed', error: e);
      rethrow;
    }
  }

  Future<Coupon?> getCouponByCode(String code) async {
    try {
      return await _couponService.fetchCouponByCode(code);
    } catch (e) {
      appLogger.e('Fetch coupon by code failed', error: e);
      return null;
    }
  }

  Future<List<Coupon>> getActiveCoupons() async {
    try {
      return await _couponService.fetchAllActive();
    } catch (e) {
      appLogger.e('Fetch active coupons failed', error: e);
      return [];
    }
  }

  Future<List<Coupon>> getMerchantCoupons(String merchantId) async {
    try {
      return await _couponService.fetchByMerchant(merchantId);
    } catch (e) {
      appLogger.e('Fetch merchant coupons failed', error: e);
      return [];
    }
  }
}
