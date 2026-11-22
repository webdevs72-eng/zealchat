import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/merchant.dart';
import '../repositories/merchant_repository.dart';
import '../services/merchant_service.dart';

// Firebase providers
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final firebaseAuthProvider = Provider<FirebaseAuth>((ref) {
  return FirebaseAuth.instance;
});

final merchantServiceProvider = Provider<MerchantService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  final auth = ref.watch(firebaseAuthProvider);
  return MerchantService(
    firestore: firestore,
    auth: auth,
  );
});

final merchantRepositoryProvider = Provider<MerchantRepository>((ref) {
  final service = ref.watch(merchantServiceProvider);
  return MerchantRepository(service);
});

final featuredMerchantsProvider = FutureProvider<List<Merchant>>((ref) {
  final repository = ref.watch(merchantRepositoryProvider);
  return repository.getFeaturedMerchants();
});

final approvedMerchantsProvider = FutureProvider<List<Merchant>>((ref) async {
  final repository = ref.watch(merchantRepositoryProvider);
  return await repository.getApprovedMerchants();
});

final currentMerchantProvider = StreamProvider<Merchant?>((ref) {
  final repository = ref.watch(merchantRepositoryProvider);
  return repository.watchCurrentMerchant();
});

final merchantByIdProvider = FutureProvider.family<Merchant, String>((ref, id) async {
  final repository = ref.watch(merchantRepositoryProvider);
  return await repository.getMerchantById(id);
});
