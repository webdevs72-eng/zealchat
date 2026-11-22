import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../models/review.dart';
import '../providers/review_providers.dart';
import 'review_dialog.dart';

class ReviewsSection extends ConsumerWidget {
  final String merchantId;
  final String userId;
  final bool isDark;
  final String? completedOrderId;

  const ReviewsSection({
    required this.merchantId,
    required this.userId,
    required this.isDark,
    this.completedOrderId,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ratingAsync = ref.watch(merchantRatingProvider(merchantId));
    final reviewsAsync = ref.watch(merchantReviewsProvider(merchantId));
    final canReviewAsync = ref.watch(canReviewProvider((userId, merchantId)));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Rating Summary
        ratingAsync.when(
          loading: () => const SizedBox.shrink(),
          error: (_, __) => const SizedBox.shrink(),
          data: (rating) {
            if (rating == null || rating.totalReviews == 0) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Reviews',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No reviews yet. Be the first to review!',
                      style: TextStyle(
                        color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }

            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Reviews',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFC107).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.star_rounded, size: 18, color: Color(0xFFFFC107)),
                            const SizedBox(width: 4),
                            Text(
                              '${rating.averageRating}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Color(0xFFFFC107),
                              ),
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '(${rating.totalReviews})',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Leave Review Button
                  canReviewAsync.when(
                    loading: () => const SizedBox.shrink(),
                    error: (_, __) => const SizedBox.shrink(),
                    data: (canReview) {
                      if (!canReview && completedOrderId == null) {
                        return Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '📝 Complete an order to leave a review',
                            style: TextStyle(fontSize: 13, color: Colors.blue),
                          ),
                        );
                      }

                      return SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: canReview || completedOrderId != null
                              ? () => _showReviewDialog(context, ref, completedOrderId ?? '')
                              : null,
                          icon: const Icon(Icons.edit_rounded),
                          label: const Text('Leave a Review'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        // Reviews List
        reviewsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => Text('Error loading reviews: $e'),
          data: (reviews) {
            if (reviews.isEmpty) {
              return const SizedBox.shrink();
            }

            return Column(
              children: reviews.map((review) {
                return _ReviewCard(review: review, isDark: isDark);
              }).toList(),
            );
          },
        ),
      ],
    );
  }

  void _showReviewDialog(BuildContext context, WidgetRef ref, String orderId) {
    showDialog(
      context: context,
      builder: (_) => LeaveReviewDialog(
        merchantId: merchantId,
        orderId: orderId.isEmpty ? 'order-${DateTime.now().millisecondsSinceEpoch}' : orderId,
        userId: userId,
        isDark: isDark,
        onSuccess: () {
          ref.invalidate(merchantReviewsProvider(merchantId));
          ref.invalidate(merchantRatingProvider(merchantId));
        },
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Review review;
  final bool isDark;

  const _ReviewCard({required this.review, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: isDark ? AppColors.cardDark : AppColors.cardLight,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header with name and rating
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        review.userName ?? 'Anonymous',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                        ),
                      ),
                      if (review.isVerifiedPurchase)
                        const Padding(
                          padding: EdgeInsets.only(top: 4),
                          child: Row(
                            children: [
                              Icon(Icons.verified_rounded, size: 14, color: Colors.green),
                              SizedBox(width: 4),
                              Text(
                                'Verified Purchase',
                                style: TextStyle(fontSize: 11, color: Colors.green),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  children: List.generate(5, (index) {
                    return Icon(
                      index < review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
                      color: index < review.rating ? Colors.amber : Colors.grey,
                      size: 16,
                    );
                  }),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Review title
            if (review.title != null && review.title!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  review.title!,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
              ),
            // Review comment
            if (review.comment != null && review.comment!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  review.comment!,
                  style: TextStyle(
                    fontSize: 13,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                  ),
                ),
              ),
            // Footer with date and helpful
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  DateFormat('MMM d, yyyy').format(review.createdAt),
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? AppColors.textSecondaryDark : AppColors.textHint,
                  ),
                ),
                Row(
                  children: [
                    if (review.helpfulCount > 0)
                      Text(
                        '👍 ${review.helpfulCount}',
                        style: const TextStyle(fontSize: 11, color: Colors.green),
                      ),
                    if (review.unhelpfulCount > 0)
                      Padding(
                        padding: const EdgeInsets.only(left: 12),
                        child: Text(
                          '👎 ${review.unhelpfulCount}',
                          style: const TextStyle(fontSize: 11, color: Colors.red),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
