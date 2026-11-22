import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/saved_address.dart';
import '../repositories/address_repository.dart';
import '../services/address_service.dart';

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final addressServiceProvider = Provider<AddressService>((ref) {
  return AddressService();
});

final addressRepositoryProvider = Provider<AddressRepository>((ref) {
  final service = ref.watch(addressServiceProvider);
  return AddressRepository(service);
});

final userAddressesProvider =
    StreamProvider.family<List<SavedAddress>, String>((ref, userId) {
  final repository = ref.watch(addressRepositoryProvider);
  return repository.watchUserAddresses(userId);
});

final userAddressesAsyncProvider =
    FutureProvider.family<List<SavedAddress>, String>((ref, userId) async {
  final repository = ref.watch(addressRepositoryProvider);
  return await repository.getUserAddresses(userId);
});

final addressByIdProvider =
    FutureProvider.family<SavedAddress?, (String userId, String addressId)>((ref, args) async {
  final repository = ref.watch(addressRepositoryProvider);
  try {
    return await repository.getAddressById(args.$1, args.$2);
  } catch (_) {
    return null;
  }
});

final currentUserAddressesProvider = StreamProvider<List<SavedAddress>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) {
    return Stream.value([]);
  }
  final repository = ref.watch(addressRepositoryProvider);
  return repository.watchUserAddresses(user.uid);
});

final currentUserAddressesAsyncProvider =
    FutureProvider<List<SavedAddress>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final repository = ref.watch(addressRepositoryProvider);
  return await repository.getUserAddresses(user.uid);
});

final currentDefaultAddressProvider = Provider<SavedAddress?>((ref) {
  final addressesAsync = ref.watch(currentUserAddressesProvider);
  final addresses = addressesAsync.valueOrNull ?? [];
  for (final address in addresses) {
    if (address.isDefault) {
      return address;
    }
  }
  return addresses.isNotEmpty ? addresses.first : null;
});
