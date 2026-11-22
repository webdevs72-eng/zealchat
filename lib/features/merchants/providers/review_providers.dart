import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/review.dart';
import '../services/review_service.dart';

final reviewServiceProvider = Provider<ReviewService>((ref) {
  return ReviewService();
});

/// Fetch all reviews for a merchant
final merchantReviewsProvider = FutureProvider.family<List<Review>, String>((ref, merchantId) async {
  final service = ref.watch(reviewServiceProvider);
  return service.fetchMerchantReviews(merchantId);
});

/// Fetch average rating for a merchant
final merchantRatingProvider = FutureProvider.family<MerchantRating?, String>((ref, merchantId) async {
  final service = ref.watch(reviewServiceProvider);
  return service.getMerchantRating(merchantId);
});

/// Check if user can review a merchant
final canReviewProvider = FutureProvider.family<bool, (String, String)>((ref, params) async {
  final service = ref.watch(reviewServiceProvider);
  return service.canUserReviewMerchant(params.$1, params.$2);
});

/// Get user's existing review for a merchant
final userMerchantReviewProvider =
    FutureProvider.family<Review?, (String, String)>((ref, params) async {
  final service = ref.watch(reviewServiceProvider);
  return service.getUserReviewForMerchant(params.$1, params.$2);
});

/// Notifier for creating/updating reviews
class ReviewNotifier extends AsyncNotifier<Review?> {
  late ReviewService _service;

  @override
  Future<Review?> build() async {
    _service = ref.watch(reviewServiceProvider);
    return null;
  }

  Future<Review> createReview({
    required String userId,
    required String merchantId,
    required String orderId,
    required int rating,
    String? title,
    String? comment,
  }) async {
    final review = await _service.createReview(
      userId: userId,
      merchantId: merchantId,
      orderId: orderId,
      rating: rating,
      title: title,
      comment: comment,
    );
    
    // Invalidate merchant reviews and rating caches
    ref.invalidate(merchantReviewsProvider(merchantId));
    ref.invalidate(merchantRatingProvider(merchantId));
    
    return review;
  }

  Future<Review> updateReview(
    String reviewId,
    String merchantId, {
    int? rating,
    String? title,
    String? comment,
  }) async {
    final review = await _service.updateReview(
      reviewId,
      merchantId,
      rating: rating,
      title: title,
      comment: comment,
    );
    
    // Invalidate merchant reviews and rating caches
    ref.invalidate(merchantReviewsProvider(merchantId));
    ref.invalidate(merchantRatingProvider(merchantId));
    
    return review;
  }

  Future<void> deleteReview(String reviewId, String merchantId) async {
    await _service.deleteReview(reviewId, merchantId);
    
    // Invalidate merchant reviews and rating caches
    ref.invalidate(merchantReviewsProvider(merchantId));
    ref.invalidate(merchantRatingProvider(merchantId));
  }
}

final reviewNotifierProvider =
    AsyncNotifierProvider<ReviewNotifier, Review?>(ReviewNotifier.new);
