import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/navigation_helper.dart';
import '../providers/merchant_providers.dart';

// Provider to stream all merchant wallet transactions
final allMerchantTransactionsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final merchant = ref.watch(currentMerchantProvider).valueOrNull;
  
  if (merchant == null) {
    return Stream.value([]);
  }

  return FirebaseFirestore.instance
      .collection('merchant_wallet_transactions')
      .where('merchant_id', isEqualTo: merchant.id)
      .orderBy('created_at', descending: true)
      .snapshots()
      .map((snapshot) {
    return snapshot.docs.map((doc) {
      return {...doc.data(), 'id': doc.id};
    }).toList();
  });
});

class MerchantTransactionsScreen extends ConsumerStatefulWidget {
  const MerchantTransactionsScreen({super.key});

  @override
  ConsumerState<MerchantTransactionsScreen> createState() => _MerchantTransactionsScreenState();
}

class _MerchantTransactionsScreenState extends ConsumerState<MerchantTransactionsScreen> {
  String _filterType = 'all'; // all, credit, debit
  String _sortBy = 'newest'; // newest, oldest, amount

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(allMerchantTransactionsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          onPressed: () => NavigationHelper.goBack(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: () => _showFilterDialog(),
          ),
        ],
      ),
      body: transactionsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.error_outline, size: 64, color: Colors.red[300]),
                const SizedBox(height: 16),
                Text(
                  'Failed to load transactions',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[700],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  error.toString(),
                  style: TextStyle(color: Colors.grey[600]),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () => ref.invalidate(allMerchantTransactionsProvider),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
        data: (transactions) {
          if (transactions.isEmpty) {
            return _buildEmptyState();
          }

          // Apply filters
          var filteredTransactions = transactions.where((tx) {
            if (_filterType == 'all') return true;
            final type = tx['type'] as String?;
            if (_filterType == 'credit') {
              return type == 'credit' || type == 'order_payment';
            } else if (_filterType == 'debit') {
              return type == 'debit' || type == 'withdrawal';
            }
            return true;
          }).toList();

          // Apply sorting
          filteredTransactions.sort((a, b) {
            if (_sortBy == 'newest') {
              final aTime = (a['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
              final bTime = (b['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
              return bTime.compareTo(aTime);
            } else if (_sortBy == 'oldest') {
              final aTime = (a['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
              final bTime = (b['created_at'] as Timestamp?)?.toDate() ?? DateTime.now();
              return aTime.compareTo(bTime);
            } else if (_sortBy == 'amount') {
              final aAmount = (a['amount'] as num?)?.toDouble() ?? 0.0;
              final bAmount = (b['amount'] as num?)?.toDouble() ?? 0.0;
              return bAmount.compareTo(aAmount);
            }
            return 0;
          });

          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(allMerchantTransactionsProvider);
            },
            child: Column(
              children: [
                // Filter chips
                _buildFilterChips(transactions.length, filteredTransactions.length),
                
                // Transaction list
                Expanded(
                  child: filteredTransactions.isEmpty
                      ? _buildNoResultsState()
                      : ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: filteredTransactions.length,
                          itemBuilder: (context, index) {
                            return _buildTransactionCard(filteredTransactions[index]);
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildFilterChips(int total, int filtered) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        border: Border(
          bottom: BorderSide(color: Colors.grey[300]!),
        ),
      ),
      child: Row(
        children: [
          Text(
            'Showing $filtered of $total',
            style: TextStyle(
              color: Colors.grey[700],
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            'Sort: ${_sortBy == 'newest' ? 'Newest' : _sortBy == 'oldest' ? 'Oldest' : 'Amount'}',
            style: TextStyle(
              color: Colors.grey[600],
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionCard(Map<String, dynamic> transaction) {
    final type = transaction['type'] as String? ?? 'unknown';
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final description = transaction['description'] as String? ?? 'Transaction';
    final orderId = transaction['order_id'] as String?;
    final createdAt = (transaction['created_at'] as Timestamp?)?.toDate();
    final status = transaction['status'] as String? ?? 'completed';

    final isCredit = type == 'credit' || type == 'order_payment';
    final isDebit = type == 'debit' || type == 'withdrawal';

    IconData icon;
    Color iconColor;
    
    if (isCredit) {
      icon = Icons.arrow_downward;
      iconColor = Colors.green;
    } else if (isDebit) {
      icon = Icons.arrow_upward;
      iconColor = Colors.red;
    } else {
      icon = Icons.swap_horiz;
      iconColor = Colors.orange;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: orderId != null
            ? () {
                // Navigate to order details if orderId exists
                // context.push('/orders/$orderId');
              }
            : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              // Icon
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: iconColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(width: 12),
              
              // Details
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      description,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    if (orderId != null) ...[
                      Text(
                        'Order: ${orderId.substring(0, 8)}...',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                    ],
                    if (createdAt != null)
                      Text(
                        DateFormat('MMM dd, yyyy • hh:mm a').format(createdAt),
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 12,
                        ),
                      ),
                    if (status == 'pending') ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'Pending',
                          style: TextStyle(
                            color: Colors.orange,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              
              // Amount
              Text(
                '${isDebit ? '-' : '+'}₦${amount.toStringAsFixed(2)}',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isCredit ? Colors.green : isDebit ? Colors.red : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.receipt_long_outlined,
              size: 80,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No Transactions Yet',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your merchant wallet transactions will appear here',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoResultsState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.search_off,
              size: 64,
              color: Colors.grey[300],
            ),
            const SizedBox(height: 16),
            Text(
              'No Results Found',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Try adjusting your filters',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () {
                setState(() {
                  _filterType = 'all';
                  _sortBy = 'newest';
                });
              },
              icon: const Icon(Icons.clear_all),
              label: const Text('Clear Filters'),
            ),
          ],
        ),
      ),
    );
  }

  void _showFilterDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Filter & Sort'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Transaction Type',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('All'),
                  selected: _filterType == 'all',
                  onSelected: (selected) {
                    setState(() => _filterType = 'all');
                    Navigator.pop(context);
                  },
                ),
                ChoiceChip(
                  label: const Text('Credits'),
                  selected: _filterType == 'credit',
                  onSelected: (selected) {
                    setState(() => _filterType = 'credit');
                    Navigator.pop(context);
                  },
                ),
                ChoiceChip(
                  label: const Text('Debits'),
                  selected: _filterType == 'debit',
                  onSelected: (selected) {
                    setState(() => _filterType = 'debit');
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Text(
              'Sort By',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                ChoiceChip(
                  label: const Text('Newest'),
                  selected: _sortBy == 'newest',
                  onSelected: (selected) {
                    setState(() => _sortBy = 'newest');
                    Navigator.pop(context);
                  },
                ),
                ChoiceChip(
                  label: const Text('Oldest'),
                  selected: _sortBy == 'oldest',
                  onSelected: (selected) {
                    setState(() => _sortBy = 'oldest');
                    Navigator.pop(context);
                  },
                ),
                ChoiceChip(
                  label: const Text('Amount'),
                  selected: _sortBy == 'amount',
                  onSelected: (selected) {
                    setState(() => _sortBy = 'amount');
                    Navigator.pop(context);
                  },
                ),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
