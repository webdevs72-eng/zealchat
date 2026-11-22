// Transaction Monitoring Screen - Phase 4
// Real-time transaction list with filters

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class TransactionMonitoringScreen extends ConsumerStatefulWidget {
  const TransactionMonitoringScreen({super.key});

  @override
  ConsumerState<TransactionMonitoringScreen> createState() =>
      _TransactionMonitoringScreenState();
}

class _TransactionMonitoringScreenState
    extends ConsumerState<TransactionMonitoringScreen> {
  String? _selectedStatus;
  String? _selectedCategory;
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(allTransactionsProvider);
    final hasPermission =
        ref.watch(hasPermissionProvider(AdminPermission.viewTransactions));

    logPermissionCheck('TransactionMonitoringScreen', AdminPermission.viewTransactions, hasPermission);

    if (!hasPermission) {
      return Scaffold(
        appBar: AppBar(title: const Text('Transaction Monitoring')),
        body: const Center(
          child: Text('You do not have permission to view transactions'),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction Monitoring'),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterDialog,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              ref.invalidate(allTransactionsProvider);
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
                hintText: 'Search by user ID or transaction ID',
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
                          });
                        },
                      )
                    : null,
              ),
              onChanged: (value) {
                setState(() {});
              },
            ),
          ),

          // Active Filters
          if (_selectedStatus != null || _selectedCategory != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Wrap(
                spacing: 8,
                children: [
                  if (_selectedStatus != null)
                    Chip(
                      label: Text('Status: $_selectedStatus'),
                      onDeleted: () {
                        setState(() {
                          _selectedStatus = null;
                        });
                        _updateFilter();
                      },
                    ),
                  if (_selectedCategory != null)
                    Chip(
                      label: Text('Category: $_selectedCategory'),
                      onDeleted: () {
                        setState(() {
                          _selectedCategory = null;
                        });
                        _updateFilter();
                      },
                    ),
                ],
              ),
            ),

          // Transactions List
          Expanded(
            child: transactionsAsync.when(
              data: (transactions) {
                final filteredTransactions = _filterTransactions(transactions);
                
                if (filteredTransactions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.inbox, size: 64, color: Colors.grey[600]),
                        const SizedBox(height: 16),
                        Text(
                          'No transactions found',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Try adjusting your filters',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    ref.invalidate(allTransactionsProvider);
                  },
                  child: ListView.separated(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredTransactions.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      return _buildTransactionCard(filteredTransactions[index]);
                    },
                  ),
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text('Error: $error'),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        ref.invalidate(allTransactionsProvider);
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

  List<Map<String, dynamic>> _filterTransactions(
      List<Map<String, dynamic>> transactions) {
    var filtered = transactions;

    // Search filter
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((t) {
        final userId = (t['userId'] as String? ?? '').toLowerCase();
        final transactionId = (t['id'] as String? ?? '').toLowerCase();
        return userId.contains(query) || transactionId.contains(query);
      }).toList();
    }

    return filtered;
  }

  Widget _buildTransactionCard(Map<String, dynamic> transaction) {
    final id = transaction['id'] as String? ?? 'Unknown';
    final category = transaction['category'] as String? ?? 'Unknown';
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final status = transaction['status'] as String? ?? 'unknown';
    final userId = transaction['userId'] as String? ?? 'Unknown';
    final timestamp = transaction['timestamp'] as DateTime?;
    final provider = transaction['provider'] as String?;
    final beneficiary = transaction['beneficiary'] as String?;

    // Format category for display
    String displayCategory = category;
    switch (category.toLowerCase()) {
      case 'wallet_credit':
        displayCategory = 'Wallet Credit';
        break;
      case 'wallet_debit':
        displayCategory = 'Wallet Debit';
        break;
      case 'credit':
        displayCategory = 'Credit';
        break;
      case 'debit':
        displayCategory = 'Debit';
        break;
      case 'deposit':
        displayCategory = 'Deposit';
        break;
      case 'checkout_payment':
        displayCategory = 'Payment Gateway';
        break;
      case 'cable_tv':
        displayCategory = 'Cable TV';
        break;
      default:
        displayCategory = category.toUpperCase();
    }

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
      case 'wallet_credit':
      case 'credit':
        icon = Icons.add_circle;
        iconColor = Colors.green;
        break;
      case 'wallet_debit':
      case 'debit':
        icon = Icons.remove_circle;
        iconColor = Colors.red;
        break;
      case 'deposit':
        icon = Icons.account_balance_wallet;
        iconColor = Colors.blue;
        break;
      case 'checkout_payment':
        icon = Icons.payment;
        iconColor = Colors.indigo;
        break;
      default:
        icon = Icons.receipt;
        iconColor = Colors.grey;
    }

    Color statusColor;
    IconData statusIcon;
    switch (status.toLowerCase()) {
      case 'completed':
      case 'success':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle;
        break;
      case 'pending':
        statusColor = Colors.orange;
        statusIcon = Icons.schedule;
        break;
      case 'failed':
        statusColor = Colors.red;
        statusIcon = Icons.error;
        break;
      default:
        statusColor = Colors.grey;
        statusIcon = Icons.help;
    }

    return Card(
      child: InkWell(
        onTap: () => _showTransactionDetails(transaction),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: iconColor.withOpacity(0.2),
                    child: Icon(icon, color: iconColor),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayCategory,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        if (provider != null)
                          Text(
                            provider,
                            style: TextStyle(
                              fontSize: 13,
                              color: Colors.grey[600],
                            ),
                          ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '₦${NumberFormat('#,##0.00').format(amount)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(statusIcon, size: 14, color: statusColor),
                          const SizedBox(width: 4),
                          Text(
                            status.toUpperCase(),
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _buildInfoColumn('User ID', userId),
                  ),
                  if (beneficiary != null)
                    Expanded(
                      child: _buildInfoColumn('Beneficiary', beneficiary),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _buildInfoColumn(
                      'Transaction ID',
                      id.length > 20 ? '${id.substring(0, 20)}...' : id,
                    ),
                  ),
                  if (timestamp != null)
                    Expanded(
                      child: _buildInfoColumn(
                        'Date',
                        DateFormat('MMM dd, HH:mm').format(timestamp),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter Transactions'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Status', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedStatus == null,
                    onSelected: (selected) {
                      setState(() {
                        _selectedStatus = null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Completed'),
                    selected: _selectedStatus == 'completed',
                    onSelected: (selected) {
                      setState(() {
                        _selectedStatus = selected ? 'completed' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Pending'),
                    selected: _selectedStatus == 'pending',
                    onSelected: (selected) {
                      setState(() {
                        _selectedStatus = selected ? 'pending' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Failed'),
                    selected: _selectedStatus == 'failed',
                    onSelected: (selected) {
                      setState(() {
                        _selectedStatus = selected ? 'failed' : null;
                      });
                    },
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text('Category', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  FilterChip(
                    label: const Text('All'),
                    selected: _selectedCategory == null,
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Airtime'),
                    selected: _selectedCategory == 'airtime',
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? 'airtime' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Data'),
                    selected: _selectedCategory == 'data',
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? 'data' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Cable TV'),
                    selected: _selectedCategory == 'cable_tv',
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? 'cable_tv' : null;
                      });
                    },
                  ),
                  FilterChip(
                    label: const Text('Electricity'),
                    selected: _selectedCategory == 'electricity',
                    onSelected: (selected) {
                      setState(() {
                        _selectedCategory = selected ? 'electricity' : null;
                      });
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                _selectedStatus = null;
                _selectedCategory = null;
              });
              _updateFilter();
              Navigator.pop(context);
            },
            child: const Text('Clear All'),
          ),
          ElevatedButton(
            onPressed: () {
              _updateFilter();
              Navigator.pop(context);
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  void _updateFilter() {
    ref.read(transactionFilterProvider.notifier).state = TransactionFilter(
      status: _selectedStatus,
      category: _selectedCategory,
      limit: 100,
    );
  }

  void _showTransactionDetails(Map<String, dynamic> transaction) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.9,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Transaction Details',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 16),
              ...transaction.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        flex: 2,
                        child: Text(
                          entry.key,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey[600],
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          entry.value.toString(),
                          style: const TextStyle(fontSize: 15),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ],
          ),
        ),
      ),
    );
  }
}
