import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../models/merchant.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../../core/constants/firebase_constants.dart';
import '../../follows/providers/follow_providers.dart';
import '../../products/providers/product_providers.dart';
import '../../reviews/providers/review_providers.dart';
import '../../products/models/product.dart';

class MerchantStoreScreen extends ConsumerWidget {
  final Merchant merchant;

  const MerchantStoreScreen({super.key, required this.merchant});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final followAction = ref.watch(followToggleProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(merchant.businessName),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Banner
                if (merchant.businessBannerUrl != null)
                  Image.network(
                    merchant.businessBannerUrl!,
                    width: double.infinity,
                    height: 200,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox(height: 200),
                  )
                else
                  Container(
                    height: 200,
                    color: AppTheme.primaryColor.withValues(alpha: 0.1),
                    child: const Center(
                      child: Icon(Icons.store, size: 64, color: Colors.grey),
                    ),
                  ),
                const SizedBox(height: 16),

                // Store Info
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: AppTheme.primaryColor.withValues(
                              alpha: 0.1,
                            ),
                            backgroundImage: merchant.businessLogoUrl != null
                                ? NetworkImage(merchant.businessLogoUrl!)
                                : null,
                            child: merchant.businessLogoUrl == null
                                ? Icon(
                                    Icons.store,
                                    size: 30,
                                    color: AppTheme.primaryColor,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  merchant.businessName,
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                if (merchant.businessDescription != null)
                                  Text(
                                    merchant.businessDescription!,
                                    style: TextStyle(color: Colors.grey[600]),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                          // Follow Button
                          Consumer(
                            builder: (context, ref, _) {
                              final followedIds = ref.watch(
                                followedMerchantIdsProvider,
                              );
                              final isFollow = followedIds.contains(
                                merchant.id,
                              );
                              final followState = ref.watch(
                                followToggleProvider,
                              );

                              print(
                                '🔵 [STORE UI] Merchant ID: ${merchant.id}, Followed IDs: $followedIds, isFollow: $isFollow, loading: ${followState.isLoading}',
                              );

                              return OutlinedButton.icon(
                                onPressed: followState.isLoading
                                    ? null
                                    : () async {
                                        print(
                                          '🔔 [STORE UI] Follow button pressed, current isFollow: $isFollow',
                                        );
                                        
                                        // Store the action type before toggling
                                        final wasFollowing = isFollow;
                                        
                                        final notifier = ref.read(
                                          followToggleProvider.notifier,
                                        );
                                        await notifier.toggle(merchant.id);
                                        
                                        // After toggle, the state is opposite of what it was
                                        final nowFollowing = !wasFollowing;
                                        
                                        print(
                                          '🔔 [STORE UI] Toggle complete, wasFollowing: $wasFollowing, nowFollowing: $nowFollowing',
                                        );
                                        
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                nowFollowing
                                                    ? 'Following ${merchant.businessName}'
                                                    : 'Unfollowed ${merchant.businessName}',
                                              ),
                                              duration: const Duration(
                                                seconds: 1,
                                              ),
                                              behavior:
                                                  SnackBarBehavior.floating,
                                            ),
                                          );
                                        }
                                      },
                                icon: followState.isLoading
                                    ? SizedBox(
                                        width: 14,
                                        height: 14,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: isFollow
                                              ? Colors.grey[600]
                                              : AppTheme.primaryColor,
                                        ),
                                      )
                                    : Icon(
                                        isFollow
                                            ? Icons.person_remove_alt_1_outlined
                                            : Icons.person_add_alt_1_outlined,
                                        size: 18,
                                      ),
                                label: Text(
                                  isFollow ? 'Following' : 'Follow',
                                  style: const TextStyle(fontSize: 12),
                                ),
                                style: OutlinedButton.styleFrom(
                                  side: BorderSide(
                                    color: isFollow
                                        ? Colors.grey[400]!
                                        : AppTheme.primaryColor,
                                  ),
                                  foregroundColor: isFollow
                                      ? Colors.grey[600]
                                      : AppTheme.primaryColor,
                                  visualDensity: VisualDensity.compact,
                                ),
                              );
                            },
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.star,
                              size: 16,
                              color: Colors.amber,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${merchant.rating.toStringAsFixed(1)} (${merchant.totalReviews} reviews)',
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Products Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Products',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _ProductsList(merchantId: merchant.id),
                const SizedBox(height: 24),

                // Reviews Section
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(
                    'Reviews',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                _ReviewsList(merchantId: merchant.id),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class MerchantStoreScreenWrapper extends ConsumerWidget {
  final String merchantId;

  const MerchantStoreScreenWrapper({required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchantAsync = ref.watch(merchantByIdProvider(merchantId));

    return merchantAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, st) => Scaffold(
        appBar: AppBar(
          backgroundColor: AppTheme.primaryColor,
          foregroundColor: Colors.white,
        ),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading store: $e'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(merchantByIdProvider(merchantId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (merchant) {
        if (merchant == null) {
          return Scaffold(
            appBar: AppBar(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
            ),
            body: const Center(child: Text('Store not found')),
          );
        }
        return MerchantStoreScreen(merchant: merchant);
      },
    );
  }
}

final merchantByIdProvider = FutureProvider.family<Merchant?, String>((
  ref,
  merchantId,
) async {
  final doc = await FirebaseFirestore.instance
      .collection(FirebaseConstants.merchantsCollection)
      .doc(merchantId)
      .get();
  if (!doc.exists) return null;
  return Merchant.fromJson({...doc.data()!, 'id': doc.id});
});

class _ProductsList extends ConsumerWidget {
  final String merchantId;

  const _ProductsList({required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productsAsync = ref.watch(merchantProductsProvider(merchantId));

    return productsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, st) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading products: $e'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(merchantProductsProvider(merchantId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (products) {
        if (products.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No products yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        return GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            childAspectRatio: 0.75,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            return _ProductCard(product: product);
          },
        );
      },
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;

  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => context.push('/product/${product.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Product Image
            Expanded(
              child: Container(
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  color: Colors.grey[100],
                ),
                child: product.images.isNotEmpty
                    ? ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(12),
                        ),
                        child: Image.network(
                          product.images.first,
                          fit: BoxFit.cover,
                          width: double.infinity,
                          errorBuilder: (_, __, ___) => const Icon(
                            Icons.image,
                            size: 48,
                            color: Colors.grey,
                          ),
                        ),
                      )
                    : const Icon(
                        Icons.inventory_2,
                        size: 48,
                        color: Colors.grey,
                      ),
              ),
            ),
            // Product Info
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '₦${product.price.toStringAsFixed(0)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  if (product.stockQuantity > 0) ...[
                    const SizedBox(height: 2),
                    Text(
                      '${product.stockQuantity} in stock',
                      style: TextStyle(fontSize: 11, color: Colors.green[700]),
                    ),
                  ] else ...[
                    const SizedBox(height: 2),
                    Text(
                      'Out of stock',
                      style: TextStyle(fontSize: 11, color: Colors.red[700]),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReviewsList extends ConsumerWidget {
  final String merchantId;

  const _ReviewsList({required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reviewsAsync = ref.watch(merchantStoreReviewsProvider(merchantId));

    return reviewsAsync.when(
      loading: () => const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: CircularProgressIndicator(),
        ),
      ),
      error: (e, st) => Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error, size: 48, color: Colors.red),
              const SizedBox(height: 16),
              Text('Error loading reviews: $e'),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () =>
                    ref.invalidate(merchantStoreReviewsProvider(merchantId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
      data: (reviews) {
        if (reviews.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.rate_review_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'No reviews yet',
                    style: TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Be the first to review this store!',
                    style: TextStyle(fontSize: 14, color: Colors.grey),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          itemCount: reviews.length,
          itemBuilder: (context, index) {
            final review = reviews[index];
            return _ReviewCard(review: review);
          },
        );
      },
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final dynamic review;

  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    final rating = review.rating ?? 0;
    final comment = review.comment ?? '';
    final userName = review.userName ?? 'Anonymous';
    final createdAt = review.createdAt;
    final formattedDate = createdAt != null
        ? '${createdAt.day}/${createdAt.month}/${createdAt.year}'
        : '';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppTheme.primaryColor.withValues(alpha: 0.1),
                  child: Text(
                    userName.isNotEmpty ? userName[0].toUpperCase() : '?',
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        userName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                      if (formattedDate.isNotEmpty)
                        Text(
                          formattedDate,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey[600],
                          ),
                        ),
                    ],
                  ),
                ),
                Row(
                  children: List.generate(
                    5,
                    (index) => Icon(
                      index < rating ? Icons.star : Icons.star_border,
                      color: Colors.amber,
                      size: 16,
                    ),
                  ),
                ),
              ],
            ),
            if (comment.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(comment, style: const TextStyle(fontSize: 13)),
            ],
          ],
        ),
      ),
    );
  }
}
