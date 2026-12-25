/**
 * Purchase Summary Screen
 * 
 * Final review and PIN confirmation before payment
 * Shows transaction details, ZealPoints to be earned
 * Preserves exact UI/UX from old system
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../services/bill_payment_service.dart';
import '../models/transaction_models.dart';

class PurchaseSummaryScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> purchaseData;

  const PurchaseSummaryScreen({
    super.key,
    required this.purchaseData,
  });

  @override
  ConsumerState<PurchaseSummaryScreen> createState() => _PurchaseSummaryScreenState();
}

class _PurchaseSummaryScreenState extends ConsumerState<PurchaseSummaryScreen> {
  final _pinController = TextEditingController();
  bool _processing = false;

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final amount = widget.purchaseData['amount'] as double;
    final zealPoints = (amount * 0.01).round(); // 1% cashback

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
            const SizedBox(height: 8),
            
            // Summary Card
            Container(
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
                  Text(
                    'Transaction Summary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ..._buildSummaryItems(isDark),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Total Amount',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimary,
                        ),
                      ),
                      Text(
                        '₦${amount.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // ZealPoints Card
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    AppColors.primary.withOpacity(0.1),
                    AppColors.primary.withOpacity(0.05),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withOpacity(0.3),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      Icons.stars_rounded,
                      color: AppColors.primary,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'You\'ll earn',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                        Text(
                          '$zealPoints ZealPoints',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // PIN Input
            Text(
              'Enter Transaction PIN',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _pinController,
              keyboardType: TextInputType.number,
              obscureText: true,
              maxLength: 4,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(4),
              ],
              decoration: InputDecoration(
                hintText: '• • • •',
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                counterText: '',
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
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Confirm Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _processing ? null : _handleConfirm,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  disabledBackgroundColor: AppColors.primary.withOpacity(0.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _processing
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text(
                        'Confirm & Pay',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildSummaryItems(bool isDark) {
    final billType = widget.purchaseData['billType'] as String;
    final items = <Widget>[];

    items.add(_SummaryItem(
      label: 'Service',
      value: _formatBillType(billType),
      isDark: isDark,
    ));

    switch (billType) {
      case 'airtime':
        items.add(_SummaryItem(
          label: 'Network',
          value: (widget.purchaseData['network'] as String).toUpperCase(),
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Phone Number',
          value: widget.purchaseData['phone'] as String,
          isDark: isDark,
        ));
        break;

      case 'data':
        items.add(_SummaryItem(
          label: 'Network',
          value: (widget.purchaseData['network'] as String).toUpperCase(),
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Phone Number',
          value: widget.purchaseData['phone'] as String,
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Data Plan',
          value: widget.purchaseData['planName'] as String,
          isDark: isDark,
        ));
        break;

      case 'electricity':
        items.add(_SummaryItem(
          label: 'Disco',
          value: (widget.purchaseData['disco'] as String).toUpperCase(),
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Meter Type',
          value: (widget.purchaseData['meterType'] as String).toUpperCase(),
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Meter Number',
          value: widget.purchaseData['meterNumber'] as String,
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Customer Name',
          value: widget.purchaseData['customerName'] as String,
          isDark: isDark,
        ));
        break;

      case 'cable':
        items.add(_SummaryItem(
          label: 'Provider',
          value: (widget.purchaseData['provider'] as String).toUpperCase(),
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Smartcard',
          value: widget.purchaseData['smartcard'] as String,
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Package',
          value: widget.purchaseData['packageName'] as String,
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Customer Name',
          value: widget.purchaseData['customerName'] as String,
          isDark: isDark,
        ));
        break;

      case 'betting':
        items.add(_SummaryItem(
          label: 'Provider',
          value: (widget.purchaseData['provider'] as String).toUpperCase(),
          isDark: isDark,
        ));
        items.add(_SummaryItem(
          label: 'Customer ID',
          value: widget.purchaseData['customerId'] as String,
          isDark: isDark,
        ));
        break;
    }

    return items;
  }

  String _formatBillType(String billType) {
    switch (billType) {
      case 'airtime':
        return 'Airtime Top-Up';
      case 'data':
        return 'Data Bundle';
      case 'electricity':
        return 'Electricity';
      case 'cable':
        return 'Cable TV';
      case 'betting':
        return 'Betting';
      default:
        return billType;
    }
  }

  Future<void> _handleConfirm() async {
    if (_pinController.text.length != 4) {
      _showError('Please enter your 4-digit PIN');
      return;
    }

    setState(() => _processing = true);

    try {
      final service = ref.read(billPaymentServiceProvider);
      
      // Convert string billType to enum
      final billTypeStr = widget.purchaseData['billType'] as String;
      final billType = BillType.values.firstWhere(
        (e) => e.toString().split('.').last == billTypeStr,
        orElse: () => BillType.airtime,
      );
      
      final result = await service.processBillPayment(
        billType: billType,
        amount: widget.purchaseData['amount'] as double,
        pin: _pinController.text,
        // Add specific fields based on bill type
        phone: widget.purchaseData['phone'] as String?,
        network: widget.purchaseData['network'] as String?,
        planId: widget.purchaseData['planId'] as String?,
        smartcard: widget.purchaseData['smartcard'] as String?,
        cableProvider: widget.purchaseData['cableProvider'] as String?,
        packageId: widget.purchaseData['packageId'] as String?,
        meterNumber: widget.purchaseData['meterNumber'] as String?,
        disco: widget.purchaseData['disco'] as String?,
        meterType: widget.purchaseData['meterType'] != null
            ? MeterType.values.firstWhere(
                (e) => e.toString().split('.').last == widget.purchaseData['meterType'],
                orElse: () => MeterType.prepaid,
              )
            : null,
        customerId: widget.purchaseData['customerId'] as String?,
        bettingProvider: widget.purchaseData['bettingProvider'] as String?,
        zealPointsToUse: widget.purchaseData['zealPointsToUse'] as double?,
      );

      setState(() => _processing = false);

      // Navigate to receipt screen
      if (mounted) {
        context.go('/bills/receipt', extra: result);
      }
    } catch (e) {
      setState(() => _processing = false);
      _showError(e.toString());
    }
  }

  String _getCustomerId() {
    final billType = widget.purchaseData['billType'] as String;
    switch (billType) {
      case 'airtime':
      case 'data':
        return widget.purchaseData['phone'] as String;
      case 'electricity':
        return widget.purchaseData['meterNumber'] as String;
      case 'cable':
        return widget.purchaseData['smartcard'] as String;
      case 'betting':
        return widget.purchaseData['customerId'] as String;
      default:
        return '';
    }
  }

  String _getServiceId() {
    final billType = widget.purchaseData['billType'] as String;
    switch (billType) {
      case 'airtime':
      case 'data':
        return widget.purchaseData['network'] as String;
      case 'electricity':
        return widget.purchaseData['disco'] as String;
      case 'cable':
        return widget.purchaseData['provider'] as String;
      case 'betting':
        return widget.purchaseData['provider'] as String;
      default:
        return '';
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }
}

class _SummaryItem extends StatelessWidget {
  final String label;
  final String value;
  final bool isDark;

  const _SummaryItem({
    required this.label,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
