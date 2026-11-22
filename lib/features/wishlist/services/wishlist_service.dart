import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../models/wishlist_item.dart';

class WishlistService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  WishlistService();

  Future<List<WishlistItem>> fetchWishlist(String userId) async {
    appLogger.i('Fetching wishlist for user: $userId');
    try {
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .orderBy('added_at', descending: true)
          .get();

      final items = snapshot.docs
          .map((doc) => WishlistItem.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      appLogger.i('Fetched ${items.length} wishlist items');
      return items;
    } catch (e) {
      appLogger.e('Error fetching wishlist', error: e);
      rethrow;
    }
  }

  Future<WishlistItem> addToWishlist(String userId, String productId) async {
    appLogger.i('Adding product $productId to wishlist for user: $userId');
    try {
      final docId = productId;
      final wishlistData = {
        'user_id': userId,
        'product_id': productId,
        'added_at': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(docId)
          .set(wishlistData, SetOptions(merge: true));

      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(docId)
          .get();

      final data = doc.data();
      if (data == null) {
        throw Exception('Failed to retrieve wishlist item after creation');
      }
      return WishlistItem.fromJson({...data, 'id': doc.id});
    } catch (e) {
      appLogger.e('Error adding to wishlist', error: e);
      rethrow;
    }
  }

  Future<void> removeFromWishlist(String userId, String productId) async {
    appLogger.i('Removing product $productId from wishlist');
    try {
      await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(productId)
          .delete();
    } catch (e) {
      appLogger.e('Error removing from wishlist', error: e);
      rethrow;
    }
  }

  Future<void> clearWishlist(String userId) async {
    appLogger.i('Clearing wishlist for user: $userId');
    try {
      final batch = _firestore.batch();
      final snapshot = await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .get();

      for (final doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      appLogger.e('Error clearing wishlist', error: e);
      rethrow;
    }
  }

  Future<bool> isInWishlist(String userId, String productId) async {
    appLogger.i('Checking wishlist status for product: $productId');
    try {
      final doc = await _firestore
          .collection('users')
          .doc(userId)
          .collection('wishlist')
          .doc(productId)
          .get();
      return doc.exists;
    } catch (e) {
      appLogger.e('Error checking wishlist status', error: e);
      return false;
    }
  }

  Stream<List<WishlistItem>> listenToWishlist(String userId) {
    appLogger.i('Listening to wishlist for user: $userId');
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('wishlist')
        .orderBy('added_at', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => WishlistItem.fromJson({...doc.data(), 'id': doc.id}))
            .toList());
  }
}
