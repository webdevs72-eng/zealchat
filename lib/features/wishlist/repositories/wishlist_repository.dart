
import '../models/wishlist_item.dart';
import '../services/wishlist_service.dart';

class WishlistRepository {
  final WishlistService _wishlistService;

  WishlistRepository(this._wishlistService);

  Future<List<WishlistItem>> getWishlist(String userId) async {
    return await _wishlistService.fetchWishlist(userId);
  }

  Future<WishlistItem> addItem(String userId, String productId) async {
    return await _wishlistService.addToWishlist(userId, productId);
  }

  Future<void> removeItem(String userId, String productId) async {
    await _wishlistService.removeFromWishlist(userId, productId);
  }

  Future<void> clearAll(String userId) async {
    await _wishlistService.clearWishlist(userId);
  }

  Future<bool> checkInWishlist(String userId, String productId) async {
    return await _wishlistService.isInWishlist(userId, productId);
  }

  Stream<List<WishlistItem>> watchWishlist(String userId) {
    return _wishlistService.listenToWishlist(userId);
  }
}
