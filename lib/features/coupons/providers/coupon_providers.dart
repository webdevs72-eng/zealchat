
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/coupon.dart';
import '../repositories/coupon_repository.dart';
import '../services/coupon_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final couponServiceProvider = Provider<CouponService>((ref) {
  return CouponService();
});

final couponRepositoryProvider = Provider<CouponRepository>((ref) {
  final service = ref.watch(couponServiceProvider);
  return CouponRepository(service);
});

final activeCouponsProvider = FutureProvider<List<Coupon>>((ref) async {
  final repository = ref.watch(couponRepositoryProvider);
  return await repository.getActiveCoupons();
});

final couponByCodeProvider =
    FutureProvider.family<Coupon?, String>((ref, code) async {
  final repository = ref.watch(couponRepositoryProvider);
  return await repository.getCouponByCode(code);
});

typedef ValidateCouponArgs = ({String code, double subtotal});

final validateCouponForOrderFamily =
    FutureProvider.family<Coupon, ValidateCouponArgs>((ref, args) async {
  final repository = ref.watch(couponRepositoryProvider);
  return await repository.validateCouponByCode(
    args.code,
    subtotal: args.subtotal,
  );
});
