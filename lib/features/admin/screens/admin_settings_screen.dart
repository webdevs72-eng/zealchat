import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/navigation_helper.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class AdminSettingsScreen extends ConsumerStatefulWidget {
  const AdminSettingsScreen({super.key});

  @override
  ConsumerState<AdminSettingsScreen> createState() =>
      _AdminSettingsScreenState();
}

class _AdminSettingsScreenState extends ConsumerState<AdminSettingsScreen> {
  late TextEditingController _strowalletPublicKeyController;
  late TextEditingController _strowalletSecretKeyController;
  late TextEditingController _payscribePublicKeyController;
  late TextEditingController _payscribeSecretKeyController;
  late TextEditingController _payscribeBaseUrlController;
  late TextEditingController _livekitUrlController;
  late TextEditingController _livekitApiKeyController;
  late TextEditingController _hmsAppAccessKeyController;
  late TextEditingController _hmsAppSecretController;
  late TextEditingController _hmsDefaultRoomIdController;

  @override
  void initState() {
    super.initState();
    _strowalletPublicKeyController = TextEditingController();
    _strowalletSecretKeyController = TextEditingController();
    _payscribePublicKeyController = TextEditingController();
    _payscribeSecretKeyController = TextEditingController();
    _payscribeBaseUrlController = TextEditingController();
    _livekitUrlController = TextEditingController();
    _livekitApiKeyController = TextEditingController();
    _hmsAppAccessKeyController = TextEditingController();
    _hmsAppSecretController = TextEditingController();
    _hmsDefaultRoomIdController = TextEditingController();
  }

  @override
  void dispose() {
    _strowalletPublicKeyController.dispose();
    _strowalletSecretKeyController.dispose();
    _payscribePublicKeyController.dispose();
    _payscribeSecretKeyController.dispose();
    _payscribeBaseUrlController.dispose();
    _livekitUrlController.dispose();
    _livekitApiKeyController.dispose();
    _hmsAppAccessKeyController.dispose();
    _hmsAppSecretController.dispose();
    _hmsDefaultRoomIdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settingsAsync = ref.watch(adminSettingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Platform Settings'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () async => ref.invalidate(adminSettingsProvider),
        child: settingsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, st) => Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline_rounded,
                    size: 48, color: Colors.red),
                const SizedBox(height: 16),
                Text('Error loading settings: $e'),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () => ref.invalidate(adminSettingsProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
          data: (settings) => _SettingsForm(
            initialSettings: settings,
            strowalletPublicKeyController: _strowalletPublicKeyController,
            strowalletSecretKeyController: _strowalletSecretKeyController,
            payscribePublicKeyController: _payscribePublicKeyController,
            payscribeSecretKeyController: _payscribeSecretKeyController,
            payscribeBaseUrlController: _payscribeBaseUrlController,
            livekitUrlController: _livekitUrlController,
            livekitApiKeyController: _livekitApiKeyController,
            hmsAppAccessKeyController: _hmsAppAccessKeyController,
            hmsAppSecretController: _hmsAppSecretController,
            hmsDefaultRoomIdController: _hmsDefaultRoomIdController,
          ),
        ),
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  final AdminSettings initialSettings;
  final TextEditingController strowalletPublicKeyController;
  final TextEditingController strowalletSecretKeyController;
  final TextEditingController payscribePublicKeyController;
  final TextEditingController payscribeSecretKeyController;
  final TextEditingController payscribeBaseUrlController;
  final TextEditingController livekitUrlController;
  final TextEditingController livekitApiKeyController;
  final TextEditingController hmsAppAccessKeyController;
  final TextEditingController hmsAppSecretController;
  final TextEditingController hmsDefaultRoomIdController;

  const _SettingsForm({
    required this.initialSettings,
    required this.strowalletPublicKeyController,
    required this.strowalletSecretKeyController,
    required this.payscribePublicKeyController,
    required this.payscribeSecretKeyController,
    required this.payscribeBaseUrlController,
    required this.livekitUrlController,
    required this.livekitApiKeyController,
    required this.hmsAppAccessKeyController,
    required this.hmsAppSecretController,
    required this.hmsDefaultRoomIdController,
  });

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Initialize controllers with current values
    widget.strowalletPublicKeyController.text =
        widget.initialSettings.strowalletPublicKey ?? '';
    widget.strowalletSecretKeyController.text =
        widget.initialSettings.strowalletSecretKey ?? '';
    widget.payscribePublicKeyController.text =
        widget.initialSettings.payscribePublicKey ?? '';
    widget.payscribeSecretKeyController.text =
        widget.initialSettings.payscribeSecretKey ?? '';
    widget.payscribeBaseUrlController.text =
        widget.initialSettings.payscribeBaseUrl ?? '';
    widget.livekitUrlController.text = widget.initialSettings.livekitUrl ?? '';
    widget.livekitApiKeyController.text = widget.initialSettings.livekitApiKey ?? '';
    widget.hmsAppAccessKeyController.text = widget.initialSettings.hmsAppAccessKey ?? '';
    widget.hmsAppSecretController.text = widget.initialSettings.hmsAppSecret ?? '';
    widget.hmsDefaultRoomIdController.text = widget.initialSettings.hmsDefaultRoomId ?? '';
  }

  Future<void> _saveSettings() async {
    if (widget.payscribePublicKeyController.text.isEmpty ||
        widget.payscribeSecretKeyController.text.isEmpty ||
        widget.payscribeBaseUrlController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payscribe API keys and base URL cannot be empty'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (widget.livekitUrlController.text.isEmpty ||
        widget.livekitApiKeyController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('LiveKit URL and API key cannot be empty'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      final updatedSettings = widget.initialSettings.copyWith(
        strowalletPublicKey:
            widget.strowalletPublicKeyController.text.trim(),
        strowalletSecretKey:
            widget.strowalletSecretKeyController.text.trim(),
        payscribePublicKey:
            widget.payscribePublicKeyController.text.trim(),
        payscribeSecretKey:
            widget.payscribeSecretKeyController.text.trim(),
        payscribeBaseUrl:
            widget.payscribeBaseUrlController.text.trim(),
        livekitUrl: widget.livekitUrlController.text.trim(),
        livekitApiKey: widget.livekitApiKeyController.text.trim(),
        hmsAppAccessKey: widget.hmsAppAccessKeyController.text.trim(),
        hmsAppSecret: widget.hmsAppSecretController.text.trim(),
        hmsDefaultRoomId: widget.hmsDefaultRoomIdController.text.trim(),
      );

      print('🔵 [AdminSettingsScreen] Starting save...');
      print('🔵 [AdminSettingsScreen] Settings to save: ${updatedSettings.toJson()}');

      // Call the provider
      print('🔵 [AdminSettingsScreen] Calling updateAdminSettingsProvider...');
      await ref.read(updateAdminSettingsProvider(updatedSettings).future);

      print('✅ [AdminSettingsScreen] Save completed successfully');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
        // Refresh the form with fresh data
        print('🔵 [AdminSettingsScreen] Invalidating adminSettingsProvider to refresh...');
        ref.invalidate(adminSettingsProvider);
      }
    } catch (e, stack) {
      print('❌ [AdminSettingsScreen] Save failed: $e');
      print('❌ [AdminSettingsScreen] Stack: $stack');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // Bill Payment Services Section
        const Text(
          'Bill Payment Services',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Configure Strowallet for bill payment processing',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 24),

        // Strowallet Header
        const Text(
          'Strowallet Configuration',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue[50],
            border: Border.all(color: Colors.blue[200]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outlined, color: Colors.blue[700], size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Get your API keys from Strowallet dashboard. Processes airtime, data, electricity, cable & water bills.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.blue[700],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Strowallet Public Key
        Text(
          'Strowallet Public Key',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.strowalletPublicKeyController,
          decoration: InputDecoration(
            hintText: 'Enter your Strowallet public API key',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          enabled: !_isLoading,
        ),
        const SizedBox(height: 16),

        // Strowallet Secret Key
        Text(
          'Strowallet Secret Key',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.strowalletSecretKeyController,
          decoration: InputDecoration(
            hintText: 'Enter your Strowallet secret API key',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: IconButton(
              icon: const Icon(Icons.visibility_off_rounded),
              onPressed: () {},
            ),
          ),
          obscureText: true,
          enabled: !_isLoading,
        ),
        const SizedBox(height: 32),

        // Payscribe Section Header
        const Text(
          'Wallet & Deposits',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Configure Payscribe for deposits and virtual accounts',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 24),

        // Payscribe Header
        const Text(
          'Payscribe Configuration',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.purple[50],
            border: Border.all(color: Colors.purple[200]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outlined, color: Colors.purple[700], size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Get your API keys from Payscribe dashboard. Handles deposits, virtual accounts & bill payments.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.purple[700],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Payscribe Public Key
        Text(
          'Payscribe Public Key',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.payscribePublicKeyController,
          decoration: InputDecoration(
            hintText: 'pk_test_... or pk_live_...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          enabled: !_isLoading,
        ),
        const SizedBox(height: 16),

        // Payscribe Secret Key
        Text(
          'Payscribe Secret Key',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.payscribeSecretKeyController,
          decoration: InputDecoration(
            hintText: 'sk_test_... or sk_live_...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: IconButton(
              icon: const Icon(Icons.visibility_off_rounded),
              onPressed: () {},
            ),
          ),
          obscureText: true,
          enabled: !_isLoading,
        ),
        const SizedBox(height: 16),

        // Payscribe Base URL
        Text(
          'Payscribe Base URL',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.payscribeBaseUrlController,
          decoration: InputDecoration(
            hintText: 'https://sandbox.payscribe.ng/api/v1',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          enabled: !_isLoading,
        ),
        const SizedBox(height: 32),

        // LiveKit Section Header
        const Text(
          'Voice Calling Services',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Configure LiveKit for 1-on-1 voice calls',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 24),

        // LiveKit Header
        const Text(
          'LiveKit Configuration',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green[50],
            border: Border.all(color: Colors.green[200]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outlined, color: Colors.green[700], size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Get your LiveKit credentials from cloud.livekit.io. API key format: "APIkey:secret" (e.g., APIxxx:secretxxx). Free tier includes 5k minutes/month.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.green[700],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // LiveKit URL
        Text(
          'LiveKit Server URL',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.livekitUrlController,
          decoration: InputDecoration(
            hintText: 'wss://your-domain.livekit.cloud',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          enabled: !_isLoading,
        ),
        const SizedBox(height: 16),

        // LiveKit API Key
        Text(
          'LiveKit API Key',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.livekitApiKeyController,
          decoration: InputDecoration(
            hintText: 'Enter your LiveKit API key',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: IconButton(
              icon: const Icon(Icons.visibility_off_rounded),
              onPressed: () {},
            ),
          ),
          obscureText: true,
          enabled: !_isLoading,
        ),
        const SizedBox(height: 32),

        // 100ms Video Calling Section Header
        const Text(
          'Video Calling Services',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Configure 100ms for group video calls and meetings',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 24),

        // 100ms Header
        const Text(
          '100ms Configuration',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.black87,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.purple[50],
            border: Border.all(color: Colors.purple[200]!),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outlined, color: Colors.purple[700], size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Get your 100ms credentials from dashboard.100ms.live → Developer section. App Access Key and App Secret are required for creating video calls.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.purple[700],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // 100ms App Access Key
        Text(
          '100ms App Access Key',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.hmsAppAccessKeyController,
          decoration: InputDecoration(
            hintText: 'Enter your 100ms App Access Key',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          enabled: !_isLoading,
        ),
        const SizedBox(height: 16),

        // 100ms App Secret
        Text(
          '100ms App Secret',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.hmsAppSecretController,
          decoration: InputDecoration(
            hintText: 'Enter your 100ms App Secret',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
            suffixIcon: IconButton(
              icon: const Icon(Icons.visibility_off_rounded),
              onPressed: () {},
            ),
          ),
          obscureText: true,
          enabled: !_isLoading,
        ),
        const SizedBox(height: 16),

        // 100ms Default Room ID (Optional)
        Text(
          '100ms Default Room ID (Optional)',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: Colors.grey[700],
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: widget.hmsDefaultRoomIdController,
          decoration: InputDecoration(
            hintText: 'Leave empty to create rooms dynamically',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.grey),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.grey[300]!),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.indigo, width: 2),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          enabled: !_isLoading,
        ),
        const SizedBox(height: 32),

        // Error Logging Section
        const Text(
          'Error Monitoring',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: Colors.indigo,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'Configure error logging and monitoring',
          style: TextStyle(fontSize: 13, color: Colors.grey),
        ),
        const SizedBox(height: 24),

        // Error Logging Button
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: () {
              Navigator.of(context).pushNamed('/admin/error-logging');
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange[700],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: const Icon(Icons.bug_report_rounded),
            label: const Text(
              'Error Logging Settings',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),

        // Save Button
        SizedBox(
          height: 52,
          child: ElevatedButton.icon(
            onPressed: _isLoading ? null : _saveSettings,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigo[900],
              disabledBackgroundColor: Colors.grey[300],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: _isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      valueColor:
                          AlwaysStoppedAnimation<Color>(Colors.white),
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.save_rounded),
            label: Text(
              _isLoading ? 'Saving...' : 'Save Settings',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Last updated
        Align(
          alignment: Alignment.center,
          child: Text(
            'Last updated: ${_formatDate(widget.initialSettings.updatedAt ?? DateTime.now())}',
            style: TextStyle(
              fontSize: 11,
              color: Colors.grey[600],
            ),
          ),
        ),
        const SizedBox(height: 20),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inMinutes < 60) {
      return '${diff.inMinutes}m ago';
    } else if (diff.inHours < 24) {
      return '${diff.inHours}h ago';
    } else {
      return '${diff.inDays}d ago';
    }
  }
}
