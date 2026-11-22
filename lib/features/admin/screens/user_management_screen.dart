// User Management Screen - Phase 4
// View users, wallets, and transaction activity

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usersAsync = ref.watch(usersProvider);
    final hasPermission =
        ref.watch(hasPermissionProvider(AdminPermission.viewUsers));

    logPermissionCheck('UserManagementScreen', AdminPermission.viewUsers, hasPermission);

    if (!hasPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('User Management')),
        body: const Center(
          child: Text('You do not have permission to view users'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(usersProvider);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, email, or phone',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          setState(() {
                            _searchController.clear();
                            _searchQuery = '';
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value.toLowerCase();
                });
              },
            ),
          ),

          // Users List
          Expanded(
            child: usersAsync.when(
              data: (users) {
                final filteredUsers = _filterUsers(users);

                if (filteredUsers.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.people_outline,
                            size: 64, color: Colors.grey[600]),
                        const SizedBox(height: 16),
                        Text(
                          'No users found',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(usersProvider);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredUsers.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _buildUserCard(filteredUsers[index]);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text('Error: $error'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        ref.invalidate(usersProvider);
                      },
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _filterUsers(List<Map<String, dynamic>> users) {
    if (_searchQuery.isEmpty) return users;

    return users.where((user) {
      final displayName = (user['displayName'] as String? ?? '').toLowerCase();
      final email = (user['email'] as String? ?? '').toLowerCase();
      final phoneNumber =
          (user['phoneNumber'] as String? ?? '').toLowerCase();

      return displayName.contains(_searchQuery) ||
          email.contains(_searchQuery) ||
          phoneNumber.contains(_searchQuery);
    }).toList();
  }

  Widget _buildUserCard(Map<String, dynamic> user) {
    final userId = user['id'] as String? ?? 'Unknown';
    final displayName = user['displayName'] as String? ?? 'Unknown User';
    final email = user['email'] as String?;
    final phoneNumber = user['phoneNumber'] as String?;
    final createdAt = user['createdAt'] as DateTime?;
    final isActive = user['isActive'] as bool? ?? false;

    return Card(
      child: InkWell(
        onTap: () => _showUserDetails(userId, displayName),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              CircleAvatar(
                radius: 28,
                child: Text(
                  displayName[0].toUpperCase(),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            displayName,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isActive
                                ? Colors.green.withOpacity(0.2)
                                : Colors.grey.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            isActive ? 'ACTIVE' : 'INACTIVE',
                            style: TextStyle(
                              color: isActive ? Colors.green : Colors.grey,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    if (email != null)
                      Text(
                        email,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    if (phoneNumber != null)
                      Text(
                        phoneNumber,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[600],
                        ),
                      ),
                    if (createdAt != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Joined ${DateFormat('MMM dd, yyyy').format(createdAt)}',
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey[500],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }

  void _showUserDetails(String userId, String displayName) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.8,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) =>
            UserDetailsSheet(userId: userId, displayName: displayName),
      ),
    );
  }
}

class UserDetailsSheet extends ConsumerWidget {
  final String userId;
  final String displayName;

  const UserDetailsSheet({
    super.key,
    required this.userId,
    required this.displayName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final userAsync = ref.watch(userByIdProvider(userId));
    final walletAsync = ref.watch(userWalletProvider(userId));
    final transactionsAsync = ref.watch(userTransactionsProvider(userId));

    return Container(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'User Details',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const Divider(),
          Expanded(
            child: ListView(
              children: [
                // User Info
                userAsync.when(
                  data: (user) => user != null
                      ? _buildUserInfoSection(context, user)
                      : const SizedBox.shrink(),
                  loading: () => const CircularProgressIndicator(),
                  error: (_, __) => const Text('Failed to load user info'),
                ),
                const SizedBox(height: 24),

                // Wallet Info
                Text(
                  'Wallet Information',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                walletAsync.when(
                  data: (wallet) => wallet != null
                      ? Column(
                          children: [
                            _buildWalletSection(context, wallet),
                            const SizedBox(height: 16),
                            _buildWalletActions(context, ref, wallet),
                          ],
                        )
                      : const Text('No wallet found'),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Text('Failed to load wallet'),
                ),
                const SizedBox(height: 24),

                // Recent Transactions
                Text(
                  'Recent Transactions',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 16),
                transactionsAsync.when(
                  data: (transactions) => transactions.isNotEmpty
                      ? _buildTransactionsSection(context, transactions)
                      : const Text('No transactions yet'),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (_, __) => const Text('Failed to load transactions'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUserInfoSection(
      BuildContext context, Map<String, dynamic> user) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _buildInfoRow('Display Name', user['displayName'] ?? 'N/A'),
            const Divider(),
            _buildInfoRow('Email', user['email'] ?? 'N/A'),
            const Divider(),
            _buildInfoRow('Phone', user['phoneNumber'] ?? 'N/A'),
            const Divider(),
            _buildInfoRow('User ID', user['id'] ?? 'N/A'),
            const Divider(),
            _buildInfoRow(
              'Status',
              (user['isActive'] as bool? ?? false) ? 'Active' : 'Inactive',
            ),
            if (user['createdAt'] != null) ...[
              const Divider(),
              _buildInfoRow(
                'Joined',
                DateFormat('MMM dd, yyyy HH:mm')
                    .format(user['createdAt'] as DateTime),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildWalletSection(
      BuildContext context, Map<String, dynamic> wallet) {
    final balance = (wallet['balance'] as num?)?.toDouble() ?? 0.0;
    final currency = wallet['currency'] as String? ?? 'NGN';
    final isFrozen = wallet['is_frozen'] as bool? ?? false;

    return Card(
      color: isFrozen 
          ? Colors.red[900]?.withOpacity(0.3)
          : Colors.green[900]?.withOpacity(0.3),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(
              isFrozen ? Icons.block : Icons.account_balance_wallet, 
              size: 48,
              color: isFrozen ? Colors.red : null,
            ),
            const SizedBox(height: 16),
            Text(
              '$currency ${NumberFormat('#,##0.00').format(balance)}',
              style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFrozen ? 'WALLET FROZEN' : 'Current Balance',
              style: TextStyle(
                fontSize: 14, 
                color: isFrozen ? Colors.red : Colors.grey,
                fontWeight: isFrozen ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWalletActions(
      BuildContext context, WidgetRef ref, Map<String, dynamic> wallet) {
    final isFrozen = wallet['is_frozen'] as bool? ?? false;

    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: () => _toggleWalletFreeze(context, ref, !isFrozen),
            style: ElevatedButton.styleFrom(
              backgroundColor: isFrozen ? Colors.green : Colors.red,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
            ),
            icon: Icon(isFrozen ? Icons.lock_open : Icons.block),
            label: Text(isFrozen ? 'Unfreeze Wallet' : 'Freeze Wallet'),
          ),
        ),
      ],
    );
  }

  Future<void> _toggleWalletFreeze(
      BuildContext context, WidgetRef ref, bool freeze) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(freeze ? 'Freeze Wallet?' : 'Unfreeze Wallet?'),
        content: Text(
          freeze
              ? 'This user will not be able to perform any transactions until the wallet is unfrozen.'
              : 'This user will be able to perform transactions again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: freeze ? Colors.red : Colors.green,
            ),
            child: Text(freeze ? 'Freeze' : 'Unfreeze'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      final repository = ref.read(adminRepositoryProvider);
      await repository.toggleWalletFreeze(userId, freeze);

      // Refresh wallet data
      ref.invalidate(userWalletProvider(userId));

      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              freeze
                  ? '✅ Wallet frozen successfully'
                  : '✅ Wallet unfrozen successfully',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Widget _buildTransactionsSection(
      BuildContext context, List<Map<String, dynamic>> transactions) {
    return Column(
      children: transactions.take(10).map((transaction) {
        final category = transaction['category'] as String? ?? 'Unknown';
        final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
        final status = transaction['status'] as String? ?? 'unknown';
        final timestamp = transaction['timestamp'] as DateTime?;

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

        Color statusColor = status.toLowerCase() == 'completed'
            ? Colors.green
            : status.toLowerCase() == 'pending'
                ? Colors.orange
                : Colors.red;

        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: iconColor.withOpacity(0.2),
              child: Icon(icon, color: iconColor, size: 20),
            ),
            title: Text(
              category.toUpperCase(),
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: timestamp != null
                ? Text(DateFormat('MMM dd, HH:mm').format(timestamp))
                : null,
            trailing: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '₦${NumberFormat('#,##0').format(amount)}',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  status.toUpperCase(),
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
          Flexible(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
