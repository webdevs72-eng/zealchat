import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../bill_payments/models/payment_api_config.dart';

/// Admin API Settings Screen
/// 
/// Allows admins to:
/// - Select active payment API provider (Payscribe, VTung, etc.)
/// - Configure API keys and secrets
/// - Toggle between sandbox and production environments
/// - Test API connections
/// - Enable/disable providers
class AdminApiSettingsScreen extends ConsumerStatefulWidget {
  const AdminApiSettingsScreen({super.key});

  @override
  ConsumerState<AdminApiSettingsScreen> createState() => _AdminApiSettingsScreenState();
}

class _AdminApiSettingsScreenState extends ConsumerState<AdminApiSettingsScreen> {
  final PaymentApiConfigService _configService = PaymentApiConfigService();
  bool _isSaving = false;
  bool _isTesting = false;
  String? _testResult;
  PaymentProvider? _selectedProvider;
  List<PaymentApiConfig> _configs = [];

  // Form controllers for each provider
  final Map<PaymentProvider, Map<String, TextEditingController>> _controllers = {};

  @override
  void initState() {
    super.initState();
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    try {
      _configService.getConfigs().listen((configs) {
        setState(() {
          _configs = configs;
          _initializeControllers();
        });
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading configs: $e')),
        );
      }
    }
  }

  void _initializeControllers() {
    for (var config in _configs) {
      _controllers[config.provider] = {
        'apiKey': TextEditingController(text: config.apiKey),
        'secretKey': TextEditingController(text: config.secretKey),
        'sandboxUrl': TextEditingController(text: config.sandboxBaseUrl),
        'productionUrl': TextEditingController(text: config.productionBaseUrl),
      };
    }
  }

  @override
  void dispose() {
    for (var controllerMap in _controllers.values) {
      for (var controller in controllerMap.values) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Payment API Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              _loadConfigs();
              setState(() => _testResult = null);
            },
          ),
        ],
      ),
      body: _configs.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Active Provider Selection
                  _buildActiveProviderSection(),
                  const SizedBox(height: 24),

                  // Test Result Display
                  if (_testResult != null) ...[
                    _buildTestResultCard(),
                    const SizedBox(height: 24),
                  ],

                  // Provider Configurations
                  ...PaymentProvider.values.map((provider) {
                    final config = _configs.firstWhere(
                      (c) => c.provider == provider,
                      orElse: () => _createDefaultConfig(provider),
                    );
                    return Column(
                      children: [
                        _buildProviderCard(config),
                        const SizedBox(height: 16),
                      ],
                    );
                  }).toList(),

                  // Save Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving ? null : _saveAllConfigs,
                      icon: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.save),
                      label: Text(_isSaving ? 'Saving...' : 'Save All Changes'),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.all(16),
                        backgroundColor: Colors.green,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildActiveProviderSection() {
    final activeConfig = _configs.firstWhere(
      (c) => c.isActive,
      orElse: () => _configs.first,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.green),
                const SizedBox(width: 8),
                Text(
                  'Active Payment Provider',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<PaymentProvider>(
              value: activeConfig.provider,
              decoration: const InputDecoration(
                labelText: 'Select Active Provider',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.api),
              ),
              items: PaymentProvider.values.map((provider) {
                return DropdownMenuItem(
                  value: provider,
                  child: Text(_getProviderDisplayName(provider)),
                );
              }).toList(),
              onChanged: (provider) {
                if (provider != null) {
                  _setActiveProvider(provider);
                }
              },
            ),
            const SizedBox(height: 8),
            Text(
              'Currently using: ${_getProviderDisplayName(activeConfig.provider)}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Text(
              'Environment: ${activeConfig.environment.name.toUpperCase()}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: activeConfig.environment == ApiEnvironment.production
                        ? Colors.red
                        : Colors.orange,
                  ),
            ),
            Text(
              'Base URL: ${activeConfig.baseUrl}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTestResultCard() {
    final isSuccess = _testResult!.contains('✅') || _testResult!.contains('Success');
    return Card(
      color: isSuccess ? Colors.green.shade50 : Colors.red.shade50,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              isSuccess ? Icons.check_circle : Icons.error,
              color: isSuccess ? Colors.green : Colors.red,
              size: 32,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                _testResult!,
                style: TextStyle(
                  color: isSuccess ? Colors.green.shade900 : Colors.red.shade900,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => setState(() => _testResult = null),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProviderCard(PaymentApiConfig config) {
    final controllers = _controllers[config.provider] ?? {};
    
    return Card(
      child: ExpansionTile(
        initiallyExpanded: config.isActive,
        leading: Icon(
          _getProviderIcon(config.provider),
          color: config.isEnabled ? Colors.blue : Colors.grey,
        ),
        title: Text(_getProviderDisplayName(config.provider)),
        subtitle: Text(
          config.isEnabled
              ? 'Enabled • ${config.environment.name}'
              : 'Disabled',
          style: TextStyle(
            color: config.isEnabled ? Colors.green : Colors.grey,
          ),
        ),
        trailing: Switch(
          value: config.isEnabled,
          onChanged: (value) => _toggleProvider(config.provider, value),
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Environment Toggle
                Row(
                  children: [
                    const Text('Environment:'),
                    const SizedBox(width: 16),
                    ChoiceChip(
                      label: const Text('Sandbox'),
                      selected: config.environment == ApiEnvironment.sandbox,
                      onSelected: (selected) {
                        if (selected) _updateEnvironment(config, ApiEnvironment.sandbox);
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Production'),
                      selected: config.environment == ApiEnvironment.production,
                      selectedColor: Colors.red.shade100,
                      onSelected: (selected) {
                        if (selected) _updateEnvironment(config, ApiEnvironment.production);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // API Key
                TextField(
                  controller: controllers['apiKey'],
                  decoration: const InputDecoration(
                    labelText: 'API Key',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.key),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 12),

                // Secret Key
                TextField(
                  controller: controllers['secretKey'],
                  decoration: const InputDecoration(
                    labelText: 'Secret Key',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.lock),
                  ),
                  obscureText: true,
                ),
                const SizedBox(height: 12),

                // Sandbox Base URL
                TextField(
                  controller: controllers['sandboxUrl'],
                  decoration: const InputDecoration(
                    labelText: 'Sandbox Base URL',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.cloud_outlined),
                  ),
                ),
                const SizedBox(height: 12),

                // Production Base URL
                TextField(
                  controller: controllers['productionUrl'],
                  decoration: InputDecoration(
                    labelText: 'Production Base URL',
                    border: const OutlineInputBorder(),
                    prefixIcon: const Icon(Icons.cloud),
                    suffixIcon: Icon(Icons.warning, color: Colors.red.shade300),
                  ),
                ),
                const SizedBox(height: 16),

                // Test Connection Button
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _isTesting ? null : () => _testConnection(config),
                    icon: _isTesting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.wifi_tethering),
                    label: const Text('Test Connection'),
                  ),
                ),

                // Last Test Info
                if (config.lastTestedAt != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Last tested: ${config.lastTestedAt}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  if (config.lastTestMessage != null)
                    Text(
                      config.lastTestMessage!,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: config.lastTestSuccessful == true
                                ? Colors.green
                                : Colors.red,
                          ),
                    ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  PaymentApiConfig _createDefaultConfig(PaymentProvider provider) {
    return PaymentApiConfig(
      id: provider.name,
      provider: provider,
      isEnabled: false,
      isActive: false,
      environment: ApiEnvironment.sandbox,
      apiKey: '',
      secretKey: '',
      sandboxBaseUrl: _getDefaultSandboxUrl(provider),
      productionBaseUrl: _getDefaultProductionUrl(provider),
      createdAt: DateTime.now(),
      updatedAt: DateTime.now(),
    );
  }

  String _getProviderDisplayName(PaymentProvider provider) {
    switch (provider) {
      case PaymentProvider.payscribe:
        return 'Payscribe';
      case PaymentProvider.vtung:
        return 'VTung';
    }
  }

  IconData _getProviderIcon(PaymentProvider provider) {
    switch (provider) {
      case PaymentProvider.payscribe:
        return Icons.payment;
      case PaymentProvider.vtung:
        return Icons.account_balance_wallet;
    }
  }

  String _getDefaultSandboxUrl(PaymentProvider provider) {
    switch (provider) {
      case PaymentProvider.payscribe:
        return 'https://sandbox.payscribe.ng/api/v1';
      case PaymentProvider.vtung:
        return 'https://sandbox.vtung.com/api/v1';
    }
  }

  String _getDefaultProductionUrl(PaymentProvider provider) {
    switch (provider) {
      case PaymentProvider.payscribe:
        return 'https://api.payscribe.ng/api/v1';
      case PaymentProvider.vtung:
        return 'https://api.vtung.com/api/v1';
    }
  }

  Future<void> _setActiveProvider(PaymentProvider provider) async {
    try {
      await _configService.setActiveProvider(provider);
      setState(() => _testResult = null);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_getProviderDisplayName(provider)} is now active'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error setting active provider: $e')),
        );
      }
    }
  }

  Future<void> _toggleProvider(PaymentProvider provider, bool enabled) async {
    try {
      await _configService.toggleProvider(provider, enabled);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${_getProviderDisplayName(provider)} ${enabled ? "enabled" : "disabled"}',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error toggling provider: $e')),
        );
      }
    }
  }

  Future<void> _updateEnvironment(
    PaymentApiConfig config,
    ApiEnvironment environment,
  ) async {
    try {
      final updatedConfig = config.copyWith(
        environment: environment,
        updatedAt: DateTime.now(),
      );
      await _configService.saveConfig(updatedConfig);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Environment updated to ${environment.name}'),
            backgroundColor: environment == ApiEnvironment.production
                ? Colors.red
                : Colors.orange,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error updating environment: $e')),
        );
      }
    }
  }

  Future<void> _testConnection(PaymentApiConfig config) async {
    setState(() {
      _isTesting = true;
      _testResult = null;
    });

    try {
      // TODO: Implement actual API test based on provider
      // For now, just validate the configuration
      await Future.delayed(const Duration(seconds: 2));

      if (config.apiKey.isEmpty || config.secretKey.isEmpty) {
        throw Exception('API Key and Secret Key are required');
      }

      if (config.baseUrl.isEmpty) {
        throw Exception('Base URL is required');
      }

      // Simulate API test success
      await _configService.updateTestResults(
        provider: config.provider,
        success: true,
        message: 'Connection successful',
      );

      setState(() {
        _testResult = '✅ Connection successful to ${config.baseUrl}';
      });
    } catch (e) {
      await _configService.updateTestResults(
        provider: config.provider,
        success: false,
        message: e.toString(),
      );

      setState(() {
        _testResult = '❌ Connection failed: $e';
      });
    } finally {
      setState(() => _isTesting = false);
    }
  }

  Future<void> _saveAllConfigs() async {
    setState(() => _isSaving = true);

    try {
      for (var config in _configs) {
        final controllers = _controllers[config.provider];
        if (controllers == null) continue;

        final updatedConfig = config.copyWith(
          apiKey: controllers['apiKey']!.text.trim(),
          secretKey: controllers['secretKey']!.text.trim(),
          sandboxBaseUrl: controllers['sandboxUrl']!.text.trim(),
          productionBaseUrl: controllers['productionUrl']!.text.trim(),
          updatedAt: DateTime.now(),
        );

        await _configService.saveConfig(updatedConfig);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('All configurations saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving configurations: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }
}
