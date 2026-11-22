// StroWallet Configuration Screen
// Manage StroWallet API keys (Public Key and Secret Key)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';
import '../../bill_payments/providers/bill_providers.dart' as bill_providers;

class StroWalletConfigScreen extends ConsumerStatefulWidget {
  const StroWalletConfigScreen({super.key});

  @override
  ConsumerState<StroWalletConfigScreen> createState() => _StroWalletConfigScreenState();
}

class _StroWalletConfigScreenState extends ConsumerState<StroWalletConfigScreen> {
  final _formKey = GlobalKey<FormState>();
  final _publicKeyController = TextEditingController();
  final _secretKeyController = TextEditingController();
  final _payscribePublicKeyController = TextEditingController();
  final _payscribeSecretKeyController = TextEditingController();
  final _payscribeBaseUrlController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscurePublicKey = true;
  bool _obscureSecretKey = true;
  bool _obscurePayscribePublicKey = true;
  bool _obscurePayscribeSecretKey = true;

  @override
  void dispose() {
    _publicKeyController.dispose();
    _secretKeyController.dispose();
    _payscribePublicKeyController.dispose();
    _payscribeSecretKeyController.dispose();
    _payscribeBaseUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(bill_providers.adminSettingsProvider);
    final hasPermission = ref.watch(hasPermissionProvider(AdminPermission.updateConfig));

    logPermissionCheck('StroWalletConfigScreen', AdminPermission.updateConfig, hasPermission);

    return Scaffold(
      appBar: AppBar(
        title: const Text('API Configuration'),
        actions: [
          if (hasPermission)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _isLoading ? null : _saveConfiguration,
              tooltip: 'Save Configuration',
            ),
        ],
      ),
      body: settingsAsync.when(
        data: (settings) {
          if (_publicKeyController.text.isEmpty) {
            _initializeForm(settings);
          }
          return _buildForm(hasPermission);
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, _) => _buildErrorView(error.toString()),
      ),
    );
  }

  void _initializeForm(AdminSettings settings) {
    _publicKeyController.text = settings.strowalletPublicKey ?? '';
    _secretKeyController.text = settings.strowalletSecretKey ?? '';
    _payscribePublicKeyController.text = settings.payscribePublicKey ?? '';
    _payscribeSecretKeyController.text = settings.payscribeSecretKey ?? '';
    _payscribeBaseUrlController.text = settings.payscribeBaseUrl ?? 'https://sandbox.payscribe.ng/api/v1';
  }

  Widget _buildForm(bool hasPermission) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header Info
            Card(
              color: Colors.blue[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.blue[700]),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'StroWallet API Configuration',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'These keys are used for wallet deposits (Checkout Payments) and bill payments (Airtime, Data, Cable TV, Electricity)',
                            style: TextStyle(fontSize: 13, color: Colors.blue[800]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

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
                          'You do not have permission to modify this configuration',
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            if (!hasPermission) const SizedBox(height: 24),

            // API Keys Section
            Text(
              'API Keys',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Get your API keys from StroWallet Dashboard → Settings → API Keys',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),

            // Public Key
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.key, color: Colors.blue[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Public Key',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _publicKeyController,
                      enabled: hasPermission,
                      obscureText: _obscurePublicKey,
                      decoration: InputDecoration(
                        labelText: 'Public Key',
                        hintText: 'pub_xxxxxxxxxxxx',
                        border: const OutlineInputBorder(),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _obscurePublicKey
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePublicKey = !_obscurePublicKey;
                                });
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _publicKeyController.text),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Public key copied'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Public key is required';
                        }
                        if (!value.startsWith('pub_')) {
                          return 'Invalid public key format (must start with pub_)';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Secret Key
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Secret Key',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _secretKeyController,
                      enabled: hasPermission,
                      obscureText: _obscureSecretKey,
                      decoration: InputDecoration(
                        labelText: 'Secret Key',
                        hintText: 'sec_xxxxxxxxxxxx',
                        border: const OutlineInputBorder(),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _obscureSecretKey
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscureSecretKey = !_obscureSecretKey;
                                });
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _secretKeyController.text),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Secret key copied'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Secret key is required';
                        }
                        if (!value.startsWith('sec_')) {
                          return 'Invalid secret key format (must start with sec_)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.warning, size: 16, color: Colors.orange[700]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Keep this secret! Never share or expose in client-side code',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Payscribe Section
            const Divider(thickness: 2),
            const SizedBox(height: 32),
            Text(
              'Payscribe API',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'Configure Payscribe for deposits, virtual accounts & bill payments',
              style: TextStyle(fontSize: 14, color: Colors.grey[600]),
            ),
            const SizedBox(height: 16),

            // Payscribe Info Card
            Card(
              color: Colors.purple[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.purple[700]),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Payscribe API Configuration',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.purple[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Used for wallet deposits, virtual accounts, payment links & bill payments',
                            style: TextStyle(fontSize: 13, color: Colors.purple[800]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Payscribe Public Key
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.key, color: Colors.purple[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Payscribe Public Key',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _payscribePublicKeyController,
                      enabled: hasPermission,
                      obscureText: _obscurePayscribePublicKey,
                      decoration: InputDecoration(
                        labelText: 'Public Key',
                        hintText: 'pk_test_... or pk_live_...',
                        border: const OutlineInputBorder(),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _obscurePayscribePublicKey
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePayscribePublicKey = !_obscurePayscribePublicKey;
                                });
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _payscribePublicKeyController.text),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Payscribe public key copied'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Payscribe public key is required';
                        }
                        if (!value.startsWith('pk_')) {
                          return 'Invalid format (must start with pk_)';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Payscribe Secret Key
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.lock, color: Colors.red[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Payscribe Secret Key',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _payscribeSecretKeyController,
                      enabled: hasPermission,
                      obscureText: _obscurePayscribeSecretKey,
                      decoration: InputDecoration(
                        labelText: 'Secret Key',
                        hintText: 'sk_test_... or sk_live_...',
                        border: const OutlineInputBorder(),
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _obscurePayscribeSecretKey
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () {
                                setState(() {
                                  _obscurePayscribeSecretKey = !_obscurePayscribeSecretKey;
                                });
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.copy),
                              onPressed: () {
                                Clipboard.setData(
                                  ClipboardData(text: _payscribeSecretKeyController.text),
                                );
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Payscribe secret key copied'),
                                    duration: Duration(seconds: 2),
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Payscribe secret key is required';
                        }
                        if (!value.startsWith('sk_')) {
                          return 'Invalid format (must start with sk_)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.warning, size: 16, color: Colors.orange[700]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Keep this secret! Never share or expose in client-side code',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Payscribe Base URL
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.link, color: Colors.purple[700]),
                        const SizedBox(width: 8),
                        const Text(
                          'Payscribe Base URL',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _payscribeBaseUrlController,
                      enabled: hasPermission,
                      decoration: const InputDecoration(
                        labelText: 'Base URL',
                        hintText: 'https://sandbox.payscribe.ng/api/v1',
                        border: OutlineInputBorder(),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Base URL is required';
                        }
                        if (!value.startsWith('http')) {
                          return 'Must be a valid URL';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 32),

            // Save Button
            if (hasPermission)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _isLoading ? null : _saveConfiguration,
                  icon: _isLoading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isLoading ? 'Saving...' : 'Save API Keys'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.all(16),
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _saveConfiguration() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Get current settings
      final currentSettings = await ref.read(bill_providers.adminSettingsProvider.future);
      
      // Update with new keys
      final updatedSettings = currentSettings.copyWith(
        strowalletPublicKey: _publicKeyController.text.trim(),
        strowalletSecretKey: _secretKeyController.text.trim(),
        payscribePublicKey: _payscribePublicKeyController.text.trim(),
        payscribeSecretKey: _payscribeSecretKeyController.text.trim(),
        payscribeBaseUrl: _payscribeBaseUrlController.text.trim(),
      );
      
      // Save to Firestore (use 'main' document, not 'default')
      await FirebaseFirestore.instance
          .collection('admin_settings')
          .doc('main')
          .set(updatedSettings.toJson(), SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ API keys saved successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
        
        // Refresh the settings
        ref.invalidate(bill_providers.adminSettingsProvider);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to save configuration: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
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
              'Failed to load configuration',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(bill_providers.adminSettingsProvider);
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
