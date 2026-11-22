import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../repositories/admin_repository.dart';
import '../providers/admin_providers.dart';

class NotificationSettingsScreen extends ConsumerStatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  ConsumerState<NotificationSettingsScreen> createState() =>
      _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState
    extends ConsumerState<NotificationSettingsScreen> {
  bool _isLoading = false;
  bool _depositNotificationsEnabled = false;
  bool _failedDepositNotificationsEnabled = false;
  bool _billPaymentNotificationsEnabled = false;
  bool _tierUpgradeNotificationsEnabled = true; // Default to true
  bool _walletTransferNotificationsEnabled = false; // Transfer/withdrawal notifications
  bool _vtuBalanceNotificationsEnabled = true; // VTU Naija low balance alerts
  bool _userRegistrationNotificationsEnabled = true; // New user signup alerts
  bool _merchantApplicationNotificationsEnabled = true; // Merchant application alerts

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      final repository = ref.read(adminRepositoryProvider);
      final settings = await repository.getNotificationSettings();
      
      if (mounted) {
        setState(() {
          _depositNotificationsEnabled =
              settings['deposit_notifications_enabled'] ?? false;
          _failedDepositNotificationsEnabled =
              settings['failed_deposit_notifications_enabled'] ?? false;
          _billPaymentNotificationsEnabled =
              settings['bill_payment_notifications_enabled'] ?? false;
          _tierUpgradeNotificationsEnabled =
              settings['tier_upgrade_notifications_enabled'] ?? true; // Default true
          _walletTransferNotificationsEnabled =
              settings['wallet_transfer_notifications_enabled'] ?? false;
          _vtuBalanceNotificationsEnabled =
              settings['vtu_balance_notifications_enabled'] ?? true; // Default true
          _userRegistrationNotificationsEnabled =
              settings['user_registration_notifications_enabled'] ?? true; // Default true
          _merchantApplicationNotificationsEnabled =
              settings['merchant_application_notifications_enabled'] ?? true; // Default true
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error loading settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isLoading = true);

    try {
      final repository = ref.read(adminRepositoryProvider);
      await repository.updateNotificationSettings({
        'deposit_notifications_enabled': _depositNotificationsEnabled,
        'failed_deposit_notifications_enabled': _failedDepositNotificationsEnabled,
        'bill_payment_notifications_enabled': _billPaymentNotificationsEnabled,
        'tier_upgrade_notifications_enabled': _tierUpgradeNotificationsEnabled,
        'wallet_transfer_notifications_enabled': _walletTransferNotificationsEnabled,
        'vtu_balance_notifications_enabled': _vtuBalanceNotificationsEnabled,
        'user_registration_notifications_enabled': _userRegistrationNotificationsEnabled,
        'merchant_application_notifications_enabled': _merchantApplicationNotificationsEnabled,
      });

      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Notification settings saved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error saving settings: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notification Settings'),
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            )
          else
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveSettings,
              tooltip: 'Save Settings',
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(
                    Icons.notifications_active,
                    color: Theme.of(context).primaryColor,
                  ),
                  title: const Text(
                    'Push Notifications',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: const Text(
                    'Configure which notifications you want to receive',
                  ),
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.account_balance_wallet),
                  title: const Text('Deposit Notifications'),
                  subtitle: const Text(
                    'Get notified when users make successful deposits and the profit earned',
                  ),
                  value: _depositNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _depositNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.error_outline),
                  title: const Text('Failed Deposit Notifications'),
                  subtitle: const Text(
                    'Get notified when deposit transactions fail',
                  ),
                  value: _failedDepositNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _failedDepositNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.receipt_long),
                  title: const Text('Bill Payment Notifications'),
                  subtitle: const Text(
                    'Get notified when users complete bill payments with transaction details and profit earned',
                  ),
                  value: _billPaymentNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _billPaymentNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.upgrade),
                  title: const Text('Tier Upgrade Notifications'),
                  subtitle: const Text(
                    'Get notified when users complete KYC verification and upgrade to Tier 1',
                  ),
                  value: _tierUpgradeNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _tierUpgradeNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.send),
                  title: const Text('Wallet Transfer Notifications'),
                  subtitle: const Text(
                    'Get notified when users withdraw money from their wallet to bank accounts',
                  ),
                  value: _walletTransferNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _walletTransferNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.account_balance_wallet_outlined),
                  title: const Text('VTU Balance Alerts'),
                  subtitle: const Text(
                    'Get hourly alerts when VTU.ng wallet balance is below ₦5,000',
                  ),
                  value: _vtuBalanceNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _vtuBalanceNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.person_add),
                  title: const Text('User Registration Notifications'),
                  subtitle: const Text(
                    'Get notified when new users sign up on the platform',
                  ),
                  value: _userRegistrationNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _userRegistrationNotificationsEnabled = value;
                    });
                  },
                ),
                const Divider(),
                SwitchListTile(
                  secondary: const Icon(Icons.storefront_outlined),
                  title: const Text('Merchant Application Notifications'),
                  subtitle: const Text(
                    'Get notified when users apply to become merchants',
                  ),
                  value: _merchantApplicationNotificationsEnabled,
                  onChanged: (value) {
                    setState(() {
                      _merchantApplicationNotificationsEnabled = value;
                    });
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: Colors.blue.shade50,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Colors.blue.shade700,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'How it works',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue.shade700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    '• All admin users are automatically subscribed to receive these notifications\n'
                    '• Deposit notifications include the amount and profit earned\n'
                    '• Failed deposit alerts help you monitor issues quickly\n'
                    '• Bill payment notifications show user, category, amount, and profit\n'
                    '• Tier upgrade notifications alert you when users complete KYC verification\n'
                    '• Wallet transfer notifications show withdrawals to bank accounts\n'
                    '• VTU balance alerts notify you hourly when VTU.ng balance is low\n'
                    '• User registration notifications alert you when new users sign up\n'
                    '• Merchant application notifications alert you when users apply to become merchants\n'
                    '• You can turn notifications on or off at any time',
                    style: TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
