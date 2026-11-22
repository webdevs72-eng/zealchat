
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../merchants/services/review_service.dart' as merchant_review;
import '../../notifications/providers/notification_providers.dart';
import '../../products/providers/product_providers.dart';
import '../models/product_review.dart';
import '../repositories/review_repository.dart';
import '../services/review_service.dart';

typedef MerchantReviewService = merchant_review.ReviewService;

final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

final reviewServiceProvider = Provider<ReviewService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return ReviewService(firestore);
});

final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  final service = ref.watch(reviewServiceProvider);
  return ReviewRepository(service);
});

final productReviewsProvider =
    StreamProvider.family<List<ProductReview>, String>((ref, productId) {
  final repository = ref.watch(reviewRepositoryProvider);
  return repository.watchProductReviews(productId);
});

final productReviewsAsyncProvider =
    FutureProvider.family<List<ProductReview>, String>((ref, productId) async {
  final repository = ref.watch(reviewRepositoryProvider);
  return await repository.getProductReviews(productId);
});

final productRatingSummaryProvider =
    FutureProvider.family<Map<String, dynamic>, String>((ref, productId) async {
  final repository = ref.watch(reviewRepositoryProvider);
  return await repository.getProductRatingSummary(productId);
});

final userReviewForOrderProvider =
    FutureProvider.family<ProductReview?, (String userId, String orderId)>(
        (ref, args) async {
  final repository = ref.watch(reviewRepositoryProvider);
  return await repository.getUserReviewForOrder(args.$1, args.$2);
});

final currentUserReviewsProvider =
    FutureProvider<List<ProductReview>>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return [];
  final repository = ref.watch(reviewRepositoryProvider);
  return await repository.getUserReviews(user.uid);
});

class CreateReviewNotifier extends AsyncNotifier<ProductReview?> {
  @override
  Future<ProductReview?> build() async => null;

  Future<ProductReview> submit({
    required String productId,
    required String orderId,
    required String userId,
    required int rating,
    String? title,
    String? comment,
    List<String> images = const [],
    String? merchantId, // needed for notification
  }) async {
    state = const AsyncValue.loading();
    final result = await AsyncValue.guard(() async {
      final repository = ref.read(reviewRepositoryProvider);
      final now = DateTime.now().toIso8601String();
      final review = await repository.createReview(productId, {
        'product_id': productId,
        'order_id': orderId,
        'user_id': userId,
        'rating': rating,
        'title': title,
        'comment': comment,
        'images': images,
        'is_verified': true,
        'created_at': now,
        'updated_at': now,
      });
      ref.invalidate(productReviewsProvider(productId));
      ref.invalidate(productReviewsAsyncProvider(productId));
      ref.invalidate(productRatingSummaryProvider(productId));
      ref.invalidate(currentUserReviewsProvider);

      // Send notification to merchant if merchantId provided
      if (merchantId != null) {
        try {
          final notificationHelper = ref.read(notificationHelperProvider);
          final productAsync = await ref.read(productByIdProvider(productId).future);
          await notificationHelper.notifyProductReviewReceived(
            merchantId: merchantId,
            customerId: userId,
            productName: productAsync.name,
            rating: rating,
            comment: comment,
          );
        } catch (_) {
          // Never fail the review submission due to notification errors
        }
      }

      return review;
    });
    state = result;
    if (result.hasError) throw result.error!;
    return result.value!;
  }
}

final createReviewProvider =
    AsyncNotifierProvider<CreateReviewNotifier, ProductReview?>(
        CreateReviewNotifier.new);

// ── Store Review Providers ─────────────────────────────────────────────

final merchantReviewServiceProvider = Provider<MerchantReviewService>((ref) {
  return MerchantReviewService();
});

final storeReviewRepositoryProvider = Provider<StoreReviewRepository>((ref) {
  final service = ref.watch(merchantReviewServiceProvider);
  return StoreReviewRepository(service);
});

final userStoreReviewProvider =
    FutureProvider.family<dynamic, (String userId, String merchantId)>(
        (ref, args) async {
  final repository = ref.watch(storeReviewRepositoryProvider);
  try {
    return await repository.getUserStoreReview(args.$1, args.$2);
  } catch (_) {
    return null;
  }
});

final merchantStoreReviewsProvider =
    FutureProvider.family<List<dynamic>, String>((ref, merchantId) async {
  final repository = ref.watch(storeReviewRepositoryProvider);
  return await repository.getMerchantStoreReviews(merchantId);
});

class StoreReviewRepository {
  final MerchantReviewService service;

  StoreReviewRepository(this.service);

  Future<dynamic> getUserStoreReview(String userId, String merchantId) async {
    return await service.getUserReviewForMerchant(userId, merchantId);
  }

  Future<List<dynamic>> getMerchantStoreReviews(String merchantId) async {
    return await service.fetchMerchantReviews(merchantId);
  }

  Future<void> submitStoreReview({
    required String merchantId,
    required String userId,
    required int rating,
    String? review,
    String? orderId,
  }) async {
    await service.createReview(
      userId: userId,
      merchantId: merchantId,
      orderId: orderId ?? 'direct-review',
      rating: rating,
      comment: review,
    );
  }
}
