import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';

class AdminDisputesScreen extends ConsumerStatefulWidget {
  const AdminDisputesScreen({super.key});

  @override
  ConsumerState<AdminDisputesScreen> createState() =>
      _AdminDisputesScreenState();
}

class _AdminDisputesScreenState extends ConsumerState<AdminDisputesScreen>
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
        title: const Text('Disputes'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Open'),
            Tab(text: 'Resolved'),
            Tab(text: 'All'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: const [
          _DisputeList(statusFilter: 'open'),
          _DisputeList(statusFilter: 'resolved'),
          _DisputeList(statusFilter: null),
        ],
      ),
    );
  }
}

class _DisputeList extends ConsumerWidget {
  final String? statusFilter;
  const _DisputeList({required this.statusFilter});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final disputesAsync = ref.watch(adminDisputesProvider(statusFilter));

    return disputesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (disputes) {
        if (disputes.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.gavel_outlined,
                    size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text('No disputes',
                    style: TextStyle(color: Colors.grey[600])),
              ],
            ),
          );
        }
        return RefreshIndicator(
          onRefresh: () async =>
              ref.invalidate(adminDisputesProvider(statusFilter)),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: disputes.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _DisputeCard(dispute: disputes[index]),
          ),
        );
      },
    );
  }
}

class _DisputeCard extends ConsumerStatefulWidget {
  final AdminDispute dispute;
  const _DisputeCard({required this.dispute});

  @override
  ConsumerState<_DisputeCard> createState() => _DisputeCardState();
}

class _DisputeCardState extends ConsumerState<_DisputeCard> {
  bool _loading = false;

  Future<void> _resolve() async {
    String? selectedResolution;
    final notesCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Resolve Dispute'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Resolution:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...['refund_customer', 'refund_merchant', 'partial_refund']
                    .map((r) => RadioListTile<String>(
                          value: r,
                          groupValue: selectedResolution,
                          title: Text(_resolutionLabel(r)),
                          onChanged: (v) =>
                              setDialogState(() => selectedResolution = v),
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                        )),
                const SizedBox(height: 12),
                TextFormField(
                  controller: notesCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Resolution Notes *',
                    border: OutlineInputBorder(),
                  ),
                  validator: (v) =>
                      v == null || v.trim().isEmpty ? 'Required' : null,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (selectedResolution == null) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                        content: Text('Please select a resolution')),
                  );
                  return;
                }
                if (formKey.currentState!.validate()) {
                  Navigator.pop(ctx, true);
                }
              },
              child: const Text('Resolve'),
            ),
          ],
        ),
      ),
    );

    if (confirmed != true || selectedResolution == null) return;

    setState(() => _loading = true);
    try {
      final adminId = ref.read(currentUserProvider)?.uid;
      final firestore = FirebaseFirestore.instance;
      
      await firestore.collection('disputes').doc(widget.dispute.id).update({
        'status': 'resolved',
        'resolution': selectedResolution,
        'resolution_notes': notesCtrl.text.trim(),
        'resolved_at': Timestamp.now(),
        'resolved_by': adminId,
      });

      // Update order status based on resolution
      if (selectedResolution == 'refund_customer' ||
          selectedResolution == 'partial_refund') {
        await firestore.collection('orders').doc(widget.dispute.orderId).update({
          'status': 'refunded',
          'refunded_at': Timestamp.now(),
        });
      } else {
        await firestore.collection('orders').doc(widget.dispute.orderId).update({
          'status': 'completed',
        });
      }

      ref.invalidate(adminDisputesProvider(null));
      ref.invalidate(adminDisputesProvider('open'));
      ref.invalidate(adminDisputesProvider('resolved'));
      ref.invalidate(adminStatsProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dispute resolved'),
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

  String _resolutionLabel(String r) {
    switch (r) {
      case 'refund_customer':
        return 'Refund Customer (full)';
      case 'refund_merchant':
        return 'Dismiss — Keep payment with merchant';
      case 'partial_refund':
        return 'Partial Refund';
      default:
        return r;
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = widget.dispute;
    final currencyFmt =
        NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final (statusColor, statusLabel) = _statusInfo(d.status);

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
                        'Dispute #${d.id.substring(0, 8).toUpperCase()}',
                        style: const TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        'Order #${d.orderId.substring(0, 8).toUpperCase()}',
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
            const SizedBox(height: 10),
            if (d.openerName != null)
              Text('Opened by: ${d.openerName}',
                  style:
                      TextStyle(color: Colors.grey[600], fontSize: 12)),
            if (d.orderAmount != null)
              Text('Order amount: ${currencyFmt.format(d.orderAmount)}',
                  style:
                      TextStyle(color: Colors.grey[600], fontSize: 12)),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.grey[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(d.reason,
                  style: const TextStyle(fontSize: 13, height: 1.4)),
            ),
            Text(
              DateFormat.yMMMd().add_jm().format(d.createdAt),
              style: TextStyle(color: Colors.grey[500], fontSize: 11),
            ),
            if (d.resolution != null) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Resolution: ${_resolutionLabel(d.resolution!)}',
                        style: TextStyle(
                            color: Colors.green[800],
                            fontWeight: FontWeight.bold,
                            fontSize: 12)),
                    if (d.resolutionNotes != null) ...[
                      const SizedBox(height: 4),
                      Text(d.resolutionNotes!,
                          style: TextStyle(
                              color: Colors.green[700], fontSize: 12)),
                    ],
                  ],
                ),
              ),
            ],
            if (d.status == 'open' || d.status == 'under_review') ...[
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
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _resolve,
                    icon: const Icon(Icons.gavel),
                    label: const Text('Resolve Dispute'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding:
                          const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }

  (Color, String) _statusInfo(String s) {
    switch (s) {
      case 'open':
        return (Colors.red, 'Open');
      case 'under_review':
        return (Colors.orange, 'Under Review');
      case 'resolved':
        return (Colors.green, 'Resolved');
      case 'closed':
        return (Colors.grey, 'Closed');
      default:
        return (Colors.grey, s);
    }
  }
}
