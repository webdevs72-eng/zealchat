// Admin Dashboard Home Screen - Phase 4
// Main overview screen with statistics, charts, and recent activity

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class AdminDashboardHomeScreen extends ConsumerWidget {
  const AdminDashboardHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final adminAsync = ref.watch(currentAdminProvider);
    final statsAsync = ref.watch(dashboardStatsAutoRefreshProvider);
    final healthAsync = ref.watch(systemHealthProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin Dashboard'),
        actions: [
          // Current admin info
          adminAsync.when(
            data: (admin) => admin != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          child: Text(admin.displayName[0].toUpperCase()),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              admin.displayName,
                              style: const TextStyle(fontSize: 14),
                            ),
                            Text(
                              admin.role.displayName,
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey[300],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(dashboardStatsAutoRefreshProvider);
              ref.invalidate(systemHealthProvider);
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(dashboardStatsAutoRefreshProvider);
          ref.invalidate(systemHealthProvider);
        },
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // System Health Alert
              healthAsync.when(
                data: (health) => health != null && !health.isHealthy
                    ? _buildHealthAlert(context, health)
                    : const SizedBox.shrink(),
                loading: () => const SizedBox.shrink(),
                error: (_, __) => _buildErrorAlert(context),
              ),
              const SizedBox(height: 16),

              // Today's Statistics
              statsAsync.when(
                data: (stats) => _buildTodayStats(context, stats),
                loading: () => _buildLoadingCard(context, 'Loading statistics...'),
                error: (e, __) => _buildErrorCard(context, 'Failed to load statistics: $e'),
              ),
              const SizedBox(height: 24),

              // API Wallet Balances
              statsAsync.when(
                data: (stats) => _buildAPIBalances(context, ref, stats),
                loading: () => _buildLoadingCard(context, 'Loading API balances...'),
                error: (e, st) => _buildErrorCard(context, 'API balances error: $e'),
              ),
              const SizedBox(height: 24),

              // Total User Wallet Balance
              statsAsync.when(
                data: (stats) => _buildTotalWalletBalance(context, stats),
                loading: () => _buildLoadingCard(context, 'Loading wallet balances...'),
                error: (e, st) => _buildErrorCard(context, 'Wallet balance error: $e'),
              ),
              const SizedBox(height: 24),

              // Overall Statistics
              statsAsync.when(
                data: (stats) => _buildOverallStats(context, stats),
                loading: () => _buildLoadingCard(context, 'Loading overall stats...'),
                error: (e, st) => _buildErrorCard(context, 'Overall stats error: $e'),
              ),
              const SizedBox(height: 24),

              // Category Breakdown
              statsAsync.when(
                data: (stats) => _buildCategoryBreakdown(context, stats),
                loading: () => _buildLoadingCard(context, 'Loading categories...'),
                error: (e, st) => _buildErrorCard(context, 'Category error: $e'),
              ),
              const SizedBox(height: 24),

              // Recent Transactions
              statsAsync.when(
                data: (stats) => _buildRecentTransactions(context, stats),
                loading: () => _buildLoadingCard(context, 'Loading transactions...'),
                error: (e, st) => _buildErrorCard(context, 'Transactions error: $e'),
              ),
              const SizedBox(height: 24),

              // Quick Actions
              _buildQuickActions(context, ref),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHealthAlert(BuildContext context, SystemHealthStatus health) {
    return Card(
      color: Colors.red[900],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 32),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'System Health Alert',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  if (!health.stroWalletApiHealthy)
                    const Text(
                      '• StroWallet API is down',
                      style: TextStyle(color: Colors.white),
                    ),
                  if (!health.firestoreHealthy)
                    const Text(
                      '• Firestore connection issues',
                      style: TextStyle(color: Colors.white),
                    ),
                  if (!health.rtdbHealthy)
                    const Text(
                      '• Realtime Database connection issues',
                      style: TextStyle(color: Colors.white),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorAlert(BuildContext context) {
    return Card(
      color: Colors.orange[900],
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.white, size: 32),
            SizedBox(width: 16),
            Expanded(
              child: Text(
                'Failed to load system health status',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodayStats(BuildContext context, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Today\'s Performance',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Transactions',
                stats.todayTransactions.toString(),
                Icons.receipt_long,
                Colors.blue,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                context,
                'Revenue',
                '₦${NumberFormat('#,##0.00').format(stats.todayRevenue)}',
                Icons.attach_money,
                Colors.green,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Profit',
                '₦${NumberFormat('#,##0.00').format(stats.todayProfit)}',
                Icons.trending_up,
                Colors.purple,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                context,
                'Success Rate',
                stats.todayTransactions > 0
                    ? '${((stats.todayTransactions - stats.todayFailedTransactions) / stats.todayTransactions * 100).toStringAsFixed(1)}%'
                    : '0%',
                Icons.check_circle,
                Colors.teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildStatCard(
                context,
                'Deposits',
                stats.todayDeposits.toString(),
                Icons.account_balance_wallet,
                Colors.indigo,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildStatCard(
                context,
                'Deposit Amount',
                '₦${NumberFormat('#,##0.00').format(stats.todayDepositAmount)}',
                Icons.savings,
                Colors.amber,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAPIBalances(BuildContext context, WidgetRef ref, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'API Wallet Balances',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildBalanceCard(
                context,
                'StroWallet',
                stats.stroWalletBalance,
                'NGN',
                Colors.blue,
                Icons.account_balance_wallet,
                onTap: () async {
                  // Refresh StroWallet balance
                  try {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Refreshing dashboard...')),
                    );
                    
                    // Refresh dashboard stats to get latest StroWallet balance
                    ref.invalidate(dashboardStatsAutoRefreshProvider);
                    
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Dashboard refreshed'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildBalanceCard(
                context,
                'VTU Naija',
                stats.vtuNaijaBalance ?? 0,
                'NGN',
                stats.vtuNaijaStatus == 'low' ? Colors.red : Colors.green,
                Icons.wallet,
                status: stats.vtuNaijaStatus,
                lastChecked: stats.vtuNaijaLastChecked,
                onTap: () async {
                  // Refresh VTU balance
                  try {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Checking VTU balance...')),
                    );
                    
                    final repository = ref.read(adminRepositoryProvider);
                    final result = await repository.checkVTUNaijaBalance();
                    
                    // Refresh dashboard stats to show updated balance
                    ref.invalidate(dashboardStatsAutoRefreshProvider);
                    
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            'Balance: ${result['currency']} ${result['balance']} (${result['status']})',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
                      );
                    }
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildTotalWalletBalance(BuildContext context, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'User Wallet Balances',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.account_balance_wallet,
                    color: Colors.orange,
                    size: 32,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Balance Across All Users',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.grey[600],
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '₦${NumberFormat('#,##0.00').format(stats.totalWalletBalance)}',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Sum of all user wallet balances',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: Colors.grey[500],
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBalanceCard(
    BuildContext context,
    String name,
    double balance,
    String currency,
    Color color,
    IconData icon, {
    String? status,
    String? lastChecked,
    VoidCallback? onTap,
  }) {
    String statusIcon = '';
    if (status == 'low') {
      statusIcon = '⚠️';
    } else if (status == 'healthy') {
      statusIcon = '✅';
    } else if (status == 'unknown') {
      statusIcon = '❓';
    }

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(icon, color: color, size: 24),
                  const Spacer(),
                  if (statusIcon.isNotEmpty)
                    Text(statusIcon, style: const TextStyle(fontSize: 20)),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                '$currency ${NumberFormat('#,##0.00').format(balance)}',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[400],
                ),
              ),
              if (lastChecked != null) ...[
                const SizedBox(height: 4),
                Text(
                  'Last checked: ${_formatDateTime(lastChecked)}',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.grey[500],
                  ),
                ),
              ],
              if (onTap != null) ...[
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.refresh, size: 14, color: Colors.grey[400]),
                    const SizedBox(width: 4),
                    Text(
                      'Tap to refresh',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  String _formatDateTime(String? isoString) {
    if (isoString == null) return 'Never';
    try {
      final dt = DateTime.parse(isoString);
      final now = DateTime.now();
      final diff = now.difference(dt);
      
      if (diff.inMinutes < 1) return 'Just now';
      if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
      if (diff.inHours < 24) return '${diff.inHours}h ago';
      return DateFormat('MMM dd, HH:mm').format(dt);
    } catch (e) {
      return 'Unknown';
    }
  }

  Widget _buildOverallStats(BuildContext context, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Overall Statistics',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildOverallStatRow('Total Users', stats.totalUsers.toString()),
                const Divider(),
                _buildOverallStatRow('Active Users', stats.activeUsers.toString()),
                const Divider(),
                _buildOverallStatRow(
                  'Total Transactions',
                  stats.totalTransactions.toString(),
                ),
                const Divider(),
                _buildOverallStatRow(
                  'Total Revenue',
                  '₦${NumberFormat('#,##0.00').format(stats.totalRevenue)}',
                ),
                const Divider(),
                _buildOverallStatRow(
                  'Total Profit',
                  '₦${NumberFormat('#,##0.00').format(stats.totalProfit)}',
                ),
                const Divider(),
                _buildOverallStatRow(
                  'Total Deposits',
                  stats.totalDeposits.toString(),
                ),
                const Divider(),
                _buildOverallStatRow(
                  'Total Deposit Amount',
                  '₦${NumberFormat('#,##0.00').format(stats.totalDepositAmount)}',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildOverallStatRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16),
          ),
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

  Widget _buildCategoryBreakdown(BuildContext context, DashboardStats stats) {
    final categories = [
      {'name': 'Airtime', 'data': stats.categoryBreakdown['airtime'] != null ? Map<String, dynamic>.from(stats.categoryBreakdown['airtime'] as Map) : null},
      {'name': 'Data', 'data': stats.categoryBreakdown['data'] != null ? Map<String, dynamic>.from(stats.categoryBreakdown['data'] as Map) : null},
      {'name': 'Cable TV', 'data': stats.categoryBreakdown['cable_tv'] != null ? Map<String, dynamic>.from(stats.categoryBreakdown['cable_tv'] as Map) : null},
      {'name': 'Electricity', 'data': stats.categoryBreakdown['electricity'] != null ? Map<String, dynamic>.from(stats.categoryBreakdown['electricity'] as Map) : null},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Category Breakdown',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: categories.map((category) {
                final data = category['data'] as Map<String, dynamic>?;
                final name = category['name'] as String;
                
                if (data == null) {
                  return _buildCategoryRow(name, 0, 0.0, 0.0);
                }
                
                return Column(
                  children: [
                    _buildCategoryRow(
                      name,
                      (data['count'] as num?)?.toInt() ?? 0,
                      (data['revenue'] as num?)?.toDouble() ?? 0.0,
                      (data['profit'] as num?)?.toDouble() ?? 0.0,
                    ),
                    if (category != categories.last) const Divider(),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCategoryRow(String name, int count, double revenue, double profit) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(count.toString()),
                const Text(
                  'transactions',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₦${NumberFormat('#,##0').format(revenue)}'),
                const Text(
                  'revenue',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text('₦${NumberFormat('#,##0').format(profit)}'),
                const Text(
                  'profit',
                  style: TextStyle(fontSize: 11, color: Colors.grey),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentTransactions(BuildContext context, DashboardStats stats) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Recent Transactions',
              style: Theme.of(context).textTheme.headlineSmall,
            ),
            TextButton(
              onPressed: () {
                context.push('/admin/transactions');
              },
              child: const Text('View All'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Card(
          child: stats.recentTransactions.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(
                    child: Text('No recent transactions'),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: stats.recentTransactions.length,
                  separatorBuilder: (_, __) => const Divider(),
                  itemBuilder: (context, index) {
                    final transaction = stats.recentTransactions[index];
                    return _buildTransactionTile(transaction);
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildTransactionTile(RecentTransaction transaction) {
    final category = transaction.category;
    final amount = transaction.amount;
    final status = transaction.status;
    final timestamp = transaction.timestamp;
    final userId = transaction.userId;

    IconData icon;
    Color iconColor;

    switch (category.toLowerCase()) {
      case 'airtime':
        icon = Icons.phone_android;
        iconColor = Colors.blue;
        break;
      case 'data':
        icon = Icons.wifi;
        iconColor = Colors.green;
        break;
      case 'cable_tv':
        icon = Icons.tv;
        iconColor = Colors.purple;
        break;
      case 'electricity':
        icon = Icons.bolt;
        iconColor = Colors.orange;
        break;
      default:
        icon = Icons.receipt;
        iconColor = Colors.grey;
    }

    Color statusColor;
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
        statusColor = Colors.green;
        break;
      case 'pending':
        statusColor = Colors.orange;
        break;
      case 'failed':
        statusColor = Colors.red;
        break;
      default:
        statusColor = Colors.grey;
    }

    return ListTile(
      leading: CircleAvatar(
        backgroundColor: iconColor.withOpacity(0.2),
        child: Icon(icon, color: iconColor),
      ),
      title: Text(
        category.toUpperCase(),
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('User: $userId'),
          Text(
            DateFormat('MMM dd, yyyy HH:mm').format(timestamp),
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '₦${NumberFormat('#,##0.00').format(amount)}',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.2),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              status.toUpperCase(),
              style: TextStyle(
                color: statusColor,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, WidgetRef ref) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Quick Actions',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 16),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 2,
          children: [
            _buildActionCard(
              context,
              'Configuration',
              Icons.settings,
              Colors.blue,
              () => context.push('/admin/settings'),
            ),
            _buildActionCard(
              context,
              'Profit Settings',
              Icons.monetization_on,
              Colors.green,
              () => context.push('/admin/profit-settings'),
            ),
            _buildActionCard(
              context,
              'Transactions',
              Icons.list_alt,
              Colors.purple,
              () => context.push('/admin/transactions'),
            ),
            _buildActionCard(
              context,
              'Reports',
              Icons.analytics,
              Colors.orange,
              () => context.push('/admin/reports'),
            ),
            _buildActionCard(
              context,
              'Users',
              Icons.people,
              Colors.teal,
              () => context.push('/admin/bill-users'),
            ),
            _buildActionCard(
              context,
              'System Health',
              Icons.health_and_safety,
              Colors.red,
              () => context.push('/admin/health'),
            ),
            _buildActionCard(
              context,
              'Announcements',
              Icons.campaign,
              Colors.deepPurple,
              () => context.push('/admin/announcements/list'),
            ),
            _buildActionCard(
              context,
              'Notifications',
              Icons.notifications_active,
              Colors.indigo,
              () => context.push('/admin/notification-settings'),
            ),
            _buildActionCard(
              context,
              'ZealPoints',
              Icons.stars,
              Colors.amber,
              () => context.push('/admin/zealpoints'),
            ),
            _buildActionCard(
              context,
              'Pending Review',
              Icons.pending_actions,
              Colors.orange,
              () => context.push('/admin/pending-transactions'),
            ),
            _buildActionCard(
              context,
              'Merchant Applications',
              Icons.storefront_outlined,
              Colors.deepOrange,
              () => context.push('/admin/merchants'),
            ),
            // Frozen Orders with real-time count badge
            _buildFrozenOrdersActionCard(context, ref),
            _buildActionCard(
              context,
              'Error Logging',
              Icons.bug_report_rounded,
              Colors.red,
              () => context.push('/admin/error-logging'),
            ),
            _buildActionCard(
              context,
              'Categories',
              Icons.category,
              Colors.teal,
              () => context.push('/admin/categories'),
            ),
            _buildActionCard(
              context,
              'API Settings',
              Icons.api,
              Colors.deepPurple,
              () => context.push('/admin/api-settings'),
            ),
          ],
        ),
      ],
    );
  }

  /// Build frozen orders action card with real-time count badge
  Widget _buildFrozenOrdersActionCard(BuildContext context, WidgetRef ref) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('status', isEqualTo: 'frozen')
          .snapshots(),
      builder: (context, snapshot) {
        final frozenCount = snapshot.hasData ? snapshot.data!.docs.length : 0;

        return Card(
          child: InkWell(
            onTap: () => context.push('/admin/frozen-orders'),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Stack(
                    clipBehavior: Clip.none,
                    children: [
                      Icon(Icons.ac_unit, color: Colors.cyan, size: 32),
                      if (frozenCount > 0)
                        Positioned(
                          right: -8,
                          top: -8,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Colors.red,
                              shape: BoxShape.circle,
                              border: Border.all(color: Colors.white, width: 2),
                            ),
                            constraints: const BoxConstraints(
                              minWidth: 20,
                              minHeight: 20,
                            ),
                            child: Center(
                              child: Text(
                                frozenCount > 99 ? '99+' : frozenCount.toString(),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Frozen Orders',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (frozenCount > 0)
                          Text(
                            'Needs attention',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.red[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context,
    String label,
    String value,
    IconData icon,
    Color color,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: color, size: 24),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[400],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingCard(BuildContext context, String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Column(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(height: 16),
              Text(message),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorCard(BuildContext context, String message) {
    return Card(
      color: Colors.red[900],
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
