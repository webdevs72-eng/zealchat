// ZealPoints Admin Dashboard Screen
// Manage ZealPoints system: view statistics, configure earnings, gift/revoke points

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/models/zealpoint_settings.dart';
import '../../zealpoints/services/zealpoint_service.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class ZealPointAdminScreen extends ConsumerStatefulWidget {
  const ZealPointAdminScreen({super.key});

  @override
  ConsumerState<ZealPointAdminScreen> createState() => _ZealPointAdminScreenState();
}

class _ZealPointAdminScreenState extends ConsumerState<ZealPointAdminScreen>
    with SingleTickerProviderStateMixin {
  final _zealPointService = ZealPointService();
  final _firestore = FirebaseFirestore.instance;
  
  late TabController _tabController;
  
  bool _isLoading = false;
  Map<String, dynamic>? _stats;
  ZealPointSettings? _settings;

  // Gift/Revoke form
  final _userIdController = TextEditingController();
  final _amountController = TextEditingController();
  final _noteController = TextEditingController();

  // Settings form controllers
  final _redemptionRateController = TextEditingController();
  final _minRedemptionController = TextEditingController();
  final _maxRedemptionPercentController = TextEditingController();
  
  final _airtimeEarnController = TextEditingController();
  final _dataEarnController = TextEditingController();
  final _electricityEarnController = TextEditingController();
  final _cableTvEarnController = TextEditingController();
  
  String _airtimeEarnMode = 'percentage';
  String _dataEarnMode = 'percentage';
  String _electricityEarnMode = 'percentage';
  String _cableTvEarnMode = 'percentage';

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadData();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _userIdController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    _redemptionRateController.dispose();
    _minRedemptionController.dispose();
    _maxRedemptionPercentController.dispose();
    _airtimeEarnController.dispose();
    _dataEarnController.dispose();
    _electricityEarnController.dispose();
    _cableTvEarnController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);
    
    try {
      // Load statistics
      final stats = await _zealPointService.getStats();
      
      // Load settings from Firestore
      final settingsDoc = await _firestore
          .collection('admin_settings')
          .doc('zealpoint_settings')
          .get();
      
      ZealPointSettings? settings;
      if (settingsDoc.exists) {
        final data = settingsDoc.data()!;
        // Convert any nested maps to Map<String, dynamic>
        final convertedData = _convertNestedMaps(data);
        settings = ZealPointSettings.fromMap(convertedData);
        _initializeSettingsForm(settings);
      }
      
      if (mounted) {
        setState(() {
          _stats = stats;
          _settings = settings;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load data: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _initializeSettingsForm(ZealPointSettings settings) {
    _redemptionRateController.text = settings.redemptionRate.toString();
    _minRedemptionController.text = settings.minRedemptionPoints.toString();
    _maxRedemptionPercentController.text = settings.maxRedemptionPercentage.toString();
    
    _airtimeEarnController.text = settings.airtime.earnValue.toString();
    _airtimeEarnMode = settings.airtime.earnMode == ZealPointEarnMode.percentage ? 'percentage' : 'fixed';
    
    _dataEarnController.text = settings.data.earnValue.toString();
    _dataEarnMode = settings.data.earnMode == ZealPointEarnMode.percentage ? 'percentage' : 'fixed';
    
    _electricityEarnController.text = settings.electricity.earnValue.toString();
    _electricityEarnMode = settings.electricity.earnMode == ZealPointEarnMode.percentage ? 'percentage' : 'fixed';
    
    _cableTvEarnController.text = settings.cableTv.earnValue.toString();
    _cableTvEarnMode = settings.cableTv.earnMode == ZealPointEarnMode.percentage ? 'percentage' : 'fixed';
  }

  @override
  Widget build(BuildContext context) {
    final hasPermission = ref.watch(hasPermissionProvider(AdminPermission.manageZealPoints));

    return Scaffold(
      appBar: AppBar(
        title: const Text('ZealPoints Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadData,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(icon: Icon(Icons.dashboard), text: 'Overview'),
            Tab(icon: Icon(Icons.card_giftcard), text: 'Gift/Revoke'),
            Tab(icon: Icon(Icons.settings), text: 'Settings'),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
              controller: _tabController,
              children: [
                _buildOverviewTab(hasPermission),
                _buildGiftRevokeTab(hasPermission),
                _buildSettingsTab(hasPermission),
              ],
            ),
    );
  }

  // ============================================================================
  // OVERVIEW TAB
  // ============================================================================

  Widget _buildOverviewTab(bool hasPermission) {
    if (_stats == null) {
      return const Center(child: Text('No statistics available'));
    }

    final totalCirculation = (_stats!['total_circulation'] as num?)?.toDouble() ?? 0;
    final totalEarnedToday = (_stats!['earned_today'] as num?)?.toDouble() ?? 0;
    final totalSpentToday = (_stats!['spent_today'] as num?)?.toDouble() ?? 0;
    final totalGiftedToday = (_stats!['gifted_today'] as num?)?.toDouble() ?? 0;
    
    final totalEarnedAllTime = (_stats!['total_earned_all_time'] as num?)?.toDouble() ?? 0;
    final totalSpentAllTime = (_stats!['total_spent_all_time'] as num?)?.toDouble() ?? 0;
    final totalGiftedAllTime = (_stats!['total_gifted_all_time'] as num?)?.toDouble() ?? 0;

    return RefreshIndicator(
      onRefresh: _loadData,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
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
                          'You do not have permission to modify ZealPoints settings',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 16),

            // System Status
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(
                      _settings?.systemEnabled == true ? Icons.check_circle : Icons.cancel,
                      color: _settings?.systemEnabled == true ? Colors.green : Colors.red,
                      size: 32,
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'System Status',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            _settings?.systemEnabled == true ? 'ENABLED' : 'DISABLED',
                            style: TextStyle(
                              fontSize: 14,
                              color: _settings?.systemEnabled == true ? Colors.green : Colors.red,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (hasPermission)
                      Switch(
                        value: _settings?.systemEnabled ?? false,
                        onChanged: (value) => _toggleSystemStatus(value),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Total Circulation
            Text(
              'Total Points in Circulation',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              color: Colors.blue[900]?.withOpacity(0.3),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    const Icon(Icons.account_balance_wallet, size: 48, color: Colors.blue),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Available Points',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                        ),
                        Text(
                          NumberFormat('#,##0').format(totalCirculation),
                          style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Today's Activity
            Text(
              'Today\'s Activity',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Earned',
                    totalEarnedToday,
                    Icons.add_circle,
                    Colors.green,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Spent',
                    totalSpentToday,
                    Icons.remove_circle,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Gifted',
                    totalGiftedToday,
                    Icons.card_giftcard,
                    Colors.purple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Net Change',
                    totalEarnedToday + totalGiftedToday - totalSpentToday,
                    Icons.trending_up,
                    Colors.blue,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // All-Time Statistics
            Text(
              'All-Time Statistics',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    _buildAllTimeStatRow('Total Earned', totalEarnedAllTime, Icons.add_circle, Colors.green),
                    const Divider(),
                    _buildAllTimeStatRow('Total Spent', totalSpentAllTime, Icons.remove_circle, Colors.orange),
                    const Divider(),
                    _buildAllTimeStatRow('Total Gifted', totalGiftedAllTime, Icons.card_giftcard, Colors.purple),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Redemption Settings Summary
            if (_settings != null) ...[
              Text(
                'Redemption Rules',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      _buildSettingRow('Redemption Rate', '${_settings!.redemptionRate} points = ₦1'),
                      const Divider(),
                      _buildSettingRow('Minimum to Redeem', '${_settings!.minRedemptionPoints} points'),
                      const Divider(),
                      _buildSettingRow('Max Discount', '${_settings!.maxRedemptionPercentage}% of bill'),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, double value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              NumberFormat('#,##0').format(value),
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAllTimeStatRow(String label, double value, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 16)),
          ),
          Text(
            NumberFormat('#,##0').format(value),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSettingRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 16)),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // GIFT/REVOKE TAB
  // ============================================================================

  Widget _buildGiftRevokeTab(bool hasPermission) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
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
                        'You do not have permission to gift or revoke points',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Gift Points Section
          Text(
            'Gift ZealPoints',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Award points to users for promotions, rewards, or compensation',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  TextField(
                    controller: _userIdController,
                    enabled: hasPermission,
                    decoration: const InputDecoration(
                      labelText: 'User ID',
                      hintText: 'Enter user ID',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _amountController,
                    enabled: hasPermission,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'Points Amount',
                      hintText: 'e.g., 100',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.stars),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _noteController,
                    enabled: hasPermission,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Note (optional)',
                      hintText: 'Reason for gifting points',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.note),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: hasPermission && !_isLoading ? _giftPoints : null,
                          icon: const Icon(Icons.card_giftcard),
                          label: const Text('Gift Points'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: hasPermission && !_isLoading ? _revokePoints : null,
                          icon: const Icon(Icons.remove_circle),
                          label: const Text('Revoke Points'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            padding: const EdgeInsets.all(16),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================================
  // SETTINGS TAB
  // ============================================================================

  Widget _buildSettingsTab(bool hasPermission) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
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
                        'You do not have permission to modify ZealPoints settings',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 16),

          // Redemption Settings
          Text(
            'Redemption Settings',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Allow Redemption Toggle
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Allow Redemption',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Enable users to spend ZealPoints on purchases',
                              style: TextStyle(
                                fontSize: 12,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: _settings?.allowRedemption ?? false,
                        onChanged: hasPermission
                            ? (value) {
                                setState(() {
                                  if (_settings != null) {
                                    // Create a new settings object with updated value
                                    // We'll handle the actual update in _saveSettings
                                    // For now just update the local state
                                  }
                                });
                                // Update immediately
                                _toggleRedemptionStatus(value);
                              }
                            : null,
                      ),
                    ],
                  ),
                  const Divider(height: 32),
                  TextField(
                    controller: _redemptionRateController,
                    enabled: hasPermission,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Redemption Rate',
                      hintText: 'e.g., 10 (10 points = ₦1)',
                      border: OutlineInputBorder(),
                      helperText: 'How many points equal ₦1',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _minRedemptionController,
                    enabled: hasPermission,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Minimum Points to Redeem',
                      hintText: 'e.g., 100',
                      border: OutlineInputBorder(),
                      helperText: 'Minimum points required for redemption',
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _maxRedemptionPercentController,
                    enabled: hasPermission,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Max Discount Percentage',
                      hintText: 'e.g., 50',
                      border: OutlineInputBorder(),
                      helperText: 'Maximum % of bill that can be paid with points',
                      suffixText: '%',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Earning Configuration
          Text(
            'Earning Configuration',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Configure how many points users earn for each bill type',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 16),

          // Airtime Earning
          _buildEarningCard(
            'Airtime',
            Icons.phone_android,
            Colors.blue,
            _airtimeEarnController,
            _airtimeEarnMode,
            (value) => setState(() => _airtimeEarnMode = value!),
            hasPermission,
          ),
          const SizedBox(height: 16),

          // Data Earning
          _buildEarningCard(
            'Data Bundle',
            Icons.wifi,
            Colors.green,
            _dataEarnController,
            _dataEarnMode,
            (value) => setState(() => _dataEarnMode = value!),
            hasPermission,
          ),
          const SizedBox(height: 16),

          // Electricity Earning
          _buildEarningCard(
            'Electricity',
            Icons.bolt,
            Colors.orange,
            _electricityEarnController,
            _electricityEarnMode,
            (value) => setState(() => _electricityEarnMode = value!),
            hasPermission,
          ),
          const SizedBox(height: 16),

          // Cable TV Earning
          _buildEarningCard(
            'Cable TV',
            Icons.tv,
            Colors.purple,
            _cableTvEarnController,
            _cableTvEarnMode,
            (value) => setState(() => _cableTvEarnMode = value!),
            hasPermission,
          ),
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
                label: Text(_isLoading ? 'Saving...' : 'Save Settings'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEarningCard(
    String title,
    IconData icon,
    Color color,
    TextEditingController controller,
    String mode,
    ValueChanged<String?> onModeChanged,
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
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: mode,
                    decoration: const InputDecoration(
                      labelText: 'Earn Mode',
                      border: OutlineInputBorder(),
                    ),
                    items: const [
                      DropdownMenuItem(value: 'percentage', child: Text('Percentage (%)')),
                      DropdownMenuItem(value: 'fixed', child: Text('Fixed Points')),
                    ],
                    onChanged: enabled ? onModeChanged : null,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: controller,
                    enabled: enabled,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'^\d*\.?\d*')),
                    ],
                    decoration: InputDecoration(
                      labelText: mode == 'percentage' ? 'Percentage' : 'Points',
                      hintText: mode == 'percentage' ? 'e.g., 2.0' : 'e.g., 10',
                      border: const OutlineInputBorder(),
                      suffixText: mode == 'percentage' ? '%' : 'pts',
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              _getEarningHint(title, mode, controller.text),
              style: TextStyle(fontSize: 12, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  String _getEarningHint(String category, String mode, String value) {
    final val = double.tryParse(value) ?? 0;
    if (mode == 'percentage') {
      final points = 1000 * (val / 100);
      return 'e.g., User earns ${points.toStringAsFixed(0)} points on a ₦1,000 $category purchase';
    } else {
      return 'e.g., User earns $val points on every $category purchase';
    }
  }

  // ============================================================================
  // ACTIONS
  // ============================================================================

  Future<void> _toggleSystemStatus(bool enabled) async {
    try {
      await _zealPointService.updateSettings(systemEnabled: enabled);
      await _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ZealPoints system ${enabled ? 'enabled' : 'disabled'}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update system status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _toggleRedemptionStatus(bool enabled) async {
    try {
      await _zealPointService.updateSettings(allowRedemption: enabled);
      await _loadData();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('ZealPoint redemption ${enabled ? 'enabled' : 'disabled'}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update redemption status: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _giftPoints() async {
    final userId = _userIdController.text.trim();
    final amountStr = _amountController.text.trim();
    final note = _noteController.text.trim();

    if (userId.isEmpty || amountStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter user ID and amount'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _zealPointService.giftPoints(
        userId: userId,
        amount: amount,
        note: note.isNotEmpty ? note : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully gifted $amount points to user'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Clear form
        _userIdController.clear();
        _amountController.clear();
        _noteController.clear();
        
        // Reload stats
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to gift points: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _revokePoints() async {
    final userId = _userIdController.text.trim();
    final amountStr = _amountController.text.trim();
    final note = _noteController.text.trim();

    if (userId.isEmpty || amountStr.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter user ID and amount'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    final amount = double.tryParse(amountStr);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid amount'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Confirm revocation
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Revocation'),
        content: Text('Are you sure you want to revoke $amount points from this user?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Revoke'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isLoading = true);

    try {
      await _zealPointService.revokePoints(
        userId: userId,
        amount: amount,
        note: note.isNotEmpty ? note : null,
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Successfully revoked $amount points from user'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Clear form
        _userIdController.clear();
        _amountController.clear();
        _noteController.clear();
        
        // Reload stats
        await _loadData();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to revoke points: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _saveSettings() async {
    final redemptionRate = double.tryParse(_redemptionRateController.text);
    final minRedemption = double.tryParse(_minRedemptionController.text);
    final maxRedemptionPercent = double.tryParse(_maxRedemptionPercentController.text);
    
    final airtimeEarn = double.tryParse(_airtimeEarnController.text);
    final dataEarn = double.tryParse(_dataEarnController.text);
    final electricityEarn = double.tryParse(_electricityEarnController.text);
    final cableTvEarn = double.tryParse(_cableTvEarnController.text);

    if (redemptionRate == null || minRedemption == null || maxRedemptionPercent == null ||
        airtimeEarn == null || dataEarn == null || electricityEarn == null || cableTvEarn == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please fill in all fields with valid numbers'),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await _zealPointService.updateSettings(
        redemptionRate: redemptionRate,
        minRedemptionPoints: minRedemption,
        maxRedemptionPercentage: maxRedemptionPercent,
        airtime: {
          'enabled': true,
          'earn_mode': _airtimeEarnMode,
          'earn_value': airtimeEarn,
        },
        data: {
          'enabled': true,
          'earn_mode': _dataEarnMode,
          'earn_value': dataEarn,
        },
        electricity: {
          'enabled': true,
          'earn_mode': _electricityEarnMode,
          'earn_value': electricityEarn,
        },
        cableTv: {
          'enabled': true,
          'earn_mode': _cableTvEarnMode,
          'earn_value': cableTvEarn,
        },
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        
        // Reload data
        await _loadData();
      }
    } catch (e) {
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
        setState(() => _isLoading = false);
      }
    }
  }

  /// Helper method to recursively convert nested maps
  Map<String, dynamic> _convertNestedMaps(Map<String, dynamic> data) {
    final result = <String, dynamic>{};
    
    data.forEach((key, value) {
      if (value is Map && value is! Map<String, dynamic>) {
        // Convert Map<Object?, Object?> to Map<String, dynamic>
        result[key] = Map<String, dynamic>.from(value);
      } else if (value is Map<String, dynamic>) {
        // Recursively convert nested maps
        result[key] = _convertNestedMaps(value);
      } else {
        result[key] = value;
      }
    });
    
    return result;
  }
}
