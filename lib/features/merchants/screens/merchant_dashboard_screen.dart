import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../providers/merchant_providers.dart';
import '../models/merchant.dart';
import '../../products/providers/product_providers.dart';
import '../../products/models/product.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../orders/models/order.dart' as order_model;
import '../../orders/screens/merchant_orders_screen.dart';
import 'merchant_wallet_screen.dart';

class MerchantDashboardScreen extends ConsumerWidget {
  const MerchantDashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchantAsync = ref.watch(currentMerchantProvider);

    return merchantAsync.when(
      loading: () => Scaffold(
        appBar: AppBar(title: const Text('Merchant Dashboard')),
        body: const Center(child: CircularProgressIndicator()),
      ),
      error: (e, s) {
        // Error loading merchant - removed print statement
        return Scaffold(
          appBar: AppBar(title: const Text('Merchant Dashboard')),
          body: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error: $e'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () {
                    ref.invalidate(currentMerchantProvider);
                  },
                  child: const Text('Retry'),
                ),
                const SizedBox(height: 8),
                ElevatedButton(
                  onPressed: () => context.push('/home'),
                  child: const Text('Go to Home'),
                ),
              ],
            ),
          ),
        );
      },
      data: (merchant) {
        // If no merchant, show error
        if (merchant == null) {
          // No merchant found - removed print statement
          return Scaffold(
            appBar: AppBar(title: const Text('Merchant Dashboard')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.store_outlined,
                    size: 64,
                    color: Colors.grey,
                  ),
                  const SizedBox(height: 16),
                  const Text('No merchant found'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => NavigationHelper.goBack(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          );
        }

        // If merchant not approved, show status
        if (merchant.status != MerchantStatus.approved) {
          // Access denied - removed print statement
          return Scaffold(
            appBar: AppBar(title: const Text('Merchant Dashboard')),
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.hourglass_empty_outlined,
                    size: 64,
                    color: Colors.orange,
                  ),
                  const SizedBox(height: 16),
                  Text('Status: ${merchant.status.toJson()}'),
                  const SizedBox(height: 8),
                  const Text('Your merchant account is not yet approved'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => NavigationHelper.goBack(context),
                    child: const Text('Go Back'),
                  ),
                ],
              ),
            ),
          );
        }

        // User has approved merchant, show dashboard
        return const _MerchantDashboardContent();
      },
    );
  }
}

class _MerchantDashboardContent extends ConsumerStatefulWidget {
  const _MerchantDashboardContent();

  @override
  ConsumerState<_MerchantDashboardContent> createState() =>
      _MerchantDashboardContentState();
}

class _MerchantDashboardContentState
    extends ConsumerState<_MerchantDashboardContent> {
  @override
  Widget build(BuildContext context) {
    final merchantAsync = ref.watch(currentMerchantProvider);
    final user = ref.watch(currentUserProvider);
    final productsAsync = user != null
        ? ref.watch(merchantProductsProvider(user.uid))
        : const AsyncData<List<Product>>([]);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Merchant Dashboard'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(currentMerchantProvider);
          // Wallet provider removed
        },
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Merchant Profile Card
              merchantAsync.when(
                loading: () => Shimmer.fromColors(
                  baseColor: Colors.grey[300]!,
                  highlightColor: Colors.grey[100]!,
                  child: Container(
                    height: 180,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white,
                    ),
                  ),
                ),
                error: (e, s) => Text('Error: $e'),
                data: (merchant) {
                  if (merchant == null) {
                    return const Center(child: Text('No merchant data'));
                  }
                  return Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      children: [
                        if (merchant.businessLogoUrl != null)
                          CircleAvatar(
                            radius: 50,
                            backgroundImage: CachedNetworkImageProvider(
                              merchant.businessLogoUrl!,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          merchant.businessName,
                          style: const TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (merchant.businessDescription != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              merchant.businessDescription!,
                              textAlign: TextAlign.center,
                              style: TextStyle(color: Colors.grey[600]),
                            ),
                          ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              // Dashboard Stats
              Consumer(
                builder: (context, ref, _) {
                  final walletAsync = ref.watch(merchantWalletProvider);
                  final wallet = walletAsync.valueOrNull;
                  final totalEarnings = (wallet?['total_earnings'] ?? 0.0) as num;
                  
                  return Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.trending_up,
                          title: 'Total Earnings',
                          value: '₦${totalEarnings.toStringAsFixed(2)}',
                          color: Colors.green,
                          onTap: () => context.push('/profile/merchant/wallet'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.inventory,
                          title: 'Products',
                          value: productsAsync.when(
                            data: (products) => products.length.toString(),
                            loading: () => '...',
                            error: (e, s) => '0',
                          ),
                          color: Colors.blue,
                          onTap: () => context.push('/profile/merchant/products'),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              Consumer(
                builder: (context, ref, _) {
                  final ordersAsync = ref.watch(merchantOrdersStreamProvider);
                  final orders = ordersAsync.valueOrNull ?? [];
                  final pending = orders
                      .where(
                        (o) =>
                            o.status == order_model.OrderStatus.paid ||
                            o.status == order_model.OrderStatus.accepted ||
                            o.status == order_model.OrderStatus.preparing,
                      )
                      .length;
                  return Row(
                    children: [
                      Expanded(
                        child: _StatCard(
                          icon: Icons.shopping_cart,
                          title: 'Orders',
                          value: orders.length.toString(),
                          color: Colors.orange,
                          onTap: () => context.push('/profile/merchant/orders'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: _StatCard(
                          icon: Icons.pending,
                          title: 'Pending',
                          value: pending.toString(),
                          color: Colors.purple,
                          onTap: () => context.push('/profile/merchant/orders'),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 24),
              // Quick Actions
              const Text(
                'Quick Actions',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ActionButton(
                    icon: Icons.star_rate,
                    label: 'Store Rating',
                    onTap: () {
                      _showStoreRatingDialog(context, ref, merchantAsync);
                    },
                  ),
                  _ActionButton(
                    icon: Icons.edit,
                    label: 'Edit Store',
                    onTap: () => context.push('/profile/merchant/store'),
                  ),
                  _ActionButton(
                    icon: Icons.add,
                    label: 'Add Product',
                    onTap: () => context.push('/profile/merchant/product'),
                  ),
                  _ActionButton(
                    icon: Icons.shopping_bag_outlined,
                    label: 'Manage Orders',
                    onTap: () => context.push('/profile/merchant/orders'),
                  ),
                  _ActionButton(
                    icon: Icons.account_balance_outlined,
                    label: 'Withdraw',
                    onTap: () => context.push('/profile/merchant/wallet'),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              // Recent Products
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Recent Products',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: () => context.push('/profile/merchant/products'),
                    child: const Text('View All'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              productsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, s) => Text('Error: $e'),
                data: (products) {
                  if (products.isEmpty) {
                    return const Center(
                      child: Text('No products yet. Add your first product!'),
                    );
                  }
                  return ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: products.length > 5 ? 5 : products.length,
                    itemBuilder: (context, index) {
                      final product = products[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          onTap: () => context.push(
                            '/profile/merchant/product/${product.id}',
                          ),
                          leading: product.images.isNotEmpty
                              ? ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: CachedNetworkImage(
                                    imageUrl: product.images.first,
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                  ),
                                )
                              : const Icon(Icons.image, size: 50),
                          title: Text(product.name),
                          subtitle: Text(
                            '₦${product.price.toStringAsFixed(2)}',
                          ),
                          trailing: Text('Stock: ${product.stockQuantity}'),
                        ),
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showStoreRatingDialog(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<Merchant?> merchantAsync,
  ) {
    merchantAsync.whenData((merchant) {
      if (merchant == null) return;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Store Rating'),
          content: SizedBox(
            width: double.maxFinite,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Rating
                Row(
                  children: [
                    Text(
                      merchant.rating.toStringAsFixed(1),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: List.generate(
                            5,
                            (i) => Icon(
                              i < merchant.rating.toInt()
                                  ? Icons.star
                                  : Icons.star_border,
                              color: Colors.amber,
                              size: 20,
                            ),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${merchant.totalReviews} reviews',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // View Reviews Button
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      context.push('/profile/merchant/reviews');
                    },
                    icon: const Icon(Icons.rate_review),
                    label: const Text('View All Reviews'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue,
                      foregroundColor: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    });
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final VoidCallback? onTap;

  const _StatCard({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 8),
              Text(title, style: TextStyle(color: Colors.grey[600])),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }
}
