// Electricity Purchase Screen - StroWallet Integration
// Allows users to buy electricity for any Nigerian distribution company

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../models/bill_payment_models.dart';
import '../providers/bill_payment_provider.dart';

class ElectricityPurchaseScreen extends ConsumerStatefulWidget {
  const ElectricityPurchaseScreen({super.key});

  @override
  ConsumerState<ElectricityPurchaseScreen> createState() =>
      _ElectricityPurchaseScreenState();
}

class _ElectricityPurchaseScreenState
    extends ConsumerState<ElectricityPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _meterNumberController = TextEditingController();
  final _amountController = TextEditingController();
  final _phoneController = TextEditingController();
  ElectricityProvider? _selectedProvider;
  MeterType? _selectedMeterType;
  bool _saveAsBeneficiary = false;
  String _beneficiaryName = '';

  @override
  void dispose() {
    _meterNumberController.dispose();
    _amountController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletBalanceAsync = ref.watch(walletBalanceStreamProvider);
    final validationState = ref.watch(customerValidationProvider);
    final purchaseState = ref.watch(purchaseNotifierProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        title: const Text(
          'Buy Electricity',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/bills/history?category=electricity'),
            tooltip: 'Electricity History',
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Wallet Balance Card
              walletBalanceAsync.when(
                loading: () => _buildBalanceCardSkeleton(isDark),
                error: (_, __) => _buildBalanceCardError(isDark),
                data: (balance) => _buildBalanceCard(balance, isDark),
              ),

              const SizedBox(height: 24),

              // Distribution Company Selection
              _buildSectionTitle('Select Distribution Company (DISCO)', isDark),
              const SizedBox(height: 12),
              _buildProviderSelector(isDark),

              if (_selectedProvider != null) ...[
                const SizedBox(height: 24),

                // Meter Type Selection
                _buildSectionTitle('Meter Type', isDark),
                const SizedBox(height: 12),
                _buildMeterTypeSelector(isDark),

                if (_selectedMeterType != null) ...[
                  const SizedBox(height: 24),

                  // Meter Number Input
                  _buildSectionTitle('Meter Number', isDark),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _meterNumberController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      hintText: 'Enter meter number',
                      prefixIcon: const Icon(Icons.electric_meter_rounded),
                      suffixIcon: _meterNumberController.text.length >= 10
                          ? IconButton(
                              icon: const Icon(Icons.check_circle),
                              color: AppColors.success,
                              onPressed: _validateMeterNumber,
                            )
                          : null,
                      helperText: 'Enter your ${_selectedMeterType!.displayName} meter number',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter meter number';
                      }
                      if (value.length < 10) {
                        return 'Meter number must be at least 10 digits';
                      }
                      return null;
                    },
                    onChanged: (value) => setState(() {}),
                  ),

                  // Validation Result
                  if (validationState.isValidating)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Text(
                            'Validating meter number...',
                            style: TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),

                  if (validationState.result != null &&
                      (validationState.result!.isValid ?? false))
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.success),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: AppColors.success, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Meter Verified',
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.success,
                                    ),
                                  ),
                                  if (validationState.result!.customerName !=
                                      null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      validationState.result!.customerName!,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ],
                                  if (validationState.result!.address != null) ...[
                                    const SizedBox(height: 2),
                                    Text(
                                      validationState.result!.address!,
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: AppColors.success,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  if (validationState.error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.danger.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: AppColors.danger),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error_outline,
                                color: AppColors.danger, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                validationState.error!,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: AppColors.danger,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                  const SizedBox(height: 24),

                  // Amount Input
                  _buildSectionTitle('Amount', isDark),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _amountController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Enter amount',
                      prefixIcon: Icon(Icons.payments_outlined),
                      prefixText: '₦ ',
                      helperText: 'Minimum: ₦1,000 | Maximum: ₦100,000',
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Please enter amount';
                      }
                      final amount = double.tryParse(value);
                      if (amount == null || amount <= 0) {
                        return 'Please enter valid amount';
                      }
                      if (amount < 1000) {
                        return 'Minimum amount is ₦1,000';
                      }
                      if (amount > 100000) {
                        return 'Maximum amount is ₦100,000';
                      }
                      return null;
                    },
                    onChanged: (value) => setState(() {}),
                  ),

                  const SizedBox(height: 16),

                  // Quick Amount Buttons
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [1000, 2000, 5000, 10000, 20000, 50000].map((amount) {
                      return _buildQuickAmountButton(amount, isDark);
                    }).toList(),
                  ),

                  const SizedBox(height: 24),

                  // Phone Number (Optional)
                  _buildSectionTitle('Phone Number (Optional)', isDark),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    maxLength: 11,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(11),
                    ],
                    decoration: const InputDecoration(
                      hintText: 'Enter phone number',
                      prefixIcon: Icon(Icons.phone_android_rounded),
                      helperText: 'For transaction notifications',
                      counterText: '',
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Save Beneficiary Option
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Checkbox(
                              value: _saveAsBeneficiary,
                              onChanged: (value) {
                                setState(
                                    () => _saveAsBeneficiary = value ?? false);
                              },
                            ),
                            const Expanded(
                              child: Text(
                                'Save as beneficiary',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                        if (_saveAsBeneficiary) ...[
                          const SizedBox(height: 12),
                          TextFormField(
                            decoration: const InputDecoration(
                              hintText: 'Enter beneficiary name (optional)',
                              prefixIcon: Icon(Icons.person_outline),
                            ),
                            onChanged: (value) => _beneficiaryName = value,
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Transaction Summary
                  if (_amountController.text.isNotEmpty &&
                      double.tryParse(_amountController.text) != null)
                    _buildTransactionSummary(
                      double.parse(_amountController.text),
                      isDark,
                    ),

                  const SizedBox(height: 24),

                  // Purchase Button
                  SizedBox(
                    width: double.infinity,
                    height: 54,
                    child: ElevatedButton(
                      onPressed: purchaseState.isProcessing
                          ? null
                          : _handlePurchase,
                      child: purchaseState.isProcessing
                          ? const SizedBox(
                              height: 20,
                              width: 20,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Buy Electricity',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Info Card
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline,
                            color: AppColors.primary, size: 20),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Your electricity token will be sent via SMS and displayed on the receipt',
                            style: TextStyle(fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title, bool isDark) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.w700,
        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
      ),
    );
  }

  Widget _buildBalanceCard(double balance, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: AppColors.gradientWallet,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          const Icon(Icons.account_balance_wallet,
              color: Colors.white, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Wallet Balance',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  '₦${NumberFormat('#,##0.00').format(balance)}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBalanceCardSkeleton(bool isDark) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
      ),
    );
  }

  Widget _buildBalanceCardError(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Text('Failed to load wallet balance'),
    );
  }

  Widget _buildProviderSelector(bool isDark) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.5,
      ),
      itemCount: ElectricityProvider.values.length,
      itemBuilder: (context, index) {
        final provider = ElectricityProvider.values[index];
        final isSelected = _selectedProvider == provider;

        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedProvider = provider;
              _selectedMeterType = null; // Reset meter type
            });
            ref.read(selectedElectricityProvider.notifier).state = provider;
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withValues(alpha: 0.1)
                  : (isDark ? AppColors.cardDark : AppColors.cardLight),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? AppColors.primary
                    : (isDark ? AppColors.borderDark : AppColors.borderLight),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.bolt_rounded,
                  color: isSelected
                      ? AppColors.primary
                      : AppColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    provider.displayName,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: AppColors.primary,
                    size: 16,
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMeterTypeSelector(bool isDark) {
    return Row(
      children: MeterType.values.map((type) {
        final isSelected = _selectedMeterType == type;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() => _selectedMeterType = type);
              ref.read(selectedMeterTypeProvider.notifier).state = type;
            },
            child: Container(
              margin: EdgeInsets.only(
                right: type == MeterType.prepaid ? 8 : 0,
              ),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primary
                    : (isDark ? AppColors.cardDark : AppColors.cardLight),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isSelected
                      ? AppColors.primary
                      : (isDark ? AppColors.borderDark : AppColors.borderLight),
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    type == MeterType.prepaid
                        ? Icons.electric_meter_rounded
                        : Icons.receipt_long_rounded,
                    color: isSelected
                        ? Colors.white
                        : (isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimary),
                    size: 28,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    type.displayName,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: isSelected
                          ? Colors.white
                          : (isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildQuickAmountButton(int amount, bool isDark) {
    return GestureDetector(
      onTap: () => _amountController.text = amount.toString(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: isDark ? AppColors.primarySurfaceDark : AppColors.primarySurface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
        ),
        child: Text(
          '₦${NumberFormat('#,##0').format(amount)}',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: isDark ? AppColors.primaryLight : AppColors.primary,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionSummary(double amount, bool isDark) {
    final fee = 0.0; // Will be calculated by backend
    final total = amount + fee;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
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
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          _buildSummaryRow('Electricity Units', amount, isDark),
          const SizedBox(height: 8),
          _buildSummaryRow('Service Fee', fee, isDark),
          const Divider(height: 20),
          _buildSummaryRow('Total Amount', total, isDark, isBold: true),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, bool isDark,
      {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
        Text(
          '₦${NumberFormat('#,##0.00').format(amount)}',
          style: TextStyle(
            fontSize: 14,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Future<void> _validateMeterNumber() async {
    if (_meterNumberController.text.length < 10) return;
    if (_selectedProvider == null || _selectedMeterType == null) {
      _showError('Please select provider and meter type');
      return;
    }

    await ref.read(customerValidationProvider.notifier).validateCustomer(
          category: BillCategory.electricity,
          provider: _selectedProvider!.displayName,
          customerId: _meterNumberController.text,
          meterType: _selectedMeterType,
        );
  }

  Future<void> _handlePurchase() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedProvider == null) {
      _showError('Please select a distribution company');
      return;
    }

    if (_selectedMeterType == null) {
      _showError('Please select meter type');
      return;
    }

    // Validate meter first
    if (ref.read(customerValidationProvider).result == null ||
        !(ref.read(customerValidationProvider).result!.isValid ?? false)) {
      _showError('Please validate your meter number first');
      return;
    }

    final amount = double.parse(_amountController.text);
    final walletBalance =
        ref.read(walletBalanceStreamProvider).valueOrNull ?? 0;

    if (amount > walletBalance) {
      _showError('Insufficient wallet balance');
      return;
    }

    // Show confirmation dialog
    final confirmed = await _showConfirmationDialog(amount);
    if (!confirmed) return;

    // Process purchase
    final notifier = ref.read(purchaseNotifierProvider.notifier);
    await notifier.purchaseElectricity(
      serviceId: _selectedProvider!,
      meterNumber: _meterNumberController.text,
      meterType: _selectedMeterType!,
      amount: amount,
      phone: _phoneController.text,
    );

    final state = ref.read(purchaseNotifierProvider);

    if (state.result != null && state.result!.success) {
      // Save beneficiary if requested
      if (_saveAsBeneficiary) {
        await _saveBeneficiary();
      }

      // Show success and navigate to receipt
      if (mounted) {
        _showSuccess('Electricity purchased successfully!');
        context.push('/bills/receipt/${state.result!.transactionId}');
      }
    } else if (state.error != null) {
      _showError(state.error!);
    }
  }

  Future<bool> _showConfirmationDialog(double amount) async {
    final validation = ref.read(customerValidationProvider).result;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Purchase'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('DISCO: ${_selectedProvider!.displayName}'),
                Text('Meter Type: ${_selectedMeterType!.displayName}'),
                Text('Meter Number: ${_meterNumberController.text}'),
                if (validation?.customerName != null)
                  Text('Customer: ${validation!.customerName}'),
                Text('Amount: ₦${NumberFormat('#,##0.00').format(amount)}'),
                const SizedBox(height: 12),
                const Text(
                  'Are you sure you want to proceed?',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Confirm'),
              ),
            ],
          ),
        ) ??
        false;
  }

  Future<void> _saveBeneficiary() async {
    // Beneficiary saving is handled by the backend
    // This method is retained for future use
    debugPrint('Beneficiary save functionality will be implemented in future');
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.danger,
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: AppColors.success,
      ),
    );
  }
}
