import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../providers/wallet_providers.dart';
import '../providers/checkout_providers.dart';
import '../models/checkout_transaction.dart';

/// Combined widget showing both wallet transactions and checkout transactions
class AllTransactionsWidget extends ConsumerWidget {
  final int? maxItems;

  const AllTransactionsWidget({
    this.maxItems,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final walletTransactions = ref.watch(walletTransactionsProvider);
    final checkoutTransactions = ref.watch(checkoutTransactionsProvider);

    return walletTransactions.when(
      data: (walletTxList) {
        return checkoutTransactions.when(
          data: (checkoutTxList) {
            // Combine both lists
            final allTransactions = <dynamic>[
              ...walletTxList,
              ...checkoutTxList,
            ];

            // Sort by timestamp (most recent first)
            allTransactions.sort((a, b) {
              final aTime = _getTimestamp(a);
              final bTime = _getTimestamp(b);
              return bTime.compareTo(aTime);
            });

            final displayList = maxItems != null 
                ? allTransactions.take(maxItems!).toList() 
                : allTransactions;

            if (displayList.isEmpty) {
              return _buildEmptyState(isDark);
            }

            return ListView.separated(
              shrinkWrap: true,
              physics: maxItems != null ? const NeverScrollableScrollPhysics() : null,
              itemCount: displayList.length,
              separatorBuilder: (context, index) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final tx = displayList[index];
                
                // Check if it's a checkout transaction or wallet transaction
                if (tx is CheckoutTransaction) {
                  return _CheckoutTransactionItem(
                    transaction: tx,
                    isDark: isDark,
                  );
                } else {
                  return _WalletTransactionItem(
                    transaction: tx as Map<String, dynamic>,
                    isDark: isDark,
                  );
                }
              },
            );
          },
          loading: () => _buildLoadingState(),
          error: (error, stack) => _buildEmptyState(isDark),
        );
      },
      loading: () => _buildLoadingState(),
      error: (error, stack) => _buildEmptyState(isDark),
    );
  }

  DateTime _getTimestamp(dynamic transaction) {
    if (transaction is CheckoutTransaction) {
      return transaction.createdAt;
    } else if (transaction is Map<String, dynamic>) {
      // Try multiple timestamp fields in order
      final timestamp = transaction['created_at'] ?? transaction['timestamp'];
      if (timestamp != null) {
        try {
          return (timestamp as dynamic).toDate();
        } catch (e) {
          // Error parsing timestamp, return current time
        }
      }
    }
    return DateTime.now();
  }

  Widget _buildEmptyState(bool isDark) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 48,
            color: isDark ? const Color(0xFF6B7280) : const Color(0xFFD1D5DB),
          ),
          const SizedBox(height: 12),
          Text(
            'No Transactions',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Your transaction history will appear here',
            style: TextStyle(
              fontSize: 12,
              color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: 5,
      separatorBuilder: (context, index) => const SizedBox(height: 8),
      itemBuilder: (context, index) => const _ShimmerTransactionItem(),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Checkout transaction item
class _CheckoutTransactionItem extends StatelessWidget {
  final CheckoutTransaction transaction;
  final bool isDark;

  const _CheckoutTransactionItem({
    required this.transaction,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(transaction.status);
    final statusIcon = _getStatusIcon(transaction.status);

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: statusColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            statusIcon,
            color: statusColor,
            size: 24,
          ),
        ),
        title: Text(
          'Wallet Funding',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              _formatDateTime(transaction.createdAt),
              style: TextStyle(
                fontSize: 12,
                color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'Ref: ${transaction.reference}',
              style: TextStyle(
                fontSize: 11,
                color: isDark ? const Color(0xFF6B7280) : const Color(0xFF9CA3AF),
              ),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              '₦${_formatAmount(transaction.amount)}',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: statusColor,
              ),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _getStatusText(transaction.status),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w600,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'success':
      case 'completed':
        return const Color(0xFF10B981);
      case 'pending':
        return Colors.orange;
      case 'failed':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'success':
      case 'completed':
        return Icons.check_circle;
      case 'pending':
        return Icons.pending;
      case 'failed':
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.help;
    }
  }

  String _getStatusText(String status) {
    if (status.isEmpty) return '';
    return status[0].toUpperCase() + status.substring(1).toLowerCase();
  }

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final transactionDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (transactionDate == today) {
      return 'Today ${DateFormat.jm().format(dateTime)}';
    } else if (transactionDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${DateFormat.jm().format(dateTime)}';
    } else {
      return DateFormat('MMM d, y • h:mm a').format(dateTime);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Wallet transaction item (from Firestore Map)
class _WalletTransactionItem extends StatelessWidget {
  final Map<String, dynamic> transaction;
  final bool isDark;

  const _WalletTransactionItem({
    required this.transaction,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final type = transaction['type'] as String?;
    final amount = (transaction['amount'] as num?)?.toDouble() ?? 0.0;
    final status = transaction['status'] as String? ?? 'completed';
    final description = transaction['description'] as String? ?? 'Transaction';
    
    // Try created_at first, fallback to timestamp for backwards compatibility
    final createdAt = transaction['created_at'];
    final timestamp = transaction['timestamp'];
    final dateTime = (createdAt ?? timestamp)?.toDate() ?? DateTime.now();

    final isCredit = type == 'credit';
    final color = isCredit ? const Color(0xFF10B981) : const Color(0xFFEF4444);
    final icon = isCredit ? Icons.arrow_downward : Icons.arrow_upward;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1F2937) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? const Color(0xFF374151) : const Color(0xFFE5E7EB),
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: color,
            size: 24,
          ),
        ),
        title: Text(
          description,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isDark ? Colors.white : Colors.black87,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          _formatDateTime(dateTime),
          style: TextStyle(
            fontSize: 12,
            color: isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280),
          ),
        ),
        trailing: Text(
          '${isCredit ? '+' : '-'}₦${_formatAmount(amount)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
      ),
    );
  }

  String _formatAmount(double amount) {
    return amount.toStringAsFixed(2).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]},',
        );
  }

  String _formatDateTime(DateTime dateTime) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final transactionDate = DateTime(dateTime.year, dateTime.month, dateTime.day);

    if (transactionDate == today) {
      return 'Today ${DateFormat.jm().format(dateTime)}';
    } else if (transactionDate == today.subtract(const Duration(days: 1))) {
      return 'Yesterday ${DateFormat.jm().format(dateTime)}';
    } else {
      return DateFormat('MMM d, y • h:mm a').format(dateTime);
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────

/// Shimmer loading item
class _ShimmerTransactionItem extends StatelessWidget {
  const _ShimmerTransactionItem();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 80,
      decoration: BoxDecoration(
        color: Colors.grey[300],
        borderRadius: BorderRadius.circular(12),
      ),
    );
  }
}
