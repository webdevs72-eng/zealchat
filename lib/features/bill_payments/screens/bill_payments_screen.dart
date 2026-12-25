/**
 * Bill Payments Screen - Main Hub
 * 
 * Displays grid of all bill payment categories
 * Preserves exact UI/UX from old system
 */

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../constants/bill_types.dart';

class BillPaymentsScreen extends StatelessWidget {
  const BillPaymentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
            surfaceTintColor: Colors.transparent,
            title: Text(
              'Bills & Utilities',
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 22,
                letterSpacing: -0.5,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
          ),
          const SliverToBoxAdapter(
            child: SizedBox(height: 24),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Text(
                'Select Service',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.95,
              ),
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final category = BillCategory.values[index];
                  return _BillCard(
                    category: category,
                    isDark: isDark,
                    onTap: () => _handleCategoryTap(context, category),
                  );
                },
                childCount: BillCategory.values.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  void _handleCategoryTap(BuildContext context, BillCategory category) {
    if (category.isComingSoon) {
      _showComingSoon(context);
    } else {
      context.push(category.route);
    }
  }

  void _showComingSoon(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Coming Soon! Stay tuned for this feature.'),
        duration: Duration(seconds: 2),
      ),
    );
  }
}

class _BillCard extends StatelessWidget {
  final BillCategory category;
  final bool isDark;
  final VoidCallback onTap;

  const _BillCard({
    required this.category,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accent = _getAccentColor(category);
    final isComingSoon = category.isComingSoon;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isComingSoon
              ? (isDark
                  ? AppColors.cardDark.withOpacity(0.5)
                  : AppColors.cardLight.withOpacity(0.5))
              : (isDark ? AppColors.cardDark : AppColors.cardLight),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
            width: 1,
          ),
        ),
        child: Stack(
          children: [
            SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: accent.withOpacity(isComingSoon ? 0.06 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _getIcon(category),
                      color: isComingSoon ? accent.withOpacity(0.4) : accent,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      category.displayName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: isComingSoon
                            ? (isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary)
                            : (isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (isComingSoon)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.warning.withOpacity(0.4),
                      width: 1,
                    ),
                  ),
                  child: Text(
                    'Soon',
                    style: TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      color: AppColors.warning,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  IconData _getIcon(BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        return Icons.phone_android_rounded;
      case BillCategory.data:
        return Icons.wifi_rounded;
      case BillCategory.electricity:
        return Icons.flash_on_rounded;
      case BillCategory.cableTv:
        return Icons.tv_rounded;
      case BillCategory.betting:
        return Icons.sports_soccer_rounded;
      case BillCategory.rechargePins:
        return Icons.credit_card_rounded;
      case BillCategory.airtimeToCash:
        return Icons.currency_exchange_rounded;
      case BillCategory.water:
        return Icons.water_drop_rounded;
      case BillCategory.stablecoin:
        return Icons.attach_money_rounded;
      case BillCategory.virtualCard:
        return Icons.credit_card_rounded;
    }
  }

  Color _getAccentColor(BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        return Colors.blue;
      case BillCategory.data:
        return Colors.green;
      case BillCategory.electricity:
        return Colors.orange;
      case BillCategory.cableTv:
        return Colors.purple;
      case BillCategory.betting:
        return Colors.red;
      case BillCategory.rechargePins:
        return Colors.teal;
      case BillCategory.airtimeToCash:
        return Colors.amber;
      case BillCategory.water:
        return Colors.cyan;
      case BillCategory.stablecoin:
        return Colors.green;
      case BillCategory.virtualCard:
        return Colors.indigo;
    }
  }
}
