// Cable TV Purchase Screen - StroWallet Integration
// Allows users to buy cable TV subscriptions (DSTV, GOtv, Startimes)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../models/bill_payment_models.dart';
import '../providers/bill_payment_provider.dart';

class CableTVPurchaseScreen extends ConsumerStatefulWidget {
  const CableTVPurchaseScreen({super.key});

  @override
  ConsumerState<CableTVPurchaseScreen> createState() =>
      _CableTVPurchaseScreenState();
}

class _CableTVPurchaseScreenState extends ConsumerState<CableTVPurchaseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _smartcardController = TextEditingController();
  CableTVProvider? _selectedProvider;
  BillProduct? _selectedPackage;
  bool _saveAsBeneficiary = false;
  String _beneficiaryName = '';

  @override
  void dispose() {
    _smartcardController.dispose();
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
          'Cable TV Subscription',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.history_rounded),
            onPressed: () => context.push('/bills/history?category=cable'),
            tooltip: 'Cable TV History',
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

              // Provider Selection
              _buildSectionTitle('Select Provider', isDark),
              const SizedBox(height: 12),
              _buildProviderSelector(isDark),

              if (_selectedProvider != null) ...[
                const SizedBox(height: 24),

                // Smartcard/IUC Number Input
                _buildSectionTitle('Smartcard / IUC Number', isDark),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _smartcardController,
                  keyboardType: TextInputType.number,
                  maxLength: 11,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                  ],
                  decoration: InputDecoration(
                    hintText: 'Enter smartcard or IUC number',
                    prefixIcon: const Icon(Icons.credit_card_rounded),
                    suffixIcon: _smartcardController.text.length >= 10
                        ? IconButton(
                            icon: const Icon(Icons.check_circle),
                            color: AppColors.success,
                            onPressed: _validateSmartcard,
                          )
                        : null,
                    counterText: '',
                    helperText:
                        'Enter your ${_selectedProvider!.displayName} smartcard number',
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter smartcard number';
                    }
                    if (value.length < 10) {
                      return 'Smartcard number must be at least 10 digits';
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
                          'Validating smartcard...',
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
                                  'Customer Verified',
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
                                if (validationState.result!.currentBouquet !=
                                    null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Current: ${validationState.result!.currentBouquet}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppColors.success,
                                    ),
                                  ),
                                ],
                                if (validationState.result!.dueDate != null) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    'Due: ${validationState.result!.dueDate}',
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

                // Subscription Packages
                _buildSectionTitle('Select Package', isDark),
                const SizedBox(height: 12),
                _buildPackagesSection(isDark),

                if (_selectedPackage != null) ...[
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
                  _buildTransactionSummary(_selectedPackage!, isDark),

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
                              'Subscribe Now',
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
                            'Your subscription will be activated immediately',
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
    return Column(
      children: CableTVProvider.values.map((provider) {
        final isSelected = _selectedProvider == provider;
        return GestureDetector(
          onTap: () {
            setState(() {
              _selectedProvider = provider;
              _selectedPackage = null; // Reset selected package
            });
            // Load packages for selected provider
            ref.read(selectedCableTVProvider.notifier).state = provider;
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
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
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: _getProviderColor(provider).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.tv_rounded,
                    color: _getProviderColor(provider),
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        provider.displayName,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: isDark
                              ? AppColors.textPrimaryDark
                              : AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _getProviderDescription(provider),
                        style: TextStyle(
                          fontSize: 12,
                          color: isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  Icon(
                    Icons.check_circle,
                    color: AppColors.primary,
                    size: 24,
                  ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildPackagesSection(bool isDark) {
    if (_selectedProvider == null) {
      return const SizedBox.shrink();
    }

    // Get packages for selected provider
    final packagesAsync = ref.watch(
      billProductsByCategoryProvider(BillCategory.cable),
    );

    return packagesAsync.when(
      loading: () => _buildPackagesLoading(isDark),
      error: (error, _) => _buildPackagesError(error.toString(), isDark),
      data: (packages) {
        // Filter packages by selected provider
        final providerPackages = packages
            .where((p) => p.serviceId == _selectedProvider!.serviceId)
            .toList();

        if (providerPackages.isEmpty) {
          return _buildEmptyPackages(isDark);
        }

        return Column(
          children: providerPackages.map((package) {
            return _buildPackageCard(package, isDark);
          }).toList(),
        );
      },
    );
  }

  Widget _buildPackageCard(BillProduct package, bool isDark) {
    final isSelected = _selectedPackage?.id == package.id;

    return GestureDetector(
      onTap: () => setState(() => _selectedPackage = package),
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
            // Package Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                Icons.video_library_rounded,
                color: AppColors.primary,
                size: 24,
              ),
            ),
            const SizedBox(width: 16),
            // Package Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    package.name,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  if (package.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      package.description!,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                  ],
                  if (package.validity != null) ...[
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
                          package.validity!,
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
                  '₦${NumberFormat('#,##0').format(package.amount)}',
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

  Widget _buildPackagesLoading(bool isDark) {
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

  Widget _buildPackagesError(String error, bool isDark) {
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
            'Failed to load packages',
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
                ref.invalidate(billProductsByCategoryProvider(BillCategory.cable)),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPackages(bool isDark) {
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
            'No packages available',
            style: TextStyle(
              fontWeight: FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'No packages found for ${_selectedProvider!.displayName}',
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

  Widget _buildTransactionSummary(BillProduct package, bool isDark) {
    final fee = 0.0; // Will be calculated by backend
    final total = package.amount + fee;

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
          _buildSummaryRow('Package', package.name, isDark),
          const SizedBox(height: 8),
          _buildSummaryRow(
              'Amount', '₦${NumberFormat('#,##0.00').format(package.amount)}', isDark),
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
        Flexible(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isBold ? FontWeight.w700 : FontWeight.w600,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
            textAlign: TextAlign.end,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Color _getProviderColor(CableTVProvider provider) {
    switch (provider) {
      case CableTVProvider.dstv:
        return const Color(0xFF0033A0);
      case CableTVProvider.gotv:
        return const Color(0xFFE60000);
      case CableTVProvider.startimes:
        return const Color(0xFFFF6600);
      case CableTVProvider.showmax:
        return const Color(0xFF1E0033);
    }
  }

  String _getProviderDescription(CableTVProvider provider) {
    switch (provider) {
      case CableTVProvider.dstv:
        return 'Premium satellite TV service';
      case CableTVProvider.gotv:
        return 'Affordable digital TV service';
      case CableTVProvider.startimes:
        return 'Digital satellite television';
      case CableTVProvider.showmax:
        return 'Premium streaming service';
    }
  }

  Future<void> _validateSmartcard() async {
    if (_smartcardController.text.length < 10) return;
    if (_selectedProvider == null) {
      _showError('Please select a provider');
      return;
    }

    await ref.read(customerValidationProvider.notifier).validateCustomer(
          category: BillCategory.cable,
          provider: _selectedProvider!.displayName,
          customerId: _smartcardController.text,
        );
  }

  Future<void> _handlePurchase() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedProvider == null) {
      _showError('Please select a provider');
      return;
    }

    if (_selectedPackage == null) {
      _showError('Please select a package');
      return;
    }

    // Validate smartcard first
    if (ref.read(customerValidationProvider).result == null ||
        !(ref.read(customerValidationProvider).result!.isValid ?? false)) {
      _showError('Please validate your smartcard number first');
      return;
    }

    final walletBalance =
        ref.read(walletBalanceStreamProvider).valueOrNull ?? 0;

    if (_selectedPackage!.amount > walletBalance) {
      _showError('Insufficient wallet balance');
      return;
    }

    // Show confirmation dialog
    final confirmed = await _showConfirmationDialog(_selectedPackage!);
    if (!confirmed) return;

    // Process purchase
    final notifier = ref.read(purchaseNotifierProvider.notifier);
    await notifier.purchaseCableTV(
      serviceId: _selectedProvider!,
      smartcardNumber: _smartcardController.text,
      variationCode: _selectedPackage!.id,
      amount: _selectedPackage!.amount,
      phone: '', // Phone number for cable TV purchase (optional)
    );

    final state = ref.read(purchaseNotifierProvider);

    if (state.result != null && state.result!.success) {
      // Save beneficiary if requested
      if (_saveAsBeneficiary) {
        await _saveBeneficiary();
      }

      // Show success and navigate to receipt
      if (mounted) {
        _showSuccess('Subscription purchased successfully!');
        context.push('/bills/receipt/${state.result!.transactionId}');
      }
    } else if (state.error != null) {
      _showError(state.error!);
    }
  }

  Future<bool> _showConfirmationDialog(BillProduct package) async {
    final validation = ref.read(customerValidationProvider).result;

    return await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Confirm Subscription'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Provider: ${_selectedProvider!.displayName}'),
                Text('Smartcard: ${_smartcardController.text}'),
                if (validation?.customerName != null)
                  Text('Customer: ${validation!.customerName}'),
                Text('Package: ${package.name}'),
                Text('Amount: ₦${NumberFormat('#,##0.00').format(package.amount)}'),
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
