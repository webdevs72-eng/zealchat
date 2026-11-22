
import '../models/product_review.dart';
import '../services/review_service.dart';

class ReviewRepository {
  final ReviewService _reviewService;

  ReviewRepository(this._reviewService);

  Future<List<ProductReview>> getProductReviews(String productId,
      {int limit = 20, int offset = 0}) async {
    return await _reviewService.fetchProductReviews(productId,
        limit: limit, offset: offset);
  }

  Future<ProductReview?> getUserReviewForOrder(
      String userId, String orderId) async {
    return await _reviewService.fetchUserReviewForOrder(userId, orderId);
  }

  Future<ProductReview> createReview(String productId, Map<String, dynamic> data) async {
    return await _reviewService.createReview(productId, data);
  }

  Future<List<ProductReview>> getUserReviews(String userId,
      {int limit = 20}) async {
    return await _reviewService.fetchUserReviews(userId, limit: limit);
  }

  Future<Map<String, dynamic>> getProductRatingSummary(String productId) async {
    return await _reviewService.fetchProductRatingSummary(productId);
  }

  Stream<List<ProductReview>> watchProductReviews(String productId) {
    return _reviewService.listenToProductReviews(productId);
  }
}
