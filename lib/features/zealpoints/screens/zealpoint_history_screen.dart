// ZealPoints Transaction History Screen
// Complete history of all ZealPoint transactions with filtering

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../core/models/zealpoint_transaction.dart';
import '../services/zealpoint_service.dart';

class ZealPointHistoryScreen extends ConsumerStatefulWidget {
  const ZealPointHistoryScreen({super.key});

  @override
  ConsumerState<ZealPointHistoryScreen> createState() => _ZealPointHistoryScreenState();
}

class _ZealPointHistoryScreenState extends ConsumerState<ZealPointHistoryScreen> {
  final _zealPointService = ZealPointService();
  final _scrollController = ScrollController();
  
  bool _isLoading = false;
  bool _isLoadingMore = false;
  List<ZealPointTransaction> _transactions = [];
  ZealPointTransactionType? _filterType;
  String? _error;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _loadTransactions();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      if (!_isLoadingMore && _hasMore) {
        _loadMore();
      }
    }
  }

  Future<void> _loadTransactions() async {
    setState(() {
      _isLoading = true;
      _error = null;
      _transactions = [];
    });

    try {
      final transactions = await _zealPointService.getTransactions(
        limit: 50,
        type: _filterType,
      );

      if (mounted) {
        setState(() {
          _transactions = transactions;
          _hasMore = transactions.length >= 50;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    if (_transactions.isEmpty) return;

    setState(() => _isLoadingMore = true);

    try {
      final lastTransaction = _transactions.last;
      final moreTransactions = await _zealPointService.getTransactions(
        limit: 50,
        startAfter: lastTransaction.id,
        type: _filterType,
      );

      if (mounted) {
        setState(() {
          _transactions.addAll(moreTransactions);
          _hasMore = moreTransactions.length >= 50;
          _isLoadingMore = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoadingMore = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to load more: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _changeFilter(ZealPointTransactionType? type) {
    setState(() {
      _filterType = type;
    });
    _loadTransactions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction History'),
        actions: [
          PopupMenuButton<ZealPointTransactionType?>(
            icon: const Icon(Icons.filter_list),
            initialValue: _filterType,
            onSelected: _changeFilter,
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: null,
                child: Text('All Transactions'),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: ZealPointTransactionType.earned,
                child: Row(
                  children: [
                    Icon(Icons.add_circle, color: Colors.green, size: 20),
                    SizedBox(width: 8),
                    Text('Earned'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: ZealPointTransactionType.redeemed,
                child: Row(
                  children: [
                    Icon(Icons.remove_circle, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Text('Redeemed'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: ZealPointTransactionType.gifted,
                child: Row(
                  children: [
                    Icon(Icons.card_giftcard, color: Colors.purple, size: 20),
                    SizedBox(width: 8),
                    Text('Gifted'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: ZealPointTransactionType.revoked,
                child: Row(
                  children: [
                    Icon(Icons.cancel, color: Colors.red, size: 20),
                    SizedBox(width: 8),
                    Text('Revoked'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: ZealPointTransactionType.refunded,
                child: Row(
                  children: [
                    Icon(Icons.refresh, color: Colors.blue, size: 20),
                    SizedBox(width: 8),
                    Text('Refunded'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorView()
              : _buildTransactionsList(),
    );
  }

  Widget _buildTransactionsList() {
    if (_transactions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.history, size: 64, color: Colors.grey[600]),
              const SizedBox(height: 16),
              Text(
                _filterType == null ? 'No transactions yet' : 'No ${_filterType!.name} transactions',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Your transaction history will appear here',
                style: TextStyle(color: Colors.grey[600]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadTransactions,
      child: ListView.builder(
        controller: _scrollController,
        padding: const EdgeInsets.all(16),
        itemCount: _transactions.length + (_isLoadingMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == _transactions.length) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: Center(child: CircularProgressIndicator()),
            );
          }

          final transaction = _transactions[index];
          final isFirstOfDay = index == 0 ||
              !_isSameDay(transaction.createdAt, _transactions[index - 1].createdAt);

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isFirstOfDay) _buildDateHeader(transaction.createdAt),
              _buildTransactionCard(transaction),
            ],
          );
        },
      ),
    );
  }

  Widget _buildDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));
    final txDate = DateTime(date.year, date.month, date.day);

    String label;
    if (txDate == today) {
      label = 'Today';
    } else if (txDate == yesterday) {
      label = 'Yesterday';
    } else {
      label = DateFormat('MMMM dd, yyyy').format(date);
    }

    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Colors.grey[500],
        ),
      ),
    );
  }

  Widget _buildTransactionCard(ZealPointTransaction transaction) {
    IconData icon;
    Color color;
    String prefix;
    String typeLabel;

    switch (transaction.type) {
      case ZealPointTransactionType.earned:
        icon = Icons.add_circle;
        color = Colors.green;
        prefix = '+';
        typeLabel = 'Earned';
        break;
      case ZealPointTransactionType.spent:
      case ZealPointTransactionType.redeemed:
        icon = Icons.remove_circle;
        color = Colors.orange;
        prefix = '-';
        typeLabel = 'Redeemed';
        break;
      case ZealPointTransactionType.gifted:
        icon = Icons.card_giftcard;
        color = Colors.purple;
        prefix = '+';
        typeLabel = 'Gifted';
        break;
      case ZealPointTransactionType.revoked:
        icon = Icons.cancel;
        color = Colors.red;
        prefix = '-';
        typeLabel = 'Revoked';
        break;
      case ZealPointTransactionType.refunded:
        icon = Icons.refresh;
        color = Colors.blue;
        prefix = '+';
        typeLabel = 'Refunded';
        break;
      case ZealPointTransactionType.expired:
        icon = Icons.timer_off;
        color = Colors.grey;
        prefix = '-';
        typeLabel = 'Expired';
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: () => _showTransactionDetails(transaction),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      transaction.description,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            typeLabel,
                            style: TextStyle(
                              fontSize: 11,
                              color: color,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          DateFormat('HH:mm').format(transaction.createdAt),
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$prefix${NumberFormat('#,##0').format(transaction.amount)}',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  Text(
                    'points',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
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

  Widget _buildErrorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Text(
              'Failed to load history',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? 'Unknown error',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey[600]),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: _loadTransactions,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showTransactionDetails(ZealPointTransaction transaction) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Transaction Details',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const Divider(),
            const SizedBox(height: 16),
            _buildDetailRow('Type', transaction.type.name.toUpperCase()),
            _buildDetailRow('Amount', '${NumberFormat('#,##0').format(transaction.amount)} points'),
            _buildDetailRow('Description', transaction.description),
            _buildDetailRow('Date', DateFormat('MMM dd, yyyy • HH:mm:ss').format(transaction.createdAt)),
            if (transaction.balanceAfter != null)
              _buildDetailRow('Balance After', '${NumberFormat('#,##0').format(transaction.balanceAfter)} points'),
            if (transaction.metadata != null && transaction.metadata!.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text(
                'Additional Info',
                style: Theme.of(context).textTheme.titleSmall,
              ),
              const SizedBox(height: 8),
              ...transaction.metadata!.entries.map((entry) {
                return _buildDetailRow(
                  entry.key.replaceAll('_', ' ').toUpperCase(),
                  entry.value.toString(),
                );
              }),
            ],
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}
