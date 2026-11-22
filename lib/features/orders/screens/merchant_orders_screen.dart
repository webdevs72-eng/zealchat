import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../notifications/models/app_notification.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../products/providers/product_providers.dart';
import '../models/order.dart';
import '../providers/order_providers.dart';

final merchantOrdersStreamProvider = StreamProvider<List<Order>>((ref) {
  final user = ref.watch(currentUserProvider);
  if (user == null) return Stream.value([]);
  return ref.watch(orderRepositoryProvider).watchMerchantOrders(user.uid);
});

class MerchantOrdersScreen extends ConsumerStatefulWidget {
  const MerchantOrdersScreen({super.key});

  @override
  ConsumerState<MerchantOrdersScreen> createState() =>
      _MerchantOrdersScreenState();
}

class _MerchantOrdersScreenState extends ConsumerState<MerchantOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _tabs = [
    (label: 'All', status: null as OrderStatus?),
    (label: 'New', status: OrderStatus.paid as OrderStatus?),
    (label: 'Accepted', status: OrderStatus.accepted as OrderStatus?),
    (label: 'Preparing', status: OrderStatus.preparing as OrderStatus?),
    (label: 'Shipped', status: OrderStatus.shipped as OrderStatus?),
    (label: 'Completed', status: OrderStatus.completed as OrderStatus?),
    (label: 'Cancelled', status: OrderStatus.cancelled as OrderStatus?),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(merchantOrdersStreamProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Orders'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          indicatorColor: Colors.white,
          tabs: _tabs.map((t) {
            final count = ordersAsync.valueOrNull
                    ?.where((o) => t.status == null || o.status == t.status)
                    .length ??
                0;
            return Tab(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(t.label),
                  if (count > 0 && t.status != null) ...[
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text('$count',
                          style: const TextStyle(
                              fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ],
                ],
              ),
            );
          }).toList(),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: _tabs.map((t) => _OrdersList(status: t.status)).toList(),
      ),
    );
  }
}

class _OrdersList extends ConsumerWidget {
  final OrderStatus? status;
  const _OrdersList({required this.status});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(merchantOrdersStreamProvider);

    return ordersAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 12),
            Text('Failed to load orders',
                style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => ref.invalidate(merchantOrdersStreamProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Retry'),
            ),
          ],
        ),
      ),
      data: (allOrders) {
        final orders = status == null
            ? allOrders
            : allOrders.where((o) => o.status == status).toList();

        if (orders.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.shopping_bag_outlined,
                    size: 64, color: Colors.grey[300]),
                const SizedBox(height: 16),
                Text(
                  status == null ? 'No orders yet' : 'No orders here',
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
              ],
            ),
          );
        }

        return RefreshIndicator(
          onRefresh: () async =>
              ref.invalidate(merchantOrdersStreamProvider),
          child: ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, __) => const SizedBox(height: 12),
            itemBuilder: (context, index) =>
                _MerchantOrderCard(order: orders[index]),
          ),
        );
      },
    );
  }
}

class _MerchantOrderCard extends ConsumerStatefulWidget {
  final Order order;
  const _MerchantOrderCard({required this.order});

  @override
  ConsumerState<_MerchantOrderCard> createState() =>
      _MerchantOrderCardState();
}

class _MerchantOrderCardState extends ConsumerState<_MerchantOrderCard> {
  bool _loading = false;

  Future<void> _updateStatus(OrderStatus newStatus,
      {String? trackingNumber}) async {
    setState(() => _loading = true);
    try {
      if (newStatus == OrderStatus.shipped && trackingNumber != null) {
        await ref
            .read(orderRepositoryProvider)
            .setOrderTracking(widget.order.id, trackingNumber);
      } else {
        await ref
            .read(orderRepositoryProvider)
            .updateOrderStatus(widget.order.id, newStatus);
      }
      
      // Send status-specific notifications
      try {
        final notificationHelper = ref.read(notificationHelperProvider);
        final productAsync = await ref.read(productByIdProvider(widget.order.productId).future);
        final productName = productAsync.name;
        
        if (newStatus == OrderStatus.accepted) {
          await notificationHelper.notifyOrderAccepted(widget.order, productName);
        } else if (newStatus == OrderStatus.preparing) {
          await notificationHelper.notifyOrderPreparing(widget.order, productName);
        }
      } catch (e) {
        appLogger.e('Failed to send status notification', error: e);
      }
      
      // Release escrow funds to merchant when order is delivered
      if (newStatus == OrderStatus.delivered) {
        // Escrow release removed - StroWallet handles payments directly
        // await ref
        //     .read(orderPaymentNotifierProvider.notifier)
        //     .releaseEscrow(widget.order);
      }
      
      ref.invalidate(merchantOrdersStreamProvider);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _showShipDialog() {
    final trackingCtrl = TextEditingController();
    int estimatedDays = 3; // Default: 3 days
    
    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Mark as Shipped'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: trackingCtrl,
                decoration: const InputDecoration(
                  labelText: 'Tracking Number (optional)',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              const Align(
                alignment: Alignment.centerLeft,
                child: Text('Estimated Delivery Time:',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
              const SizedBox(height: 8),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('~2 hrs'), icon: Icon(Icons.electric_bolt, size: 14)),
                  ButtonSegment(value: 1, label: Text('1 Day'), icon: Icon(Icons.today, size: 14)),
                  ButtonSegment(value: 3, label: Text('2-3 Days'), icon: Icon(Icons.calendar_month, size: 14)),
                ],
                selected: {estimatedDays},
                onSelectionChanged: (values) =>
                    setState(() => estimatedDays = values.first),
                style: const ButtonStyle(
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                final tracking = trackingCtrl.text.trim().isEmpty ? null : trackingCtrl.text.trim();
                _markAsShipped(tracking, estimatedDays);
              },
              child: const Text('Confirm'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _markAsShipped(String? trackingNumber, int estimatedDays) async {
    setState(() => _loading = true);
    try {
      final now = DateTime.now();
      final estimatedDelivery = estimatedDays == 0 
          ? now.add(const Duration(hours: 2)) // Local delivery: 2 hours
          : now.add(Duration(days: estimatedDays));
      
      // Auto-complete date: 2 days after estimated delivery
      final autoCompleteDate = estimatedDelivery.add(const Duration(days: 2));
      
      await ref.read(orderRepositoryProvider).markAsShipped(
        widget.order.id,
        trackingNumber: trackingNumber,
        estimatedDeliveryDate: estimatedDelivery,
        autoCompleteDate: autoCompleteDate,
      );
      
      // Create notification for customer
      await ref.read(notificationRepositoryProvider).createNotification(
        userId: widget.order.userId,
        type: NotificationType.orderUpdate,
        title: '📦 Order Shipped!',
        body: 'Your order has been shipped${trackingNumber != null ? " (Tracking: $trackingNumber)" : ""}. '
              'Estimated delivery: ${_formatDeliveryTime(estimatedDays)}',
        relatedId: widget.order.id,
        metadata: {
          'order_id': widget.order.id,
          'status': 'shipped',
          'tracking_number': trackingNumber,
          'estimated_delivery': estimatedDelivery.toIso8601String(),
        },
      );
      
      ref.invalidate(merchantOrdersStreamProvider);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order marked as shipped and customer notified'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to mark as shipped: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
  
  String _formatDeliveryTime(int days) {
    if (days == 0) return 'within 2 hours';
    if (days == 1) return 'tomorrow';
    return 'in $days days';
  }


  void _showCancelDialog() {
    final ctrl = TextEditingController();
    final formKey = GlobalKey<FormState>();
    final user = ref.read(currentUserProvider);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Decline Order'),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: ctrl,
            maxLines: 3,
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
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Back')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              if (!formKey.currentState!.validate()) return;
              Navigator.pop(ctx);
              setState(() => _loading = true);
              try {
                await ref.read(orderRepositoryProvider).cancelOrder(
                      orderId: widget.order.id,
                      userId: user!.uid,
                      cancellationReason: ctrl.text.trim(),
                    );
                ref.invalidate(merchantOrdersStreamProvider);
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Failed: $e')));
                }
              } finally {
                if (mounted) setState(() => _loading = false);
              }
            },
            child: const Text('Decline'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final currencyFmt =
        NumberFormat.currency(symbol: '₦', decimalDigits: 2);

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey[200]!),
      ),
      child: InkWell(
        onTap: () => context.push('/merchant/order/${order.id}'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Order #${order.id.substring(0, 8).toUpperCase()}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15),
                    ),
                  ),
                  _statusBadge(order.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                DateFormat.yMMMd().add_jm().format(order.createdAt),
                style: TextStyle(color: Colors.grey[500], fontSize: 12),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('${order.quantity} item(s)',
                      style:
                          TextStyle(color: Colors.grey[600], fontSize: 13)),
                  Text(
                    currencyFmt.format(order.totalAmount),
                    style: const TextStyle(
                      color: AppTheme.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
              if (order.customerNotes != null &&
                  order.customerNotes!.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.grey[50],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.note_outlined,
                          size: 14, color: Colors.grey[500]),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          order.customerNotes!,
                          style: TextStyle(
                              color: Colors.grey[600], fontSize: 12),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (_canAct(order.status)) ...[
                const SizedBox(height: 12),
                const Divider(height: 1),
                const SizedBox(height: 12),
                if (_loading)
                  const Center(
                      child: SizedBox(
                          height: 24,
                          width: 24,
                          child: CircularProgressIndicator(strokeWidth: 2)))
                else
                  _buildActionButtons(order),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool _canAct(OrderStatus s) =>
      s == OrderStatus.paid ||
      s == OrderStatus.accepted ||
      s == OrderStatus.preparing ||
      s == OrderStatus.shipped;

  Widget _buildActionButtons(Order order) {
    switch (order.status) {
      case OrderStatus.paid:
        return Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: _showCancelDialog,
                style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red)),
                child: const Text('Decline'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: ElevatedButton(
                onPressed: () => _updateStatus(OrderStatus.accepted),
                style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryColor,
                    foregroundColor: Colors.white),
                child: const Text('Accept'),
              ),
            ),
          ],
        );
      case OrderStatus.accepted:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => _updateStatus(OrderStatus.preparing),
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white),
            child: const Text('Start Preparing'),
          ),
        );
      case OrderStatus.preparing:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _showShipDialog,
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue,
                foregroundColor: Colors.white),
            child: const Text('Mark as Shipped'),
          ),
        );
      case OrderStatus.shipped:
        // Merchant cannot mark as delivered - only customer can confirm delivery
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.blue.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.local_shipping, color: Colors.blue.shade700),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Awaiting customer confirmation of delivery',
                  style: TextStyle(
                    color: Colors.blue.shade900,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
        );
      default:
        return const SizedBox.shrink();
    }
  }

  Widget _statusBadge(OrderStatus s) {
    final (color, label) = _statusInfo(s);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: TextStyle(
              color: color, fontSize: 11, fontWeight: FontWeight.bold)),
    );
  }

  (Color, String) _statusInfo(OrderStatus s) {
    switch (s) {
      case OrderStatus.paymentPending:
        return (Colors.orange, 'Pending Payment');
      case OrderStatus.paid:
        return (Colors.blue, 'New Order');
      case OrderStatus.accepted:
        return (Colors.indigo, 'Accepted');
      case OrderStatus.preparing:
        return (Colors.orange, 'Preparing');
      case OrderStatus.shipped:
        return (Colors.blue, 'Shipped');
      case OrderStatus.delivered:
        return (Colors.teal, 'Delivered');
      case OrderStatus.completed:
        return (Colors.green, 'Completed');
      case OrderStatus.cancelled:
        return (Colors.red, 'Cancelled');
      case OrderStatus.refunded:
        return (Colors.purple, 'Refunded');
      case OrderStatus.disputed:
        return (Colors.red, 'Disputed');
      default:
        return (Colors.grey, s.toJson());
    }
  }
}
