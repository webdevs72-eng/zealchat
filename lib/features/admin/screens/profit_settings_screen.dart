// Profit Settings Screen - Phase 4
// Configure profit margins per category and profit mode

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class ProfitSettingsScreen extends ConsumerStatefulWidget {
  const ProfitSettingsScreen({super.key});

  @override
  ConsumerState<ProfitSettingsScreen> createState() => _ProfitSettingsScreenState();
}

class _ProfitSettingsScreenState extends ConsumerState<ProfitSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firestore = FirebaseFirestore.instance;
  
  // Controllers for each category - Platform Markup
  final _airtimeMarginController = TextEditingController();
  final _dataMarginController = TextEditingController();
  final _cableTvMarginController = TextEditingController();
  final _electricityMarginController = TextEditingController();
  
  // Controllers for API Discounts
  final _airtimeApiDiscountController = TextEditingController();
  final _dataApiDiscountController = TextEditingController();
  final _cableTvApiDiscountController = TextEditingController();
  final _electricityApiDiscountController = TextEditingController();
  
  final _depositFeeController = TextEditingController();
  
  String _profitMode = 'percentage'; // 'percentage' or 'fixed'
  String _airtimeApiDiscountMode = 'percentage';
  String _dataApiDiscountMode = 'percentage';
  String _cableTvApiDiscountMode = 'percentage';
  String _electricityApiDiscountMode = 'percentage';
  String _depositFeeMode = 'percentage'; // 'percentage', 'fixed', or 'none'
  bool _isLoading = false;

  @override
  void dispose() {
    _airtimeMarginController.dispose();
    _dataMarginController.dispose();
    _cableTvMarginController.dispose();
    _electricityMarginController.dispose();
    _airtimeApiDiscountController.dispose();
    _dataApiDiscountController.dispose();
    _cableTvApiDiscountController.dispose();
    _electricityApiDiscountController.dispose();
    _depositFeeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(profitSettingsProvider);
    final hasPermission = ref.watch(hasPermissionProvider(AdminPermission.updateProfitSettings));

    logPermissionCheck('ProfitSettingsScreen', AdminPermission.updateProfitSettings, hasPermission);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profit Settings'),
        actions: [
          if (hasPermission)
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'backfill') {
                  _runBackfillMigration();
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'backfill',
                  child: Row(
                    children: [
                      Icon(Icons.sync),
                      SizedBox(width: 8),
                      Text('Backfill Deposit Fees'),
                    ],
                  ),
                ),
              ],
            ),
          if (hasPermission)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _isLoading ? null : _saveSettings,
            ),
        ],
      ),
      body: settingsAsync.when(
        data: (settings) {
          if (settings != null && _airtimeMarginController.text.isEmpty) {
            _initializeForm(settings);
          }
          return _buildForm(hasPermission);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorView(error.toString()),
      ),
    );
  }

  void _initializeForm(Map<String, dynamic> settings) {
    print('📝 [ProfitSettings] Initializing form with settings...');
    print('   Raw settings: $settings');
    
    _profitMode = settings['mode'] ?? settings['profit_mode'] ?? 'percentage';
    _depositFeeMode = settings['deposit_fee_mode'] ?? 'percentage';
    
    print('   Profit mode: $_profitMode');
    print('   Deposit fee mode: $_depositFeeMode');
    
    // Parse nested structure for platform markup
    final airtimeData = settings['airtime'] as Map<String, dynamic>?;
    final dataData = settings['data'] as Map<String, dynamic>?;
    final cableTvData = settings['cable_tv'] as Map<String, dynamic>?;
    final electricityData = settings['electricity'] as Map<String, dynamic>?;
    
    // Parse profit config structure (from admin_settings/default)
    final airtimeProfitConfig = settings['airtime_profit_config'] as Map<String, dynamic>?;
    final dataProfitConfig = settings['data_profit_config'] as Map<String, dynamic>?;
    final cableTvProfitConfig = settings['cable_tv_profit_config'] as Map<String, dynamic>?;
    final electricityProfitConfig = settings['electricity_profit_config'] as Map<String, dynamic>?;
    
    // Use percentage values based on mode for platform markup
    if (_profitMode == 'percentage') {
      _airtimeMarginController.text = (airtimeData?['percentage'] ?? airtimeProfitConfig?['profit_value'] ?? 0.0).toString();
      _dataMarginController.text = (dataData?['percentage'] ?? dataProfitConfig?['profit_value'] ?? 0.0).toString();
      _cableTvMarginController.text = (cableTvData?['percentage'] ?? cableTvProfitConfig?['profit_value'] ?? 0.0).toString();
      _electricityMarginController.text = (electricityData?['percentage'] ?? electricityProfitConfig?['profit_value'] ?? 0.0).toString();
    } else {
      _airtimeMarginController.text = (airtimeData?['flat_amount'] ?? airtimeProfitConfig?['profit_value'] ?? 0.0).toString();
      _dataMarginController.text = (dataData?['flat_amount'] ?? dataProfitConfig?['profit_value'] ?? 0.0).toString();
      _cableTvMarginController.text = (cableTvData?['flat_amount'] ?? cableTvProfitConfig?['profit_value'] ?? 0.0).toString();
      _electricityMarginController.text = (electricityData?['flat_amount'] ?? electricityProfitConfig?['profit_value'] ?? 0.0).toString();
    }
    
    // Load API discount values and modes
    _airtimeApiDiscountMode = airtimeProfitConfig?['api_discount_mode'] ?? 'percentage';
    _dataApiDiscountMode = dataProfitConfig?['api_discount_mode'] ?? 'percentage';
    _cableTvApiDiscountMode = cableTvProfitConfig?['api_discount_mode'] ?? 'percentage';
    _electricityApiDiscountMode = electricityProfitConfig?['api_discount_mode'] ?? 'percentage';
    
    _airtimeApiDiscountController.text = (airtimeProfitConfig?['api_discount_value'] ?? 0.0).toString();
    _dataApiDiscountController.text = (dataProfitConfig?['api_discount_value'] ?? 0.0).toString();
    _cableTvApiDiscountController.text = (cableTvProfitConfig?['api_discount_value'] ?? 0.0).toString();
    _electricityApiDiscountController.text = (electricityProfitConfig?['api_discount_value'] ?? 0.0).toString();
    
    _depositFeeController.text = (settings['deposit_fee_value'] ?? 0.0).toString();
    
    print('   Airtime profit config: $airtimeProfitConfig');
    print('   Data profit config: $dataProfitConfig');
    print('   Cable TV profit config: $cableTvProfitConfig');
    print('   Electricity profit config: $electricityProfitConfig');
    print('✅ [ProfitSettings] Form initialized with API discount data');
  }

  Widget _buildForm(bool hasPermission) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Permission Warning
            if (!hasPermission)
              Card(
                color: Colors.orange[900],
                child: const Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(Icons.lock, color: Colors.white),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'You do not have permission to modify profit settings',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 24),

            // Profit Mode Selection
            Text(
              'Profit Mode',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Card(
              child: Column(
                children: [
                  RadioListTile<String>(
                    title: const Text('Percentage'),
                    subtitle: const Text('Calculate profit as percentage of transaction amount'),
                    value: 'percentage',
                    groupValue: _profitMode,
                    onChanged: hasPermission
                        ? (value) {
                            setState(() {
                              _profitMode = value!;
                            });
                          }
                        : null,
                  ),
                  const Divider(),
                  RadioListTile<String>(
                    title: const Text('Fixed Amount'),
                    subtitle: const Text('Apply fixed profit amount per transaction'),
                    value: 'fixed',
                    groupValue: _profitMode,
                    onChanged: hasPermission
                        ? (value) {
                            setState(() {
                              _profitMode = value!;
                            });
                          }
                        : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Margin Settings Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Platform Markup & API Discounts',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Configure your markup and the API discounts you receive from StroWallet',
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),

            // Airtime Margin
            _buildEnhancedMarginCard(
              'Airtime',
              Icons.phone_android,
              Colors.blue,
              _airtimeMarginController,
              _airtimeApiDiscountController,
              _airtimeApiDiscountMode,
              (value) => setState(() => _airtimeApiDiscountMode = value!),
              hasPermission,
            ),
            const SizedBox(height: 16),

            // Data Margin
            _buildEnhancedMarginCard(
              'Data Bundle',
              Icons.wifi,
              Colors.green,
              _dataMarginController,
              _dataApiDiscountController,
              _dataApiDiscountMode,
              (value) => setState(() => _dataApiDiscountMode = value!),
              hasPermission,
            ),
            const SizedBox(height: 16),

            // Cable TV Margin
            _buildEnhancedMarginCard(
              'Cable TV',
              Icons.tv,
              Colors.purple,
              _cableTvMarginController,
              _cableTvApiDiscountController,
              _cableTvApiDiscountMode,
              (value) => setState(() => _cableTvApiDiscountMode = value!),
              hasPermission,
            ),
            const SizedBox(height: 16),

            // Electricity Margin
            _buildEnhancedMarginCard(
              'Electricity',
              Icons.bolt,
              Colors.orange,
              _electricityMarginController,
              _electricityApiDiscountController,
              _electricityApiDiscountMode,
              (value) => setState(() => _electricityApiDiscountMode = value!),
              hasPermission,
            ),
            const SizedBox(height: 32),

            // Deposit Fee Section
            Text(
              'Wallet Deposit Fee',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Configure the fee charged when users fund their wallet',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.account_balance_wallet, color: Colors.teal, size: 28),
                        const SizedBox(width: 12),
                        const Text(
                          'Deposit Fee',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    // Fee Mode Selection
                    DropdownButtonFormField<String>(
                      value: _depositFeeMode,
                      decoration: const InputDecoration(
                        labelText: 'Fee Mode',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'percentage',
                          child: Text('Percentage (%)'),
                        ),
                        DropdownMenuItem(
                          value: 'fixed',
                          child: Text('Fixed Amount (₦)'),
                        ),
                        DropdownMenuItem(
                          value: 'none',
                          child: Text('No Fee'),
                        ),
                      ],
                      onChanged: hasPermission
                          ? (value) {
                              setState(() {
                                _depositFeeMode = value!;
                                if (value == 'none') {
                                  _depositFeeController.text = '0';
                                }
                              });
                            }
                          : null,
                    ),
                    if (_depositFeeMode != 'none') ...[
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _depositFeeController,
                        enabled: hasPermission,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                        ],
                        decoration: InputDecoration(
                          labelText: _depositFeeMode == 'percentage' ? 'Fee (%)' : 'Fee (₦)',
                          hintText: _depositFeeMode == 'percentage' ? 'e.g., 1.5' : 'e.g., 50.00',
                          border: const OutlineInputBorder(),
                          prefixText: _depositFeeMode == 'fixed' ? '₦ ' : null,
                          suffixText: _depositFeeMode == 'percentage' ? '%' : null,
                        ),
                        validator: (value) {
                          if (_depositFeeMode == 'none') return null;
                          if (value == null || value.isEmpty) {
                            return 'Fee is required';
                          }
                          final fee = double.tryParse(value);
                          if (fee == null) {
                            return 'Invalid number';
                          }
                          if (fee < 0) {
                            return 'Fee cannot be negative';
                          }
                          if (_depositFeeMode == 'percentage' && fee > 100) {
                            return 'Percentage cannot exceed 100%';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _getDepositFeeHint(),
                        style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Example Calculation
            _buildExampleCard(),
            const SizedBox(height: 32),

            // Save Button
            if (hasPermission)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveSettings,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isLoading ? 'Saving...' : 'Save Profit Settings'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildMarginCard(
    String title,
    IconData icon,
    Color color,
    TextEditingController controller,
    bool enabled,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: controller,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText: _profitMode == 'percentage' ? 'Margin (%)' : 'Margin (₦)',
                hintText: _profitMode == 'percentage' ? 'e.g., 5.0' : 'e.g., 50.00',
                border: const OutlineInputBorder(),
                prefixText: _profitMode == 'fixed' ? '₦ ' : null,
                suffixText: _profitMode == 'percentage' ? '%' : null,
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Margin is required';
                }
                final margin = double.tryParse(value);
                if (margin == null) {
                  return 'Invalid number';
                }
                if (margin < 0) {
                  return 'Margin cannot be negative';
                }
                if (_profitMode == 'percentage' && margin > 100) {
                  return 'Percentage cannot exceed 100%';
                }
                return null;
              },
            ),
            const SizedBox(height: 8),
            Text(
              _getMarginHint(title),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEnhancedMarginCard(
    String title,
    IconData icon,
    Color color,
    TextEditingController markupController,
    TextEditingController apiDiscountController,
    String apiDiscountMode,
    ValueChanged<String?> onApiDiscountModeChanged,
    bool enabled,
  ) {
    final markup = double.tryParse(markupController.text) ?? 0.0;
    final apiDiscount = double.tryParse(apiDiscountController.text) ?? 0.0;
    const exampleAmount = 1000.0;
    
    double platformProfit;
    if (_profitMode == 'percentage') {
      platformProfit = exampleAmount * (markup / 100);
    } else {
      platformProfit = markup;
    }
    
    double apiDiscountAmount;
    if (apiDiscountMode == 'percentage') {
      apiDiscountAmount = exampleAmount * (apiDiscount / 100);
    } else {
      apiDiscountAmount = apiDiscount;
    }
    
    final totalProfit = platformProfit + apiDiscountAmount;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 28),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Platform Markup Section
            Text(
              'Platform Markup',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[300],
              ),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: markupController,
              enabled: enabled,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
              ],
              decoration: InputDecoration(
                labelText: _profitMode == 'percentage' ? 'Your Markup (%)' : 'Your Markup (₦)',
                hintText: _profitMode == 'percentage' ? 'e.g., 5.0' : 'e.g., 50.00',
                border: const OutlineInputBorder(),
                prefixText: _profitMode == 'fixed' ? '₦ ' : null,
                suffixText: _profitMode == 'percentage' ? '%' : null,
                filled: true,
                fillColor: Colors.blue[900]?.withOpacity(0.2),
              ),
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'Markup is required';
                }
                final margin = double.tryParse(value);
                if (margin == null) {
                  return 'Invalid number';
                }
                if (margin < 0) {
                  return 'Markup cannot be negative';
                }
                if (_profitMode == 'percentage' && margin > 100) {
                  return 'Percentage cannot exceed 100%';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            
            // API Discount Section
            Text(
              'StroWallet API Discount',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey[300],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  flex: 2,
                  child: DropdownButtonFormField<String>(
                    value: apiDiscountMode,
                    decoration: const InputDecoration(
                      labelText: 'Mode',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'percentage', child: Text('Percentage')),
                      DropdownMenuItem(value: 'fixed', child: Text('Fixed')),
                    ],
                    onChanged: enabled ? onApiDiscountModeChanged : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 3,
                  child: TextFormField(
                    controller: apiDiscountController,
                    enabled: enabled,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: apiDiscountMode == 'percentage' ? 'Discount (%)' : 'Discount (₦)',
                      hintText: apiDiscountMode == 'percentage' ? 'e.g., 2.0' : 'e.g., 20.00',
                      border: const OutlineInputBorder(),
                      prefixText: apiDiscountMode == 'fixed' ? '₦ ' : null,
                      suffixText: apiDiscountMode == 'percentage' ? '%' : null,
                      filled: true,
                      fillColor: Colors.green[900]?.withOpacity(0.2),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Required';
                      }
                      final discount = double.tryParse(value);
                      if (discount == null) {
                        return 'Invalid number';
                      }
                      if (discount < 0) {
                        return 'Cannot be negative';
                      }
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            
            // Example Calculation
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Example: ₦${exampleAmount.toStringAsFixed(0)} transaction',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[400],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Your markup:',
                        style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                      ),
                      Text(
                        '₦${platformProfit.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 12, color: Colors.blue),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'API discount:',
                        style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                      ),
                      Text(
                        '₦${apiDiscountAmount.toStringAsFixed(2)}',
                        style: const TextStyle(fontSize: 12, color: Colors.green),
                      ),
                    ],
                  ),
                  const Divider(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total profit:',
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '₦${totalProfit.toStringAsFixed(2)}',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getMarginHint(String category) {
    if (_profitMode == 'percentage') {
      return 'e.g., 5% means ₦50 profit on a ₦1,000 transaction';
    } else {
      return 'e.g., ₦50 profit on every $category transaction';
    }
  }

  String _getDepositFeeHint() {
    if (_depositFeeMode == 'percentage') {
      return 'e.g., 1.5% means ₦15 fee on a ₦1,000 deposit';
    } else {
      return 'e.g., ₦50 flat fee on every deposit';
    }
  }

  Widget _buildExampleCard() {
    final airtimeMargin = double.tryParse(_airtimeMarginController.text) ?? 0.0;
    final airtimeApiDiscount = double.tryParse(_airtimeApiDiscountController.text) ?? 0.0;
    const exampleAmount = 1000.0;
    
    double platformProfit;
    if (_profitMode == 'percentage') {
      platformProfit = exampleAmount * (airtimeMargin / 100);
    } else {
      platformProfit = airtimeMargin;
    }
    
    double apiDiscountAmount;
    if (_airtimeApiDiscountMode == 'percentage') {
      apiDiscountAmount = exampleAmount * (airtimeApiDiscount / 100);
    } else {
      apiDiscountAmount = airtimeApiDiscount;
    }
    
    final totalProfit = platformProfit + apiDiscountAmount;

    return Card(
      color: Colors.blue[900]?.withOpacity(0.3),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.calculate, color: Colors.blue),
                const SizedBox(width: 8),
                Text(
                  'Example Calculation (Airtime)',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 8),
            _buildCalculationRow('Transaction Amount', '₦${exampleAmount.toStringAsFixed(2)}'),
            const SizedBox(height: 8),
            _buildCalculationRow(
              'Your Markup',
              _profitMode == 'percentage' ? '$airtimeMargin%' : '₦${airtimeMargin.toStringAsFixed(2)}',
            ),
            _buildCalculationRow(
              '= Platform Profit',
              '₦${platformProfit.toStringAsFixed(2)}',
            ),
            const SizedBox(height: 8),
            _buildCalculationRow(
              'API Discount',
              _airtimeApiDiscountMode == 'percentage' ? '$airtimeApiDiscount%' : '₦${airtimeApiDiscount.toStringAsFixed(2)}',
            ),
            _buildCalculationRow(
              '= API Profit',
              '₦${apiDiscountAmount.toStringAsFixed(2)}',
            ),
            const Divider(),
            const SizedBox(height: 8),
            _buildCalculationRow(
              'Total Profit',
              '₦${totalProfit.toStringAsFixed(2)}',
              isResult: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCalculationRow(String label, String value, {bool isResult = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: isResult ? 16 : 14,
            fontWeight: isResult ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: isResult ? 18 : 14,
            fontWeight: isResult ? FontWeight.bold : FontWeight.normal,
            color: isResult ? Colors.green : null,
          ),
        ),
      ],
    );
  }

  Future<void> _saveSettings() async {
    if (!_formKey.currentState!.validate()) {
      print('❌ [ProfitSettings] Form validation failed');
      return;
    }

    print('💾 [ProfitSettings] Starting save process...');
    print('   Profit mode: $_profitMode');
    print('   Deposit fee mode: $_depositFeeMode');

    setState(() {
      _isLoading = true;
    });

    try {
      final repository = ref.read(adminRepositoryProvider);
      
      // Build margins map based on mode
      final margins = <String, double>{};
      if (_profitMode == 'percentage') {
        margins['airtime_percentage'] = double.parse(_airtimeMarginController.text);
        margins['data_percentage'] = double.parse(_dataMarginController.text);
        margins['cable_percentage'] = double.parse(_cableTvMarginController.text);
        margins['electricity_percentage'] = double.parse(_electricityMarginController.text);
      } else {
        margins['airtime_flat'] = double.parse(_airtimeMarginController.text);
        margins['data_flat'] = double.parse(_dataMarginController.text);
        margins['cable_flat'] = double.parse(_cableTvMarginController.text);
        margins['electricity_flat'] = double.parse(_electricityMarginController.text);
      }

      print('📊 [ProfitSettings] Margins to save: $margins');
      print('📡 [ProfitSettings] Calling updateProfitSettings...');
      
      await repository.updateProfitSettings(
        profitMode: _profitMode,
        margins: margins,
      );
      
      print('✅ [ProfitSettings] updateProfitSettings completed');

      // Update deposit fee settings separately in admin_settings/default
      final depositFeeValue = _depositFeeMode == 'none' 
          ? 0.0 
          : double.parse(_depositFeeController.text);
      
      print('💰 [ProfitSettings] Saving deposit fee and API discount settings...');
      print('   Mode: $_depositFeeMode');
      print('   Value: $depositFeeValue');
      
      // Save profit configs with API discounts
      await _firestore.collection('admin_settings').doc('default').set({
        'deposit_fee_mode': _depositFeeMode,
        'deposit_fee_value': depositFeeValue,
        
        // Airtime profit config
        'airtime_profit_config': {
          'profit_mode': _profitMode,
          'profit_value': double.parse(_airtimeMarginController.text),
          'api_discount_mode': _airtimeApiDiscountMode,
          'api_discount_value': double.parse(_airtimeApiDiscountController.text),
        },
        
        // Data profit config
        'data_profit_config': {
          'profit_mode': _profitMode,
          'profit_value': double.parse(_dataMarginController.text),
          'api_discount_mode': _dataApiDiscountMode,
          'api_discount_value': double.parse(_dataApiDiscountController.text),
        },
        
        // Cable TV profit config
        'cable_tv_profit_config': {
          'profit_mode': _profitMode,
          'profit_value': double.parse(_cableTvMarginController.text),
          'api_discount_mode': _cableTvApiDiscountMode,
          'api_discount_value': double.parse(_cableTvApiDiscountController.text),
        },
        
        // Electricity profit config
        'electricity_profit_config': {
          'profit_mode': _profitMode,
          'profit_value': double.parse(_electricityMarginController.text),
          'api_discount_mode': _electricityApiDiscountMode,
          'api_discount_value': double.parse(_electricityApiDiscountController.text),
        },
        
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
      
      print('✅ [ProfitSettings] All settings including API discounts saved to Firestore');

      if (mounted) {
        print('✅ [ProfitSettings] All settings saved successfully');
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profit settings and API discounts saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        ref.invalidate(profitSettingsProvider);
      }
    } catch (e, stackTrace) {
      print('❌ [ProfitSettings] Error saving settings: $e');
      print('   Stack trace: $stackTrace');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to save settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildErrorView(String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Failed to load profit settings',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(error),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(profitSettingsProvider);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  /// Run backfill migration for existing checkout transactions
  Future<void> _runBackfillMigration() async {
    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Backfill Deposit Fees'),
        content: const Text(
          'This will update all existing checkout transactions that don\'t have deposit fee information with the current fee settings.\n\n'
          'This operation is safe and will not affect transactions that already have fee data.\n\n'
          'Continue?'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Run Migration'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    try {
      final repository = ref.read(adminRepositoryProvider);
      final result = await repository.backfillDepositFees();

      if (mounted) {
        setState(() => _isLoading = false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${result['message']}\n'
              'Updated: ${result['updated']} transactions\n'
              'Skipped: ${result['skipped']} transactions'
            ),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Migration failed: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
