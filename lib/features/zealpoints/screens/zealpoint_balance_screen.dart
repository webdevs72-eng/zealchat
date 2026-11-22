// ZealPoints Balance Screen
// Display user's ZealPoint balance, statistics, and transaction history

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/zealpoint_balance.dart';
import '../../../core/models/zealpoint_transaction.dart';
import '../services/zealpoint_service.dart';

class ZealPointBalanceScreen extends ConsumerStatefulWidget {
  const ZealPointBalanceScreen({super.key});

  @override
  ConsumerState<ZealPointBalanceScreen> createState() => _ZealPointBalanceScreenState();
}

class _ZealPointBalanceScreenState extends ConsumerState<ZealPointBalanceScreen> {
  final _zealPointService = ZealPointService();
  
  bool _isLoading = false;
  ZealPointBalance? _balance;
  List<ZealPointTransaction> _transactions = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final balance = await _zealPointService.getBalance();
      final transactions = await _zealPointService.getTransactions(limit: 20);

      if (mounted) {
        setState(() {
          _balance = balance;
          _transactions = transactions;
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My ZealPoints'),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: _showInfoDialog,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? _buildErrorView()
              : RefreshIndicator(
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Balance Card
                        _buildBalanceCard(),
                        const SizedBox(height: 24),

                        // Statistics Cards
                        _buildStatisticsCards(),
                        const SizedBox(height: 24),

                        // How to Earn Section
                        _buildHowToEarnCard(),
                        const SizedBox(height: 24),

                        // Recent Transactions
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Recent Activity',
                              style: Theme.of(context).textTheme.titleLarge,
                            ),
                            if (_transactions.isNotEmpty)
                              TextButton(
                                onPressed: () => context.push('/zealpoints/history'),
                                child: const Text('View All'),
                              ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        _buildTransactionsList(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildBalanceCard() {
    if (_balance == null) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: Text('No balance information')),
        ),
      );
    }

    final redemptionValue = _balance!.balance / 10; // Assuming 10 points = ₦1

    return Card(
      color: Colors.blue[900]?.withOpacity(0.3),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          gradient: LinearGradient(
            colors: [
              Colors.blue[700]!.withOpacity(0.3),
              Colors.purple[700]!.withOpacity(0.3),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.stars, size: 32, color: Colors.amber),
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Available Balance',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[300],
                      ),
                    ),
                    Text(
                      NumberFormat('#,##0').format(_balance!.balance),
                      style: const TextStyle(
                        fontSize: 36,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'points',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[400],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green[900]?.withOpacity(0.3),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  const Icon(Icons.account_balance_wallet, color: Colors.green, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'Worth approximately ₦${redemptionValue.toStringAsFixed(2)}',
                    style: const TextStyle(color: Colors.green, fontSize: 14),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatisticsCards() {
    if (_balance == null) return const SizedBox.shrink();

    return Row(
      children: [
        Expanded(
          child: _buildStatCard(
            'Earned',
            _balance!.totalEarned,
            Icons.add_circle,
            Colors.green,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Spent',
            _balance!.totalSpent,
            Icons.remove_circle,
            Colors.orange,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildStatCard(
            'Gifted',
            _balance!.totalGifted,
            Icons.card_giftcard,
            Colors.purple,
          ),
        ),
      ],
    );
  }

  Widget _buildStatCard(String label, double value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 8),
            Text(
              NumberFormat('#,##0').format(value),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHowToEarnCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb, color: Colors.amber),
                const SizedBox(width: 8),
                Text(
                  'How to Earn ZealPoints',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildEarnMethod('💳 Purchase airtime', 'Earn points on every purchase'),
            _buildEarnMethod('📶 Buy data bundles', 'Get rewarded for staying connected'),
            _buildEarnMethod('⚡ Pay electricity bills', 'Earn while you pay'),
            _buildEarnMethod('📺 Subscribe to cable TV', 'Points for entertainment'),
            const Divider(),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(Icons.info_outline, size: 16, color: Colors.blue),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Use your points to get discounts on future purchases!',
                    style: TextStyle(fontSize: 12, color: Colors.grey[400]),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEarnMethod(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Text(title, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '• $subtitle',
              style: TextStyle(fontSize: 12, color: Colors.grey[500]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTransactionsList() {
    if (_transactions.isEmpty) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              Icon(Icons.history, size: 48, color: Colors.grey[600]),
              const SizedBox(height: 16),
              Text(
                'No transactions yet',
                style: TextStyle(color: Colors.grey[600]),
              ),
              const SizedBox(height: 8),
              Text(
                'Start making purchases to earn points!',
                style: TextStyle(fontSize: 12, color: Colors.grey[500]),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: _transactions.take(5).map((transaction) {
        return _buildTransactionItem(transaction);
      }).toList(),
    );
  }

  Widget _buildTransactionItem(ZealPointTransaction transaction) {
    IconData icon;
    Color color;
    String prefix;

    switch (transaction.type) {
      case ZealPointTransactionType.earned:
        icon = Icons.add_circle;
        color = Colors.green;
        prefix = '+';
        break;
      case ZealPointTransactionType.spent:
      case ZealPointTransactionType.redeemed:
        icon = Icons.remove_circle;
        color = Colors.orange;
        prefix = '-';
        break;
      case ZealPointTransactionType.gifted:
        icon = Icons.card_giftcard;
        color = Colors.purple;
        prefix = '+';
        break;
      case ZealPointTransactionType.revoked:
        icon = Icons.cancel;
        color = Colors.red;
        prefix = '-';
        break;
      case ZealPointTransactionType.refunded:
        icon = Icons.refresh;
        color = Colors.blue;
        prefix = '+';
        break;
      case ZealPointTransactionType.expired:
        icon = Icons.timer_off;
        color = Colors.grey;
        prefix = '-';
        break;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withOpacity(0.2),
          child: Icon(icon, color: color, size: 20),
        ),
        title: Text(
          transaction.description,
          style: const TextStyle(fontSize: 14),
        ),
        subtitle: Text(
          DateFormat('MMM dd, yyyy • HH:mm').format(transaction.createdAt),
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Text(
          '$prefix${NumberFormat('#,##0').format(transaction.amount)}',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: color,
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
              'Failed to load ZealPoints',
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
              onPressed: _loadData,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
    );
  }

  void _showInfoDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.stars, color: Colors.amber),
            SizedBox(width: 8),
            Text('About ZealPoints'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'ZealPoints are loyalty rewards you earn for making bill payments on our platform.',
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 16),
              const Text(
                'Earning Points:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '• Earn points on airtime purchases\n'
                '• Earn points on data bundles\n'
                '• Earn points on electricity payments\n'
                '• Earn points on cable TV subscriptions\n'
                '• Receive gifted points from admin',
                style: TextStyle(fontSize: 13, color: Colors.grey[300]),
              ),
              const SizedBox(height: 16),
              const Text(
                'Using Points:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Text(
                '• Redeem points for discounts on future purchases\n'
                '• 10 points = ₦1 discount\n'
                '• Use up to 50% of bill amount with points\n'
                '• Minimum 100 points to redeem',
                style: TextStyle(fontSize: 13, color: Colors.grey[300]),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Got it'),
          ),
        ],
      ),
    );
  }
}
