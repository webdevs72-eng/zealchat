import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class AdminWithdrawalsScreen extends ConsumerStatefulWidget {
  const AdminWithdrawalsScreen({super.key});

  @override
  ConsumerState<AdminWithdrawalsScreen> createState() =>
      _AdminWithdrawalsScreenState();
}

class _AdminWithdrawalsScreenState
    extends ConsumerState<AdminWithdrawalsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Withdrawal Requests'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Pending'),
            Tab(text: 'Processed'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _WithdrawalList(statusFilter: 'pending'),
          _WithdrawalList(statusFilter: 'processed'),
          _WithdrawalList(statusFilter: null),
        ],
      ),
    );
  }
}

class _WithdrawalList extends ConsumerWidget {
  final String? statusFilter;
  const _WithdrawalList({required this.statusFilter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final withdrawalsAsync =
        ref.watch(adminWithdrawalsProvider(statusFilter));

    return withdrawalsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (withdrawals) {
        if (withdrawals.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_balance_outlined,
                    size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text('No withdrawal requests',
                    style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async =>
              ref.invalidate(adminWithdrawalsProvider(statusFilter)),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: withdrawals.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _WithdrawalCard(withdrawal: withdrawals[index]),
          ),
        );
      },
    );
  }
}

class _WithdrawalCard extends ConsumerStatefulWidget {
  final AdminWithdrawal withdrawal;
  const _WithdrawalCard({required this.withdrawal});

  @override
  ConsumerState<_WithdrawalCard> createState() => _WithdrawalCardState();
}

class _WithdrawalCardState extends ConsumerState<_WithdrawalCard> {
  bool _loading = false;

  Future<void> _process() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mark as Processed'),
        content: Text(
            'Confirm that ₦${NumberFormat('#,##0.00').format(widget.withdrawal.amount)} has been transferred to ${widget.withdrawal.bankAccountName} (${widget.withdrawal.bankName})?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Confirm',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      final adminId = ref.read(currentUserProvider)?.uid;
      final firestore = FirebaseFirestore.instance;
      
      await firestore
          .collection('withdrawal_requests')
          .doc(widget.withdrawal.id)
          .update({
        'status': 'processed',
        'processed_at': Timestamp.now(),
        'processed_by': adminId,
      });

      ref.invalidate(adminWithdrawalsProvider(null));
      ref.invalidate(adminWithdrawalsProvider('pending'));
      ref.invalidate(adminWithdrawalsProvider('processed'));
      ref.invalidate(adminStatsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Withdrawal marked as processed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _reject() async {
    final reasonCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Reject Withdrawal'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: reasonCtrl,
            maxLines: 2,
            decoration: const InputDecoration(
              labelText: 'Reason *',
              border: OutlineInputBorder(),
            ),
            validator: (v) =>
                v == null || v.trim().isEmpty ? 'Required' : null,
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Reject',
                style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    setState(() => _loading = true);
    try {
      final adminId = ref.read(currentUserProvider)?.uid;
      final firestore = FirebaseFirestore.instance;
      
      await firestore
          .collection('withdrawal_requests')
          .doc(widget.withdrawal.id)
          .update({
        'status': 'rejected',
        'notes': reasonCtrl.text.trim(),
        'processed_at': Timestamp.now(),
        'processed_by': adminId,
      });

      ref.invalidate(adminWithdrawalsProvider(null));
      ref.invalidate(adminWithdrawalsProvider('pending'));
      ref.invalidate(adminStatsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Withdrawal rejected')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Error: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.withdrawal;
    final currencyFmt =
        NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final (statusColor, statusLabel) = _statusInfo(w.status);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        w.merchantName ?? 'Unknown Merchant',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        '@${w.merchantUsername ?? ''}',
                        style: TextStyle(
                            color: Colors.grey[600], fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(statusLabel,
                      style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                children: [
                  _Row('Amount', currencyFmt.format(w.amount),
                      bold: true),
                  const SizedBox(height: 6),
                  _Row('Bank', w.bankName ?? 'N/A'),
                  const SizedBox(height: 6),
                  _Row('Account Name', w.bankAccountName ?? 'N/A'),
                  const SizedBox(height: 6),
                  _Row('Account Number', w.bankAccountNumber ?? 'N/A'),
                  const SizedBox(height: 6),
                  _Row('Reference', w.reference ?? 'N/A'),
                  const SizedBox(height: 6),
                  _Row('Requested',
                      DateFormat.yMMMd().add_jm().format(w.createdAt)),
                ],
              ),
            ),
            if (w.notes != null && w.notes!.isNotEmpty) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(w.notes!,
                    style: TextStyle(
                        color: Colors.orange[800], fontSize: 12)),
              ),
            ],
            if (w.status == 'pending') ...[
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),
              if (_loading)
                const Center(
                    child: SizedBox(
                        height: 24,
                        width: 24,
                        child: CircularProgressIndicator(
                            strokeWidth: 2)))
              else
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _reject,
                        style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.red,
                            side: const BorderSide(color: Colors.red)),
                        child: const Text('Reject'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _process,
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            foregroundColor: Colors.white),
                        child: const Text('Mark Processed'),
                      ),
                    ),
                  ],
                ),
            ],
          ],
        ),
      ),
    );
  }

  (Color, String) _statusInfo(String s) {
    switch (s) {
      case 'pending':
        return (Colors.orange, 'Pending');
      case 'approved':
        return (Colors.blue, 'Approved');
      case 'processed':
        return (Colors.green, 'Processed');
      case 'rejected':
        return (Colors.red, 'Rejected');
      default:
        return (Colors.grey, s);
    }
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  const _Row(this.label, this.value, {this.bold = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(color: Colors.grey[600], fontSize: 12)),
        Text(value,
            style: TextStyle(
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal,
                fontSize: 13)),
      ],
    );
  }
}
