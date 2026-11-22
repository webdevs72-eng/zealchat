// Wallet Transaction History Screen
// Displays all wallet transactions (credits, debits, transfers, bill payments)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../providers/wallet_providers.dart';

class WalletTransactionHistoryScreen extends ConsumerStatefulWidget {
  const WalletTransactionHistoryScreen({super.key});

  @override
  ConsumerState<WalletTransactionHistoryScreen> createState() =>
      _WalletTransactionHistoryScreenState();
}

class _WalletTransactionHistoryScreenState
    extends ConsumerState<WalletTransactionHistoryScreen> {
  String? _selectedTypeFilter;
  
  final List<String> _transactionTypes = [
    'All',
    'Credit',
    'Debit',
    'Transfer',
    'Bill Payment',
    'Airtime',
    'Data',
    'Refund',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final transactionsAsync = ref.watch(walletTransactionsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
      appBar: AppBar(
        backgroundColor: isDark ? AppTheme.backgroundDark : AppTheme.backgroundLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'Transaction History',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          PopupMenuButton<String>(
            icon: Icon(
              Icons.filter_list_rounded,
              color: isDark ? Colors.white : Colors.black87,
            ),
            tooltip: 'Filter',
            onSelected: (value) {
              setState(() {
                _selectedTypeFilter = value == 'All' ? null : value;
              });
            },
            itemBuilder: (context) => _transactionTypes
                .map((type) => PopupMenuItem(
                      value: type,
                      child: Row(
                        children: [
                          if (_selectedTypeFilter == type ||
                              (type == 'All' && _selectedTypeFilter == null))
                            const Icon(Icons.check, size: 20),
                          if (_selectedTypeFilter != type &&
                              !(type == 'All' && _selectedTypeFilter == null))
                            const SizedBox(width: 20),
                          const SizedBox(width: 8),
                          Text(type),
                        ],
                      ),
                    ))
                .toList(),
          ),
        ],
      ),
      body: transactionsAsync.when(
        data: (transactions) {
          // Apply filter
          final filteredTransactions = _selectedTypeFilter == null
              ? transactions
              : transactions.where((tx) {
                  final type = (tx['type'] as String? ?? '').toLowerCase();
                  final filter = _selectedTypeFilter!.toLowerCase();
                  
                  if (filter == 'bill payment') {
                    return type.contains('bill') || 
                           type.contains('airtime') || 
                           type.contains('data');
                  }
                  
                  return type.contains(filter);
                }).toList();

          if (filteredTransactions.isEmpty) {
            return _buildEmptyState(isDark);
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: filteredTransactions.length,
            itemBuilder: (context, index) {
              final transaction = filteredTransactions[index];
              return _buildTransactionCard(transaction, isDark);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 48,
                color: Colors.red[300],
              ),
              const SizedBox(height: 16),
              Text(
                'Failed to load transactions',
                style: TextStyle(
                  fontSize: 16,
                  color: isDark ? Colors.white70 : Colors.black54,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                error.toString(),
                style: TextStyle(
                  fontSize: 12,
                  color: isDark ? Colors.white54 : Colors.black38,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  ref.invalidate(walletTransactionsProvider);
                },
                icon: const Icon(Icons.refresh),
                label: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(bool isDark) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_rounded,
            size: 80,
            color: isDark ? Colors.white24 : Colors.black12,
          ),
          const SizedBox(height: 16),
          Text(
            _selectedTypeFilter == null
                ? 'No Transactions Yet'
                : 'No $_selectedTypeFilter Transactions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white70 : Colors.black54,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _selectedTypeFilter == null
                ? 'Your transaction history will appear here'
                : 'Try selecting a different filter',
            style: TextStyle(
              fontSize: 14,
              color: isDark ? Colors.white54 : Colors.black38,
            ),
          ),
          if (_selectedTypeFilter != null) ...[
            const SizedBox(height: 24),
            TextButton.icon(
              onPressed: () {
                setState(() => _selectedTypeFilter = null);
              },
              icon: const Icon(Icons.clear),
              label: const Text('Clear Filter'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> transaction, bool isDark) {
    final type = transaction['type'] as String? ?? 'Unknown';
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final description = transaction['description'] as String? ?? 'No description';
    final timestamp = transaction['created_at'] as dynamic;
    final status = transaction['status'] as String? ?? 'completed';
    final reference = transaction['reference'] as String?;
    
    // Check if this is a bill payment transaction
    final isBillPayment = type.toLowerCase().contains('airtime') ||
        type.toLowerCase().contains('data') ||
        type.toLowerCase().contains('electricity') ||
        type.toLowerCase().contains('cable') ||
        type.toLowerCase().contains('epins') ||
        type.toLowerCase().contains('bill');
    
    final transactionId = transaction['id'] as String?;
    
    DateTime? dateTime;
    if (timestamp != null) {
      if (timestamp is DateTime) {
        dateTime = timestamp;
      } else if (timestamp.runtimeType.toString().contains('Timestamp')) {
        // Firestore Timestamp
        dateTime = (timestamp as dynamic).toDate();
      }
    }

    // Determine if credit or debit
    final isCredit = type.toLowerCase().contains('credit') ||
        type.toLowerCase().contains('refund') ||
        type.toLowerCase().contains('received') ||
        type.toLowerCase().contains('reversal');

    final isDebit = !isCredit;

    // Icon and color based on type
    IconData icon;
    Color iconColor;

    if (type.toLowerCase().contains('airtime')) {
      icon = Icons.phone_android_rounded;
      iconColor = Colors.orange;
    } else if (type.toLowerCase().contains('data')) {
      icon = Icons.wifi_rounded;
      iconColor = Colors.blue;
    } else if (type.toLowerCase().contains('transfer')) {
      icon = isDebit ? Icons.arrow_upward_rounded : Icons.arrow_downward_rounded;
      iconColor = isDebit ? Colors.red : Colors.green;
    } else if (isCredit) {
      icon = Icons.add_circle_rounded;
      iconColor = Colors.green;
    } else {
      icon = Icons.remove_circle_rounded;
      iconColor = Colors.red;
    }

    // Status color
    Color statusColor;
    if (status.toLowerCase() == 'completed' || status.toLowerCase() == 'success') {
      statusColor = Colors.green;
    } else if (status.toLowerCase() == 'pending') {
      statusColor = Colors.orange;
    } else if (status.toLowerCase() == 'failed') {
      statusColor = Colors.red;
    } else {
      statusColor = Colors.grey;
    }

    return InkWell(
      onTap: () {
        print('🔍 Transaction tapped:');
        print('   isBillPayment: $isBillPayment');
        print('   reference: $reference');
        print('   transactionId: $transactionId');
        
        if (isBillPayment && reference != null) {
          // Navigate to bill payment receipt
          print('   → Navigating to bill receipt: /bills/receipt/$reference');
          context.push('/bills/receipt/$reference');
        } else if (transactionId != null) {
          // Navigate to wallet transaction detail screen
          print('   → Navigating to wallet detail: /wallet/transaction/$transactionId');
          context.push('/wallet/transaction/$transactionId');
        } else {
          print('   ❌ No valid ID to navigate');
        }
      },
      borderRadius: BorderRadius.circular(12),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        elevation: isDark ? 2 : 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: isDark ? AppTheme.cardDark : Colors.white,
        child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: iconColor, size: 24),
            ),
            const SizedBox(width: 16),
            
            // Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    type,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white : Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: TextStyle(
                      fontSize: 13,
                      color: isDark ? Colors.white60 : Colors.black54,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 12,
                        color: isDark ? Colors.white38 : Colors.black38,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        dateTime != null
                            ? DateFormat('MMM d, yyyy • h:mm a').format(dateTime)
                            : 'Unknown date',
                        style: TextStyle(
                          fontSize: 11,
                          color: isDark ? Colors.white38 : Colors.black38,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          status.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w600,
                            color: statusColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            
            // Amount
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  '${isDebit ? '-' : '+'}₦${amount.toStringAsFixed(2)}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDebit ? Colors.red : Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    ));
  }
}
