import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/admin_models.dart';
import '../providers/admin_providers.dart';
import '../../../core/constants/app_theme.dart';

class AdminOrderManagementScreen extends ConsumerStatefulWidget {
  const AdminOrderManagementScreen({super.key});

  @override
  ConsumerState<AdminOrderManagementScreen> createState() =>
      _AdminOrderManagementScreenState();
}

class _AdminOrderManagementScreenState
    extends ConsumerState<AdminOrderManagementScreen> {
  String _statusFilter = 'pending'; // pending, confirmed, shipped, delivered, cancelled, all

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(
      adminOrdersProvider(
        _statusFilter == 'all' ? null : _statusFilter,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Management'),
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
                  _buildFilterChip('Confirmed', 'confirmed'),
                  _buildFilterChip('Shipped', 'shipped'),
                  _buildFilterChip('Delivered', 'delivered'),
                  _buildFilterChip('Cancelled', 'cancelled'),
                  _buildFilterChip('All', 'all'),
                ],
              ),
            ),
          ),
          // Orders List
          Expanded(
            child: ordersAsync.when(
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
                          ref.invalidate(adminOrdersProvider),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              data: (orders) {
                if (orders.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.shopping_bag,
                            size: 48, color: Colors.grey[300]),
                        const SizedBox(height: 16),
                        const Text('No orders'),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: orders.length,
                  itemBuilder: (context, index) {
                    final order = orders[index];
                    return _buildOrderCard(order);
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

  Widget _buildOrderCard(AdminOrder order) {
    final statusColor = _getStatusColor(order.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ExpansionTile(
        leading: Icon(Icons.shopping_bag, color: statusColor),
        title: Text('Order #${order.id.substring(0, 8)}...'),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '₦${order.totalAmount.toStringAsFixed(2)} • ${order.itemCount} items',
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  order.buyerName ?? 'Unknown Buyer',
                  style: TextStyle(fontSize: 11, color: Colors.grey[600]),
                ),
                const Text(' → ', style: TextStyle(fontSize: 11)),
                Expanded(
                  child: Text(
                    order.merchantName ?? 'Unknown Merchant',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[600],
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                order.status.toUpperCase(),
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
                _buildSectionTitle('Order Details'),
                _buildDetailRow('Order ID', order.id),
                _buildDetailRow('Buyer', order.buyerName ?? 'N/A'),
                _buildDetailRow('Merchant', order.merchantName ?? 'N/A'),
                _buildDetailRow('Items', order.itemCount.toString()),
                _buildDetailRow(
                    'Total Amount', '₦${order.totalAmount.toStringAsFixed(2)}'),
                _buildDetailRow('Status', order.status.toUpperCase()),
                if (order.trackingNumber != null)
                  _buildDetailRow('Tracking Number', order.trackingNumber!),
                _buildDetailRow(
                  'Created',
                  order.createdAt.toString().split(' ')[0],
                ),
                if (order.deliveredAt != null)
                  _buildDetailRow(
                    'Delivered',
                    order.deliveredAt.toString().split(' ')[0],
                  ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 16),
                _buildSectionTitle('Actions'),
                const SizedBox(height: 12),
                if (order.status != 'delivered' && order.status != 'cancelled') ...[
                  if (order.status == 'pending')
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () =>
                            _updateOrderStatus(order.id, 'confirmed'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                        ),
                        child: const Text('Confirm Order'),
                      ),
                    ),
                  if (order.status == 'confirmed')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () =>
                              _updateOrderStatus(order.id, 'shipped'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text('Mark as Shipped'),
                        ),
                      ),
                    ),
                  if (order.status == 'shipped')
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: () =>
                              _updateOrderStatus(order.id, 'delivered'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                          ),
                          child: const Text('Mark as Delivered'),
                        ),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () =>
                            _showRefundDialog(order),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                        ),
                        child: const Text('⟳ Process Refund'),
                      ),
                    ),
                  ),
                ],
                if (order.status != 'cancelled')
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: () =>
                            _updateOrderStatus(order.id, 'cancelled'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                        child: const Text('Cancel Order'),
                      ),
                    ),
                  ),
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
      case 'pending':
        return Colors.orange;
      case 'confirmed':
        return Colors.blue;
      case 'shipped':
        return Colors.purple;
      case 'delivered':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  void _showRefundDialog(AdminOrder order) {
    final refundAmountController =
        TextEditingController(text: order.totalAmount.toStringAsFixed(2));
    final reasonController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Process Refund'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Order: ${order.id.substring(0, 8)}...',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: refundAmountController,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Refund Amount',
                prefixText: '₦ ',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              maxLines: 2,
              decoration: InputDecoration(
                labelText: 'Reason',
                hintText: 'Why is this refund being processed?',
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
              try {
                final amount =
                    double.parse(refundAmountController.text);
                await _processRefund(
                  order.id,
                  amount,
                  reasonController.text,
                );
                if (mounted) {
                  Navigator.pop(ctx);
                  ref.invalidate(adminOrdersProvider);
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Invalid amount: $e')),
                );
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
            ),
            child: const Text('Process Refund'),
          ),
        ],
      ),
    );
  }

  Future<void> _updateOrderStatus(String orderId, String status) async {
    try {
      await ref.read(updateOrderStatusProvider({
        'orderId': orderId,
        'status': status,
      }).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Order status updated to $status'),
            backgroundColor: Colors.green,
          ),
        );
        ref.invalidate(adminOrdersProvider);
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

  Future<void> _processRefund(
    String orderId,
    double amount,
    String reason,
  ) async {
    try {
      await ref.read(processRefundProvider({
        'orderId': orderId,
        'amount': amount,
        'reason': reason,
      }).future);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Refund processed successfully'),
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
