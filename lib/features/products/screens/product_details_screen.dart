import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/navigation_helper.dart';
import '../models/product.dart';
import '../providers/product_providers.dart';
import '../../merchants/models/merchant.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../../wishlist/providers/wishlist_providers.dart';
import '../../follows/providers/follow_providers.dart';

class ProductDetailsScreen extends ConsumerWidget {
  final String productId;

  const ProductDetailsScreen({super.key, required this.productId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final productAsync = ref.watch(productByIdProvider(productId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Product Details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            NavigationHelper.goBack(context);
          },
        ),
      ),
      body: productAsync.when(
        loading: () => _buildLoadingShimmer(),
        error: (error, stack) {
          appLogger.e('Product loading error', error: error, stackTrace: stack);
          return _buildErrorWidget(
            context,
            'Oops! We couldn\'t load this product',
            () => ref.invalidate(productByIdProvider(productId)),
          );
        },
        data: (product) => _buildProductDetails(context, ref, product),
      ),
    );
  }

  Widget _buildLoadingShimmer() {
    return SingleChildScrollView(
      child: Column(
        children: [
          Shimmer.fromColors(
            baseColor: Colors.grey[300]!,
            highlightColor: Colors.grey[100]!,
            child: Container(
              height: 300,
              width: double.infinity,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    height: 24,
                    width: 200,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 12),
                Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    height: 20,
                    width: 100,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget(BuildContext context, String title, VoidCallback onRetry) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.grey[50],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 48,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[700],
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductDetails(BuildContext context, WidgetRef ref, Product product) {
    final merchantAsync = ref.watch(merchantByIdProvider(product.merchantId));
    final imageUrl = product.images.isNotEmpty ? product.images.first : null;
    final isInWishlist = ref.watch(isInWishlistProvider(product.id));

    return Stack(
      children: [
        SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image
              Container(
                height: 300,
                width: double.infinity,
                color: Colors.grey[200],
                child: imageUrl != null
                    ? CachedNetworkImage(
                        imageUrl: imageUrl,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Icon(Icons.shopping_bag, size: 80, color: Colors.grey[600]),
                        placeholder: (context, url) => Icon(Icons.shopping_bag, size: 80, color: Colors.grey[300]),
                      )
                    : Center(child: Icon(Icons.shopping_bag, size: 80, color: Colors.grey[600])),
              ),
              const SizedBox(height: 24),
              // Product Info
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Product Name
                    Text(
                      product.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Price
                    Text(
                      '₦${NumberFormat.currency(
                        symbol: '',
                        decimalDigits: 2,
                      ).format(product.price)}',
                      style: const TextStyle(
                        fontSize: 28,
                        color: AppTheme.primaryColor,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // Rating
                    Row(
                      children: [
                        const Icon(Icons.star, size: 20, color: Colors.amber),
                        const SizedBox(width: 4),
                        Text(
                          '${product.rating.toStringAsFixed(1)} (${product.totalReviews} reviews)',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        if (product.totalReviews > 0) ...[
                          const SizedBox(width: 8),
                          TextButton(
                            onPressed: () => context.push('/product/${product.id}/reviews'),
                            style: TextButton.styleFrom(
                              minimumSize: Size.zero,
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: const Text(
                              'View All',
                              style: TextStyle(color: AppTheme.primaryColor, fontSize: 13),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Merchant Info
                    merchantAsync.when(
                      loading: () => const SizedBox.shrink(),
                      error: (error, stack) => const SizedBox.shrink(),
                      data: (merchant) => _buildMerchantInfo(context, ref, merchant),
                    ),
                    const SizedBox(height: 16),
                    // Product Description
                    if (product.description != null)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Description',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            product.description!,
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          top: 16,
          right: 16,
          child: SafeArea(
            child: Consumer(
              builder: (context, ref, child) {
                final isWish = isInWishlist.valueOrNull ?? false;
                final toggleState = ref.watch(wishlistToggleProvider);
                return FloatingActionButton.small(
                  heroTag: 'wishlist_${product.id}',
                  backgroundColor: Colors.white,
                  foregroundColor: isWish ? Colors.red : Colors.grey[600],
                  onPressed: toggleState.isLoading
                      ? null
                      : () async {
                          final notifier =
                              ref.read(wishlistToggleProvider.notifier);
                          await notifier.toggle(product.id);
                          final added =
                              ref.read(isInWishlistProvider(product.id)).valueOrNull ??
                                  false;
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(added
                                    ? 'Added to wishlist'
                                    : 'Removed from wishlist'),
                                duration: const Duration(seconds: 1),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                        },
                  child: toggleState.isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppTheme.primaryColor,
                          ),
                        )
                      : Icon(
                          isWish ? Icons.favorite : Icons.favorite_border,
                          size: 22,
                        ),
                );
              },
            ),
          ),
        ),
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              child: ElevatedButton(
                onPressed: () => context.push('/checkout/${product.id}'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Buy Now',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMerchantInfo(BuildContext context, WidgetRef ref, Merchant merchant) {
    final isFollowing = ref.watch(isFollowingMerchantProvider(merchant.id));
    final followState = ref.watch(followToggleProvider);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          // Merchant Logo
          CircleAvatar(
            radius: 32,
            backgroundImage: merchant.businessLogoUrl != null
                ? CachedNetworkImageProvider(merchant.businessLogoUrl!)
                : null,
            child: merchant.businessLogoUrl == null
                ? const Icon(Icons.storefront, size: 32)
                : null,
          ),
          const SizedBox(width: 12),
          // Merchant Details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  merchant.businessName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.star, size: 16, color: Colors.amber),
                    const SizedBox(width: 4),
                    Text(
                      merchant.rating.toStringAsFixed(1),
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ],
            ),
          ),
          // Buttons
          Column(
            children: [
              // Follow Button
              SizedBox(
                height: 32,
                child: Consumer(
                  builder: (context, ref, child) {
                    final isFollow = isFollowing.valueOrNull ?? false;
                    return OutlinedButton(
                      onPressed: followState.isLoading
                          ? null
                          : () async {
                              final notifier =
                                  ref.read(followToggleProvider.notifier);
                              await notifier.toggle(merchant.id);
                              final nowFollowing = ref
                                      .read(isFollowingMerchantProvider(
                                          merchant.id))
                                      .valueOrNull ??
                                  false;
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(nowFollowing
                                        ? 'Following ${merchant.businessName}'
                                        : 'Unfollowed ${merchant.businessName}'),
                                    duration: const Duration(seconds: 1),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );
                              }
                            },
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: isFollow
                              ? Colors.grey[400]!
                              : AppTheme.primaryColor,
                        ),
                        foregroundColor: isFollow
                            ? Colors.grey[600]
                            : AppTheme.primaryColor,
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        visualDensity: VisualDensity.compact,
                      ),
                      child: Text(
                        isFollow ? 'Following' : 'Follow',
                        style: const TextStyle(fontSize: 11),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 6),
              // View Store Button
              SizedBox(
                height: 32,
                child: ElevatedButton(
                  onPressed: () => context.push('/store/${merchant.id}'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    visualDensity: VisualDensity.compact,
                  ),
                  child: const Text(
                    'View Store',
                    style: TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
