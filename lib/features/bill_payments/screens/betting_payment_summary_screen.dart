import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../wallet/providers/wallet_providers.dart';
import '../providers/bill_providers.dart';
import '../../zealpoints/widgets/zealpoint_redemption_widget.dart';

class BettingPaymentSummaryScreen extends ConsumerStatefulWidget {
  final String provider;
  final String providerName;
  final String customerId;
  final String customerName;
  final double amount;

  const BettingPaymentSummaryScreen({
    super.key,
    required this.provider,
    required this.providerName,
    required this.customerId,
    required this.customerName,
    required this.amount,
  });

  @override
  ConsumerState<BettingPaymentSummaryScreen> createState() =>
      _BettingPaymentSummaryScreenState();
}

class _BettingPaymentSummaryScreenState
    extends ConsumerState<BettingPaymentSummaryScreen> {
  final List<TextEditingController> _pinControllers = List.generate(4, (_) => TextEditingController());
  final List<FocusNode> _pinFocusNodes = List.generate(4, (_) => FocusNode());
  bool _isPinComplete = false;
  bool _isProcessing = false;
  String _enteredPin = '';
  
  // ZealPoint redemption
  double _zealPointsToUse = 0;
  double _zealPointDiscount = 0;
  double _finalAmount = 0;

  @override
  void initState() {
    super.initState();
    _finalAmount = widget.amount;
    for (int i = 0; i < 4; i++) {
      _pinControllers[i].addListener(_onPinChanged);
    }
  }

  @override
  void dispose() {
    for (var controller in _pinControllers) {
      controller.dispose();
    }
    for (var focusNode in _pinFocusNodes) {
      focusNode.dispose();
    }
    super.dispose();
  }

  void _onPinChanged() {
    _enteredPin = _pinControllers.map((c) => c.text).join();
    final complete = _enteredPin.length == 4;
    
    if (complete != _isPinComplete) {
      setState(() => _isPinComplete = complete);
    }

    // Auto-focus next field
    for (int i = 0; i < 4; i++) {
      if (_pinControllers[i].text.isNotEmpty && i < 3) {
        if (_pinControllers[i + 1].text.isEmpty) {
          _pinFocusNodes[i + 1].requestFocus();
          break;
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currencyFormat = NumberFormat.currency(locale: 'en_NG', symbol: '₦');
    final walletBalance = ref.watch(accountBalanceProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: const Text('Confirm Purchase'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Purchase Summary Card
            Card(
              elevation: 0,
              color: isDark ? AppColors.cardDark : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Service Type Header
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.sports_soccer,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Betting Wallet Funding',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // Amount Display
                    Center(
                      child: Column(
                        children: [
                          Text(
                            'Funding Amount',
                            style: TextStyle(
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            currencyFormat.format(widget.amount),
                            style: const TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Transaction Details
                    _DetailRow(
                      icon: Icons.business,
                      label: 'Betting Provider',
                      value: widget.providerName,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),
                    _DetailRow(
                      icon: Icons.person,
                      label: 'Customer ID',
                      value: widget.customerId,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),
                    _DetailRow(
                      icon: Icons.account_circle,
                      label: 'Customer Name',
                      value: widget.customerName,
                      isDark: isDark,
                    ),
                    const SizedBox(height: 16),
                    _DetailRow(
                      icon: Icons.account_balance_wallet,
                      label: 'Wallet Balance',
                      value: walletBalance.when(
                        data: (balance) => currencyFormat.format(balance),
                        loading: () => 'Loading...',
                        error: (_, __) => 'Error',
                      ),
                      isDark: isDark,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // ZealPoints Redemption Widget
            ZealPointRedemptionWidget(
              billAmount: widget.amount,
              onPointsChanged: (pointsToUse, discountAmount) {
                setState(() {
                  _zealPointsToUse = pointsToUse;
                  _zealPointDiscount = discountAmount;
                  _finalAmount = widget.amount - discountAmount;
                });
              },
            ),
            const SizedBox(height: 24),

            // Final Amount Display (if discount applied)
            if (_zealPointDiscount > 0)
              Card(
                elevation: 0,
                color: isDark ? AppColors.cardDark : Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                  side: BorderSide(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Original Amount',
                            style: TextStyle(
                              fontSize: 14,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                          Text(
                            currencyFormat.format(widget.amount),
                            style: TextStyle(
                              fontSize: 14,
                              decoration: TextDecoration.lineThrough,
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'ZealPoint Discount',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.green,
                            ),
                          ),
                          Text(
                            '- ${currencyFormat.format(_zealPointDiscount)}',
                            style: const TextStyle(
                              fontSize: 14,
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                      const Divider(height: 24),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Amount to Pay',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                            ),
                          ),
                          Text(
                            currencyFormat.format(_finalAmount),
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            if (_zealPointDiscount > 0) const SizedBox(height: 24),

            // PIN Entry Section
            Card(
              elevation: 0,
              color: isDark ? AppColors.cardDark : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Enter Transaction PIN',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: List.generate(4, (index) {
                        return SizedBox(
                          width: 50,
                          height: 50,
                          child: TextField(
                            controller: _pinControllers[index],
                            focusNode: _pinFocusNodes[index],
                            keyboardType: TextInputType.number,
                            textAlign: TextAlign.center,
                            obscureText: true,
                            maxLength: 1,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: InputDecoration(
                              counterText: '',
                              filled: true,
                              fillColor: isDark ? AppColors.bgDark : Colors.grey[50],
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: BorderSide(
                                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12),
                                borderSide: const BorderSide(color: AppColors.primary),
                              ),
                            ),
                            onChanged: (value) {
                              if (value.length == 1 && index < 3) {
                                _pinFocusNodes[index + 1].requestFocus();
                              } else if (value.isEmpty && index > 0) {
                                _pinFocusNodes[index - 1].requestFocus();
                              }
                            },
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Confirm Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_isPinComplete && !_isProcessing) ? _confirmPurchase : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : const Text(
                        'Confirm Purchase',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 16),

            // Security Notice
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.security,
                    color: AppColors.primary,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Your PIN is encrypted and secure. This transaction will be processed immediately.',
                      style: TextStyle(
                        color: isDark ? Colors.grey[300] : Colors.grey[800],
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmPurchase() async {
    if (!_isPinComplete) return;

    setState(() => _isProcessing = true);

    try {
      appLogger.i('Starting betting wallet funding...');

      final service = ref.read(billPaymentServiceProvider);

      final result = await service.fundBettingWallet(
        serviceId: widget.provider,
        customerId: widget.customerId,
        amount: widget.amount,
        pin: _enteredPin,
        zealPointsToUse: _zealPointsToUse > 0 ? _zealPointsToUse : null,
      );

      if (!mounted) return;

      if (result.success) {
        appLogger.i('Betting wallet funding successful: ${result.transactionId}');

        // Navigate to receipt screen
        context.go('/bills/receipt/${result.transactionId}');
      } else {
        // Clear PIN on error
        for (var controller in _pinControllers) {
          controller.clear();
        }
        _pinFocusNodes[0].requestFocus();

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Transaction failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error confirming betting wallet funding: $e');

      if (mounted) {
        // Clear PIN on error
        for (var controller in _pinControllers) {
          controller.clear();
        }
        _pinFocusNodes[0].requestFocus();

        final userMessage = ErrorHandler.getUserFriendlyMessage(e);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(userMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
      }
    }
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;

  const _DetailRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: isDark ? Colors.grey[400] : Colors.grey[600],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
