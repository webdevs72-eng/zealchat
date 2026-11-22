// Data Purchase Screen - StroWallet Integration
// Allows users to buy data bundles for any Nigerian mobile network

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../models/bill_payment_models.dart';
import '../providers/bill_payment_provider.dart';

class DataPurchaseScreen extends ConsumerStatefulWidget {
  const DataPurchaseScreen({super.key});

  @override
  ConsumerState<DataPurchaseScreen> createState() =>
      _DataPurchaseScreenState();
}

class _DataPurchaseScreenState extends ConsumerState<DataPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _phoneController = TextEditingController();
  DataServiceId? _selectedService;
  BillProduct? _selectedPlan;
  bool _saveAsBeneficiary = false;
  String _beneficiaryName = '';

  @override
  void dispose() {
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
          'Buy Data Bundle',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/bills/history?category=data'),
            tooltip: 'Data History',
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

              // Network Selection
              _buildSectionTitle('Select Network', isDark),
              const SizedBox(height: 12),
              _buildNetworkSelector(isDark),

              if (_selectedService != null) ...[
                const SizedBox(height: 24),

                // Phone Number Input
                _buildSectionTitle('Phone Number', isDark),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  maxLength: 11,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(11),
                  ],
                  decoration: InputDecoration(
                    hintText: 'Enter phone number',
                    prefixIcon: const Icon(Icons.phone_android_rounded),
                    suffixIcon: _phoneController.text.length == 11
                        ? IconButton(
                            icon: const Icon(Icons.check_circle),
                            color: AppColors.success,
                            onPressed: _validatePhoneNumber,
                          )
                        : null,
                    counterText: '',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter phone number';
                    }
                    if (value.length != 11) {
                      return 'Phone number must be 11 digits';
                    }
                    if (!value.startsWith('0')) {
                      return 'Phone number must start with 0';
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
                          'Validating phone number...',
                          style: TextStyle(fontSize: 12),
                        ),
                      ],
                    ),
                  ),

                if (validationState.result != null &&
                    (validationState.result!.isValid ?? false))
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.check_circle,
                            color: AppColors.success, size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            validationState.result!.customerName ??
                                'Phone number validated',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.success,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                if (validationState.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Icon(Icons.error_outline,
                            color: AppColors.danger, size: 16),
                        const SizedBox(width: 8),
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

                const SizedBox(height: 24),

                // Data Plans Selection
                _buildSectionTitle('Select Data Plan', isDark),
                const SizedBox(height: 12),
                _buildDataPlansSection(isDark),

                if (_selectedPlan != null) ...[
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
                  _buildTransactionSummary(_selectedPlan!, isDark),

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
                              'Buy Data Bundle',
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
                            'Data will be credited instantly to the phone number',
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

  Widget _buildNetworkSelector(bool isDark) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: DataServiceId.values.map((service) {
        final isSelected = _selectedService == service;
        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedService = service;
              _selectedPlan = null; // Reset selected plan
            });
            // Load products for selected service
            ref.read(selectedServiceIdProvider.notifier).state = service;
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.wifi_rounded,
                  color: isSelected
                      ? Colors.white
                      : (isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary),
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  service.displayName,
                  style: TextStyle(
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
        );
      }).toList(),
    );
  }

  Widget _buildDataPlansSection(bool isDark) {
    if (_selectedService == null) {
      return const SizedBox.shrink();
    }

    // Get products for selected service
    final productsAsync = ref.watch(
      billProductsByCategoryProvider(BillCategory.data),
    );

    return productsAsync.when(
      loading: () => _buildPlansLoading(isDark),
      error: (error, _) => _buildPlansError(error.toString(), isDark),
      data: (products) {
        // Filter products by selected service
        final servicePlans = products
            .where((p) => p.serviceId == _selectedService!.apiId)
            .toList();

        if (servicePlans.isEmpty) {
          return _buildEmptyPlans(isDark);
        }

        // Group plans by validity period or data size
        return Column(
          children: servicePlans.map((plan) {
            return _buildDataPlanCard(plan, isDark);
          }).toList(),
        );
      },
    );
  }

  Widget _buildDataPlanCard(BillProduct plan, bool isDark) {
    final isSelected = _selectedPlan?.id == plan.id;

    return GestureDetector(
      onTap: () => setState(() => _selectedPlan = plan),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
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
            // Plan Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.data_usage_rounded,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            // Plan Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    plan.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (plan.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      plan.description!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (plan.validity != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.schedule,
                          size: 12,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          plan.validity!,
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            // Price
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${NumberFormat('#,##0').format(plan.amount)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: AppColors.primary,
                    size: 20,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlansLoading(bool isDark) {
    return Column(
      children: List.generate(
        3,
        (index) => Container(
          height: 80,
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }

  Widget _buildPlansError(String error, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.error_outline, size: 48, color: AppColors.danger),
          const SizedBox(height: 12),
          const Text(
            'Failed to load data plans',
            style: TextStyle(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            error,
            style: const TextStyle(fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () =>
                ref.invalidate(billProductsByCategoryProvider(BillCategory.data)),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPlans(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: isDark ? AppColors.cardDark : AppColors.cardLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(Icons.inbox_outlined,
              size: 48,
              color:
                  isDark ? AppColors.textSecondaryDark : AppColors.textSecondary),
          const SizedBox(height: 12),
          Text(
            'No data plans available',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No plans found for ${_selectedService!.displayName}',
            style: TextStyle(
              fontSize: 12,
              color:
                  isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionSummary(BillProduct plan, bool isDark) {
    // Calculate fees (from profit settings, default 0%)
    final fee = 0.0; // Will be calculated by backend
    final total = plan.amount + fee;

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
          _buildSummaryRow('Data Plan', plan.name, isDark),
          const SizedBox(height: 8),
          _buildSummaryRow(
              'Amount', '₦${NumberFormat('#,##0.00').format(plan.amount)}', isDark),
          const SizedBox(height: 8),
          _buildSummaryRow(
              'Service Fee', '₦${NumberFormat('#,##0.00').format(fee)}', isDark),
          const Divider(height: 20),
          _buildSummaryRow('Total Amount',
              '₦${NumberFormat('#,##0.00').format(total)}', isDark,
              isBold: true),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value, bool isDark,
      {bool isBold = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w500,
            color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Future<void> _validatePhoneNumber() async {
    if (_phoneController.text.length != 11) return;
    if (_selectedService == null) {
      _showError('Please select a network');
      return;
    }

    await ref.read(customerValidationProvider.notifier).validateCustomer(
          category: BillCategory.data,
          provider: _selectedService!.displayName,
          customerId: _phoneController.text,
        );
  }

  Future<void> _handlePurchase() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedService == null) {
      _showError('Please select a network');
      return;
    }

    if (_selectedPlan == null) {
      _showError('Please select a data plan');
      return;
    }

    final walletBalance =
        ref.read(walletBalanceStreamProvider).valueOrNull ?? 0;

    if (_selectedPlan!.amount > walletBalance) {
      _showError('Insufficient wallet balance');
      return;
    }

    // Show confirmation dialog
    final confirmed = await _showConfirmationDialog(_selectedPlan!);
    if (!confirmed) return;

    // Process purchase
    final notifier = ref.read(purchaseNotifierProvider.notifier);
    await notifier.purchaseData(
      serviceId: _selectedService!,
      phone: _phoneController.text,
      variationCode: _selectedPlan!.id,
      amount: _selectedPlan!.amount,
    );

    final state = ref.read(purchaseNotifierProvider);

    if (state.result != null && state.result!.success) {
      // Save beneficiary if requested
      if (_saveAsBeneficiary) {
        await _saveBeneficiary();
      }

      // Show success and navigate to receipt
      if (mounted) {
        _showSuccess('Data purchased successfully!');
        context.push('/bills/receipt/${state.result!.transactionId}');
      }
    } else if (state.error != null) {
      _showError(state.error!);
    }
  }

  Future<bool> _showConfirmationDialog(BillProduct plan) async {
    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Purchase'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Network: ${_selectedService!.displayName}'),
                Text('Phone: ${_phoneController.text}'),
                Text('Plan: ${plan.name}'),
                Text('Amount: ₦${NumberFormat('#,##0.00').format(plan.amount)}'),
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
