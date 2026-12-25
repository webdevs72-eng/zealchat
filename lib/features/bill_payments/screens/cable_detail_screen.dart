/**
 * Cable TV Detail Screen
 * 
 * Form for purchasing cable TV subscriptions
 * Includes smartcard validation and package selection
 * Preserves exact UI/UX from old system
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../constants/providers.dart';
import '../models/bill_payment_models.dart';
import '../services/bill_payment_service.dart';
import '../services/provider_service.dart';

class CableDetailScreen extends ConsumerStatefulWidget {
  const CableDetailScreen({super.key});

  @override
  ConsumerState<CableDetailScreen> createState() => _CableDetailScreenState();
}

class _CableDetailScreenState extends ConsumerState<CableDetailScreen> {
  final _smartcardController = TextEditingController();
  String _selectedProvider = 'dstv';
  String? _selectedPackageId;
  List<CablePackage> _packages = [];
  bool _loadingPackages = false;
  bool _validating = false;
  Map<String, dynamic>? _customerInfo;

  @override
  void initState() {
    super.initState();
    _loadPackages();
  }

  @override
  void dispose() {
    _smartcardController.dispose();
    super.dispose();
  }

  Future<void> _loadPackages() async {
    setState(() => _loadingPackages = true);
    try {
      final service = ref.read(providerServiceProvider);
      final packages = await service.fetchCablePlans(_selectedProvider);
      
      setState(() {
        _packages = packages;
        _loadingPackages = false;
      });
    } catch (e) {
      setState(() => _loadingPackages = false);
      _showError('Failed to load packages');
    }
  }

  Future<void> _validateSmartcard() async {
    if (_smartcardController.text.isEmpty) {
      _showError('Please enter smartcard number');
      return;
    }

    setState(() {
      _validating = true;
      _customerInfo = null;
    });

    try {
      final service = ref.read(providerServiceProvider);
      final result = await service.validateCableSmartcard(
        smartcard: _smartcardController.text,
        cableProvider: _selectedProvider,
      );

      if (result.isValid) {
        setState(() {
          _customerInfo = {
            'name': result.customerName,
            'address': result.customerAddress,
          };
          _validating = false;
        });
      } else {
        setState(() => _validating = false);
        _showError(result.errorMessage ?? 'Invalid smartcard number');
      }
    } catch (e) {
      setState(() => _validating = false);
      _showError('Failed to validate smartcard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: const Text('Cable TV'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            
            // Provider Selection
            Text(
              'Service Provider',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: CableTvProviders.all.map((provider) {
                final selected = _selectedProvider == provider.id;
                return GestureDetector(
                  onTap: () {
                    setState(() {
                      _selectedProvider = provider.id;
                      _selectedPackageId = null;
                      _customerInfo = null;
                    });
                    _loadPackages();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : (isDark ? AppColors.cardDark : AppColors.cardLight),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                    ),
                    child: Text(
                      provider.name,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: selected
                            ? Colors.white
                            : (isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            
            const SizedBox(height: 20),
            
            // Smartcard Number
            Text(
              'Smartcard / IUC Number',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _smartcardController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      hintText: 'Enter smartcard number',
                      filled: true,
                      fillColor: isDark ? AppColors.cardDark : Colors.white,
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
                    onChanged: (_) {
                      setState(() => _customerInfo = null);
                    },
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _validating ? null : _validateSmartcard,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _validating
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            valueColor: AlwaysStoppedAnimation(Colors.white),
                          ),
                        )
                      : const Text(
                          'Validate',
                          style: TextStyle(color: Colors.white),
                        ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Customer Info Card
            if (_customerInfo != null)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.success.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: AppColors.success.withOpacity(0.3),
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.check_circle_rounded,
                      color: AppColors.success,
                      size: 20,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _customerInfo!['name'] ?? 'Customer',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                          if (_customerInfo!['status'] != null)
                            Text(
                              'Status: ${_customerInfo!['status']}',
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
                  ],
                ),
              ),
            
            const SizedBox(height: 20),
            
            // Packages
            Text(
              'Select Package',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            
            if (_loadingPackages)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_packages.isEmpty)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    'No packages available',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ..._packages.map((package) {
                final selected = _selectedPackageId == package.packageId;
                return GestureDetector(
                  onTap: () => setState(() => _selectedPackageId = package.packageId),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary.withOpacity(0.1)
                          : (isDark ? AppColors.cardDark : AppColors.cardLight),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: selected
                            ? AppColors.primary
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                package.name,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? AppColors.textPrimaryDark
                                      : AppColors.textPrimary,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Valid for ${package.validity}',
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
                        Text(
                          '₦${package.amount.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: selected
                                ? AppColors.primary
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
            
            const SizedBox(height: 32),
            
            // Continue Button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _handleContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Continue',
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

  void _handleContinue() {
    // Validate inputs
    if (_smartcardController.text.isEmpty) {
      _showError('Please enter smartcard number');
      return;
    }

    if (_customerInfo == null) {
      _showError('Please validate smartcard number first');
      return;
    }

    if (_selectedPackageId == null) {
      _showError('Please select a package');
      return;
    }

    final selectedPackage = _packages.firstWhere((p) => p.packageId == _selectedPackageId);

    // Navigate to summary screen
    context.push(
      '/bills/summary',
      extra: {
        'billType': 'cable',
        'provider': _selectedProvider,
        'smartcard': _smartcardController.text,
        'customerName': _customerInfo!['name'],
        'packageId': _selectedPackageId,
        'packageName': selectedPackage.name,
        'amount': selectedPackage.amount,
      },
    );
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



