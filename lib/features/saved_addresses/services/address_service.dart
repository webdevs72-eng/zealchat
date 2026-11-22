import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/saved_address.dart';

class AddressService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  AddressService();

  Future<List<SavedAddress>> fetchAddresses(String userId) async {
    appLogger.i('Fetching addresses for user: $userId');
    try {
      // Query without composite index - order by created_at only
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .orderBy('created_at', descending: true)
          .get();

      final addresses = snapshot.docs
          .map((doc) => SavedAddress.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      
      // Sort in memory by is_default first, then created_at
      // This avoids the need for a composite Firestore index
      addresses.sort((a, b) {
        // Default addresses come first
        if (a.isDefault && !b.isDefault) return -1;
        if (!a.isDefault && b.isDefault) return 1;
        // Then sort by creation date (already in order from query, but ensure consistency)
        return b.createdAt.compareTo(a.createdAt);
      });
      
      appLogger.i('Fetched ${addresses.length} addresses');
      return addresses;
    } catch (e) {
      appLogger.e('Error fetching addresses', error: e);
      print('[ADDRESS_SERVICE] ERROR FETCHING ADDRESSES: $e');
      print('[ADDRESS_SERVICE] Full Exception: ${e.toString()}');
      rethrow;
    }
  }

  Future<SavedAddress> getById(String userId, String id) async {
    appLogger.i('Fetching address by id: $id');
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .doc(id)
          .get();

      if (!doc.exists) {
        throw Exception('Address not found');
      }

      final data = doc.data();
      if (data == null) {
        throw Exception('Address document exists but has no data');
      }
      return SavedAddress.fromJson({...data, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error fetching address', error: e);
      rethrow;
    }
  }

  Future<SavedAddress> createAddress(
      String userId, Map<String, dynamic> addressInput) async {
    appLogger.i('Creating address');
    try {
      final addressData = {
        ...addressInput,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      };

      final docRef = await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .add(addressData);

      final doc = await docRef.get();
      final data = doc.data();
      if (data == null) {
        throw Exception('Failed to retrieve address after creation');
      }
      return SavedAddress.fromJson({...data, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error creating address', error: e);
      rethrow;
    }
  }

  Future<SavedAddress> updateAddress(
      String userId, String id, Map<String, dynamic> updateData) async {
    appLogger.i('Updating address: $id');
    try {
      final updates = Map<String, dynamic>.from(updateData);
      updates['updated_at'] = FieldValue.serverTimestamp();

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .doc(id)
          .update(updates);

      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .doc(id)
          .get();

      final data = doc.data();
      if (data == null) {
        throw Exception('Failed to retrieve address after update');
      }
      return SavedAddress.fromJson({...data, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error updating address', error: e);
      rethrow;
    }
  }

  Future<void> deleteAddress(String userId, String id) async {
    appLogger.i('Deleting address: $id');
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .doc(id)
          .delete();
    } catch (e) {
      appLogger.e('Error deleting address', error: e);
      rethrow;
    }
  }

  Future<SavedAddress> setDefaultAddress(
      String userId, String addressId) async {
    appLogger.i('Setting default address: $addressId for user: $userId');
    try {
      final batch = _firestore.batch();

      // Remove default from all addresses
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .where('is_default', isEqualTo: true)
          .get();

      for (final doc in snapshot.docs) {
        batch.update(doc.reference, {
          'is_default': false,
          'updated_at': FieldValue.serverTimestamp(),
        });
      }

      // Set new default
      final targetRef = _firestore
          .collection('users')
          .doc(userId)
          .collection('addresses')
          .doc(addressId);

      batch.update(targetRef, {
        'is_default': true,
        'updated_at': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      final doc = await targetRef.get();
      final data = doc.data();
      if (data == null) {
        throw Exception('Failed to retrieve address after setting default');
      }
      return SavedAddress.fromJson({...data, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error setting default address', error: e);
      rethrow;
    }
  }

  Stream<List<SavedAddress>> listenToAddresses(String userId) {
    appLogger.i('Listening to addresses for user: $userId');
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) {
          final addresses = snapshot.docs
              .map((doc) => SavedAddress.fromJson({...doc.data(), 'id': doc.id}))
              .toList();
          
          // Sort in memory by is_default first, then created_at
          // This avoids the need for a composite Firestore index
          addresses.sort((a, b) {
            // Default addresses come first
            if (a.isDefault && !b.isDefault) return -1;
            if (!a.isDefault && b.isDefault) return 1;
            // Then sort by creation date (already in order from query)
            return b.createdAt.compareTo(a.createdAt);
          });
          
          return addresses;
        });
  }
}
