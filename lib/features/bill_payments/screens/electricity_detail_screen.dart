/**
 * Electricity Detail Screen
 * 
 * Form for purchasing electricity tokens
 * Includes meter validation and customer info display
 * Preserves exact UI/UX from old system
 */

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../constants/providers.dart';
import '../services/bill_payment_service.dart';
import '../services/provider_service.dart';

class ElectricityDetailScreen extends ConsumerStatefulWidget {
  const ElectricityDetailScreen({super.key});

  @override
  ConsumerState<ElectricityDetailScreen> createState() => _ElectricityDetailScreenState();
}

class _ElectricityDetailScreenState extends ConsumerState<ElectricityDetailScreen> {
  final _meterController = TextEditingController();
  final _amountController = TextEditingController();
  String _selectedDisco = 'ekedc';
  String _selectedMeterType = 'prepaid';
  bool _validating = false;
  Map<String, dynamic>? _customerInfo;

  @override
  void dispose() {
    _meterController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _validateMeter() async {
    if (_meterController.text.isEmpty) {
      _showError('Please enter meter number');
      return;
    }

    setState(() {
      _validating = true;
      _customerInfo = null;
    });

    try {
      final service = ref.read(providerServiceProvider);
      final result = await service.validateElectricityMeter(
        meterNumber: _meterController.text,
        disco: _selectedDisco,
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
        _showError(result.errorMessage ?? 'Invalid meter number');
      }
    } catch (e) {
      setState(() => _validating = false);
      _showError('Failed to validate meter number');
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
        title: const Text('Electricity'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            
            // Disco Selection
            Text(
              'Distribution Company',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  isExpanded: true,
                  value: _selectedDisco,
                  items: ElectricityDiscos.all.map((disco) {
                    return DropdownMenuItem(
                      value: disco.id,
                      child: Text(disco.name),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _selectedDisco = value!;
                      _customerInfo = null;
                    });
                  },
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Meter Type
            Text(
              'Meter Type',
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
                  child: _buildMeterTypeChip('prepaid', 'Prepaid', isDark),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildMeterTypeChip('postpaid', 'Postpaid', isDark),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Meter Number
            Text(
              'Meter Number',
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
                    controller: _meterController,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                    ],
                    decoration: InputDecoration(
                      hintText: 'Enter meter number',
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
                  onPressed: _validating ? null : _validateMeter,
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
                          if (_customerInfo!['address'] != null)
                            Text(
                              _customerInfo!['address'],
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
            
            // Amount
            Text(
              'Amount',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
              ],
              decoration: InputDecoration(
                hintText: '₦1,000 - ₦100,000',
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                prefixText: '₦ ',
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
            
            const SizedBox(height: 16),
            
            // Quick Amount Buttons
            Wrap(
              spacing: 8,
              children: [1000, 2000, 5000, 10000].map((amount) {
                return OutlinedButton(
                  onPressed: () {
                    setState(() {
                      _amountController.text = amount.toString();
                    });
                  },
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                      color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                  child: Text('₦$amount'),
                );
              }).toList(),
            ),
            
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

  Widget _buildMeterTypeChip(String type, String label, bool isDark) {
    final selected = _selectedMeterType == type;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedMeterType = type;
          _customerInfo = null;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark ? AppColors.cardDark : AppColors.cardLight),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected
                ? Colors.white
                : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  void _handleContinue() {
    // Validate inputs
    if (_meterController.text.isEmpty) {
      _showError('Please enter meter number');
      return;
    }

    if (_customerInfo == null) {
      _showError('Please validate meter number first');
      return;
    }

    if (_amountController.text.isEmpty) {
      _showError('Please enter amount');
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount < 1000 || amount > 100000) {
      _showError('Amount must be between ₦1,000 and ₦100,000');
      return;
    }

    // Navigate to summary screen
    context.push(
      '/bills/summary',
      extra: {
        'billType': 'electricity',
        'disco': _selectedDisco,
        'meterType': _selectedMeterType,
        'meterNumber': _meterController.text,
        'customerName': _customerInfo!['name'],
        'amount': amount,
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
