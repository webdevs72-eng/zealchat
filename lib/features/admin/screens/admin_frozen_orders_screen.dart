import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../orders/models/order.dart';

/// Admin screen for managing frozen orders (delivery not confirmed within deadline)
class AdminFrozenOrdersScreen extends ConsumerStatefulWidget {
  const AdminFrozenOrdersScreen({super.key});

  @override
  ConsumerState<AdminFrozenOrdersScreen> createState() =>
      _AdminFrozenOrdersScreenState();
}

class _AdminFrozenOrdersScreenState
    extends ConsumerState<AdminFrozenOrdersScreen> {
  String _sortBy = 'newest'; // newest, oldest, amount

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Frozen Orders'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            onPressed: _showFilterOptions,
            tooltip: 'Filter & Sort',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => setState(() {}),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _getFrozenOrdersStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _buildError(snapshot.error.toString());
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final orders = snapshot.data?.docs ?? [];

          if (orders.isEmpty) {
            return _buildEmptyState();
          }

          // Sort orders
          final sortedOrders = _sortOrders(orders);

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: sortedOrders.length,
              itemBuilder: (context, index) {
                final orderDoc = sortedOrders[index];
                final order = Order.fromJson({
                  'id': orderDoc.id,
                  ...orderDoc.data() as Map<String, dynamic>,
                });

                return _buildFrozenOrderCard(order, orderDoc.id);
              },
            ),
          );
        },
      ),
    );
  }

  /// Get stream of frozen orders
  Stream<QuerySnapshot> _getFrozenOrdersStream() {
    Query query = FirebaseFirestore.instance
        .collection('orders')
        .where('status', isEqualTo: 'frozen');

    return query.snapshots();
  }

  /// Sort orders based on selected option
  List<QueryDocumentSnapshot> _sortOrders(List<QueryDocumentSnapshot> orders) {
    final sortedList = List<QueryDocumentSnapshot>.from(orders);

    switch (_sortBy) {
      case 'newest':
        sortedList.sort((a, b) {
          final aTime = (a.data() as Map)['frozen_at'] as Timestamp?;
          final bTime = (b.data() as Map)['frozen_at'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return bTime.compareTo(aTime);
        });
        break;
      case 'oldest':
        sortedList.sort((a, b) {
          final aTime = (a.data() as Map)['frozen_at'] as Timestamp?;
          final bTime = (b.data() as Map)['frozen_at'] as Timestamp?;
          if (aTime == null || bTime == null) return 0;
          return aTime.compareTo(bTime);
        });
        break;
      case 'amount':
        sortedList.sort((a, b) {
          final aAmount = (a.data() as Map)['total_amount'] as num? ?? 0;
          final bAmount = (b.data() as Map)['total_amount'] as num? ?? 0;
          return bAmount.compareTo(aAmount);
        });
        break;
    }

    return sortedList;
  }

  /// Build frozen order card
  Widget _buildFrozenOrderCard(Order order, String orderId) {
    final frozenAt = order.frozenAt;
    final daysFrozen = frozenAt != null
        ? DateTime.now().difference(frozenAt).inDays
        : 0;

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: () => _showOrderDetails(order, orderId),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header Row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Order #${orderId.substring(0, 8).toUpperCase()}',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '₦${order.totalAmount.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.orange[50],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.orange[300]!),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.ac_unit, size: 14, color: Colors.orange[700]),
                        const SizedBox(width: 4),
                        Text(
                          '${daysFrozen}d frozen',
                          style: TextStyle(
                            color: Colors.orange[900],
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              const Divider(height: 1),
              const SizedBox(height: 12),

              // Frozen reason
              if (order.frozenReason != null) ...[
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.grey[600]),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        order.frozenReason!,
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Customer & Merchant IDs
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Customer',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.userId.substring(0, 8),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Merchant',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          order.merchantId.substring(0, 8),
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Action Buttons
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _showOrderDetails(order, orderId),
                      icon: const Icon(Icons.visibility, size: 18),
                      label: const Text('View Details'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppTheme.primaryColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _showResolveDialog(order, orderId),
                      icon: const Icon(Icons.gavel, size: 18),
                      label: const Text('Resolve'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.primaryColor,
                        foregroundColor: Colors.white,
                      ),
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

  /// Show filter and sort options
  void _showFilterOptions() {
    showModalBottomSheet(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Filter & Sort',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),

              // Sort Options
              const Text(
                'Sort By',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Newest First'),
                    selected: _sortBy == 'newest',
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(() => _sortBy = 'newest');
                        setState(() => _sortBy = 'newest');
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Oldest First'),
                    selected: _sortBy == 'oldest',
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(() => _sortBy = 'oldest');
                        setState(() => _sortBy = 'oldest');
                      }
                    },
                  ),
                  ChoiceChip(
                    label: const Text('Highest Amount'),
                    selected: _sortBy == 'amount',
                    onSelected: (selected) {
                      if (selected) {
                        setModalState(() => _sortBy = 'amount');
                        setState(() => _sortBy = 'amount');
                      }
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Apply Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                  ),
                  child: const Text('Apply'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Show order details bottom sheet
  void _showOrderDetails(Order order, String orderId) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.7,
        maxChildSize: 0.95,
        minChildSize: 0.5,
        expand: false,
        builder: (context, scrollController) => Container(
          padding: const EdgeInsets.all(24),
          child: ListView(
            controller: scrollController,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${orderId.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const Divider(height: 24),

              _detailRow('Amount', '₦${order.totalAmount.toStringAsFixed(2)}'),
              _detailRow('Customer ID', order.userId),
              _detailRow('Merchant ID', order.merchantId),
              _detailRow('Product ID', order.productId),
              if (order.frozenAt != null)
                _detailRow(
                  'Frozen At',
                  DateFormat('MMM d, y · h:mm a').format(order.frozenAt!),
                ),
              if (order.frozenReason != null)
                _detailRow('Reason', order.frozenReason!),
              if (order.shippedAt != null)
                _detailRow(
                  'Shipped At',
                  DateFormat('MMM d, y · h:mm a').format(order.shippedAt!),
                ),
              if (order.deliveryTimeframe != null)
                _detailRow('Delivery Timeframe', order.deliveryTimeframe!),

              const SizedBox(height: 24),

              // Resolve Button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _showResolveDialog(order, orderId);
                  },
                  icon: const Icon(Icons.gavel),
                  label: const Text('Resolve Order'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  /// Show resolution dialog
  void _showResolveDialog(Order order, String orderId) {
    final notesController = TextEditingController();
    final partialAmountController = TextEditingController();
    String selectedResolution = 'complete';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Resolve Frozen Order'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Select resolution type:',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),

                // Resolution Type Radio Buttons
                RadioListTile<String>(
                  title: const Text('Complete Order'),
                  subtitle: const Text('Release payment to merchant'),
                  value: 'complete',
                  groupValue: selectedResolution,
                  onChanged: (value) {
                    setDialogState(() => selectedResolution = value!);
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Refund Customer'),
                  subtitle: const Text('Full refund to customer'),
                  value: 'refund',
                  groupValue: selectedResolution,
                  onChanged: (value) {
                    setDialogState(() => selectedResolution = value!);
                  },
                ),
                RadioListTile<String>(
                  title: const Text('Partial Refund'),
                  subtitle: const Text('Split payment between parties'),
                  value: 'partial_refund',
                  groupValue: selectedResolution,
                  onChanged: (value) {
                    setDialogState(() => selectedResolution = value!);
                  },
                ),

                // Partial refund amount input
                if (selectedResolution == 'partial_refund') ...[
                  const SizedBox(height: 16),
                  TextField(
                    controller: partialAmountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Customer Refund Amount',
                      border: const OutlineInputBorder(),
                      hintText: 'Max: ₦${order.totalAmount.toStringAsFixed(2)}',
                      prefixText: '₦',
                    ),
                  ),
                ],

                const SizedBox(height: 16),
                TextField(
                  controller: notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Admin Notes (Optional)',
                    border: OutlineInputBorder(),
                    hintText: 'Reason for resolution...',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => _resolveOrder(
                orderId,
                selectedResolution,
                notesController.text,
                partialAmountController.text.isEmpty
                    ? null
                    : double.tryParse(partialAmountController.text),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
              ),
              child: const Text('Resolve'),
            ),
          ],
        ),
      ),
    );
  }

  /// Resolve order via Cloud Function
  Future<void> _resolveOrder(
    String orderId,
    String resolution,
    String notes,
    double? partialAmount,
  ) async {
    // Close dialog
    if (mounted) Navigator.pop(context);

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
      final callable = functions.httpsCallable('resolveFrozenOrder');

      final result = await callable.call({
        'orderId': orderId,
        'resolution': resolution,
        if (notes.isNotEmpty) 'adminNotes': notes,
        if (partialAmount != null) 'partialRefundAmount': partialAmount,
      });

      appLogger.i('Frozen order resolved: ${result.data}');

      if (mounted) {
        // Close loading
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Order resolved: $resolution'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Refresh list
        setState(() {});
      }
    } on FirebaseFunctionsException catch (e) {
      appLogger.e('Failed to resolve frozen order', error: e);

      if (mounted) {
        // Close loading
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed: ${e.message ?? e.code}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Unexpected error resolving order', error: e);

      if (mounted) {
        // Close loading
        Navigator.pop(context);

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Build empty state
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.check_circle_outline, size: 80, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'No Frozen Orders',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'All deliveries have been confirmed!',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  /// Build error state
  Widget _buildError(String error) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('Failed to load frozen orders', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 8),
          Text(error, style: TextStyle(color: Colors.grey[500], fontSize: 12)),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => setState(() {}),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}
