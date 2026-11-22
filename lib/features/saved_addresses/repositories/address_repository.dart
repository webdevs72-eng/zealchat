import '../models/saved_address.dart';
import '../services/address_service.dart';

class AddressRepository {
  final AddressService _addressService;

  AddressRepository(this._addressService);

  Future<List<SavedAddress>> getUserAddresses(String userId) async {
    return await _addressService.fetchAddresses(userId);
  }

  Future<SavedAddress> getAddressById(String userId, String id) async {
    return await _addressService.getById(userId, id);
  }

  Future<SavedAddress> createAddress(String userId, Map<String, dynamic> data) async {
    return await _addressService.createAddress(userId, data);
  }

  Future<SavedAddress> updateAddress(
      String userId, String id, Map<String, dynamic> data) async {
    return await _addressService.updateAddress(userId, id, data);
  }

  Future<void> deleteAddress(String userId, String id) async {
    await _addressService.deleteAddress(userId, id);
  }

  Future<SavedAddress> setDefaultAddress(
      String userId, String addressId) async {
    return await _addressService.setDefaultAddress(userId, addressId);
  }

  Stream<List<SavedAddress>> watchUserAddresses(String userId) {
    return _addressService.listenToAddresses(userId);
  }
}
