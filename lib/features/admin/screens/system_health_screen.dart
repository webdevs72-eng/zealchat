// System Health Screen - Phase 4
// Monitor StroWallet balance, API status, and error logs

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class SystemHealthScreen extends ConsumerWidget {
  const SystemHealthScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final healthAsync = ref.watch(systemHealthProvider);
    final hasPermission =
        ref.watch(hasPermissionProvider(AdminPermission.viewSystemHealth));

    logPermissionCheck('SystemHealthScreen', AdminPermission.viewSystemHealth, hasPermission);
    
    print('🏥 [SystemHealthScreen] Health data state:');
    print('   hasPermission: $hasPermission');
    print('   healthAsync: $healthAsync');

    if (!hasPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('System Health')),
        body: const Center(
          child: Text('You do not have permission to view system health'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('System Health'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(systemHealthProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(systemHealthProvider);
          ref.invalidate(checkBalanceProvider);
        },
        child: healthAsync.when(
          data: (health) => health != null
              ? _buildHealthView(context, ref, health)
              : _buildNoDataView(context),
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (error, _) => _buildErrorView(context, ref, error.toString()),
        ),
      ),
    );
  }

  Widget _buildHealthView(
      BuildContext context, WidgetRef ref, SystemHealthStatus health) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Overall Status Card
          _buildOverallStatusCard(context, health),
          const SizedBox(height: 24),

          // Wallet Balance
          Text(
            'Wallet Balance',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildBalanceCard(context, ref, health),
          const SizedBox(height: 24),

          // System Components
          Text(
            'System Components',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildComponentsCard(context, health),
          const SizedBox(height: 24),

          // Error Logs
          Text(
            'Recent Errors',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _buildErrorLogsCard(context, health),
          const SizedBox(height: 24),

          // Actions
          _buildActionsCard(context, ref, health),
        ],
      ),
    );
  }

  Widget _buildOverallStatusCard(
      BuildContext context, SystemHealthStatus health) {
    final isHealthy = health.isHealthy;
    final statusColor = isHealthy ? Colors.green : Colors.red;
    final statusIcon = isHealthy ? Icons.check_circle : Icons.error;
    final statusText = isHealthy ? 'All Systems Operational' : 'System Issues Detected';

    return Card(
      color: statusColor.withOpacity(0.2),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Row(
          children: [
            Icon(statusIcon, size: 48, color: statusColor),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    statusText,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: statusColor,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Last checked: ${_formatDateTime(health.lastChecked)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBalanceCard(
      BuildContext context, WidgetRef ref, SystemHealthStatus health) {
    final hasCheckPermission =
        ref.watch(hasPermissionProvider(AdminPermission.checkBalance));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Available Balance',
                  style: TextStyle(fontSize: 16),
                ),
                if (hasCheckPermission)
                  TextButton.icon(
                    onPressed: () => _checkBalance(context, ref),
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Check Now'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '₦${NumberFormat('#,##0.00').format(health.stroWalletBalance)}',
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              health.stroWalletBalance < 10000
                  ? 'Low balance - Consider topping up'
                  : 'Balance is healthy',
              style: TextStyle(
                fontSize: 13,
                color: health.stroWalletBalance < 10000
                    ? Colors.orange
                    : Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildComponentsCard(
      BuildContext context, SystemHealthStatus health) {
    return Card(
      child: Column(
        children: [
          _buildComponentRow(
            'StroWallet API',
            health.stroWalletApiHealthy,
            Icons.api,
          ),
          const Divider(),
          _buildComponentRow(
            'Firestore Database',
            health.firestoreHealthy,
            Icons.storage,
          ),
          const Divider(),
          _buildComponentRow(
            'Realtime Database',
            health.rtdbHealthy,
            Icons.dns,
          ),
          const Divider(),
          _buildComponentRow(
            'Firebase Functions',
            health.functionsHealthy,
            Icons.functions,
          ),
        ],
      ),
    );
  }

  Widget _buildComponentRow(String name, bool isHealthy, IconData icon) {
    final statusColor = isHealthy ? Colors.green : Colors.red;
    final statusText = isHealthy ? 'Operational' : 'Down';

    return ListTile(
      leading: Icon(icon, color: statusColor),
      title: Text(name),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isHealthy ? Icons.check_circle : Icons.error,
            color: statusColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(
            statusText,
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorLogsCard(
      BuildContext context, SystemHealthStatus health) {
    if (health.recentErrors.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(
            child: Column(
              children: [
                Icon(Icons.check_circle, size: 48, color: Colors.green[700]),
                const SizedBox(height: 16),
                const Text(
                  'No recent errors',
                  style: TextStyle(fontSize: 16),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Card(
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: health.recentErrors.length,
        separatorBuilder: (_, __) => const Divider(),
        itemBuilder: (context, index) {
          final error = health.recentErrors[index];
          return _buildErrorTile(error);
        },
      ),
    );
  }

  Widget _buildErrorTile(Map<String, dynamic> error) {
    final message = error['message'] as String? ?? 'Unknown error';
    final timestamp = error['timestamp'] as DateTime?;
    final severity = error['severity'] as String? ?? 'error';

    Color severityColor;
    IconData severityIcon;

    switch (severity.toLowerCase()) {
      case 'critical':
        severityColor = Colors.red;
        severityIcon = Icons.error;
        break;
      case 'warning':
        severityColor = Colors.orange;
        severityIcon = Icons.warning;
        break;
      default:
        severityColor = Colors.grey;
        severityIcon = Icons.info;
    }

    return ListTile(
      leading: Icon(severityIcon, color: severityColor),
      title: Text(
        message,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: timestamp != null
          ? Text(
              DateFormat('MMM dd, HH:mm:ss').format(timestamp),
              style: const TextStyle(fontSize: 11),
            )
          : null,
      trailing: Chip(
        label: Text(
          severity.toUpperCase(),
          style: const TextStyle(fontSize: 10),
        ),
        backgroundColor: severityColor.withOpacity(0.2),
        labelStyle: TextStyle(color: severityColor),
      ),
    );
  }

  Widget _buildActionsCard(
      BuildContext context, WidgetRef ref, SystemHealthStatus health) {
    final hasCheckPermission =
        ref.watch(hasPermissionProvider(AdminPermission.checkBalance));

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Quick Actions',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            if (hasCheckPermission)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _checkBalance(context, ref),
                  icon: const Icon(Icons.account_balance_wallet),
                  label: const Text('Check StroWallet Balance'),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  ref.invalidate(systemHealthProvider);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Refresh System Status'),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () {
                  Navigator.pushNamed(context, '/admin/config');
                },
                icon: const Icon(Icons.settings),
                label: const Text('View Configuration'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkBalance(BuildContext context, WidgetRef ref) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 16),
                Text('Checking StroWallet balance...'),
              ],
            ),
          ),
        ),
      ),
    );

    try {
      final balance = await ref.read(checkBalanceProvider.future);
      
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.green),
                SizedBox(width: 8),
                Text('Balance Updated'),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Current StroWallet Balance',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                Text(
                  '₦${NumberFormat('#,##0.00').format(balance)}',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                  ref.invalidate(systemHealthProvider);
                },
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context); // Close loading dialog
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to check balance: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inMinutes < 1) {
      return 'Just now';
    } else if (difference.inHours < 1) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inDays < 1) {
      return '${difference.inHours}h ago';
    } else {
      return DateFormat('MMM dd, HH:mm').format(dateTime);
    }
  }

  Widget _buildNoDataView(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.health_and_safety,
                size: 64, color: Colors.grey[600]),
            const SizedBox(height: 16),
            Text(
              'No health data available',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            const Text('Pull to refresh'),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorView(BuildContext context, WidgetRef ref, String error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Failed to load system health',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(error),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                ref.invalidate(systemHealthProvider);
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
