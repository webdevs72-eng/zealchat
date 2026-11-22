import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/merchant.dart';
import '../providers/merchant_providers.dart';
import '../widgets/reviews_section.dart';
import '../../products/models/product.dart';
import '../../products/providers/product_providers.dart';
import '../../follows/providers/follow_providers.dart';

class MerchantStoreScreen extends ConsumerWidget {
  final String merchantId;

  const MerchantStoreScreen({super.key, required this.merchantId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchantAsync = ref.watch(merchantByIdProvider(merchantId));
    final productsAsync = ref.watch(merchantProductsProvider(merchantId));

    return Scaffold(
      appBar: AppBar(
        title: merchantAsync.when(
          loading: () => const Text('Store'),
          error: (error, stack) => const Text('Store'),
          data: (merchant) => Text(merchant.businessName),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () {
            NavigationHelper.goBack(context);
          },
        ),
      ),
      body: merchantAsync.when(
        loading: () => _buildLoadingShimmer(),
        error: (error, stack) {
          appLogger.e('Merchant loading error', error: error, stackTrace: stack);
          return _buildErrorWidget(
            context,
            'Oops! We couldn\'t load this store',
            () => ref.invalidate(merchantByIdProvider(merchantId)),
          );
        },
        data: (merchant) => _buildStoreContent(context, ref, merchant, productsAsync),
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
              height: 200,
              width: double.infinity,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 24),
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

  Widget _buildStoreContent(
    BuildContext context,
    WidgetRef ref,
    Merchant merchant,
    AsyncValue<List<Product>> productsAsync,
  ) {
    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(merchantByIdProvider(merchantId));
        ref.invalidate(merchantProductsProvider(merchantId));
      },
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Banner
            Container(
              height: 200,
              width: double.infinity,
              color: Colors.grey[200],
              child: merchant.businessBannerUrl != null
                  ? CachedNetworkImage(
                      imageUrl: merchant.businessBannerUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (context, url, error) => Icon(Icons.storefront, size: 80, color: Colors.grey[600]),
                      placeholder: (context, url) => Icon(Icons.storefront, size: 80, color: Colors.grey[300]),
                    )
                  : Center(child: Icon(Icons.storefront, size: 80, color: Colors.grey[600])),
            ),
            const SizedBox(height: 16),
            // Store Info
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Logo and Name
                  Row(
                    children: [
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
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              merchant.businessName,
                              style: const TextStyle(
                                fontSize: 24,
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
                                  '${merchant.rating.toStringAsFixed(1)} (${merchant.totalReviews} reviews)',
                                  style: TextStyle(color: Colors.grey[600]),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      // Follow Button
                      Consumer(
                        builder: (context, ref, child) {
                          final isFollowing =
                              ref.watch(isFollowingMerchantProvider(merchant.id));
                          final followState = ref.watch(followToggleProvider);
                          final isFollow = isFollowing.valueOrNull ?? false;

                          return OutlinedButton.icon(
                            onPressed: followState.isLoading
                                ? null
                                : () async {
                                    final notifier = ref
                                        .read(followToggleProvider.notifier);
                                    await notifier.toggle(merchant.id);
                                    final nowFollowing = ref
                                            .read(isFollowingMerchantProvider(
                                                merchant.id))
                                            .valueOrNull ??
                                        false;
                                    if (context.mounted) {
                                      ScaffoldMessenger.of(context)
                                          .showSnackBar(
                                        SnackBar(
                                          content: Text(nowFollowing
                                              ? 'Following ${merchant.businessName}'
                                              : 'Unfollowed ${merchant.businessName}'),
                                          duration:
                                              const Duration(seconds: 1),
                                          behavior: SnackBarBehavior.floating,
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
                  // Vacation Mode Banner
                  if (merchant.isVacationMode)
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange[50],
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange[200]!),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Store is on Vacation',
                            style: TextStyle(
                              color: Colors.orange[700],
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          if (merchant.vacationMessage != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: Text(
                                merchant.vacationMessage!,
                                style: TextStyle(color: Colors.orange[600]),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 16),
                  // Description
                  if (merchant.businessDescription != null)
                    Text(
                      merchant.businessDescription!,
                      style: TextStyle(color: Colors.grey[700], fontSize: 16),
                    ),
                  const SizedBox(height: 24),
                  // Products Section
                  const Text(
                    'Products',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  productsAsync.when(
                    loading: () => _buildProductsShimmer(),
                    error: (error, stack) {
                      appLogger.e('Products loading error', error: error, stackTrace: stack);
                      return _buildErrorWidget(
                        context,
                        'Oops! We couldn\'t load the products',
                        () => ref.invalidate(merchantProductsProvider(merchantId)),
                      );
                    },
                    data: (products) {
                      if (products.isEmpty) {
                        return Center(
                          child: Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              children: [
                                Icon(Icons.inventory, size: 64, color: Colors.grey[300]),
                                const SizedBox(height: 16),
                                Text(
                                  'No products yet',
                                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                                ),
                              ],
                            ),
                          ),
                        );
                      }
                      return _buildProductsGrid(context, products);
                    },
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Reviews Section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ReviewsSection(
                merchantId: merchantId,
                userId: ref.watch(currentUserProvider)?.uid ?? '',
                isDark: Theme.of(context).brightness == Brightness.dark,
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildProductsShimmer() {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.7,
      ),
      itemCount: 4,
      itemBuilder: (context, index) {
        return Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductsGrid(BuildContext context, List<Product> products) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.7,
      ),
      itemCount: products.length,
      itemBuilder: (context, index) {
        final product = products[index];
        final imageUrl = product.images.isNotEmpty ? product.images.first : null;
        return InkWell(
          onTap: () => context.push('/product/${product.id}'),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.05),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Product Image
                Container(
                  height: 140,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(12),
                      topRight: Radius.circular(12),
                    ),
                    color: Colors.grey[200],
                  ),
                  child: imageUrl != null
                      ? ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(12),
                            topRight: Radius.circular(12),
                          ),
                          child: CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            errorWidget: (context, url, error) => Icon(Icons.shopping_bag, size: 40, color: Colors.grey[600]),
                            placeholder: (context, url) => Icon(Icons.shopping_bag, size: 40, color: Colors.grey[300]),
                          ),
                        )
                      : Center(child: Icon(Icons.shopping_bag, size: 40, color: Colors.grey[600])),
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
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₦${NumberFormat.currency(
                          symbol: '',
                          decimalDigits: 2,
                        ).format(product.price)}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
