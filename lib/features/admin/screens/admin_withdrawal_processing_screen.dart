import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';
import '../../../core/constants/app_theme.dart';

class AdminWithdrawalProcessingScreen extends ConsumerStatefulWidget {
  const AdminWithdrawalProcessingScreen({super.key});

  @override
  ConsumerState<AdminWithdrawalProcessingScreen> createState() =>
      _AdminWithdrawalProcessingScreenState();
}

class _AdminWithdrawalProcessingScreenState
    extends ConsumerState<AdminWithdrawalProcessingScreen> {
  String _statusFilter = 'pending'; // pending, approved, rejected, all

  @override
  Widget build(BuildContext context) {
    final withdrawalsAsync = ref.watch(
      adminWithdrawalsProvider(
        _statusFilter == 'all' ? null : _statusFilter,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Withdrawal Management'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Filter Tabs
          Padding(
            padding: const EdgeInsets.all(16),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _buildFilterChip('Pending', 'pending'),
                  _buildFilterChip('Approved', 'approved'),
                  _buildFilterChip('Rejected', 'rejected'),
                  _buildFilterChip('All', 'all'),
                ],
              ),
            ),
          ),
          // Withdrawals List
          Expanded(
            child: withdrawalsAsync.when(
              loading: () =>
                  const Center(child: CircularProgressIndicator()),
              error: (e, st) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error, size: 48, color: Colors.red[300]),
                    const SizedBox(height: 16),
                    Text('Error: $e'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () =>
                          ref.invalidate(adminWithdrawalsProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (withdrawals) {
                if (withdrawals.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.account_balance,
                            size: 48, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text('No withdrawals'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: withdrawals.length,
                  itemBuilder: (context, index) {
                    final withdrawal = withdrawals[index];
                    return _buildWithdrawalCard(withdrawal);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip(String label, String value) {
    final isSelected = _statusFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (_) => setState(() => _statusFilter = value),
        selectedColor: Colors.indigo[200],
        backgroundColor: Colors.grey[200],
      ),
    );
  }

  Widget _buildWithdrawalCard(AdminWithdrawal withdrawal) {
    final statusColor = _getStatusColor(withdrawal.status);
    final isPending = withdrawal.status == 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(Icons.account_balance, color: statusColor),
        title: Text('₦${withdrawal.amount.toStringAsFixed(2)}'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              withdrawal.merchantName ?? 'Unknown Merchant',
              style: const TextStyle(fontSize: 12),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                withdrawal.status.toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSectionTitle('Withdrawal Details'),
                _buildDetailRow('Withdrawal ID', withdrawal.id),
                _buildDetailRow('Merchant', withdrawal.merchantName ?? 'N/A'),
                _buildDetailRow('Amount', '₦${withdrawal.amount.toStringAsFixed(2)}'),
                _buildDetailRow('Reference', withdrawal.reference ?? 'N/A'),
                _buildDetailRow('Status', withdrawal.status.toUpperCase()),
                _buildDetailRow(
                  'Created',
                  withdrawal.createdAt.toString().split(' ')[0],
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                _buildSectionTitle('Bank Details'),
                _buildDetailRow('Bank Name', withdrawal.bankName ?? 'N/A'),
                _buildDetailRow(
                    'Account Name', withdrawal.bankAccountName ?? 'N/A'),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.grey[100],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Account Number',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      SelectableText(withdrawal.bankAccountNumber ?? 'N/A'),
                    ],
                  ),
                ),
                if (withdrawal.notes != null) ...[
                  const SizedBox(height: 16),
                  _buildSectionTitle('Notes'),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(withdrawal.notes!),
                  ),
                ],
                if (isPending) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  _buildSectionTitle('Processing'),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () =>
                          _showApproveDialog(withdrawal),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.green,
                      ),
                      child: const Text('✓ Approve & Process'),
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () =>
                          _showRejectDialog(withdrawal),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                      ),
                      child: const Text('✕ Reject Withdrawal'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontWeight: FontWeight.bold,
        fontSize: 14,
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'approved':
        return Colors.green;
      case 'rejected':
        return Colors.red;
      case 'pending':
        return Colors.orange;
      default:
        return Colors.grey;
    }
  }

  void _showApproveDialog(AdminWithdrawal withdrawal) {
    final txIdController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Approve Withdrawal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Amount: ₦${withdrawal.amount.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: txIdController,
              decoration: InputDecoration(
                labelText: 'Bank Transaction ID',
                hintText: 'Enter the bank transaction reference...',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (txIdController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter transaction ID'),
                  ),
                );
                return;
              }

              await _approveWithdrawal(
                withdrawal.id,
                txIdController.text,
              );
              if (mounted) {
                Navigator.pop(ctx);
                ref.invalidate(adminWithdrawalsProvider);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Approve'),
          ),
        ],
      ),
    );
  }

  void _showRejectDialog(AdminWithdrawal withdrawal) {
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Withdrawal'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Amount: ₦${withdrawal.amount.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Rejection Reason',
                hintText: 'Why is this withdrawal being rejected?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (reasonController.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter a reason'),
                  ),
                );
                return;
              }

              await _rejectWithdrawal(
                withdrawal.id,
                reasonController.text,
              );
              if (mounted) {
                Navigator.pop(ctx);
                ref.invalidate(adminWithdrawalsProvider);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Reject'),
          ),
        ],
      ),
    );
  }

  Future<void> _approveWithdrawal(
    String withdrawalId,
    String bankTxId,
  ) async {
    try {
      await ref.read(approveWithdrawalProvider({
        'withdrawalId': withdrawalId,
        'bankTransactionId': bankTxId,
      }).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Withdrawal approved successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _rejectWithdrawal(
    String withdrawalId,
    String reason,
  ) async {
    try {
      await ref.read(rejectWithdrawalProvider({
        'withdrawalId': withdrawalId,
        'reason': reason,
      }).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Withdrawal rejected'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
