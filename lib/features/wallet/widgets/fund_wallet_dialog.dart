import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../providers/checkout_providers.dart';

/// Dialog for funding wallet via checkout payment
class FundWalletDialog extends ConsumerStatefulWidget {
  const FundWalletDialog({super.key});

  @override
  ConsumerState<FundWalletDialog> createState() => _FundWalletDialogState();
}

class _FundWalletDialogState extends ConsumerState<FundWalletDialog> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  bool _isProcessing = false;

  // Quick amount options
  final List<double> _quickAmounts = [500, 1000, 2000, 5000, 10000];
  
  // Deposit fee configuration (fetched from admin_settings)
  String _depositFeeMode = 'none';
  double _depositFeeValue = 0.0;
  bool _isLoadingFees = true;

  @override
  void initState() {
    super.initState();
    _loadDepositFees();
  }

  Future<void> _loadDepositFees() async {
    try {
      print('🔄 [FundWallet] Loading deposit fee settings...');
      final firestore = FirebaseFirestore.instance;
      final doc = await firestore.collection('admin_settings').doc('default').get();
      
      print('📄 [FundWallet] Document exists: ${doc.exists}');
      if (doc.exists) {
        print('📊 [FundWallet] Raw data: ${doc.data()}');
      }
      
      if (doc.exists && mounted) {
        final mode = doc.data()?['deposit_fee_mode'] ?? 'none';
        final value = (doc.data()?['deposit_fee_value'] ?? 0.0).toDouble();
        
        print('✅ [FundWallet] Loaded deposit fee:');
        print('   Mode: $mode');
        print('   Value: $value');
        
        setState(() {
          _depositFeeMode = mode;
          _depositFeeValue = value;
          _isLoadingFees = false;
        });
      } else if (mounted) {
        print('⚠️ [FundWallet] No deposit fee document found');
        setState(() {
          _isLoadingFees = false;
        });
      }
    } catch (e) {
      print('❌ [FundWallet] Error loading deposit fees: $e');
      if (mounted) {
        setState(() {
          _isLoadingFees = false;
        });
      }
    }
  }
  
  double _calculateTotalFee(double amount) {
    double fee = 0.0;
    if (_depositFeeMode == 'percentage') {
      fee = (amount * _depositFeeValue) / 100;
      print('💰 [FundWallet] Fee calculation: $amount × $_depositFeeValue% = ₦$fee');
    } else if (_depositFeeMode == 'fixed') {
      fee = _depositFeeValue;
      print('💰 [FundWallet] Fee calculation: Fixed fee = ₦$fee');
    } else {
      print('💰 [FundWallet] Fee calculation: No fee (mode: $_depositFeeMode)');
    }
    return fee;
  }
  
  double _calculateNetAmount(double amount) {
    return amount - _calculateTotalFee(amount);
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isSmallScreen = screenWidth < 600 || screenHeight < 700;

    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      insetPadding: EdgeInsets.symmetric(
        horizontal: isSmallScreen ? 16 : 40,
        vertical: isSmallScreen ? 16 : 24,
      ),
      child: Container(
        width: isSmallScreen ? double.infinity : 500,
        constraints: BoxConstraints(
          maxHeight: screenHeight * 0.92, // Use 92% of screen height
          maxWidth: 600,
        ),
        child: SingleChildScrollView(
          child: Padding(
            padding: EdgeInsets.all(isSmallScreen ? 16 : 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(isSmallScreen ? 8 : 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFF3B82F6).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.account_balance_wallet,
                        color: const Color(0xFF3B82F6),
                        size: isSmallScreen ? 20 : 24,
                      ),
                    ),
                    SizedBox(width: isSmallScreen ? 8 : 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Fund Your Wallet',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 18 : 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Add money to your wallet',
                            style: TextStyle(
                              fontSize: isSmallScreen ? 12 : 13,
                              color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      iconSize: isSmallScreen ? 20 : 24,
                      onPressed: _isProcessing ? null : () => Navigator.pop(context),
                      padding: EdgeInsets.all(isSmallScreen ? 4 : 8),
                    ),
                  ],
                ),
                SizedBox(height: isSmallScreen ? 16 : 20),

                // Form
                Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Amount input
                      Text(
                        'Enter Amount',
                        style: TextStyle(
                          fontSize: isSmallScreen ? 13 : 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: isSmallScreen ? 6 : 8),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                      ],
                      onChanged: (value) {
                        setState(() {}); // Trigger rebuild to update fee calculation
                      },
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                      decoration: InputDecoration(
                        prefixText: '₦ ',
                        prefixStyle: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF3B82F6),
                        ),
                        hintText: '0',
                        filled: true,
                        fillColor: isDark ? const Color(0xFF1F2937) : const Color(0xFFF9FAFB),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide(
                            color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: const BorderSide(
                            color: Color(0xFF3B82F6),
                            width: 2,
                          ),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter an amount';
                        }
                        final amount = double.tryParse(value);
                        if (amount == null) {
                          return 'Invalid amount';
                        }
                        if (amount < 100) {
                          return 'Minimum amount is ₦100';
                        }
                        if (amount > 1000000) {
                          return 'Maximum amount is ₦1,000,000';
                        }
                        return null;
                      },
                    ),
                    SizedBox(height: isSmallScreen ? 6 : 8),
                    Text(
                      'Min: ₦100 • Max: ₦1,000,000',
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
                      ),
                    ),
                      SizedBox(height: isSmallScreen ? 12 : 20),

                      // Quick amount buttons
                    Text(
                      'Quick Select',
                      style: TextStyle(
                        fontSize: isSmallScreen ? 13 : 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(height: isSmallScreen ? 6 : 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _quickAmounts.map((amount) {
                        return _QuickAmountChip(
                          amount: amount,
                          isDark: isDark,
                          onTap: () {
                            _amountController.text = amount.toStringAsFixed(0);
                            setState(() {}); // Refresh to update fee calculation
                          },
                        );
                      }).toList(),
                    ),
                      const SizedBox(height: 20),

                      // Fee Breakdown (only show if amount entered and fees apply)
                    if (_amountController.text.isNotEmpty && !_isLoadingFees) ...[
                      Builder(
                        builder: (context) {
                          final amount = double.tryParse(_amountController.text) ?? 0;
                          if (amount < 100) return const SizedBox.shrink();
                          
                          final totalFee = _calculateTotalFee(amount);
                          final netAmount = _calculateNetAmount(amount);
                          
                          if (totalFee == 0) return const SizedBox.shrink();
                          
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Transaction Summary',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: isDark ? const Color(0xFF1F2937) : const Color(0xFFF9FAFB),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    _buildSummaryRow('Amount', '₦${amount.toStringAsFixed(2)}', isDark),
                                    const SizedBox(height: 8),
                                    _buildSummaryRow('Transaction Fee', '-₦${totalFee.toStringAsFixed(2)}', isDark, isNegative: true),
                                    const Divider(height: 16),
                                    _buildSummaryRow(
                                      'You will receive',
                                      '₦${netAmount.toStringAsFixed(2)}',
                                      isDark,
                                      isBold: true,
                                      color: const Color(0xFF10B981),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 20),
                            ],
                          );
                        },
                      ),
                    ],
                    ],
                  ),
                ),
                SizedBox(height: isSmallScreen ? 12 : 18),

                // Info box
                Container(
                padding: EdgeInsets.all(isSmallScreen ? 10 : 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF3B82F6).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: const Color(0xFF3B82F6).withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.info_outline,
                      size: 20,
                      color: Color(0xFF3B82F6),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'You\'ll be redirected to a secure payment page. Your wallet will be credited instantly after successful payment.',
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark ? const Color(0xFF93C5FD) : const Color(0xFF1E40AF),
                        ),
                      ),
                    ),
                  ],
                ),
                ),
                SizedBox(height: isSmallScreen ? 10 : 18),

                // Payment methods info (hide on very small screens to save space)
                if (!isSmallScreen || screenHeight > 700)
                Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Payment Methods',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _PaymentMethodItem(
                    isDark: isDark,
                    icon: Icons.credit_card,
                    label: 'Debit/Credit Card',
                  ),
                  const SizedBox(height: 6),
                  _PaymentMethodItem(
                    isDark: isDark,
                    icon: Icons.account_balance,
                    label: 'Bank Transfer',
                  ),
                  const SizedBox(height: 6),
                  _PaymentMethodItem(
                    isDark: isDark,
                    icon: Icons.phone_android,
                    label: 'USSD',
                  ),
                ],
                ),
                SizedBox(height: isSmallScreen ? 12 : 18),

                // Action buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isProcessing ? null : () => Navigator.pop(context),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF3B82F6),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _isProcessing ? null : _handleFundWallet,
                        child: _isProcessing
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                                ),
                              )
                            : Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: const [
                                  Icon(Icons.payment, size: 20, color: Colors.white),
                                  SizedBox(width: 8),
                                  Text(
                                    'Continue to Payment',
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Handle fund wallet button press
  Future<void> _handleFundWallet() async {
    if (!_formKey.currentState!.validate()) return;

    final amount = double.parse(_amountController.text);
    final fee = _calculateTotalFee(amount);

    final currentUser = ref.read(currentUserProvider);
    if (currentUser == null) {
      _showError('Please sign in to fund your wallet');
      return;
    }

    setState(() => _isProcessing = true);

    try {
      // Initiate checkout using the state notifier
      await ref.read(checkoutStateProvider.notifier).initiateCheckout(
            context: context,
            amount: amount,
            email: currentUser.email,
          );

      if (mounted) {
        // Close dialog
        Navigator.pop(context);

        // Don't show toast here - webview will show success/failure toast
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isProcessing = false);
        _showError('Failed to initiate payment: ${e.toString()}');
      }
    }
  }

  /// Show error message
  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  /// Build summary row for fee breakdown
  Widget _buildSummaryRow(String label, String value, bool isDark, {bool isNegative = false, bool isBold = false, Color? color}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isBold ? 15 : 13,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isBold ? 16 : 14,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            color: color ?? (isNegative ? Colors.red : (isDark ? Colors.white : Colors.black87)),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Quick amount chip widget
class _QuickAmountChip extends StatelessWidget {
  final double amount;
  final bool isDark;
  final VoidCallback onTap;

  const _QuickAmountChip({
    required this.amount,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1F2937) : Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
          ),
        ),
        child: Text(
          '₦${_formatAmount(amount)}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount >= 1000) {
      return '${(amount / 1000).toStringAsFixed(0)}K';
    }
    return amount.toStringAsFixed(0);
  }
}

/// Payment method item widget
class _PaymentMethodItem extends StatelessWidget {
  final bool isDark;
  final IconData icon;
  final String label;

  const _PaymentMethodItem({
    required this.isDark,
    required this.icon,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 16,
          color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
        ),
        const SizedBox(width: 8),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
          ),
        ),
      ],
    );
  }
}
