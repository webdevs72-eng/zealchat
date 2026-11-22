import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HMSSettingsScreen extends ConsumerStatefulWidget {
  const HMSSettingsScreen({super.key});

  @override
  ConsumerState<HMSSettingsScreen> createState() => _HMSSettingsScreenState();
}

class _HMSSettingsScreenState extends ConsumerState<HMSSettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  final _appAccessKeyController = TextEditingController();
  final _appSecretController = TextEditingController();
  final _defaultRoomIdController = TextEditingController();
  bool _isLoading = false;
  bool _obscureAppSecret = true;

  @override
  void dispose() {
    _appAccessKeyController.dispose();
    _appSecretController.dispose();
    _defaultRoomIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = FirebaseFirestore.instance
        .collection('app_settings')
        .doc('hms')
        .snapshots();

    return Scaffold(
      appBar: AppBar(
        title: const Text('100ms Voice/Video Settings'),
        actions: [
          IconButton(
            icon: const Icon(Icons.save),
            onPressed: _isLoading ? null : _saveConfiguration,
            tooltip: 'Save 100ms Configuration',
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: settingsAsync,
        builder: (context, snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            return _buildErrorView(snap.error.toString());
          }
          final data = snap.data?.data() as Map<String, dynamic>?;
          if (_appAccessKeyController.text.isEmpty) {
            _appAccessKeyController.text = data?['app_access_key'] ?? '';
            _appSecretController.text = data?['app_secret'] ?? '';
            _defaultRoomIdController.text = data?['default_room_id'] ?? '';
          }
          return _buildForm();
        },
      ),
    );
  }

  Widget _buildForm() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info Card
            Card(
              color: Colors.purple[50],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.video_call, color: Colors.purple[700]),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '100ms Voice/Video Configuration',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.purple[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Get credentials from 100ms Dashboard (dashboard.100ms.live) → Developer section. Keys are stored in Firestore app_settings/hms and read server-side only.',
                            style: TextStyle(fontSize: 13, color: Colors.purple[800]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // App Access Key
            const Text(
              'App Access Key',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _appAccessKeyController,
                      decoration: const InputDecoration(
                        labelText: '100ms App Access Key',
                        hintText: '6xxxxxxxxxxxxxxxxxxxxx',
                        border: OutlineInputBorder(),
                        helperText: 'Found in 100ms Dashboard → Developer section',
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'App Access Key is required' : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // App Secret
            const Text(
              'App Secret',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _appSecretController,
                      obscureText: _obscureAppSecret,
                      decoration: InputDecoration(
                        labelText: '100ms App Secret',
                        hintText: 'Your app secret key',
                        border: const OutlineInputBorder(),
                        helperText: 'Found in 100ms Dashboard → Developer section',
                        suffixIcon: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                _obscureAppSecret
                                    ? Icons.visibility
                                    : Icons.visibility_off,
                              ),
                              onPressed: () =>
                                  setState(() => _obscureAppSecret = !_obscureAppSecret),
                            ),
                          ],
                        ),
                      ),
                      validator: (v) =>
                          v == null || v.isEmpty ? 'App Secret is required' : null,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.warning, size: 16, color: Colors.orange[700]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'Keep secret! Never expose in client-side code. Used server-side to generate JWT tokens.',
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

            // Default Room ID (Optional)
            const Text(
              'Default Room ID (Optional)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextFormField(
                      controller: _defaultRoomIdController,
                      decoration: const InputDecoration(
                        labelText: 'Default Room ID',
                        hintText: 'Leave empty to create rooms dynamically',
                        border: OutlineInputBorder(),
                        helperText:
                            'Optional: Use a pre-created room or leave empty for dynamic room creation',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Icon(Icons.info, size: 16, color: Colors.blue[700]),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            'If empty, Cloud Functions will create a new room for each call.',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[700],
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

            // Documentation Link
            Card(
              color: Colors.grey[100],
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.help_outline, color: Colors.grey[700]),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Need Help?',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Visit dashboard.100ms.live to get your credentials\nDocs: www.100ms.live/docs',
                            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Save Button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _isLoading ? null : _saveConfiguration,
                icon: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save),
                label: Text(_isLoading ? 'Saving...' : 'Save 100ms Credentials'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Colors.purple,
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

    setState(() => _isLoading = true);

    try {
      await FirebaseFirestore.instance
          .collection('app_settings')
          .doc('hms')
          .set({
        'app_access_key': _appAccessKeyController.text.trim(),
        'app_secret': _appSecretController.text.trim(),
        'default_room_id': _defaultRoomIdController.text.trim(),
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ 100ms credentials saved successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to save credentials: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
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
              onPressed: () => setState(() {}),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }
}
