import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/navigation_helper.dart';
import '../../authentication/providers/auth_providers.dart';
import '../providers/bill_providers.dart';
import '../providers/bill_payment_provider.dart';
import '../models/bill_payment_models.dart';
import '../../pin/services/pin_service.dart';

// ── Airtime Screen ──────────────────────────────────────────────────────────

class AirtimeBillScreen extends ConsumerStatefulWidget {
  const AirtimeBillScreen({super.key});

  @override
  ConsumerState<AirtimeBillScreen> createState() => _AirtimeBillScreenState();
}

class _AirtimeBillScreenState extends ConsumerState<AirtimeBillScreen> {
  final _phoneCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _selectedNetwork = 'mtn';
  bool _isProcessing = false;

  @override
  void dispose() {
    _phoneCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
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
        title: const Text('Airtime Top-Up'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 8),
            Text('Network',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: ['mtn', 'airtel', 'glo', 'etisalat'].map((network) {
                final selected = _selectedNetwork == network;
                return GestureDetector(
                  onTap: () => setState(() => _selectedNetwork = network),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primary
                          : (isDark ? AppColors.cardDark : AppColors.cardLight),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected ? AppColors.primary : (isDark ? AppColors.borderDark : AppColors.borderLight),
                      ),
                    ),
                    child: Text(network.toUpperCase(),
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: selected
                              ? Colors.white
                              : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text('Phone Number',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: '08012345678',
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
            ),
            const SizedBox(height: 20),
            Text('Amount',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: '₦50 - ₦50,000',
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
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              children: [100, 500, 1000, 2000, 5000].map((amt) {
                return GestureDetector(
                  onTap: () => _amountCtrl.text = amt.toString(),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: isDark ? AppColors.cardDark : AppColors.cardLight,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: isDark ? AppColors.borderDark : AppColors.borderLight,
                      ),
                    ),
                    child: Text('₦$amt',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                        )),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Pay with Wallet',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        )),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processPayment() async {
    appLogger.i('═══════════════════════════════════════════════════════════');
    appLogger.i('🎯 [AIRTIME] _processPayment() called');
    appLogger.i('═══════════════════════════════════════════════════════════');
    
    if (_phoneCtrl.text.isEmpty || _amountCtrl.text.isEmpty) {
      appLogger.w('⚠️ [AIRTIME] Validation failed: Empty fields');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    appLogger.i('📊 [AIRTIME] Input values:');
    appLogger.i('   Network: $_selectedNetwork');
    appLogger.i('   Phone: ${_phoneCtrl.text}');
    appLogger.i('   Amount: ${_amountCtrl.text}');

    setState(() => _isProcessing = true);
    appLogger.d('🔄 [AIRTIME] State updated: _isProcessing = true');
    
    try {
      final amount = double.parse(_amountCtrl.text);
      final phone = _phoneCtrl.text;
      appLogger.d('💰 [AIRTIME] Parsed amount: $amount');
      appLogger.d('📱 [AIRTIME] Phone number: $phone');
      appLogger.d('📡 [AIRTIME] Selected network: $_selectedNetwork');

      // Convert network string to MobileNetwork enum
      appLogger.i('🔄 [AIRTIME] Converting network string to MobileNetwork enum');
      final network = MobileNetwork.values.firstWhere(
        (n) => n.id == _selectedNetwork,
        orElse: () {
          appLogger.w('⚠️ [AIRTIME] Network not found, defaulting to MTN');
          return MobileNetwork.mtn;
        },
      );
      appLogger.i('✅ [AIRTIME] Network converted: ${network.displayName}');

      // CHECK PIN STATUS FIRST
      appLogger.i('🔐 [AIRTIME] Checking PIN status');
      final pinService = PinService();
      final pinStatus = await pinService.checkPINStatus();
      final hasPin = pinStatus['has_pin'] == true || pinStatus['hasPin'] == true;
      appLogger.i('🔐 [AIRTIME] PIN status: hasPin = $hasPin');

      if (!hasPin) {
        // User doesn't have PIN - prompt to create one
        appLogger.w('⚠️ [AIRTIME] User has no PIN, prompting setup');
        setState(() => _isProcessing = false);
        
        if (!mounted) return;
        
        final shouldSetupPin = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('PIN Required'),
            content: const Text(
              'You need to set up a 4-digit PIN to secure your transactions. '
              'This PIN will be required for all bill payments and transfers.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Set Up PIN'),
              ),
            ],
          ),
        );

        if (shouldSetupPin != true) {
          appLogger.i('ℹ️ [AIRTIME] User cancelled PIN setup');
          return;
        }

        if (!mounted) return;

        // Navigate to PIN setup
        appLogger.i('🚀 [AIRTIME] Navigating to PIN setup');
        final pinSetupResult = await context.push('/pin/setup');

        // If PIN setup was successful, continue to summary
        if (pinSetupResult == true && mounted) {
          appLogger.i('✅ [AIRTIME] PIN setup successful, proceeding to summary');
          context.push(
            '/bills/summary',
            extra: {
              'type': 'airtime',
              'network': network,
              'phone': phone,
              'amount': amount,
            },
          );
        } else {
          appLogger.w('⚠️ [AIRTIME] PIN setup cancelled or failed');
        }
        return;
      }

      if (mounted) {
        appLogger.i('═══════════════════════════════════════════════════════════');
        appLogger.i('🚀 [AIRTIME] NAVIGATING TO PURCHASE SUMMARY SCREEN');
        appLogger.i('═══════════════════════════════════════════════════════════');
        appLogger.i('📦 [AIRTIME] Navigation parameters:');
        appLogger.i('   type: airtime');
        appLogger.i('   network: ${network.displayName}');
        appLogger.i('   phone: $phone');
        appLogger.i('   amount: $amount');

        // Navigate to Purchase Summary Screen
        context.push(
          '/bills/summary',
          extra: {
            'type': 'airtime',
            'network': network,
            'phone': phone,
            'amount': amount,
          },
        );

        appLogger.i('✅ [AIRTIME] Navigation initiated');
      } else {
        appLogger.w('⚠️ [AIRTIME] Widget not mounted, skipping navigation');
      }
    } catch (e, stackTrace) {
      appLogger.e('❌ [AIRTIME] EXCEPTION in _processPayment()');
      appLogger.e('🔴 [AIRTIME] Error type: ${e.runtimeType}');
      appLogger.e('🔴 [AIRTIME] Error message: $e');
      appLogger.e('🔴 [AIRTIME] Stack trace:');
      appLogger.e(stackTrace.toString());
      
      if (mounted) {
        appLogger.d('📱 [AIRTIME] Showing error snackbar');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isProcessing = false);
        appLogger.d('🔄 [AIRTIME] State updated: _isProcessing = false');
      }
      appLogger.i('🏁 [AIRTIME] _processPayment() completed');
    }
  }
}

// ── Data Bill Screen ────────────────────────────────────────────────────────

class DataBillScreen extends ConsumerStatefulWidget {
  const DataBillScreen({super.key});

  @override
  ConsumerState<DataBillScreen> createState() => _DataBillScreenState();
}

class _DataBillScreenState extends ConsumerState<DataBillScreen> {
  final _phoneCtrl = TextEditingController();
  String _selectedNetwork = 'mtn';
  String? _selectedPlan;
  bool _isProcessing = false;
  bool _isLoadingPlans = false;
  List<Map<String, dynamic>> _plans = [];
  String? _plansError;

  final _networks = {
    'mtn': {'name': 'MTN', 'color': const Color(0xFFFFCB05)},
    'airtel': {'name': 'Airtel', 'color': const Color(0xFFE30613)},
    'glo': {'name': 'Glo', 'color': const Color(0xFF00A85C)},
    '9mobile': {'name': '9mobile', 'color': const Color(0xFF00923F)},
  };

  @override
  void initState() {
    super.initState();
    _loadDataPlans();
  }

  @override
  void dispose() {
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDataPlans() async {
    setState(() {
      _isLoadingPlans = true;
      _plansError = null;
    });

    try {
      print('[DEBUG DATA] Fetching data plans for network: $_selectedNetwork');
      
      // Call Cloud Function to fetch data plans
      final callable = FirebaseFunctions.instance.httpsCallable('fetchDataPlans');
      final result = await callable.call({'network': _selectedNetwork});
      
      print('[DEBUG DATA] Response received: ${result.data}');
      print('[DEBUG DATA] Response type: ${result.data.runtimeType}');

      // Defensive null checking
      if (result.data == null) {
        throw Exception('No response data received');
      }

      final responseData = result.data as Map<String, dynamic>;
      
      if (responseData['success'] == true) {
        final plansData = responseData['plans'];
        
        if (plansData == null) {
          throw Exception('Plans data is null');
        }
        
        if (plansData is! List) {
          throw Exception('Plans data is not a list: ${plansData.runtimeType}');
        }
        
        print('[DEBUG DATA] Plans list length: ${plansData.length}');
        
        // Convert to List<Map<String, dynamic>> with safe casting
        final plansList = plansData.map((plan) {
          if (plan is Map) {
            return Map<String, dynamic>.from(plan);
          } else {
            print('[DEBUG DATA WARNING] Plan is not a Map: ${plan.runtimeType}');
            return <String, dynamic>{};
          }
        }).where((plan) => plan.isNotEmpty).toList();
        
        setState(() {
          _plans = plansList;
          _isLoadingPlans = false;
        });
        
        print('[DEBUG DATA] Successfully loaded ${_plans.length} plans');
        
        if (_plans.isEmpty) {
          setState(() {
            _plansError = 'No data plans available for this network';
          });
        }
      } else {
        final errorMsg = responseData['error'] ?? 'Failed to load data plans';
        throw Exception(errorMsg);
      }
    } catch (e, stackTrace) {
      print('[DEBUG DATA ERROR] Failed to load plans: $e');
      print('[DEBUG DATA ERROR] Stack trace: $stackTrace');
      
      setState(() {
        _plansError = 'Failed to load data plans: ${e.toString()}';
        _isLoadingPlans = false;
        _plans = [];
      });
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
        title: Text('Data Purchase',
            style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 8),
                  // Network Selection
                  Text('Select Network',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      )),
                  const SizedBox(height: 12),
                  // Use Row with equal width children (2x2 grid)
                  Row(
                    children: [
                      Expanded(
                        child: _buildNetworkButton('mtn', _networks['mtn']!, isDark),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNetworkButton('airtel', _networks['airtel']!, isDark),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _buildNetworkButton('glo', _networks['glo']!, isDark),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: _buildNetworkButton('9mobile', _networks['9mobile']!, isDark),
                      ),
                    ],
                  ),
            const SizedBox(height: 24),
            // Phone Number
            Text('Phone Number',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            TextField(
              controller: _phoneCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(
                hintText: '08012345678',
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Data Plans
            Text('Select Data Plan',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 12),
            
            // Loading State
            if (_isLoadingPlans)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    children: [
                      const CircularProgressIndicator(),
                      const SizedBox(height: 16),
                      Text(
                        'Loading data plans...',
                        style: TextStyle(
                          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            // Error State
            else if (_plansError != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withOpacity(0.3)),
                ),
                child: Column(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 8),
                    Text(
                      _plansError!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.red),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _loadDataPlans,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              )
            // Plans List
            else if (_plans.isEmpty)
              Container(
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: Text(
                    'No data plans available',
                    style: TextStyle(
                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                    ),
                  ),
                ),
              )
            else
              ..._plans.map((plan) {
                final planId = plan['id'] as String;
                final isSelected = _selectedPlan == planId;
                final planName = plan['name'] as String;
                final planAmount = plan['amount'] as num;
                final planValidity = plan['validity'] as String?;
                
                // Calculate price with profit (10% markup for data)
                // This matches the backend calculation in purchaseData
                final priceWithProfit = planAmount * 1.10; // 10% profit margin
                
                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? AppColors.primary.withValues(alpha: 0.1)
                        : (isDark ? AppColors.cardDark : Colors.white),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.transparent,
                      width: 2,
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: RadioListTile<String>(
                    value: planId,
                    groupValue: _selectedPlan,
                    onChanged: (v) => setState(() => _selectedPlan = v),
                    title: Text(planName,
                        style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('₦${NumberFormat('#,##0.00').format(priceWithProfit)}',
                            style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500)),
                        if (planValidity != null)
                          Text('Valid for $planValidity',
                              style: TextStyle(
                                fontSize: 12,
                                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                              )),
                      ],
                    ),
                    activeColor: AppColors.primary,
                  ),
                );
              }),
                ],
              ),
            ),
          ),
          // Purchase Button - Fixed at bottom
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing ? null : _purchase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Purchase Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkButton(String key, Map<String, dynamic> networkData, bool isDark) {
    final isSelected = _selectedNetwork == key;
    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedNetwork = key;
          _selectedPlan = null;
        });
        _loadDataPlans();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? networkData['color'] as Color : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? networkData['color'] as Color
                : (isDark ? AppColors.cardDark : Colors.grey[300]!),
            width: 2,
          ),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Text(
          networkData['name'] as String,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: isSelected
                ? Colors.white
                : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  Future<void> _purchase() async {
    final phone = _phoneCtrl.text.trim();
    if (phone.isEmpty || _selectedPlan == null) {
      print('[DEBUG DATA] Validation failed - phone empty or no plan selected');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    // Find the selected plan details
    final selectedPlanData = _plans.firstWhere(
      (plan) => plan['id'] == _selectedPlan,
      orElse: () => {},
    );

    if (selectedPlanData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid plan selected')),
      );
      return;
    }

    print('[DEBUG DATA] Starting purchase: phone=$phone, plan=$_selectedPlan, network=$_selectedNetwork');
    print('[DEBUG DATA] Plan details: ${selectedPlanData['name']} - ₦${selectedPlanData['amount']}');
    
    setState(() => _isProcessing = true);
    
    try {
      // Convert network string to MobileNetwork enum
      final network = MobileNetwork.values.firstWhere(
        (n) => n.id == _selectedNetwork,
        orElse: () => MobileNetwork.mtn,
      );

      final planName = selectedPlanData['name'] as String;
      final planAmount = (selectedPlanData['amount'] as num).toDouble();
      final planCode = selectedPlanData['code'] as String;

      // CHECK PIN STATUS FIRST
      final pinService = PinService();
      final pinStatus = await pinService.checkPINStatus();
      final hasPin = pinStatus['has_pin'] == true || pinStatus['hasPin'] == true;

      if (!hasPin) {
        // User doesn't have PIN - prompt to create one
        setState(() => _isProcessing = false);
        
        if (!mounted) return;
        
        final shouldSetupPin = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('PIN Required'),
            content: const Text(
              'You need to set up a 4-digit PIN to secure your transactions. '
              'This PIN will be required for all bill payments and transfers.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Set Up PIN'),
              ),
            ],
          ),
        );

        if (shouldSetupPin != true) return;

        if (!mounted) return;

        // Navigate to PIN setup
        final pinSetupResult = await context.push('/pin/setup');

        // If PIN setup was successful, continue to summary
        if (pinSetupResult == true && mounted) {
          context.push(
            '/bills/summary',
            extra: {
              'type': 'data',
              'network': network,
              'phone': phone,
              'amount': planAmount,
              'planId': planCode,
              'planName': planName,
            },
          );
        }
        return;
      }

      if (mounted) {
        print('[DEBUG DATA] Navigating to purchase summary screen');
        
        // Navigate to Purchase Summary Screen
        context.push(
          '/bills/summary',
          extra: {
            'type': 'data',
            'network': network,
            'phone': phone,
            'amount': planAmount,
            'planId': planCode,
            'planName': planName,
          },
        );
      }
    } catch (e) {
      print('[DEBUG DATA ERROR] Purchase navigation failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Purchase failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

// ── Electricity Bill Screen ────────────────────────────────────────────────

class ElectricityBillScreen extends ConsumerStatefulWidget {
  const ElectricityBillScreen({super.key});

  @override
  ConsumerState<ElectricityBillScreen> createState() => _ElectricityBillScreenState();
}

class _ElectricityBillScreenState extends ConsumerState<ElectricityBillScreen> {
  final _meterCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _selectedProvider = 'ikeja-electric';
  String _meterType = 'prepaid';
  bool _isProcessing = false;
  bool _isValidating = false;
  String? _customerName;
  String? _customerAddress;
  bool _isMeterValidated = false;

  final _providers = {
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

  @override
  void dispose() {
    _meterCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletBalanceAsync = ref.watch(walletBalanceStreamProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: Text('Electricity Bill',
            style: TextStyle(color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary)),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wallet Balance
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.warning, Colors.orange],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Wallet Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 4),
                  walletBalanceAsync.when(
                    data: (balance) => Text(
                      '₦${NumberFormat('#,##0.00').format(balance)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    loading: () => const Text(
                      '₦---.--',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    error: (_, __) => const Text(
                      '₦0.00',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Provider Selection
            Text('Select Provider',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              initialValue: _selectedProvider,
              decoration: InputDecoration(
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
              items: _providers.entries.map((e) {
                return DropdownMenuItem(value: e.key, child: Text(e.value));
              }).toList(),
              onChanged: (v) => setState(() => _selectedProvider = v!),
            ),
            const SizedBox(height: 16),
            // Meter Type
            Text('Meter Type',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: RadioListTile<String>(
                    value: 'prepaid',
                    groupValue: _meterType,
                    onChanged: (v) => setState(() => _meterType = v!),
                    title: const Text('Prepaid'),
                    dense: true,
                    activeColor: AppColors.primary,
                  ),
                ),
                Expanded(
                  child: RadioListTile<String>(
                    value: 'postpaid',
                    groupValue: _meterType,
                    onChanged: (v) => setState(() => _meterType = v!),
                    title: const Text('Postpaid'),
                    dense: true,
                    activeColor: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Meter Number
            Text('Meter Number',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _meterCtrl,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => setState(() => _isMeterValidated = false),
                    decoration: InputDecoration(
                      hintText: 'Enter meter number',
                      filled: true,
                      fillColor: isDark ? AppColors.cardDark : Colors.white,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide.none,
                      ),
                      suffixIcon: _isMeterValidated
                          ? const Icon(Icons.check_circle, color: Colors.green)
                          : null,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _isValidating ? null : _validateMeter,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  child: _isValidating
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                      : const Text('Validate', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
            if (_customerName != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Customer: $_customerName',
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                          ),
                          if (_customerAddress != null)
                            Text(
                              _customerAddress!,
                              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            // Amount
            Text('Amount',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Enter amount (Min: ₦1,000)',
                prefixText: '₦ ',
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Pay Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_isProcessing || !_isMeterValidated) ? null : _pay,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.warning,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(
                        _isMeterValidated ? 'Proceed to Payment' : 'Validate Meter First',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _validateMeter() async {
    final meter = _meterCtrl.text.trim();
    final amount = _amountCtrl.text.trim();
    
    if (meter.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter meter number')),
      );
      return;
    }

    if (amount.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter amount')),
      );
      return;
    }

    final amountValue = double.tryParse(amount);
    if (amountValue == null || amountValue < 1000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Amount must be at least ₦1,000')),
      );
      return;
    }

    setState(() => _isValidating = true);

    try {
      print('[DEBUG ELECTRICITY] Validating meter: $meter, provider: $_selectedProvider, type: $_meterType');
      
      // Map provider to Payscribe service code
      final serviceMap = {
        'ikeja-electric': 'ikedc',
        'eko-electric': 'ekedc',
        'abuja-electric': 'aedc',
        'enugu-electric': 'eedc',
        'ph-electric': 'phedc',
        'ibadan-electric': 'ibedc',
        'kaduna-electric': 'kaduna',
        'kano-electric': 'kano',
        'jos-electric': 'jed',
        'aba-electric': 'aba',
        'benin-electric': 'bedc',
      };
      
      final service = serviceMap[_selectedProvider] ?? 'ikedc';
      
      final callable = FirebaseFunctions.instance.httpsCallable('validateElectricityMeter');
      final result = await callable.call({
        'meter_number': meter,
        'meter_type': _meterType,
        'service': service,
        'amount': amountValue,
      });

      print('[DEBUG ELECTRICITY] Validation response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        final details = data['details'] as Map<String, dynamic>;
        setState(() {
          _customerName = details['customer_name'] as String?;
          _customerAddress = details['customer_address'] as String? ?? details['address'] as String?;
          _isMeterValidated = true;
        });
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Meter validated successfully!'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        throw Exception(data['error'] ?? 'Validation failed');
      }
    } catch (e) {
      print('[DEBUG ELECTRICITY ERROR] Validation failed: $e');
      if (mounted) {
        // Extract user-friendly error message
        String errorMessage = 'Meter validation failed';
        
        final errorStr = e.toString();
        if (errorStr.contains('Failed to verify') || errorStr.contains('verification failed')) {
          errorMessage = 'Unable to verify meter number. Please check your meter number and try again.';
        } else if (errorStr.contains('Invalid meter')) {
          errorMessage = 'Invalid meter number. Please check and try again.';
        } else if (errorStr.contains('Network') || errorStr.contains('timeout')) {
          errorMessage = 'Network error. Please check your connection and try again.';
        } else if (errorStr.contains('unauthenticated')) {
          errorMessage = 'Session expired. Please log in again.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isValidating = false);
    }
  }

  Future<void> _pay() async {
    final meter = _meterCtrl.text.trim();
    final amount = _amountCtrl.text.trim();
    
    if (!_isMeterValidated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please validate meter first')),
      );
      return;
    }
    
    if (meter.isEmpty || amount.isEmpty) {
      print('[DEBUG ELECTRICITY] Validation failed - meter or amount empty');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    final amountValue = double.tryParse(amount);
    if (amountValue == null || amountValue < 1000) {
      print('[DEBUG ELECTRICITY] Invalid amount value');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Amount must be at least ₦1,000')),
      );
      return;
    }

    print('[DEBUG ELECTRICITY] Starting payment: meter=$meter, amount=$amount, provider=$_selectedProvider, type=$_meterType');
    setState(() => _isProcessing = true);
    
    try {
      // CHECK PIN STATUS FIRST
      final pinService = PinService();
      final pinStatus = await pinService.checkPINStatus();
      final hasPin = pinStatus['has_pin'] == true || pinStatus['hasPin'] == true;

      if (!hasPin) {
        // User doesn't have PIN - prompt to create one
        setState(() => _isProcessing = false);
        
        if (!mounted) return;
        
        final shouldSetupPin = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('PIN Required'),
            content: const Text(
              'You need to set up a 4-digit PIN to secure your transactions. '
              'This PIN will be required for all bill payments and transfers.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Set Up PIN'),
              ),
            ],
          ),
        );

        if (shouldSetupPin != true) return;

        if (!mounted) return;

        // Navigate to PIN setup
        final pinSetupResult = await context.push('/pin/setup');

        // If PIN setup was successful, continue to summary
        if (pinSetupResult == true && mounted) {
          context.push(
            '/bills/summary',
            extra: {
              'type': 'electricity',
              'provider': _selectedProvider,
              'meterNumber': meter,
              'meterType': _meterType,
              'amount': amountValue,
              'customerName': _customerName,
            },
          );
        }
        return;
      }

      if (mounted) {
        print('[DEBUG ELECTRICITY] Navigating to purchase summary screen');
        
        // Navigate to Purchase Summary Screen
        context.push(
          '/bills/summary',
          extra: {
            'type': 'electricity',
            'provider': _selectedProvider,
            'meterNumber': meter,
            'meterType': _meterType,
            'amount': amountValue,
            'customerName': _customerName,
          },
        );
      }
    } catch (e) {
      print('[DEBUG ELECTRICITY ERROR] Navigation failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to proceed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

// ── Cable Bill Screen ───────────────────────────────────────────────────────

class CableBillScreen extends ConsumerStatefulWidget {
  const CableBillScreen({super.key});

  @override
  ConsumerState<CableBillScreen> createState() => _CableBillScreenState();
}

class _CableBillScreenState extends ConsumerState<CableBillScreen> {
  final _smartcardCtrl = TextEditingController();
  String _selectedProvider = 'dstv';
  String? _selectedPlan;
  bool _isProcessing = false;
  bool _isLoadingPlans = false;
  bool _isValidating = false;
  bool _isSmartcardValidated = false;
  String? _customerName;
  String? _plansError;
  List<Map<String, dynamic>> _plans = [];

  final _providers = {
    'dstv': {'name': 'DSTV', 'color': const Color(0xFF00A86B)},
    'gotv': {'name': 'GOtv', 'color': const Color(0xFFFFB800)},
    'startimes': {'name': 'Startimes', 'color': const Color(0xFF1F4788)},
  };

  @override
  void initState() {
    super.initState();
    _loadCablePlans();
  }

  @override
  void dispose() {
    _smartcardCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCablePlans() async {
    if (!mounted) return;
    
    setState(() {
      _isLoadingPlans = true;
      _plansError = null;
      _plans = [];
      _selectedPlan = null;
    });

    try {
      print('[DEBUG CABLE] Fetching plans for: $_selectedProvider');
      
      final callable = FirebaseFunctions.instance.httpsCallable('fetchCableTVPlans');
      final result = await callable.call({'service': _selectedProvider});
      
      print('[DEBUG CABLE] Response received: ${result.data}');

      if (!mounted) return;

      final responseData = result.data as Map<String, dynamic>?;
      
      if (responseData == null) {
        throw Exception('No response from server');
      }
      
      if (responseData['success'] != true) {
        final errorMsg = responseData['error'] as String?;
        throw Exception(errorMsg ?? 'Failed to load plans');
      }
      
      final plansData = responseData['plans'];
      
      if (plansData == null || plansData is! List) {
        throw Exception('Invalid plans data format from server');
      }
      
      if (plansData.isEmpty) {
        throw Exception('No bouquets available for $_selectedProvider');
      }
      
      final plansList = plansData
          .map((plan) {
            if (plan is! Map) return null;
            final converted = Map<String, dynamic>.from(plan as Map);
            // Ensure required fields exist
            if (converted['id'] == null || converted['name'] == null) {
              print('[DEBUG CABLE] Invalid plan structure: ${converted.keys.join(", ")}');
              return null;
            }
            return converted;
          })
          .whereType<Map<String, dynamic>>()
          .toList();
      
      if (plansList.isEmpty) {
        throw Exception('No valid bouquets received from server');
      }
      
      if (mounted) {
        setState(() {
          _plans = plansList;
          _isLoadingPlans = false;
        });
      }
      
      print('[DEBUG CABLE] Successfully loaded ${_plans.length} bouquets');
      
    } catch (e) {
      print('[DEBUG CABLE ERROR] Failed to load plans: $e');
      
      if (mounted) {
        String errorMsg = 'Failed to load plans';
        
        // Provide user-friendly error messages
        final errorStr = e.toString().toLowerCase();
        if (errorStr.contains('network')) {
          errorMsg = 'Network error. Please check your connection.';
        } else if (errorStr.contains('no bouquets')) {
          errorMsg = 'No bouquets available for this provider. Try another provider.';
        } else if (errorStr.contains('invalid')) {
          errorMsg = 'Server returned invalid data. Please try again.';
        } else if (e.toString().isNotEmpty) {
          errorMsg = 'Error: ${e.toString().replaceFirst('Exception: ', '')}';
        }
        
        setState(() {
          _plansError = errorMsg;
          _isLoadingPlans = false;
          _plans = [];
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletBalanceAsync = ref.watch(walletBalanceStreamProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: const Text('Cable TV Subscription'),
      ),
      body: Column(
        children: [
          // Scrollable content
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Wallet Balance
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF7B2FFF), Color(0xFF9D5FFF)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Wallet Balance',
                            style: TextStyle(color: Colors.white70, fontSize: 13)),
                        const SizedBox(height: 4),
                        walletBalanceAsync.when(
                          data: (balance) => Text(
                            '₦${NumberFormat('#,##0.00').format(balance)}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          loading: () => const Text(
                            '₦---.--',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          error: (_, __) => const Text(
                            '₦0.00',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  // Provider Selection
                  Text('Select Provider',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      )),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: _providers.entries.map((entry) {
                      final isSelected = _selectedProvider == entry.key;
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            _selectedProvider = entry.key;
                            _selectedPlan = null;
                            _isSmartcardValidated = false;
                            _customerName = null;
                          });
                          // Reload plans for the new provider
                          _loadCablePlans();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          decoration: BoxDecoration(
                            color: isSelected ? entry.value['color'] as Color : Colors.transparent,
                            border: Border.all(
                              color: isSelected
                                  ? entry.value['color'] as Color
                                  : (isDark ? AppColors.borderDark : AppColors.borderLight),
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            entry.value['name'] as String,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isSelected ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),
                  // Smartcard Number
                  Text('Smartcard/IUC Number',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      )),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _smartcardCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() => _isSmartcardValidated = false),
                          decoration: InputDecoration(
                            hintText: 'Enter your smartcard number',
                            filled: true,
                            fillColor: isDark ? AppColors.cardDark : Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(8),
                              borderSide: BorderSide.none,
                            ),
                            suffixIcon: _isSmartcardValidated
                                ? const Icon(Icons.check_circle, color: Colors.green)
                                : null,
                          ),
                        ),
                      ),
                      if (_selectedPlan != null) ...[
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: _isValidating ? null : _validateSmartcard,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: _isValidating
                              ? const SizedBox(
                                  height: 20,
                                  width: 20,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              : const Text('Validate', style: TextStyle(color: Colors.white)),
                        ),
                      ],
                    ],
                  ),
            if (_customerName != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.green.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Customer: $_customerName',
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            // Cable Plans
            Text('Select Bouquet/Plan',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 12),
            if (_isLoadingPlans)
              const Center(child: CircularProgressIndicator())
            else if (_plansError != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(_plansError!, style: const TextStyle(color: Colors.red)),
              )
            else
              ..._plans.map((plan) {
                final planId = plan['id'] ?? plan['code'];
                final planName = plan['name'];
                final planPrice = plan['price'] ?? plan['amount'];
                final isSelected = _selectedPlan == planId;
                
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _selectedPlan = planId;
                        _isSmartcardValidated = false;
                        _customerName = null;
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF7B2FFF).withValues(alpha: 0.1) : (isDark ? AppColors.cardDark : Colors.white),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF7B2FFF) : (isDark ? AppColors.borderDark : AppColors.borderLight),
                          width: isSelected ? 2 : 1,
                        ),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(planName ?? 'Plan',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                      color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                    )),
                                if (plan['description'] != null) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    plan['description'],
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Text(
                            '₦${NumberFormat('#,##0').format(planPrice is String ? double.tryParse(planPrice) ?? 0 : planPrice)}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: Color(0xFF7B2FFF),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
          // Fixed bottom button
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: isDark ? AppColors.surfaceDark : Colors.white,
              border: Border(
                top: BorderSide(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                  width: 1,
                ),
              ),
            ),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: (_isProcessing || !_isSmartcardValidated || _selectedPlan == null) 
                    ? null 
                    : _subscribe,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF7B2FFF),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                ),
                child: _isProcessing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : Text(
                        !_isSmartcardValidated 
                            ? 'Validate Smartcard First' 
                            : _selectedPlan == null 
                                ? 'Select a Plan' 
                                : 'Proceed to Payment',
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _validateSmartcard() async {
    final smartcard = _smartcardCtrl.text.trim();
    
    if (smartcard.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter smartcard number')),
      );
      return;
    }

    if (_selectedPlan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a plan first')),
      );
      return;
    }

    setState(() => _isValidating = true);

    try {
      print('[DEBUG CABLE] Validating smartcard: $smartcard');
      
      final callable = FirebaseFunctions.instance.httpsCallable('validateCableSmartcard');
      final result = await callable.call({
        'account': smartcard,
        'service': _selectedProvider,
        'plan_id': _selectedPlan,
        'month': 1,
      });

      print('[DEBUG CABLE] Validation response: ${result.data}');

      final data = result.data as Map<dynamic, dynamic>?;
      
      if (data == null) {
        throw Exception('Empty response from server');
      }
      
      // Convert generic map to Map<String, dynamic>
      final typedData = Map<String, dynamic>.from(data);
      
      if (typedData['success'] != true) {
        final errorMsg = typedData['error'] as String?;
        throw Exception(errorMsg ?? 'Validation failed');
      }
      
      final detailsRaw = typedData['details'];
      if (detailsRaw == null || detailsRaw is! Map) {
        throw Exception('No customer details in response');
      }
      
      final details = Map<String, dynamic>.from(detailsRaw as Map<dynamic, dynamic>);
      
      setState(() {
        _customerName = details['customer_name'] as String?;
        _isSmartcardValidated = true;
      });
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Smartcard validated successfully!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      print('[DEBUG CABLE ERROR] Validation failed: $e');
      if (mounted) {
        // User-friendly error message
        String errorMessage = 'Smartcard validation failed';
        
        final errorStr = e.toString().toLowerCase();
        
        if (errorStr.contains('invalid service')) {
          errorMessage = 'Invalid provider selected. Please choose DSTV, GOtv, or Startimes.';
        } else if (errorStr.contains('failed to verify') || errorStr.contains('verification failed')) {
          errorMessage = 'Unable to verify smartcard. Please check your smartcard number and try again.';
        } else if (errorStr.contains('invalid') && errorStr.contains('smartcard')) {
          errorMessage = 'Invalid smartcard number. Please check and try again.';
        } else if (errorStr.contains('network') || errorStr.contains('timeout')) {
          errorMessage = 'Network error. Please check your connection and try again.';
        } else if (errorStr.contains('unauthenticated')) {
          errorMessage = 'Authentication failed. Please log in again.';
        } else if (errorStr.contains('account') || errorStr.contains('not found')) {
          errorMessage = 'Smartcard not found in system. Please verify the number.';
        }
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(errorMessage),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isValidating = false);
    }
  }

  Future<void> _subscribe() async {
    final smartcard = _smartcardCtrl.text.trim();
    
    if (!_isSmartcardValidated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please validate smartcard first')),
      );
      return;
    }
    
    if (smartcard.isEmpty || _selectedPlan == null) {
      print('[DEBUG CABLE] Validation failed - smartcard empty or no plan selected');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    // Get plan amount
    final selectedPlanData = _plans.firstWhere(
      (plan) => (plan['id'] ?? plan['code']) == _selectedPlan,
      orElse: () => {},
    );

    if (selectedPlanData.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid plan selected')),
      );
      return;
    }

    final planPrice = selectedPlanData['price'] ?? selectedPlanData['amount'] ?? selectedPlanData['plan_amount'];
    final amount = planPrice is String 
        ? double.tryParse(planPrice) ?? 0.0
        : planPrice is num 
            ? (planPrice as num).toDouble()
            : 0.0;

    print('[DEBUG CABLE] Plan data retrieved:');
    print('[DEBUG CABLE]   selectedPlanData keys: ${selectedPlanData.keys.join(", ")}');
    print('[DEBUG CABLE]   planPrice value: $planPrice (type: ${planPrice.runtimeType})');
    print('[DEBUG CABLE]   Final amount: $amount');

    if (amount <= 0) {
      print('[DEBUG CABLE] Invalid amount value');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid plan amount')),
      );
      return;
    }

    print('[DEBUG CABLE] Starting subscription: smartcard=$smartcard, plan=$_selectedPlan, amount=$amount');
    setState(() => _isProcessing = true);
    
    try {
      // CHECK PIN STATUS FIRST
      final pinService = PinService();
      final pinStatus = await pinService.checkPINStatus();
      final hasPin = pinStatus['has_pin'] == true || pinStatus['hasPin'] == true;

      if (!hasPin) {
        // User doesn't have PIN - prompt to create one
        setState(() => _isProcessing = false);
        
        if (!mounted) return;
        
        final shouldSetupPin = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('PIN Required'),
            content: const Text(
              'You need to set up a 4-digit PIN to secure your transactions. '
              'This PIN will be required for all bill payments and transfers.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Set Up PIN'),
              ),
            ],
          ),
        );

        if (shouldSetupPin != true) return;

        if (!mounted) return;

        // Navigate to PIN setup
        final pinSetupResult = await context.push('/pin/setup');

        // If PIN setup was successful, continue to summary
        if (pinSetupResult == true && mounted) {
          context.push(
            '/bills/summary',
            extra: {
              'type': 'cable',
              'provider': _selectedProvider,
              'smartcard': smartcard,
              'planId': _selectedPlan,
              'planName': selectedPlanData['name'],
              'amount': amount,
              'customerName': _customerName,
            },
          );
        }
        return;
      }

      if (mounted) {
        print('[DEBUG CABLE] Navigating to purchase summary screen');
        
        // Navigate to Purchase Summary Screen
        context.push(
          '/bills/summary',
          extra: {
            'type': 'cable',
            'provider': _selectedProvider,
            'smartcard': smartcard,
            'planId': _selectedPlan,
            'planName': selectedPlanData['name'],
            'amount': amount,
            'customerName': _customerName,
          },
        );
      }
    } catch (e) {
      print('[DEBUG CABLE ERROR] Navigation failed: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to proceed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

// ── Water Bill Screen ───────────────────────────────────────────────────────

class WaterBillScreen extends ConsumerStatefulWidget {
  const WaterBillScreen({super.key});

  @override
  ConsumerState<WaterBillScreen> createState() => _WaterBillScreenState();
}

class _WaterBillScreenState extends ConsumerState<WaterBillScreen> {
  final _meterCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  String _selectedProvider = 'lasu-water';
  String? _selectedPlan;
  bool _isProcessing = false;

  final _providers = {
    'lasu-water': {'name': 'LASU Water', 'color': const Color(0xFF00B4D8)},
    'lci-water': {'name': 'LCI Water', 'color': const Color(0xFF0073E6)},
    'aba-water': {'name': 'Aba Water', 'color': const Color(0xFF00A8E8)},
  };

  // Sample water plans
  final _plans = {
    'lasu-water': [
      {'id': 'lasu-500', 'name': '500L Pack', 'amount': '500', 'liters': '500'},
      {'id': 'lasu-1000', 'name': '1000L Pack', 'amount': '1000', 'liters': '1000'},
      {'id': 'lasu-2000', 'name': '2000L Pack', 'amount': '1800', 'liters': '2000'},
      {'id': 'lasu-5000', 'name': '5000L Pack', 'amount': '4000', 'liters': '5000'},
    ],
    'lci-water': [
      {'id': 'lci-500', 'name': '500L Pack', 'amount': '600', 'liters': '500'},
      {'id': 'lci-1000', 'name': '1000L Pack', 'amount': '1100', 'liters': '1000'},
      {'id': 'lci-2000', 'name': '2000L Pack', 'amount': '2000', 'liters': '2000'},
    ],
    'aba-water': [
      {'id': 'aba-500', 'name': '500L Pack', 'amount': '550', 'liters': '500'},
      {'id': 'aba-1000', 'name': '1000L Pack', 'amount': '1050', 'liters': '1000'},
      {'id': 'aba-2000', 'name': '2000L Pack', 'amount': '1900', 'liters': '2000'},
    ],
  };

  @override
  void dispose() {
    _meterCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final currentPlans = _plans[_selectedProvider] ?? [];

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: const Text('Water Bill'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Wallet Balance
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF00B4D8), Color(0xFF00D4FF)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Wallet Balance',
                      style: TextStyle(color: Colors.white70, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(
                    '₦${NumberFormat('#,##0.00').format(0)}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            // Provider Selection
            Text('Select Water Provider',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              children: _providers.entries.map((entry) {
                final isSelected = _selectedProvider == entry.key;
                return GestureDetector(
                  onTap: () => setState(() {
                    _selectedProvider = entry.key;
                    _selectedPlan = null;
                  }),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? entry.value['color'] as Color : Colors.transparent,
                      border: Border.all(
                        color: isSelected
                            ? entry.value['color'] as Color
                            : (isDark ? AppColors.borderDark : AppColors.borderLight),
                        width: 2,
                      ),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      entry.value['name'] as String,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: isSelected ? Colors.white : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),
            // Meter Number
            Text('Meter Number',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 8),
            TextField(
              controller: _meterCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'Enter your meter number',
                filled: true,
                fillColor: isDark ? AppColors.cardDark : Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                  borderSide: BorderSide(color: isDark ? AppColors.borderDark : AppColors.borderLight),
                ),
              ),
            ),
            const SizedBox(height: 24),
            // Water Plans
            Text('Select Package',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 15,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                )),
            const SizedBox(height: 12),
            ...currentPlans.map((plan) {
              final isSelected = _selectedPlan == plan['id'];
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: GestureDetector(
                  onTap: () => setState(() {
                    _selectedPlan = plan['id'];
                    _amountCtrl.text = plan['amount'] ?? '';
                  }),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: isSelected ? const Color(0xFF00B4D8).withValues(alpha: 0.1) : (isDark ? AppColors.cardDark : Colors.white),
                      border: Border.all(
                        color: isSelected ? const Color(0xFF00B4D8) : (isDark ? AppColors.borderDark : AppColors.borderLight),
                        width: isSelected ? 2 : 1,
                      ),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(plan['name'] ?? 'Plan',
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                                )),
                            const SizedBox(height: 4),
                            Text('${plan['liters'] ?? ''} liters',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                                )),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text('₦${plan['amount']}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                  color: Color(0xFF00B4D8),
                                )),
                            if (isSelected)
                              Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF00B4D8),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text('Selected',
                                      style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.w600)),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
            const SizedBox(height: 28),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isProcessing || _selectedPlan == null || _meterCtrl.text.isEmpty ? null : _processPayment,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00B4D8),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: _isProcessing
                    ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                    : const Text('Pay with Wallet', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _processPayment() async {
    if (_meterCtrl.text.isEmpty || _selectedPlan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all fields')),
      );
      return;
    }

    setState(() => _isProcessing = true);
    try {
      final user = ref.read(currentUserProvider);


      if (user == null) throw Exception('User not found');

      final amount = double.tryParse(_amountCtrl.text) ?? 0.0;
      if (amount <= 0) throw Exception('Invalid amount');

      final billPaymentService = ref.read(billPaymentServiceProvider);

      await billPaymentService.processWaterBill(
        userId: user.uid,
        walletId: '',
        provider: _selectedProvider,
        meter: _meterCtrl.text,
        plan: _selectedPlan ?? '',
        amount: amount,
      );

      if (mounted) {

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Payment successful!'), backgroundColor: Colors.green),
        );
        NavigationHelper.goBack(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }
}

// ── Betting Screen ──────────────────────────────────────────────────────────

class BettingBillScreen extends ConsumerStatefulWidget {
  const BettingBillScreen({super.key});

  @override
  ConsumerState<BettingBillScreen> createState() => _BettingBillScreenState();
}

class _BettingBillScreenState extends ConsumerState<BettingBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _customerIdController = TextEditingController();
  final _amountController = TextEditingController();
  
  String? _selectedProvider;
  bool _isValidating = false;
  bool _isValidated = false;
  Map<String, dynamic>? _customerData;
  
  // VTU.ng supported betting providers
  static const List<Map<String, String>> _bettingProviders = [
    {'id': '1xBet', 'name': '1xBet'},
    {'id': 'BangBet', 'name': 'BangBet'},
    {'id': 'Bet9ja', 'name': 'Bet9ja'},
    {'id': 'BetKing', 'name': 'BetKing'},
    {'id': 'BetLand', 'name': 'BetLand'},
    {'id': 'BetLion', 'name': 'BetLion'},
    {'id': 'BetWay', 'name': 'BetWay'},
    {'id': 'CloudBet', 'name': 'CloudBet'},
    {'id': 'LiveScoreBet', 'name': 'LiveScore Bet'},
    {'id': 'MerryBet', 'name': 'MerryBet'},
    {'id': 'NaijaBet', 'name': 'NaijaBet'},
    {'id': 'NairaBet', 'name': 'NairaBet'},
    {'id': 'SportyBet', 'name': 'SportyBet'},
    {'id': 'SupaBet', 'name': 'SupaBet'},
  ];

  @override
  void dispose() {
    _customerIdController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _validateCustomer() async {
    if (_selectedProvider == null || _customerIdController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please select provider and enter customer ID'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isValidating = true;
      _isValidated = false;
      _customerData = null;
    });

    try {
      final service = ref.read(billPaymentServiceProvider);
      final result = await service.validateBettingCustomer(
        _customerIdController.text.trim(),
        _selectedProvider!,
      );

      if (result.success) {
        setState(() {
          _isValidated = true;
          _customerData = result.customerDetails ?? {};
        });
        
        // Show customer name if available
        final customerName = result.customerDetails?['customer_name'] as String?;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              customerName != null && customerName.isNotEmpty
                ? 'Customer validated: $customerName'
                : 'Customer validated successfully'
            ),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Failed to validate customer'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Validation failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isValidating = false);
    }
  }

  Future<void> _proceedToSummary() async {
    if (!_formKey.currentState!.validate()) return;
    if (!_isValidated || _customerData == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please validate customer first'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text.trim());
    if (amount == null || amount < 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Minimum amount is ₦100'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Check amount limits (default limits if not specified)
    final minAmount = 100;
    final maxAmount = 100000;
    
    if (amount < minAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Minimum amount is ₦$minAmount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    
    if (amount > maxAmount) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Maximum amount is ₦$maxAmount'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Navigate to summary
    final customerName = _customerData?['customer_name'] as String? ?? 
                        _customerData?['customer_username'] as String? ?? 
                        'Customer';
    
    context.push(
      '/bills/betting/summary',
      extra: {
        'provider': _selectedProvider!,
        'providerName': _bettingProviders
            .firstWhere((p) => p['id'] == _selectedProvider)['name']!,
        'customerId': _customerIdController.text.trim(),
        'customerName': customerName,
        'amount': amount,
      },
    );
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
        title: const Text('Fund Betting Wallet'),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Provider Selection
                    Text(
                      'Select Betting Provider',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      value: _selectedProvider,
                      decoration: InputDecoration(
                        hintText: 'Choose provider',
                        prefixIcon: const Icon(Icons.sports_rounded),
                        filled: true,
                        fillColor: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      items: _bettingProviders.map((provider) {
                        return DropdownMenuItem<String>(
                          value: provider['id'],
                          child: Text(provider['name']!),
                        );
                      }).toList(),
                      onChanged: (value) {
                        setState(() {
                          _selectedProvider = value;
                          _isValidated = false;
                          _customerData = null;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please select a provider';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Customer ID Input
                    Text(
                      'Customer ID',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _customerIdController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Enter your betting account ID',
                        prefixIcon: const Icon(Icons.person_outline_rounded),
                        suffixIcon: _isValidated
                            ? const Icon(Icons.check_circle,
                                color: AppColors.success)
                            : null,
                        filled: true,
                        fillColor: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (_) {
                        setState(() {
                          _isValidated = false;
                          _customerData = null;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter customer ID';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // Validate Button
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _isValidating ? null : _validateCustomer,
                        icon: _isValidating
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.verified_user_rounded),
                        label: Text(_isValidating
                            ? 'Validating...'
                            : _isValidated
                                ? 'Validated ✓'
                                : 'Validate Customer'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(
                            color: _isValidated
                                ? AppColors.success
                                : AppColors.primary,
                          ),
                          foregroundColor:
                              _isValidated ? AppColors.success : AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Customer Details (if validated)
                    if (_isValidated && _customerData != null) ...[
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? AppColors.surfaceDark
                              : AppColors.surfaceLight,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.success.withOpacity(0.3),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.check_circle,
                                    color: AppColors.success, size: 20),
                                const SizedBox(width: 8),
                                Text(
                                  'Customer Verified',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.success,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            _buildDetailRow(
                              'Name',
                              _customerData!['customer_name'] ?? 
                              _customerData!['customer_username'] ?? 
                              'N/A',
                              isDark,
                            ),
                            if (_customerData!['customer_username'] != null)
                              _buildDetailRow(
                                'Username',
                                _customerData!['customer_username'],
                                isDark,
                              ),
                            _buildDetailRow(
                              'Min Amount',
                              '₦${_customerData!['minimum_amount'] ?? 100}',
                              isDark,
                            ),
                            _buildDetailRow(
                              'Max Amount',
                              '₦${_customerData!['maximum_amount'] ?? 100000}',
                              isDark,
                              showDivider: false,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Amount Input
                    Text(
                      'Amount',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: _amountController,
                      keyboardType: TextInputType.number,
                      enabled: _isValidated,
                      decoration: InputDecoration(
                        hintText: 'Enter amount',
                        prefixIcon: const Icon(Icons.currency_exchange_rounded),
                        prefixText: '₦ ',
                        filled: true,
                        fillColor: isDark
                            ? AppColors.surfaceDark
                            : AppColors.surfaceLight,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'Please enter amount';
                        }
                        final amount = double.tryParse(value.trim());
                        if (amount == null || amount < 100) {
                          return 'Minimum amount is ₦100';
                        }
                        if (amount > 100000) {
                          return 'Maximum amount is ₦100,000';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Minimum: ₦100 | Maximum: ₦100,000',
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
            ),
            
            // Proceed Button (Fixed at bottom)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _isValidated ? _proceedToSummary : null,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      backgroundColor: AppColors.primary,
                      disabledBackgroundColor: AppColors.primary.withOpacity(0.3),
                    ),
                    child: const Text(
                      'Proceed to Payment',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, bool isDark,
      {bool showDivider = true}) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
          ],
        ),
        if (showDivider) ...[
          const SizedBox(height: 8),
          Divider(
            color: isDark
                ? AppColors.textSecondaryDark.withOpacity(0.1)
                : AppColors.textSecondary.withOpacity(0.1),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

// ── Recharge Pins Screen ────────────────────────────────────────────────────

class RechargePinsBillScreen extends ConsumerStatefulWidget {
  const RechargePinsBillScreen({super.key});

  @override
  ConsumerState<RechargePinsBillScreen> createState() => _RechargePinsBillScreenState();
}

class _RechargePinsBillScreenState extends ConsumerState<RechargePinsBillScreen> {
  final _formKey = GlobalKey<FormState>();
  final _quantityController = TextEditingController();
  final _displayNameController = TextEditingController();
  
  String _selectedService = 'mtn';
  int _selectedDenomination = 100; // Default to ₦100

  @override
  void dispose() {
    _quantityController.dispose();
    _displayNameController.dispose();
    super.dispose();
  }

  int? get _quantity {
    final text = _quantityController.text.trim();
    return text.isEmpty ? null : int.tryParse(text);
  }

  double get _totalAmount {
    final qty = _quantity ?? 0;
    return qty * _selectedDenomination.toDouble();
  }

  Future<void> _generateCards() async {
    if (!_formKey.currentState!.validate()) return;

    if (mounted) {
      // Navigate to Purchase Summary Screen
      context.push(
        '/bills/summary',
        extra: {
          'type': 'recharge_card',
          'serviceId': _selectedService,
          'quantity': _quantity!,
          'amount': _selectedDenomination.toDouble(),
          'displayName': _displayNameController.text.trim().isEmpty 
              ? 'ZealChat'
              : _displayNameController.text.trim(),
        },
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        title: Text(
          'Print Recharge Cards',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 20,
            letterSpacing: -0.5,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Info Card
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.primary.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, 
                    color: AppColors.primary, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Generate recharge PINs for any network. Select network, quantity, and amount per card.',
                      style: TextStyle(
                        fontSize: 13,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                        height: 1.4,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),

            // Network Selection
            Text(
              'Select Network',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                _buildNetworkChip('mtn', 'MTN', isDark),
                _buildNetworkChip('airtel', 'Airtel', isDark),
                _buildNetworkChip('glo', 'Glo', isDark),
                _buildNetworkChip('9mobile', '9mobile', isDark),
              ],
            ),
            
            const SizedBox(height: 24),

            // Quantity Field
            TextFormField(
              controller: _quantityController,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Quantity',
                hintText: 'How many cards? (1-50,000)',
                prefixIcon: const Icon(Icons.numbers_rounded),
                filled: true,
                fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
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
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Quantity is required';
                }
                final qty = int.tryParse(value);
                if (qty == null || qty < 1) {
                  return 'Minimum quantity is 1';
                }
                if (qty > 50000) {
                  return 'Maximum quantity is 50,000';
                }
                return null;
              },
              onChanged: (value) => setState(() {}),
            ),

            const SizedBox(height: 16),

            // Denomination Selection
            Text(
              'Card Denomination',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.cardLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<int>(
                  value: _selectedDenomination,
                  isExpanded: true,
                  icon: const Icon(Icons.arrow_drop_down),
                  items: const [
                    DropdownMenuItem(value: 100, child: Text('₦100 per card')),
                    DropdownMenuItem(value: 200, child: Text('₦200 per card')),
                    DropdownMenuItem(value: 500, child: Text('₦500 per card')),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _selectedDenomination = value);
                    }
                  },
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Display Name Field (Optional)
            TextFormField(
              controller: _displayNameController,
              decoration: InputDecoration(
                labelText: 'Display Name (Optional)',
                hintText: 'Name to show on card slip',
                prefixIcon: const Icon(Icons.badge_outlined),
                filled: true,
                fillColor: isDark ? AppColors.cardDark : AppColors.cardLight,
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
                  borderSide: BorderSide(color: AppColors.primary, width: 2),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Total Amount Display
            if (_quantity != null)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? AppColors.cardDark : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: isDark ? AppColors.borderDark : AppColors.borderLight,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Amount:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      '₦${_totalAmount.toStringAsFixed(2)}',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary,
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            const SizedBox(height: 24),

            // Generate Button
            SizedBox(
              height: 54,
              child: ElevatedButton(
                onPressed: _generateCards,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 0,
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.print_rounded, size: 20),
                    SizedBox(width: 8),
                    Text(
                      'Continue to Summary',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildNetworkChip(String id, String name, bool isDark) {
    final isSelected = _selectedService == id;
    
    return ChoiceChip(
      label: Text(name),
      selected: isSelected,
      onSelected: (selected) {
        if (selected) {
          setState(() => _selectedService = id);
        }
      },
      backgroundColor: isDark ? AppColors.cardDark : AppColors.cardLight,
      selectedColor: AppColors.primary,
      labelStyle: TextStyle(
        color: isSelected 
            ? Colors.white 
            : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
        fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isSelected 
              ? AppColors.primary 
              : (isDark ? AppColors.borderDark : AppColors.borderLight),
        ),
      ),
      elevation: 0,
      pressElevation: 0,
    );
  }
}

// ── Airtime to Cash Screen ──────────────────────────────────────────────────

class AirtimeToCashBillScreen extends ConsumerStatefulWidget {
  const AirtimeToCashBillScreen({super.key});

  @override
  ConsumerState<AirtimeToCashBillScreen> createState() => _AirtimeToCashBillScreenState();
}

class _AirtimeToCashBillScreenState extends ConsumerState<AirtimeToCashBillScreen> {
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
        title: const Text('Airtime to Cash'),
      ),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.swap_horiz_rounded, size: 64, color: Color(0xFF10B981)),
            const SizedBox(height: 16),
            const Text('Airtime to Cash Coming Soon',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Text('Convert airtime to wallet cash',
                style: TextStyle(
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                )),
          ],
        ),
      ),
    );
  }
}



