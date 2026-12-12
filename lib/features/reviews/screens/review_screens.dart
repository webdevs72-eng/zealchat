
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_theme.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../../products/providers/product_providers.dart';
import '../models/product_review.dart';
import '../providers/review_providers.dart';

class ReviewFormScreen extends ConsumerStatefulWidget {
  final String productId;
  final String orderId;
  final String? productName;
  final String? productImageUrl;
  final String? merchantId;

  const ReviewFormScreen({
    super.key,
    required this.productId,
    required this.orderId,
    this.productName,
    this.productImageUrl,
    this.merchantId,
  });

  @override
  ConsumerState<ReviewFormScreen> createState() => _ReviewFormScreenState();
}

class _ReviewFormScreenState extends ConsumerState<ReviewFormScreen> {
  final _formKey = GlobalKey<FormState>();
  int _rating = 5;
  final _titleController = TextEditingController();
  final _commentController = TextEditingController();

  @override
  void dispose() {
    _titleController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submitReview() async {
    if (!_formKey.currentState!.validate()) return;
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    try {
      await ref.read(createReviewProvider.notifier).submit(
            productId: widget.productId,
            orderId: widget.orderId,
            userId: user.uid,
            rating: _rating,
            title: _titleController.text.trim().isEmpty
                ? null
                : _titleController.text.trim(),
            comment: _commentController.text.trim().isEmpty
                ? null
                : _commentController.text.trim(),
            merchantId: widget.merchantId,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you for your review!'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit review: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final submitState = ref.watch(createReviewProvider);
    final isLoading = submitState is AsyncLoading;
    
    // Check if user already reviewed this order
    final user = ref.watch(currentUserProvider);
    final existingReviewAsync = user != null
        ? ref.watch(userReviewForOrderProvider((user.uid, widget.orderId)))
        : const AsyncValue.data(null);
    
    // Fetch product details to show in the form
    final productAsync = ref.watch(productByIdProvider(widget.productId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Write a Review'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: existingReviewAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => productAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, stack) => Center(
            child: Text('Failed to load product: $error'),
          ),
          data: (product) => _buildReviewForm(product, isLoading),
        ),
        data: (existingReview) {
          // If review already exists, show message
          if (existingReview != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 80,
                      color: Colors.green,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Review Already Submitted',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'You have already submitted a review for this order.',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.grey[600],
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => context.pop(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 32,
                          vertical: 12,
                        ),
                      ),
                      child: const Text('Go Back'),
                    ),
                  ],
                ),
              ),
            );
          }
          
          // No existing review, show form
          return productAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (error, stack) => Center(
              child: Text('Failed to load product: $error'),
            ),
            data: (product) => _buildReviewForm(product, isLoading),
          );
        },
      ),
    );
  }

  Widget _buildReviewForm(dynamic product, bool isLoading) {
    return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product card
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      if (product.images.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(
                            product.images.first,
                            width: 60,
                            height: 60,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Container(
                              width: 60,
                              height: 60,
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Icon(Icons.shopping_bag,
                                  color: AppTheme.primaryColor.withValues(alpha: 0.5)),
                            ),
                          ),
                        )
                      else
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: AppTheme.primaryColor.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(Icons.shopping_bag,
                              color: AppTheme.primaryColor.withValues(alpha: 0.5)),
                        ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          product.name,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                // Rating
                const Text(
                  'Your Rating',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starValue = index + 1;
                    final isSelected = starValue <= _rating;
                    return IconButton(
                      onPressed: isLoading
                          ? null
                          : () => setState(() => _rating = starValue),
                      icon: Icon(
                        isSelected ? Icons.star : Icons.star_border,
                        color: isSelected ? Colors.amber : Colors.grey[400],
                        size: 40,
                      ),
                    );
                  }),
                ),
                Center(
                  child: Text(
                    _ratingLabel(_rating),
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                // Title
                TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Review Title (Optional)',
                    hintText: 'Summarize your experience',
                    prefixIcon: const Icon(Icons.title, color: AppTheme.primaryColor),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                    ),
                  ),
                  maxLength: 100,
                ),
                const SizedBox(height: 16),
                // Comment
                TextFormField(
                  controller: _commentController,
                  maxLines: 5,
                  decoration: InputDecoration(
                    labelText: 'Your Review',
                    hintText: 'Tell others about this product...',
                    prefixIcon: const Padding(
                      padding: EdgeInsets.only(bottom: 80),
                      child: Icon(Icons.comment_outlined, color: AppTheme.primaryColor),
                    ),
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: AppTheme.primaryColor, width: 2),
                    ),
                  ),
                  validator: (value) {
                    if (_rating < 1) return 'Please select a rating';
                    return null;
                  },
                ),
                const SizedBox(height: 32),
                // Submit button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : _submitReview,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Submit Review',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
  }

  String _ratingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return '';
    }
  }
}

class ProductReviewsScreen extends ConsumerWidget {
  final String productId;
  final String? productName;

  const ProductReviewsScreen({
    super.key,
    required this.productId,
    this.productName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(productReviewsProvider(productId));
    final summaryAsync = ref.watch(productRatingSummaryProvider(productId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Reviews'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(productReviewsProvider(productId));
          ref.invalidate(productRatingSummaryProvider(productId));
        },
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            summaryAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
              data: (summary) => _buildRatingSummary(context, summary),
            ),
            const SizedBox(height: 24),
            const Text(
              'All Reviews',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            reviewsAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, __) => Center(child: Text('Error: $e')),
              data: (reviews) {
                if (reviews.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(48),
                    child: Column(
                      children: [
                        Icon(Icons.rate_review_outlined,
                            size: 64, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text(
                          'No reviews yet',
                          style:
                              TextStyle(fontSize: 16, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }
                return Column(
                  children: reviews
                      .map((review) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _ReviewCard(review: review),
                          ))
                      .toList(),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRatingSummary(BuildContext context, Map<String, dynamic> summary) {
    final average = summary['average'] as double;
    final count = summary['count'] as int;
    final distribution = summary['distribution'] as List<int>;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  children: [
                    Text(
                      average.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (i) {
                        return Icon(
                          i < average.round() ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 20,
                        );
                      }),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$count ${count == 1 ? 'review' : 'reviews'}',
                      style: TextStyle(color: Colors.grey[600], fontSize: 12),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 2,
                child: Column(
                  children: List.generate(5, (index) {
                    final stars = 5 - index;
                    final distCount = distribution[stars - 1];
                    final pct = count == 0 ? 0.0 : distCount / count;
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 2),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 30,
                            child: Text(
                              '$stars ★',
                              style: const TextStyle(fontSize: 12),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4),
                              child: LinearProgressIndicator(
                                value: pct,
                                backgroundColor: Colors.grey[200],
                                valueColor: const AlwaysStoppedAnimation<Color>(
                                    Colors.amber),
                                minHeight: 8,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(
                            width: 24,
                            child: Text(
                              '$distCount',
                              style:
                                  TextStyle(fontSize: 11, color: Colors.grey[600]),
                              textAlign: TextAlign.right,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends ConsumerWidget {
  final ProductReview review;

  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(
                radius: 18,
                child: Text(
                  'U',
                  style: TextStyle(fontSize: 14),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < review.rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 14,
                        );
                      }),
                    ),
                    Text(
                      DateFormat.yMMMd().format(review.createdAt),
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
              ),
              if (review.isVerified)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.green[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified, size: 12, color: Colors.green[700]),
                      const SizedBox(width: 4),
                      Text(
                        'Verified',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.green[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          if (review.title != null && review.title!.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              review.title!,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              review.comment!,
              style: TextStyle(color: Colors.grey[700], height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}


// ── Merchant Store Reviews Screen ──────────────────────────────────────────

class MerchantStoreReviewsScreen extends ConsumerWidget {
  const MerchantStoreReviewsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchant = ref.watch(currentMerchantProvider).valueOrNull;
    final storeReviewsAsync = ref.watch(merchantStoreReviewsProvider(merchant?.id ?? ''));

    if (merchant == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Store Reviews & Stats'),
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: const Center(
          child: Text('No merchant data available'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Store Reviews & Stats'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(merchantStoreReviewsProvider(merchant.id));
          ref.invalidate(currentMerchantProvider);
        },
        child: StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('merchants')
              .doc(merchant.id)
              .snapshots(),
          builder: (context, snapshot) {
            final merchantData = snapshot.data?.data() as Map<String, dynamic>?;
            final stats = merchantData?['stats'] as Map<String, dynamic>?;

            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Store Rating Summary
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withValues(alpha: 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              children: [
                                Text(
                                  merchant.rating.toStringAsFixed(1),
                                  style: const TextStyle(
                                    fontSize: 48,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: List.generate(5, (i) {
                                    return Icon(
                                      i < merchant.rating.round()
                                          ? Icons.star
                                          : Icons.star_border,
                                      color: Colors.amber,
                                      size: 20,
                                    );
                                  }),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${merchant.totalReviews} ${merchant.totalReviews == 1 ? 'review' : 'reviews'}',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Performance Stats Section
                if (stats != null) ...[
                  const SizedBox(height: 24),
                  const Text(
                    'Performance Metrics',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Order Stats
                  _buildStatsGrid([
                    _StatItem(
                      icon: Icons.shopping_cart,
                      label: 'Total Orders',
                      value: '${stats['total_orders'] ?? 0}',
                      color: Colors.blue,
                    ),
                    _StatItem(
                      icon: Icons.check_circle,
                      label: 'Completed',
                      value: '${stats['orders_completed'] ?? 0}',
                      color: Colors.green,
                    ),
                    _StatItem(
                      icon: Icons.thumb_up,
                      label: 'Accepted',
                      value: '${stats['orders_accepted'] ?? 0}',
                      color: Colors.teal,
                    ),
                    _StatItem(
                      icon: Icons.cancel,
                      label: 'Rejected',
                      value: '${stats['orders_rejected'] ?? 0}',
                      color: Colors.red,
                    ),
                  ]),

                  const SizedBox(height: 16),
                  
                  // Performance Rates
                  _buildStatsGrid([
                    _StatItem(
                      icon: Icons.trending_up,
                      label: 'Acceptance Rate',
                      value: '${(stats['acceptance_rate'] ?? 0).toStringAsFixed(1)}%',
                      color: Colors.green,
                    ),
                    _StatItem(
                      icon: Icons.check_circle_outline,
                      label: 'Completion Rate',
                      value: '${(stats['completion_rate'] ?? 0).toStringAsFixed(1)}%',
                      color: Colors.blue,
                    ),
                    _StatItem(
                      icon: Icons.speed,
                      label: 'Responsiveness',
                      value: '${stats['responsiveness_score'] ?? 0}',
                      color: Colors.purple,
                    ),
                    _StatItem(
                      icon: Icons.timer,
                      label: 'Avg Response',
                      value: _formatResponseTime(stats['avg_response_time'] as int? ?? 0),
                      color: Colors.orange,
                    ),
                  ]),

                  const SizedBox(height: 16),
                  
                  // Financial Stats
                  _buildStatsGrid([
                    _StatItem(
                      icon: Icons.attach_money,
                      label: 'Total Revenue',
                      value: '₦${(stats['total_revenue'] ?? 0).toStringAsFixed(2)}',
                      color: Colors.green,
                    ),
                    _StatItem(
                      icon: Icons.shopping_bag,
                      label: 'Avg Order Value',
                      value: '₦${(stats['avg_order_value'] ?? 0).toStringAsFixed(2)}',
                      color: Colors.indigo,
                    ),
                    _StatItem(
                      icon: Icons.star,
                      label: 'Rank Score',
                      value: '${stats['rank_score'] ?? 0}',
                      color: Colors.amber,
                    ),
                    _StatItem(
                      icon: Icons.warning,
                      label: 'Auto Rejects',
                      value: '${stats['auto_rejections'] ?? 0}',
                      color: Colors.deepOrange,
                    ),
                  ]),
                ],

                const SizedBox(height: 24),
                const Text(
                  'Customer Reviews',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 12),
                storeReviewsAsync.when(
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, __) => Center(
                    child: Column(
                      children: [
                        Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
                        const SizedBox(height: 16),
                        Text('Error loading reviews: $e'),
                      ],
                    ),
                  ),
                  data: (reviews) {
                    if (reviews.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(48),
                        child: Column(
                          children: [
                            Icon(Icons.rate_review_outlined,
                                size: 64, color: Colors.grey[400]),
                            const SizedBox(height: 16),
                            Text(
                              'No reviews yet',
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      );
                    }
                    return Column(
                      children: reviews
                          .map((reviewData) {
                            // Convert to a display-friendly format
                            final rating = reviewData['rating'] as int;
                            final comment = reviewData['comment'] as String?;
                            final createdAtValue = reviewData['created_at'];
                            DateTime createdAt;
                            
                            if (createdAtValue == null) {
                              createdAt = DateTime.now();
                            } else if (createdAtValue is DateTime) {
                              createdAt = createdAtValue;
                            } else if (createdAtValue is String) {
                              try {
                                createdAt = DateTime.parse(createdAtValue);
                              } catch (e) {
                                createdAt = DateTime.now();
                              }
                            } else {
                              createdAt = DateTime.now();
                            }
                            
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _StoreReviewCard(
                                rating: rating,
                                comment: comment,
                                createdAt: createdAt,
                              ),
                            );
                          })
                          .toList(),
                    );
                  },
                ),
              ],
            );
          }
        ),
      ),
    );
  }

  Widget _buildStatsGrid(List<_StatItem> items) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      childAspectRatio: 1.5,
      children: items.map((item) => _buildStatCard(item)).toList(),
    );
  }

  Widget _buildStatCard(_StatItem item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(item.icon, color: item.color, size: 28),
          const SizedBox(height: 8),
          Text(
            item.value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: item.color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            item.label,
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  String _formatResponseTime(int seconds) {
    if (seconds < 60) {
      return '${seconds}s';
    } else if (seconds < 3600) {
      final minutes = (seconds / 60).round();
      return '${minutes}m';
    } else {
      final hours = (seconds / 3600).toStringAsFixed(1);
      return '${hours}h';
    }
  }
}

class _StatItem {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  _StatItem({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });
}

// Store Review Card Widget
class _StoreReviewCard extends StatelessWidget {
  final int rating;
  final String? comment;
  final DateTime createdAt;

  const _StoreReviewCard({
    required this.rating,
    this.comment,
    required this.createdAt,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                child: const Icon(
                  Icons.person,
                  color: AppTheme.primaryColor,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: List.generate(5, (i) {
                        return Icon(
                          i < rating ? Icons.star : Icons.star_border,
                          color: Colors.amber,
                          size: 14,
                        );
                      }),
                    ),
                    Text(
                      DateFormat.yMMMd().format(createdAt),
                      style: TextStyle(color: Colors.grey[500], fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (comment != null && comment!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              comment!,
              style: TextStyle(color: Colors.grey[700], height: 1.4),
            ),
          ],
        ],
      ),
    );
  }
}
