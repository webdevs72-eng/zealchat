import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../bill_payments/models/bill_provider_config.dart';

/// Admin API Settings Screen
/// 
/// Allows admins to configure payment API providers
class AdminApiSettingsScreen extends ConsumerStatefulWidget {
  const AdminApiSettingsScreen({super.key});

  @override
  ConsumerState<AdminApiSettingsScreen> createState() => _AdminApiSettingsScreenState();
}

class _AdminApiSettingsScreenState extends ConsumerState<AdminApiSettingsScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isSaving = false;
  List<PaymentApiConfig> _configs = [];

  final Map<String, Map<String, TextEditingController>> _controllers = {};

  @override
  void initState() {
    super.initState();
    _loadConfigs();
  }

  Future<void> _loadConfigs() async {
    try {
      // Backend expects 'providerConfigs' collection (each provider is a separate document)
      final snapshot = await _firestore
          .collection('providerConfigs')
          .get();

      final configsList = <PaymentApiConfig>[];
      
      if (snapshot.docs.isNotEmpty) {
        // Load existing configs from Firestore
        for (var doc in snapshot.docs) {
          final data = doc.data();
          final mergedData = {
            'provider': doc.id,  // Document ID is the provider name
            'isEnabled': data['isEnabled'] ?? data['enabled'] ?? false,
            'isActive': data['isActive'] ?? data['active'] ?? false,
            'environment': data['activeEnvironment'] ?? data['environment'] ?? 'sandbox',
            'apiKey': data['apiKey'] ?? '',
            'secretKey': data['secretKey'],
            'publicKey': data['publicKey'],
            'sandboxBaseUrl': data['sandboxBaseUrl'] ?? _getDefaultSandboxUrl(doc.id),
            'productionBaseUrl': data['productionBaseUrl'] ?? data['productionUrl'] ?? _getDefaultProductionUrl(doc.id),
          };
          configsList.add(PaymentApiConfig.fromJson(mergedData));
        }
        
        // Add any missing providers with defaults
        for (var provider in PaymentProvider.values) {
          if (!configsList.any((c) => c.provider == provider.name)) {
            configsList.add(_createDefaultConfig(provider.name));
          }
        }
      } else {
        // No configs exist, create defaults for all providers
        for (var provider in PaymentProvider.values) {
          configsList.add(_createDefaultConfig(provider.name));
        }
      }

      setState(() {
        _configs = configsList;
        _initializeControllers();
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
        'secretKey': TextEditingController(text: config.secretKey ?? ''),
        'publicKey': TextEditingController(text: config.publicKey ?? ''),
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
            onPressed: _loadConfigs,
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
                  _buildActiveProviderSection(),
                  const SizedBox(height: 24),
                  ...PaymentProvider.values.map((provider) {
                    final config = _configs.firstWhere(
                      (c) => c.provider == provider.name,
                      orElse: () => _createDefaultConfig(provider.name),
                    );
                    return Column(
                      children: [
                        _buildProviderCard(config),
                        const SizedBox(height: 16),
                      ],
                    );
                  }),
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
            DropdownButtonFormField<String>(
              value: activeConfig.provider,
              decoration: const InputDecoration(
                labelText: 'Select Active Provider',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.api),
              ),
              items: PaymentProvider.values.map((provider) {
                return DropdownMenuItem(
                  value: provider.name,
                  child: Text(provider.displayName),
                );
              }).toList(),
              onChanged: (providerName) {
                if (providerName != null) {
                  _setActiveProvider(providerName);
                }
              },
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
          Icons.payment,
          color: config.isEnabled ? Colors.blue : Colors.grey,
        ),
        title: Text(_getProviderDisplayName(config.provider)),
        subtitle: Text(
          config.isEnabled ? 'Enabled • ${config.environment}' : 'Disabled',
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
                Row(
                  children: [
                    const Text('Environment:'),
                    const SizedBox(width: 16),
                    ChoiceChip(
                      label: const Text('Sandbox'),
                      selected: config.environment == 'sandbox',
                      onSelected: (selected) {
                        if (selected) _updateEnvironment(config, 'sandbox');
                      },
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('Production'),
                      selected: config.environment == 'production',
                      selectedColor: Colors.red.shade100,
                      onSelected: (selected) {
                        if (selected) _updateEnvironment(config, 'production');
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: controllers['apiKey'],
                  decoration: const InputDecoration(
                    labelText: 'API Key',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.key),
                  ),
                ),
                const SizedBox(height: 12),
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
                if (config.provider == 'payscribe') ...[
                  TextField(
                    controller: controllers['publicKey'],
                    decoration: const InputDecoration(
                      labelText: 'Public Key (Optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock_open),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: controllers['sandboxUrl'],
                  decoration: const InputDecoration(
                    labelText: 'Sandbox Base URL',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.cloud_outlined),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: controllers['productionUrl'],
                  decoration: const InputDecoration(
                    labelText: 'Production Base URL',
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.cloud),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  PaymentApiConfig _createDefaultConfig(String providerName) {
    return PaymentApiConfig(
      provider: providerName,
      isEnabled: false,
      isActive: false,
      environment: 'sandbox',
      apiKey: '',
      sandboxBaseUrl: _getDefaultSandboxUrl(providerName),
      productionBaseUrl: _getDefaultProductionUrl(providerName),
    );
  }

  String _getProviderDisplayName(String providerName) {
    try {
      return PaymentProvider.values
          .firstWhere((p) => p.name == providerName)
          .displayName;
    } catch (_) {
      return providerName;
    }
  }

  String _getDefaultSandboxUrl(String providerName) {
    switch (providerName) {
      case 'payscribe':
        return 'https://sandbox.payscribe.ng/api';
      case 'vtung':
        return 'https://sandbox.vtu.ng/api';
      default:
        return '';
    }
  }

  String _getDefaultProductionUrl(String providerName) {
    switch (providerName) {
      case 'payscribe':
        return 'https://api.payscribe.ng';
      case 'vtung':
        return 'https://vtu.ng/api';
      default:
        return '';
    }
  }

  Future<void> _setActiveProvider(String providerName) async {
    try {
      // Update all providers' isActive status (each provider is a separate document)
      final batch = _firestore.batch();
      
      for (var config in _configs) {
        final docRef = _firestore
            .collection('providerConfigs')
            .doc(config.provider);
        
        batch.set(docRef, {
          'isActive': config.provider == providerName,
          'active': config.provider == providerName,  // Alias for backend compatibility
          'isEnabled': config.isEnabled,
          'enabled': config.isEnabled,  // Alias
          'activeEnvironment': config.environment,
          'apiKey': config.apiKey,
          'secretKey': config.secretKey,
          'publicKey': config.publicKey,
          'sandboxBaseUrl': config.sandboxBaseUrl,
          'productionBaseUrl': config.productionBaseUrl,
          'productionUrl': config.productionBaseUrl,  // Alias
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();
      
      // Also update routing rule for all bill types to use this provider
      await _updateRoutingRules(providerName);

      await _loadConfigs();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_getProviderDisplayName(providerName)} is now active'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }
  
  Future<void> _updateRoutingRules(String providerName) async {
    try {
      // Update all bill types to use the selected provider
      final batch = _firestore.batch();
      
      final billTypes = ['AIRTIME', 'DATA', 'CABLE', 'ELECTRICITY', 'BETTING'];
      for (var billType in billTypes) {
        final docRef = _firestore
            .collection('billRoutingRules')
            .doc(billType);
        
        batch.set(docRef, {
          'primaryProviderId': providerName,
          'fallbackProviderId': providerName == 'payscribe' ? 'vtung' : 'payscribe',
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }
      
      await batch.commit();
    } catch (e) {
      print('Error updating routing rules: $e');
    }
  }

  Future<void> _toggleProvider(String providerName, bool enabled) async {
    try {
      // Get current config to preserve other fields
      final currentConfig = _configs.firstWhere(
        (c) => c.provider == providerName,
        orElse: () => _createDefaultConfig(providerName),
      );

      await _firestore
          .collection('providerConfigs')
          .doc(providerName)
          .set({
        'isEnabled': enabled,
        'enabled': enabled,  // Alias for backend
        'isActive': currentConfig.isActive,
        'active': currentConfig.isActive,  // Alias
        'activeEnvironment': currentConfig.environment,
        'apiKey': currentConfig.apiKey,
        'secretKey': currentConfig.secretKey,
        'publicKey': currentConfig.publicKey,
        'sandboxBaseUrl': currentConfig.sandboxBaseUrl,
        'productionBaseUrl': currentConfig.productionBaseUrl,
        'productionUrl': currentConfig.productionBaseUrl,  // Alias
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _loadConfigs();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_getProviderDisplayName(providerName)} ${enabled ? "enabled" : "disabled"}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _updateEnvironment(PaymentApiConfig config, String environment) async {
    try {
      await _firestore
          .collection('providerConfigs')
          .doc(config.provider)
          .set({
        'activeEnvironment': environment,
        'environment': environment,  // Alias
        'isEnabled': config.isEnabled,
        'enabled': config.isEnabled,  // Alias
        'isActive': config.isActive,
        'active': config.isActive,  // Alias
        'apiKey': config.apiKey,
        'secretKey': config.secretKey,
        'publicKey': config.publicKey,
        'sandboxBaseUrl': config.sandboxBaseUrl,
        'productionBaseUrl': config.productionBaseUrl,
        'productionUrl': config.productionBaseUrl,  // Alias
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await _loadConfigs();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Environment changed to $environment'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  Future<void> _saveAllConfigs() async {
    setState(() => _isSaving = true);

    try {
      final batch = _firestore.batch();

      for (var config in _configs) {
        final controllers = _controllers[config.provider];
        if (controllers == null) continue;

        final docRef = _firestore
            .collection('providerConfigs')
            .doc(config.provider);

        batch.set(docRef, {
          'isEnabled': config.isEnabled,
          'enabled': config.isEnabled,  // Alias
          'isActive': config.isActive,
          'active': config.isActive,  // Alias
          'activeEnvironment': config.environment,
          'apiKey': controllers['apiKey']!.text.trim(),
          'secretKey': controllers['secretKey']!.text.trim(),
          'publicKey': controllers['publicKey']!.text.trim(),
          'sandboxBaseUrl': controllers['sandboxUrl']!.text.trim(),
          'productionBaseUrl': controllers['productionUrl']!.text.trim(),
          'productionUrl': controllers['productionUrl']!.text.trim(),  // Alias
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
      }

      await batch.commit();
      await _loadConfigs();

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
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }
}
