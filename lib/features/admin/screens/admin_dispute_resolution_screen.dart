import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';
import '../../../core/constants/app_theme.dart';

class AdminDisputeResolutionScreen extends ConsumerStatefulWidget {
  const AdminDisputeResolutionScreen({super.key});

  @override
  ConsumerState<AdminDisputeResolutionScreen> createState() =>
      _AdminDisputeResolutionScreenState();
}

class _AdminDisputeResolutionScreenState
    extends ConsumerState<AdminDisputeResolutionScreen> {
  String _statusFilter = 'open'; // open, resolved, all

  @override
  Widget build(BuildContext context) {
    final disputesAsync = ref.watch(
      adminDisputesProvider(_statusFilter == 'open' ? null : 'resolved'),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dispute Resolution'),
        backgroundColor: Colors.indigo[900],
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Filter Tabs
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: FilterChip(
                    label: const Text('Open'),
                    selected: _statusFilter == 'open',
                    onSelected: (_) =>
                        setState(() => _statusFilter = 'open'),
                    selectedColor: Colors.red[200],
                    backgroundColor: Colors.grey[200],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilterChip(
                    label: const Text('Resolved'),
                    selected: _statusFilter == 'resolved',
                    onSelected: (_) =>
                        setState(() => _statusFilter = 'resolved'),
                    selectedColor: Colors.green[200],
                    backgroundColor: Colors.grey[200],
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilterChip(
                    label: const Text('All'),
                    selected: _statusFilter == 'all',
                    onSelected: (_) =>
                        setState(() => _statusFilter = 'all'),
                    selectedColor: Colors.blue[200],
                    backgroundColor: Colors.grey[200],
                  ),
                ),
              ],
            ),
          ),
          // Disputes List
          Expanded(
            child: disputesAsync.when(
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
                          ref.invalidate(adminDisputesProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (disputes) {
                if (disputes.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle,
                            size: 48, color: Colors.green[300]),
                        const SizedBox(height: 16),
                        const Text('No disputes'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: disputes.length,
                  itemBuilder: (context, index) {
                    final dispute = disputes[index];
                    return _buildDisputeCard(dispute);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDisputeCard(AdminDispute dispute) {
    final isResolved = dispute.status == 'resolved';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        title: Text('Order #${dispute.orderId.substring(0, 8)}...'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              dispute.reason,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: isResolved
                    ? Colors.green[100]
                    : Colors.red[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                isResolved ? 'RESOLVED' : 'OPEN',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isResolved
                      ? Colors.green[900]
                      : Colors.red[900],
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
                _buildInfoSection('Dispute Details', [
                  _buildDetailRow('Opened By', dispute.openerName ?? 'Unknown'),
                  _buildDetailRow('Order Amount',
                      '₦${dispute.orderAmount?.toStringAsFixed(2) ?? 'N/A'}'),
                  _buildDetailRow(
                    'Created Date',
                    dispute.createdAt.toString().split(' ')[0],
                  ),
                ]),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                _buildInfoSection('Reason', [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey[100],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(dispute.reason),
                    ),
                  ),
                ]),
                if (isResolved) ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  _buildInfoSection('Resolution', [
                    _buildDetailRow('Decision', dispute.resolution ?? 'N/A'),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(dispute.resolutionNotes ?? 'N/A'),
                      ),
                    ),
                  ]),
                ] else ...[
                  const SizedBox(height: 16),
                  const Divider(),
                  const SizedBox(height: 16),
                  const Text(
                    'Resolve Dispute',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  _buildResolutionButton(
                    dispute.id,
                    'buyer_favor',
                    'Buyer Favor - Issue Refund',
                    Colors.green,
                  ),
                  const SizedBox(height: 8),
                  _buildResolutionButton(
                    dispute.id,
                    'seller_favor',
                    'Seller Favor - Close Dispute',
                    Colors.orange,
                  ),
                  const SizedBox(height: 8),
                  _buildResolutionButton(
                    dispute.id,
                    'partial_refund',
                    'Partial Refund - Split Resolution',
                    Colors.blue,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 8),
        ...children,
      ],
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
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

  Widget _buildResolutionButton(
    String disputeId,
    String resolution,
    String label,
    Color color,
  ) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: () => _showResolutionDialog(
          disputeId,
          resolution,
          label,
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: color,
        ),
        child: Text(label, style: const TextStyle(color: Colors.white)),
      ),
    );
  }

  void _showResolutionDialog(
    String disputeId,
    String resolution,
    String label,
  ) {
    final notesController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Resolve Dispute'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Decision: $label'),
            const SizedBox(height: 16),
            TextField(
              controller: notesController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Resolution notes...',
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
              await _resolveDispute(
                disputeId,
                resolution,
                notesController.text,
              );
              if (mounted) {
                Navigator.pop(ctx);
                ref.invalidate(adminDisputesProvider);
              }
            },
            child: const Text('Resolve'),
          ),
        ],
      ),
    );
  }

  Future<void> _resolveDispute(
    String disputeId,
    String resolution,
    String notes,
  ) async {
    try {
      await ref.read(resolveDisputeProvider({
        'disputeId': disputeId,
        'resolution': resolution,
        'resolutionNotes': notes,
      }).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Dispute resolved successfully'),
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
