// Bill Categories Screen - StroWallet Integration
// Main entry point for bill payments (Airtime, Data, Cable TV, Electricity)

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../models/bill_payment_models.dart';
import '../providers/bill_payment_provider.dart';
import '../../wallet/providers/wallet_providers.dart';
import '../widgets/carousel_ads_widget.dart';

class BillCategoriesScreen extends ConsumerStatefulWidget {
  const BillCategoriesScreen({super.key});

  @override
  ConsumerState<BillCategoriesScreen> createState() =>
      _BillCategoriesScreenState();
}

class _BillCategoriesScreenState extends ConsumerState<BillCategoriesScreen> {
  @override
  void initState() {
    super.initState();
    // Prefetch categories on load
    Future.microtask(() => ref.read(billCategoriesProvider));
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletBalanceAsync = ref.watch(accountBalanceProvider);
    final categoriesAsync = ref.watch(billCategoriesProvider);
    final maintenanceMode = ref.watch(maintenanceModeProvider);
    final billPaymentEnabled = ref.watch(billPaymentEnabledProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            pinned: true,
            backgroundColor:
                isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            surfaceTintColor: Colors.transparent,
            title: Text(
              'Bills & Utilities',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                letterSpacing: -0.5,
                color:
                    isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.history_rounded),
                onPressed: () => context.push('/bills/history'),
                tooltip: 'Transaction History',
              ),
            ],
          ),

          // Wallet Balance Card
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: walletBalanceAsync.when(
                loading: () => _buildWalletCardSkeleton(isDark),
                error: (_, __) => _buildWalletCardError(isDark),
                data: (balance) => _buildWalletCard(context, balance, isDark),
              ),
            ),
          ),

          // Carousel Ads
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: CarouselAdsWidget(),
            ),
          ),

          // Maintenance Mode Banner
          if (maintenanceMode.value == true)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: _buildMaintenanceBanner(isDark),
              ),
            ),

          // Recent Transactions Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Recent Transactions',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.push('/bills/history'),
                    child: const Text('See All'),
                  ),
                ],
              ),
            ),
          ),

          // Recent Transactions List
          SliverToBoxAdapter(
            child: _buildRecentTransactions(isDark),
          ),

          // Service Categories Section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Text(
                'Select Service',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
              ),
            ),
          ),

          // Categories Grid
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: categoriesAsync.when(
              loading: () => _buildCategoriesGridSkeleton(),
              error: (error, _) => SliverToBoxAdapter(
                child: _buildErrorWidget(error.toString(), isDark),
              ),
              data: (categories) {
                // Check if bill payment is disabled
                if (billPaymentEnabled.value == false) {
                  return SliverToBoxAdapter(
                    child: _buildDisabledWidget(isDark),
                  );
                }

                // Filter to only show the 4 main categories
                final mainCategories = [
                  BillCategory.airtime,
                  BillCategory.data,
                  BillCategory.cable,
                  BillCategory.electricity,
                ];

                return SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 1.1,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final category = mainCategories[index];
                      final categoryInfo = categories.firstWhere(
                        (c) => c.category == category,
                        orElse: () => BillCategoryInfo(
                          id: category.name,
                          name: category.displayName,
                          enabled: true,
                          sortOrder: index,
                          isActive: true,
                          displayName: category.displayName,
                        ),
                      );

                      return _BillCategoryCard(
                        category: categoryInfo,
                        isDark: isDark,
                        isDisabled: maintenanceMode.value == true ||
                            !categoryInfo.isActive,
                        onTap: () => _navigateToCategory(context, category),
                      );
                    },
                    childCount: mainCategories.length,
                  ),
                );
              },
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildWalletCard(BuildContext context, double balance, bool isDark) {
    print('✅✅✅ [BillCategories] _buildWalletCard CALLED with balance: ₦$balance');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradientWallet,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Available Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '₦${NumberFormat('#,##0.00').format(balance)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.5,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => context.push('/wallet'),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'Fund Wallet',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Transfer Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => context.push('/transfer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.send_rounded, size: 20),
              label: const Text(
                'Transfer Money',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCardSkeleton(bool isDark) {
    print('⏳⏳⏳ [BillCategories] _buildWalletCardSkeleton CALLED (loading state)');
    return Container(
      height: 100,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _buildWalletCardError(bool isDark) {
    print('❌❌❌ [BillCategories] _buildWalletCardError CALLED');
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: AppColors.danger),
          const SizedBox(width: 12),
          const Expanded(
            child: Text('Failed to load wallet balance'),
          ),
        ],
      ),
    );
  }

  Widget _buildMaintenanceBanner(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.warning, width: 1),
      ),
      child: Row(
        children: [
          Icon(Icons.construction, color: AppColors.warning, size: 24),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Maintenance Mode',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Bill payments are temporarily unavailable',
                  style: TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(bool isDark) {
    final transactionsAsync = ref.watch(recentTransactionsProvider);

    return transactionsAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(child: CircularProgressIndicator()),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (transactions) {
        if (transactions.isEmpty) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 48,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'No recent transactions',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: transactions.length > 5 ? 5 : transactions.length,
            itemBuilder: (context, index) {
              final transaction = transactions[index];
              return _buildTransactionCard(transaction, isDark);
            },
          ),
        );
      },
    );
  }

  Widget _buildTransactionCard(
      BillPaymentTransaction transaction, bool isDark) {
    return GestureDetector(
      onTap: () => context.push('/bills/receipt/${transaction.id}'),
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: _getCategoryColor(transaction.category)
                        .withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    _getCategoryIcon(transaction.category),
                    size: 20,
                    color: _getCategoryColor(transaction.category),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    transaction.category.displayName,
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              '₦${NumberFormat('#,##0.00').format(transaction.totalCharged)}',
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              transaction.recipient,
              style: TextStyle(
                fontSize: 11,
                color:
                    isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesGridSkeleton() {
    return SliverGrid(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1,
      ),
      delegate: SliverChildBuilderDelegate(
        (context, index) => Container(
          decoration: BoxDecoration(
            color: Colors.grey.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        childCount: 4,
      ),
    );
  }

  Widget _buildErrorWidget(String error, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            'Failed to load categories',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: TextStyle(
              fontSize: 12,
              color:
                  isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () => ref.invalidate(billCategoriesProvider),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildDisabledWidget(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(Icons.block, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          Text(
            'Bill Payments Disabled',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bill payment services are currently disabled by admin',
            style: TextStyle(
              fontSize: 12,
              color:
                  isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  void _navigateToCategory(BuildContext context, BillCategory category) {
    // Set selected category in provider
    ref.read(selectedCategoryProvider.notifier).state = category;

    switch (category) {
      case BillCategory.airtime:
        context.push('/bills/airtime-purchase');
        break;
      case BillCategory.data:
        context.push('/bills/data-purchase');
        break;
      case BillCategory.cable:
        context.push('/bills/cable-purchase');
        break;
      case BillCategory.electricity:
        context.push('/bills/electricity-purchase');
        break;
      case BillCategory.rechargeCard:
        context.push('/bills/recharge-pins');
        break;
    }
  }

  Color _getCategoryColor(BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        return AppColors.success;
      case BillCategory.data:
        return AppColors.primary;
      case BillCategory.cable:
        return const Color(0xFF7B2FFF);
      case BillCategory.electricity:
        return AppColors.warning;
      case BillCategory.rechargeCard:
        return const Color(0xFFFF6B35);
    }
  }

  IconData _getCategoryIcon(BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        return Icons.phone_android_rounded;
      case BillCategory.data:
        return Icons.wifi_rounded;
      case BillCategory.cable:
        return Icons.tv_rounded;
      case BillCategory.electricity:
        return Icons.bolt_rounded;
      case BillCategory.rechargeCard:
        return Icons.receipt_long_rounded;
    }
  }
}

// ============================================================================
// BILL CATEGORY CARD WIDGET
// ============================================================================

class _BillCategoryCard extends StatelessWidget {
  final BillCategoryInfo category;
  final bool isDark;
  final bool isDisabled;
  final VoidCallback onTap;

  const _BillCategoryCard({
    required this.category,
    required this.isDark,
    required this.isDisabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final billCategory = category.category;
    if (billCategory == null) {
      return const SizedBox.shrink();
    }
    
    final color = _getColor(billCategory);

    return GestureDetector(
      onTap: isDisabled ? null : onTap,
      child: Opacity(
        opacity: isDisabled ? 0.5 : 1.0,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
              width: 1,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  _getIcon(billCategory),
                  color: color,
                  size: 32,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                category.displayName ?? category.name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              if (isDisabled)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    'Unavailable',
                    style: TextStyle(
                      fontSize: 10,
                      color: AppColors.danger,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getColor(BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        return AppColors.success;
      case BillCategory.data:
        return AppColors.primary;
      case BillCategory.cable:
        return const Color(0xFF7B2FFF);
      case BillCategory.electricity:
        return AppColors.warning;
      case BillCategory.rechargeCard:
        return const Color(0xFFFF6B35);
    }
  }

  IconData _getIcon(BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        return Icons.phone_android_rounded;
      case BillCategory.data:
        return Icons.wifi_rounded;
      case BillCategory.cable:
        return Icons.tv_rounded;
      case BillCategory.electricity:
        return Icons.bolt_rounded;
      case BillCategory.rechargeCard:
        return Icons.receipt_long_rounded;
    }
  }
}
