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
import '../../authentication/providers/auth_providers.dart';
import '../providers/bill_providers.dart';
import '../models/bill_payment_models.dart';
import '../services/bill_payment_service.dart';
import '../../zealpoints/widgets/zealpoint_redemption_widget.dart';

class PurchaseSummaryScreen extends ConsumerStatefulWidget {
  final String type;
  final MobileNetwork? network;
  final String? phone; // Optional for airtime/data
  final double amount;
  final String? planId;
  final String? planName;
  
  // Electricity-specific fields
  final String? provider;
  final String? meterNumber;
  final String? meterType;
  final String? customerName;
  
  // Cable TV-specific fields
  final String? smartcard;
  
  // Recharge Card-specific fields
  final int? quantity;
  final String? displayName;
  final String? serviceId;  // For recharge cards (network as string: 'mtn', 'airtel', etc.)

  const PurchaseSummaryScreen({
    super.key,
    required this.type,
    this.network,
    this.phone,
    required this.amount,
    this.planId,
    this.planName,
    this.provider,
    this.meterNumber,
    this.meterType,
    this.customerName,
    this.smartcard,
    this.quantity,
    this.displayName,
    this.serviceId,
  });

  @override
  ConsumerState<PurchaseSummaryScreen> createState() => _PurchaseSummaryScreenState();
}

class _PurchaseSummaryScreenState extends ConsumerState<PurchaseSummaryScreen> {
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
    _finalAmount = widget.amount; // Initialize with original amount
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
                          child: Icon(
                            widget.type == 'airtime' 
                                ? Icons.phone 
                                : widget.type == 'electricity' 
                                    ? Icons.bolt 
                                    : widget.type == 'cable'
                                        ? Icons.tv
                                        : widget.type == 'recharge_card'
                                            ? Icons.print_rounded
                                            : Icons.wifi,
                            color: AppColors.primary,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          widget.type == 'airtime' 
                              ? 'Airtime Top-Up' 
                              : widget.type == 'electricity' 
                                  ? 'Electricity Payment' 
                                  : widget.type == 'cable'
                                      ? 'Cable TV Subscription'
                                      : widget.type == 'recharge_card'
                                          ? 'Recharge Card Printing'
                                          : 'Data Purchase',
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
                            widget.type == 'airtime' 
                                ? 'Recharge Amount' 
                                : widget.type == 'electricity' 
                                    ? 'Payment Amount' 
                                    : widget.type == 'cable'
                                        ? 'Subscription Amount'
                                        : widget.type == 'recharge_card'
                                            ? 'Per Card Amount'
                                            : 'Data Plan',
                            style: TextStyle(
                              color: isDark ? Colors.grey[400] : Colors.grey[600],
                              fontSize: 14,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            currencyFormat.format(widget.amount),
                            style: TextStyle(
                              fontSize: 32,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                          if (widget.planName != null) ...[
                            const SizedBox(height: 4),
                            Text(
                              widget.planName!,
                              style: TextStyle(
                                fontSize: 14,
                                color: isDark ? Colors.grey[400] : Colors.grey[600],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Transaction Details
                    if (widget.type == 'electricity') ...[
                      _DetailRow(
                        icon: Icons.business,
                        label: 'Provider',
                        value: _formatProviderName(widget.provider ?? ''),
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.electric_meter,
                        label: 'Meter Number',
                        value: widget.meterNumber ?? '',
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.category,
                        label: 'Meter Type',
                        value: widget.meterType?.toUpperCase() ?? '',
                      ),
                      if (widget.customerName != null) ...[
                        const SizedBox(height: 16),
                        _DetailRow(
                          icon: Icons.person,
                          label: 'Customer Name',
                          value: widget.customerName!,
                        ),
                      ],
                    ] else if (widget.type == 'cable') ...[
                      _DetailRow(
                        icon: Icons.tv,
                        label: 'Provider',
                        value: _formatCableProviderName(widget.provider ?? ''),
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.credit_card,
                        label: 'Smartcard/IUC Number',
                        value: widget.smartcard ?? '',
                      ),
                      if (widget.planName != null) ...[
                        const SizedBox(height: 16),
                        _DetailRow(
                          icon: Icons.subscriptions,
                          label: 'Bouquet/Plan',
                          value: widget.planName!,
                        ),
                      ],
                      if (widget.customerName != null) ...[
                        const SizedBox(height: 16),
                        _DetailRow(
                          icon: Icons.person,
                          label: 'Customer Name',
                          value: widget.customerName!,
                        ),
                      ],
                    ] else if (widget.type == 'recharge_card') ...[
                      _DetailRow(
                        icon: Icons.network_cell,
                        label: 'Network',
                        value: _formatNetworkName(widget.serviceId ?? 'mtn'),
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.numbers,
                        label: 'Quantity',
                        value: '${widget.quantity ?? 1} cards',
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.money,
                        label: 'Per Card Amount',
                        value: NumberFormat.currency(locale: 'en_NG', symbol: '₦').format(widget.amount),
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.calculate,
                        label: 'Total Amount',
                        value: NumberFormat.currency(locale: 'en_NG', symbol: '₦').format(widget.amount * (widget.quantity ?? 1)),
                      ),
                      if (widget.displayName != null && widget.displayName!.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        _DetailRow(
                          icon: Icons.label,
                          label: 'Display Name',
                          value: widget.displayName!,
                        ),
                      ],
                    ] else ...[
                      _DetailRow(
                        icon: Icons.network_cell,
                        label: 'Network',
                        value: widget.network?.displayName ?? 'Unknown',
                      ),
                      const SizedBox(height: 16),
                      _DetailRow(
                        icon: Icons.phone,
                        label: 'Phone Number',
                        value: widget.phone ?? '',
                      ),
                    ],
                    const SizedBox(height: 16),
                    _DetailRow(
                      icon: Icons.account_balance_wallet,
                      label: 'Wallet Balance',
                      value: walletBalance.when(
                        data: (balance) => currencyFormat.format(balance),
                        loading: () => 'Loading...',
                        error: (_, __) => 'Error',
                      ),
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
                          Text(
                            'ZealPoint Discount',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.green,
                            ),
                          ),
                          Text(
                            '- ${currencyFormat.format(_zealPointDiscount)}',
                            style: TextStyle(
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
                            style: TextStyle(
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
      appLogger.i('Starting ${widget.type} purchase...');
      
      // Log what we're about to send for recharge cards
      if (widget.type == 'recharge_card') {
        appLogger.i('📊 Recharge Card Purchase Parameters:');
        appLogger.i('   serviceId: ${widget.serviceId}');
        appLogger.i('   quantity: ${widget.quantity}');
        appLogger.i('   amount: ${widget.amount}');
        appLogger.i('   displayName: ${widget.displayName}');
      }
      
      final service = ref.read(billPaymentServiceProvider);
      
      // Call the appropriate service based on type
      final result = widget.type == 'data'
          ? await service.purchaseData(
              phone: widget.phone!,
              planId: widget.planId!,
              amount: widget.amount,
              network: widget.network!,
              pin: _enteredPin,
              zealPointsToUse: _zealPointsToUse > 0 ? _zealPointsToUse.toInt() : null,
            )
          : widget.type == 'electricity'
              ? await service.purchaseElectricity(
                  meterNumber: widget.meterNumber!,
                  meterType: widget.meterType!,
                  amount: widget.amount,
                  provider: widget.provider!,
                  customerName: widget.customerName ?? '',
                  pin: _enteredPin,
                  zealPointsToUse: _zealPointsToUse > 0 ? _zealPointsToUse.toInt() : null,
                )
              : widget.type == 'cable'
                  ? await service.purchaseCableTV(
                      smartcard: widget.smartcard!,
                      service: widget.provider!,
                      planId: widget.planId!,
                      planName: widget.planName ?? '',
                      amount: widget.amount,
                      customerName: widget.customerName ?? '',
                      pin: _enteredPin,
                      phone: widget.phone,
                      zealPointsToUse: _zealPointsToUse > 0 ? _zealPointsToUse.toInt() : null,
                    )
                  : widget.type == 'recharge_card'
                      ? await service.printRechargePins(
                          serviceId: widget.serviceId!,
                          quantity: widget.quantity!,
                          amount: widget.amount,
                          pin: _enteredPin,
                          displayName: widget.displayName,
                          zealPointsToUse: _zealPointsToUse > 0 ? _zealPointsToUse.toInt() : null,
                        )
                      : await service.purchaseAirtime(
                      phone: widget.phone!,
                      amount: widget.amount,
                      network: widget.network!,
                      pin: _enteredPin,
                      zealPointsToUse: _zealPointsToUse > 0 ? _zealPointsToUse.toInt() : null,
                    );

      if (!mounted) return;

      if (result.success) {
        appLogger.i('${widget.type} purchase successful: ${result.transactionId}');
        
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
            content: Text(result.error ?? 'Purchase failed'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error confirming purchase: $e');
      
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
  
  
  /// Get bill-specific configuration (icon, title, labels)
  Map<String, dynamic> _getBillConfig(String type) {
    switch (type.toLowerCase()) {
      case 'airtime':
        return {
          'icon': Icons.phone,
          'title': 'Airtime Top-Up',
          'amountLabel': 'Recharge Amount',
        };
      case 'data':
        return {
          'icon': Icons.wifi,
          'title': 'Data Purchase',
          'amountLabel': 'Data Plan',
        };
      case 'electricity':
        return {
          'icon': Icons.bolt,
          'title': 'Electricity Payment',
          'amountLabel': 'Payment Amount',
        };
      case 'cable':
        return {
          'icon': Icons.tv,
          'title': 'Cable TV Subscription',
          'amountLabel': 'Subscription Amount',
        };
      case 'water':
        return {
          'icon': Icons.water_drop,
          'title': 'Water Bill Payment',
          'amountLabel': 'Payment Amount',
        };
      case 'betting':
        return {
          'icon': Icons.sports_soccer,
          'title': 'Betting Wallet Funding',
          'amountLabel': 'Funding Amount',
        };
      case 'recharge_pins':
      case 'rechargepin':
        return {
          'icon': Icons.pin,
          'title': 'Recharge Pin Purchase',
          'amountLabel': 'Purchase Amount',
        };
      default:
        return {
          'icon': Icons.payment,
          'title': 'Bill Payment',
          'amountLabel': 'Amount',
        };
    }
  }

  /// Build dynamic detail rows based on bill type and available data
  List<Widget> _buildDynamicDetailRows(bool isDark) {
    final List<Widget> rows = [];
    
    // Provider (for most bill types)
    if (widget.provider != null && widget.provider!.isNotEmpty) {
      rows.add(_DetailRow(
        icon: Icons.business,
        label: 'Provider',
        value: _formatProviderName(widget.provider!),
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Network (for airtime/data)
    if (widget.network != null) {
      rows.add(_DetailRow(
        icon: Icons.network_cell,
        label: 'Network',
        value: widget.network!.displayName,
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Phone Number (for airtime/data)
    if (widget.phone != null && widget.phone!.isNotEmpty) {
      rows.add(_DetailRow(
        icon: Icons.phone,
        label: 'Phone Number',
        value: widget.phone!,
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Meter Number (for electricity)
    if (widget.meterNumber != null && widget.meterNumber!.isNotEmpty) {
      rows.add(_DetailRow(
        icon: Icons.electric_meter,
        label: 'Meter Number',
        value: widget.meterNumber!,
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Meter Type (for electricity)
    if (widget.meterType != null && widget.meterType!.isNotEmpty) {
      rows.add(_DetailRow(
        icon: Icons.category,
        label: 'Meter Type',
        value: widget.meterType!.toUpperCase(),
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Smartcard (for cable)
    if (widget.smartcard != null && widget.smartcard!.isNotEmpty) {
      rows.add(_DetailRow(
        icon: Icons.credit_card,
        label: 'Smartcard/IUC Number',
        value: widget.smartcard!,
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Plan Name (for data/cable)
    if (widget.planName != null && widget.planName!.isNotEmpty && widget.type != 'airtime') {
      rows.add(_DetailRow(
        icon: Icons.subscriptions,
        label: widget.type == 'cable' ? 'Bouquet/Plan' : 'Plan',
        value: widget.planName!,
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Customer Name (for electricity/cable)
    if (widget.customerName != null && widget.customerName!.isNotEmpty) {
      rows.add(_DetailRow(
        icon: Icons.person,
        label: 'Customer Name',
        value: widget.customerName!,
      ));
      rows.add(const SizedBox(height: 16));
    }
    
    // Wallet Balance (always shown)
    rows.add(_DetailRow(
      icon: Icons.account_balance_wallet,
      label: 'Wallet Balance',
      value: ref.watch(accountBalanceProvider).when(
        data: (balance) => NumberFormat.currency(locale: 'en_NG', symbol: '₦').format(balance),
        loading: () => 'Loading...',
        error: (_, __) => 'Error',
      ),
    ));
    
    return rows;
  }

  String _formatProviderName(String provider) {
    final providerNames = {
      'ikeja-electric': 'Ikeja Electric (IKEDC)',
      'eko-electric': 'Eko Electric (EKEDC)',
      'abuja-electric': 'Abuja Electric (AEDC)',
      'enugu-electric': 'Enugu Electric (EEDC)',
      'ph-electric': 'Port Harcourt Electric (PHED)',
      'ibadan-electric': 'Ibadan Electric (IBEDC)',
      'kaduna-electric': 'Kaduna Electric',
      'kano-electric': 'Kano Electric',
      'jos-electric': 'Jos Electric (JED)',
      'aba-electric': 'Aba Electric',
      'benin-electric': 'Benin Electric (BEDC)',
    };
    return providerNames[provider] ?? provider;
  }
  
  String _formatCableProviderName(String provider) {
    final providerNames = {
      'dstv': 'DSTV',
      'gotv': 'GOtv',
      'startimes': 'Startimes',
      'dstvshomax': 'DSTV Showmax',
    };
    return providerNames[provider] ?? provider.toUpperCase();
  }
  
  String _formatNetworkName(String serviceId) {
    final networkNames = {
      'mtn': 'MTN',
      'airtel': 'Airtel',
      'glo': 'Glo',
      '9mobile': '9mobile',
    };
    return networkNames[serviceId.toLowerCase()] ?? serviceId.toUpperCase();
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _DetailRow({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon, 
          size: 18, 
          color: isDark ? Colors.grey[400] : Colors.grey[600],
        ),
        const SizedBox(width: 8),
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
              const SizedBox(height: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white : Colors.black87,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}