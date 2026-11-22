import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../../authentication/providers/auth_providers.dart';
import '../providers/bill_providers.dart';
import '../widgets/carousel_ads_widget.dart';

enum BillCategory { 
  airtime, 
  data, 
  electricity, 
  cableTv, 
  betting, 
  rechargePins, 
  airtimeToCash, 
  water, 
  stablecoin, 
  virtualCard 
}

class BillPaymentsScreen extends ConsumerStatefulWidget {
  const BillPaymentsScreen({super.key});

  @override
  ConsumerState<BillPaymentsScreen> createState() => _BillPaymentsScreenState();
}

class _BillPaymentsScreenState extends ConsumerState<BillPaymentsScreen> {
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
            title: Text('Bills & Utilities',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  letterSpacing: -0.5,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: const SizedBox.shrink(),
            ),
          ),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: CarouselAdsWidget(),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
              child: Text('Select Service',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.3,
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  )),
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
                  final cat = BillCategory.values[index];
                  return _BillCard(
                    category: cat,
                    isDark: isDark,
                    onTap: () => _openBillScreen(context, cat),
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

  void _openBillScreen(BuildContext context, BillCategory category) {
    switch (category) {
      case BillCategory.airtime:
        GoRouter.of(context).push('/bills/airtime');
        break;
      case BillCategory.data:
        GoRouter.of(context).push('/bills/data');
        break;
      case BillCategory.electricity:
        GoRouter.of(context).push('/bills/electricity');
        break;
      case BillCategory.cableTv:
        GoRouter.of(context).push('/bills/cable');
        break;
      case BillCategory.betting:
        GoRouter.of(context).push('/bills/betting');
        break;
      case BillCategory.rechargePins:
        GoRouter.of(context).push('/bills/recharge-pins');
        break;
      case BillCategory.airtimeToCash:
        GoRouter.of(context).push('/bills/airtime-to-cash');
        break;
      case BillCategory.water:
      case BillCategory.stablecoin:
      case BillCategory.virtualCard:
        _showComingSoon(context);
        break;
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

  bool get _isComingSoon => 
      category == BillCategory.water ||
      category == BillCategory.stablecoin || 
      category == BillCategory.virtualCard;

  @override
  Widget build(BuildContext context) {
    final accent = _color(category);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: _isComingSoon 
              ? (isDark ? AppColors.cardDark.withValues(alpha: 0.5) : AppColors.cardLight.withValues(alpha: 0.5))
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
                      color: accent.withValues(alpha: _isComingSoon ? 0.06 : 0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _icon(category), 
                      color: _isComingSoon ? accent.withValues(alpha: 0.4) : accent, 
                      size: 24
                    ),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      _label(category),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: _isComingSoon
                            ? (isDark ? AppColors.textSecondaryDark : AppColors.textSecondary)
                            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            if (_isComingSoon)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.4),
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

  IconData _icon(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:       return Icons.phone_android_rounded;
      case BillCategory.data:          return Icons.wifi_rounded;
      case BillCategory.electricity:   return Icons.bolt_rounded;
      case BillCategory.cableTv:       return Icons.tv_rounded;
      case BillCategory.water:         return Icons.water_drop_rounded;
      case BillCategory.betting:       return Icons.sports_soccer_rounded;
      case BillCategory.rechargePins:  return Icons.receipt_long_rounded;
      case BillCategory.airtimeToCash: return Icons.swap_horiz_rounded;
      case BillCategory.stablecoin:    return Icons.currency_bitcoin_rounded;
      case BillCategory.virtualCard:   return Icons.credit_card_rounded;
    }
  }

  Color _color(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:       return AppColors.success;
      case BillCategory.data:          return AppColors.primary;
      case BillCategory.electricity:   return AppColors.warning;
      case BillCategory.cableTv:       return const Color(0xFF7B2FFF);
      case BillCategory.water:         return const Color(0xFF00B4D8);
      case BillCategory.betting:       return AppColors.danger;
      case BillCategory.rechargePins:  return const Color(0xFFFF6B35);
      case BillCategory.airtimeToCash: return const Color(0xFF10B981);
      case BillCategory.stablecoin:    return const Color(0xFFF59E0B);
      case BillCategory.virtualCard:   return const Color(0xFF8B5CF6);
    }
  }

  String _label(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:       return 'Airtime';
      case BillCategory.data:          return 'Data';
      case BillCategory.electricity:   return 'Electricity';
      case BillCategory.cableTv:       return 'Cable TV';
      case BillCategory.water:         return 'Water';
      case BillCategory.betting:       return 'Betting';
      case BillCategory.rechargePins:  return 'Recharge\nPins';
      case BillCategory.airtimeToCash: return 'Airtime to\nCash';
      case BillCategory.stablecoin:    return 'Stablecoin';
      case BillCategory.virtualCard:   return 'Virtual\nCard';
    }
  }
}

class _BillForm extends ConsumerStatefulWidget {
  final BillCategory category;
  final TextEditingController amountCtrl;
  final TextEditingController accountCtrl;
  final TextEditingController couponCtrl;
  final bool isDark;

  const _BillForm({
    required this.category,
    required this.amountCtrl,
    required this.accountCtrl,
    required this.couponCtrl,
    required this.isDark,
  });

  @override
  ConsumerState<_BillForm> createState() => _BillFormState();
}

class _BillFormState extends ConsumerState<_BillForm> {
  bool _isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: widget.isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: widget.isDark ? AppColors.borderDark : AppColors.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_title(widget.category),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: widget.isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              )),
          const SizedBox(height: 16),
          TextField(
            controller: widget.accountCtrl,
            keyboardType: _keyboard(widget.category),
            decoration: InputDecoration(
              labelText: _accountLabel(widget.category),
              hintText: _accountHint(widget.category),
              prefixIcon: const Icon(Icons.person_outline_rounded),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: widget.amountCtrl,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Amount (₦)',
              hintText: 'Enter amount',
              prefixIcon: Icon(Icons.payments_outlined),
              prefixText: '₦ ',
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _presets(widget.category).map((amt) {
              return GestureDetector(
                onTap: () => widget.amountCtrl.text = amt.toStringAsFixed(0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(
                    color: widget.isDark ? AppColors.primarySurfaceDark : AppColors.primarySurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: widget.isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                  ),
                  child: Text('₦${NumberFormat('#,##0').format(amt)}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: widget.isDark ? AppColors.primaryLight : AppColors.primary,
                      )),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: widget.couponCtrl,
            decoration: const InputDecoration(
              labelText: 'Coupon Code (Optional)',
              hintText: 'Enter coupon code',
              prefixIcon: Icon(Icons.local_offer_outlined),
            ),
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isProcessing ? null : _processBillPayment,
              child: _isProcessing
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Pay with Wallet'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _processBillPayment() async {
    // Validate inputs
    if (widget.accountCtrl.text.isEmpty) {
      _showError('Please enter account number');
      return;
    }
    if (widget.amountCtrl.text.isEmpty) {
      _showError('Please enter amount');
      return;
    }

    final amount = double.tryParse(widget.amountCtrl.text);
    if (amount == null || amount <= 0) {
      _showError('Please enter valid amount');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final user = ref.read(currentUserProvider);
      // Wallet check removed - payment gateway handles validation
      if (user == null) {
        _showError('User not found');
        return;
      }

      // Wallet validation removed - payment gateway handles this
      
      final billPaymentService = ref.read(billPaymentServiceProvider);

      switch (widget.category) {
        case BillCategory.airtime:
          await billPaymentService.processAirtimePurchase(
            userId: user.uid,
            walletId: '', // Wallet integration removed
            network: widget.accountCtrl.text,
            phone: widget.accountCtrl.text,
            amount: amount,
          );
          break;

        case BillCategory.data:
          await billPaymentService.processDataPurchase(
            userId: user.uid,
            walletId: '', // Wallet integration removed
            network: widget.accountCtrl.text,
            phone: widget.accountCtrl.text,
            planId: 'default',
            amount: amount,
          );
          break;

        case BillCategory.electricity:
          await billPaymentService.processElectricityPayment(
            userId: user.uid,
            walletId: '', // Wallet integration removed
            disco: widget.accountCtrl.text,
            meterNumber: widget.accountCtrl.text,
            meterType: 'prepaid',
            amount: amount,
          );
          break;

        case BillCategory.cableTv:
          await billPaymentService.processCablePayment(
            userId: user.uid,
            walletId: '', // Wallet integration removed
            provider: widget.accountCtrl.text,
            iucNumber: widget.accountCtrl.text,
            planId: 'default',
            amount: amount,
          );
          break;

        case BillCategory.water:
        case BillCategory.betting:
        case BillCategory.rechargePins:
        case BillCategory.airtimeToCash:
        case BillCategory.stablecoin:
        case BillCategory.virtualCard:
          _showError('${widget.category.name} payments coming soon');
          return;
      }

      // Refresh wallet - removed, no longer needed
      
      if (mounted) {
        _showSuccess('Payment successful! Transaction recorded.');
        widget.accountCtrl.clear();
        widget.amountCtrl.clear();
        widget.couponCtrl.clear();
      }
    } catch (e) {
      _showError('Payment failed: $e');
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  void _showError(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.red),
    );
  }

  void _showSuccess(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: Colors.green),
    );
  }

  List<double> _presets(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:
      case BillCategory.data:
        return [100, 500, 1000, 2000, 5000];
      case BillCategory.electricity:
      case BillCategory.cableTv:
        return [1000, 5000, 10000, 20000, 50000];
      case BillCategory.water:
        return [500, 1000, 2000, 5000];
      case BillCategory.betting:
        return [100, 1000, 5000, 10000, 50000];
      case BillCategory.rechargePins:
        return [100, 500, 1000, 5000, 10000];
      case BillCategory.airtimeToCash:
        return [500, 1000, 2000, 5000, 10000];
      case BillCategory.stablecoin:
      case BillCategory.virtualCard:
        return [1000, 5000, 10000, 20000, 50000];
    }
  }

  TextInputType _keyboard(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:
      case BillCategory.data:
        return TextInputType.phone;
      default:
        return TextInputType.number;
    }
  }

  String _title(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:       return 'Airtime Top-Up';
      case BillCategory.data:          return 'Data Purchase';
      case BillCategory.electricity:   return 'Electricity Bill';
      case BillCategory.cableTv:       return 'Cable TV Subscription';
      case BillCategory.water:         return 'Water Bill';
      case BillCategory.betting:       return 'Betting Wallet Funding';
      case BillCategory.rechargePins:  return 'Recharge Card Printing';
      case BillCategory.airtimeToCash: return 'Airtime to Cash';
      case BillCategory.stablecoin:    return 'Stablecoin Payment';
      case BillCategory.virtualCard:   return 'Virtual Card';
    }
  }

  String _accountLabel(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:
      case BillCategory.data:          return 'Phone Number';
      case BillCategory.electricity:   return 'Meter Number';
      case BillCategory.cableTv:       return 'Decoder / IUC Number';
      case BillCategory.water:         return 'Account Number';
      case BillCategory.betting:       return 'Customer ID / Username';
      case BillCategory.rechargePins:  return 'Network / Provider';
      case BillCategory.airtimeToCash: return 'Phone Number';
      case BillCategory.stablecoin:    return 'Wallet Address';
      case BillCategory.virtualCard:   return 'Card Number';
    }
  }

  String _accountHint(BillCategory c) {
    switch (c) {
      case BillCategory.airtime:
      case BillCategory.data:          return 'e.g. 08012345678';
      case BillCategory.electricity:   return 'Enter meter number';
      case BillCategory.cableTv:       return 'Enter decoder IUC';
      case BillCategory.water:         return 'Enter account number';
      case BillCategory.betting:       return 'Enter betting ID';
      case BillCategory.rechargePins:  return 'Select network';
      case BillCategory.airtimeToCash: return 'e.g. 08012345678';
      case BillCategory.stablecoin:    return 'Enter wallet address';
      case BillCategory.virtualCard:   return 'Enter card number';
    }
  }
}
