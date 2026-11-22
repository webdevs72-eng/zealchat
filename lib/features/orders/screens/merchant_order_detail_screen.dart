import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../notifications/models/app_notification.dart';
import '../../notifications/providers/notification_providers.dart';
import '../../products/providers/product_providers.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/order.dart';
import '../providers/order_providers.dart';
import 'merchant_orders_screen.dart' hide merchantOrdersStreamProvider;

class MerchantOrderDetailScreen extends ConsumerWidget {
  final String orderId;

  const MerchantOrderDetailScreen({super.key, required this.orderId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orderAsync = ref.watch(orderByIdProvider(orderId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: orderAsync.when(
        loading: () => _buildLoading(),
        error: (e, _) => _buildError(context, ref, e),
        data: (order) {
          if (order == null) {
            return _buildError(context, ref, 'Order not found');
          }
          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(orderByIdProvider(orderId)),
            child: _MerchantOrderDetailBody(order: order),
          );
        },
      ),
    );
  }

  Widget _buildLoading() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Column(
            children: List.generate(
              3,
              (_) => Container(
                height: 120,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object e) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text('Failed to load order', style: TextStyle(color: Colors.grey[600])),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: () => ref.invalidate(orderByIdProvider(orderId)),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _MerchantOrderDetailBody extends ConsumerStatefulWidget {
  final Order order;
  const _MerchantOrderDetailBody({required this.order});

  @override
  ConsumerState<_MerchantOrderDetailBody> createState() =>
      _MerchantOrderDetailBodyState();
}

class _MerchantOrderDetailBodyState
    extends ConsumerState<_MerchantOrderDetailBody> {
  bool _actionLoading = false;

  Order get order => widget.order;

  // ── Action helpers ──────────────────────────────────────────────────────

  Future<void> _updateStatus(OrderStatus newStatus) async {
    setState(() => _actionLoading = true);
    try {
      await ref
          .read(orderRepositoryProvider)
          .updateOrderStatus(order.id, newStatus);

      // Status-specific notifications
      try {
        final helper = ref.read(notificationHelperProvider);
        final product = await ref.read(productByIdProvider(order.productId).future);
        if (newStatus == OrderStatus.accepted) {
          await helper.notifyOrderAccepted(order, product.name);
        } else if (newStatus == OrderStatus.preparing) {
          await helper.notifyOrderPreparing(order, product.name);
        }
      } catch (e) {
        appLogger.e('Failed to send status notification', error: e);
      }

      ref.invalidate(merchantOrdersStreamProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Order updated to ${newStatus.toJson().replaceAll('_', ' ')}'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  void _showShipDialog() {
    final trackingCtrl = TextEditingController();
    int estimatedDays = 3;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialog) => AlertDialog(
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
                  ButtonSegment(
                      value: 0,
                      label: Text('~2 hrs'),
                      icon: Icon(Icons.electric_bolt, size: 14)),
                  ButtonSegment(
                      value: 1,
                      label: Text('1 Day'),
                      icon: Icon(Icons.today, size: 14)),
                  ButtonSegment(
                      value: 3,
                      label: Text('2-3 Days'),
                      icon: Icon(Icons.calendar_month, size: 14)),
                ],
                selected: {estimatedDays},
                onSelectionChanged: (v) =>
                    setDialog(() => estimatedDays = v.first),
                style: const ButtonStyle(
                    visualDensity: VisualDensity.compact),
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
                final tracking = trackingCtrl.text.trim().isEmpty
                    ? null
                    : trackingCtrl.text.trim();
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
    setState(() => _actionLoading = true);
    try {
      final now = DateTime.now();
      final estimatedDelivery = estimatedDays == 0
          ? now.add(const Duration(hours: 2))
          : now.add(Duration(days: estimatedDays));
      final autoCompleteDate = estimatedDelivery.add(const Duration(days: 2));

      await ref.read(orderRepositoryProvider).markAsShipped(
            order.id,
            trackingNumber: trackingNumber,
            estimatedDeliveryDate: estimatedDelivery,
            autoCompleteDate: autoCompleteDate,
          );

      // Notify customer
      await ref.read(notificationRepositoryProvider).createNotification(
            userId: order.userId,
            type: NotificationType.orderUpdate,
            title: '📦 Order Shipped!',
            body:
                'Your order has been shipped${trackingNumber != null ? " (Tracking: $trackingNumber)" : ""}. '
                'Estimated delivery: ${_formatDeliveryTime(estimatedDays)}',
            relatedId: order.id,
            metadata: {
              'order_id': order.id,
              'status': 'shipped',
              'tracking_number': trackingNumber,
              'estimated_delivery': estimatedDelivery.toIso8601String(),
            },
          );

      ref.invalidate(merchantOrdersStreamProvider);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order shipped and customer notified'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  void _showDeclineDialog() {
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
              setState(() => _actionLoading = true);
              try {
                await ref.read(orderRepositoryProvider).cancelOrder(
                      orderId: order.id,
                      userId: user!.uid,
                      cancellationReason: ctrl.text.trim(),
                    );
                ref.invalidate(merchantOrdersStreamProvider);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Order declined')),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Failed: $e')));
                }
              } finally {
                if (mounted) setState(() => _actionLoading = false);
              }
            },
            child: const Text('Decline'),
          ),
        ],
      ),
    );
  }

  String _formatDeliveryTime(int days) {
    if (days == 0) return 'within 2 hours';
    if (days == 1) return 'tomorrow';
    return 'in $days days';
  }

  // ── Build ───────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final currencyFmt = NumberFormat.currency(symbol: '₦', decimalDigits: 2);
    final productAsync = ref.watch(productByIdProvider(order.productId));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // ── Order header ────────────────────────────────────────────────
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Order #${order.id.substring(0, 8).toUpperCase()}',
                    style: const TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  _statusBadge(order.status),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                DateFormat.yMMMd().add_jm().format(order.createdAt),
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Product ─────────────────────────────────────────────────────
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Product',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              productAsync.when(
                loading: () => const LinearProgressIndicator(),
                error: (_, __) =>
                    const Text('Failed to load product details'),
                data: (product) => Row(
                  children: [
                    if (product.images.isNotEmpty)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          product.images.first,
                          width: 72,
                          height: 72,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) =>
                              _productPlaceholder(),
                        ),
                      )
                    else
                      _productPlaceholder(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(product.name,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 4),
                          Text(
                            '${order.quantity} × ${currencyFmt.format(order.unitPrice)}',
                            style: TextStyle(
                                color: Colors.grey[600], fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Order summary ────────────────────────────────────────────────
        _card(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Order Summary',
                  style: TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              const SizedBox(height: 12),
              _summaryRow('Subtotal',
                  currencyFmt.format(order.unitPrice * order.quantity)),
              const SizedBox(height: 6),
              _summaryRow(
                  'Delivery Fee', currencyFmt.format(order.deliveryFee)),
              if (order.discountAmount > 0) ...[
                const SizedBox(height: 6),
                _summaryRow('Discount',
                    '-${currencyFmt.format(order.discountAmount)}',
                    valueColor: Colors.green),
              ],
              const Divider(height: 20),
              _summaryRow('Total', currencyFmt.format(order.totalAmount),
                  bold: true,
                  valueColor: AppTheme.primaryColor),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // ── Customer notes ───────────────────────────────────────────────
        if (order.customerNotes != null &&
            order.customerNotes!.isNotEmpty) ...[
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Customer Notes',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Text(order.customerNotes!,
                    style: TextStyle(
                        color: Colors.grey[700], fontSize: 14)),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Tracking info ────────────────────────────────────────────────
        if (order.trackingNumber != null) ...[
          _card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Shipment Tracking',
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    const Icon(Icons.local_shipping_outlined,
                        color: AppTheme.primaryColor),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Tracking Number',
                              style: TextStyle(
                                  fontSize: 12, color: Colors.grey)),
                          const SizedBox(height: 4),
                          Text(order.trackingNumber!,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16)),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        Clipboard.setData(
                            ClipboardData(text: order.trackingNumber!));
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                              content:
                                  Text('Tracking number copied'),
                              duration: Duration(seconds: 2)),
                        );
                      },
                      icon: const Icon(Icons.copy, color: Colors.grey),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Estimated delivery ───────────────────────────────────────────
        if (order.estimatedDeliveryDate != null) ...[
          _card(
            child: Row(
              children: [
                Icon(Icons.schedule, color: Colors.blue[700]),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Estimated Delivery',
                          style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13)),
                      const SizedBox(height: 2),
                      Text(
                        DateFormat.yMMMd().add_jm().format(
                            order.estimatedDeliveryDate!),
                        style: TextStyle(
                            color: Colors.blue[800], fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // ── Merchant action buttons ──────────────────────────────────────
        if (_canAct(order.status)) ...[
          _actionLoading
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: CircularProgressIndicator(),
                  ),
                )
              : _buildActionButtons(order),
          const SizedBox(height: 16),
        ],

        // ── Status timeline ──────────────────────────────────────────────
        if (order.status != OrderStatus.cancelled &&
            order.status != OrderStatus.refunded &&
            order.status != OrderStatus.disputed) ...[
          _buildTimeline(order),
        ],

        const SizedBox(height: 24),
      ],
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────────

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
              child: OutlinedButton.icon(
                onPressed: _showDeclineDialog,
                icon: const Icon(Icons.cancel_outlined),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.red,
                  side: const BorderSide(color: Colors.red),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                label: const Text('Decline',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton.icon(
                onPressed: () => _updateStatus(OrderStatus.accepted),
                icon: const Icon(Icons.check_circle_outline),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.primaryColor,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                label: const Text('Accept',
                    style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        );

      case OrderStatus.accepted:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: () => _updateStatus(OrderStatus.preparing),
            icon: const Icon(Icons.construction_outlined),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            label: const Text('Start Preparing',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        );

      case OrderStatus.preparing:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _showShipDialog,
            icon: const Icon(Icons.local_shipping_outlined),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
            label: const Text('Mark as Shipped',
                style: TextStyle(fontWeight: FontWeight.bold)),
          ),
        );

      case OrderStatus.shipped:
        return Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(12),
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
                      color: Colors.blue.shade900, fontSize: 14),
                ),
              ),
            ],
          ),
        );

      default:
        return const SizedBox.shrink();
    }
  }

  Widget _buildTimeline(Order order) {
    final steps = [
      _Step('Order Placed', order.createdAt, true),
      _Step('Payment Confirmed', order.paidAt,
          _idx(order.status) >= 1),
      _Step('Accepted', order.acceptedAt,
          _idx(order.status) >= 2),
      _Step('Preparing', null,
          _idx(order.status) >= 3),
      _Step('Shipped', order.shippedAt,
          _idx(order.status) >= 4),
      _Step('Delivered', order.deliveredAt,
          _idx(order.status) >= 5),
      _Step('Completed', order.completedAt,
          _idx(order.status) >= 6),
    ];

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Order Timeline',
              style:
                  TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          const SizedBox(height: 12),
          ...steps.asMap().entries.map((e) {
            final i = e.key;
            final step = e.value;
            final isLast = i == steps.length - 1;
            return IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 24,
                    child: Column(
                      children: [
                        Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: step.done
                                ? Colors.green
                                : Colors.grey[300],
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: step.done
                                  ? Colors.green
                                  : Colors.grey[400]!,
                              width: 2,
                            ),
                          ),
                          child: step.done
                              ? const Icon(Icons.check,
                                  size: 10,
                                  color: Colors.white)
                              : null,
                        ),
                        if (!isLast)
                          Expanded(
                            child: Container(
                              width: 2,
                              color: step.done
                                  ? Colors.green
                                  : Colors.grey[200],
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                          bottom: isLast ? 0 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            step.label,
                            style: TextStyle(
                              fontWeight: step.done
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              color: step.done
                                  ? Colors.black87
                                  : Colors.grey[500],
                              fontSize: 14,
                            ),
                          ),
                          if (step.time != null)
                            Text(
                              DateFormat.yMMMd()
                                  .add_jm()
                                  .format(step.time!),
                              style: TextStyle(
                                color: Colors.grey[500],
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  int _idx(OrderStatus s) {
    switch (s) {
      case OrderStatus.paid: return 1;
      case OrderStatus.accepted: return 2;
      case OrderStatus.preparing: return 3;
      case OrderStatus.shipped: return 4;
      case OrderStatus.delivered: return 5;
      case OrderStatus.completed: return 6;
      default: return 0;
    }
  }

  Widget _card({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: child,
      );

  Widget _summaryRow(String label, String value,
      {bool bold = false, Color? valueColor}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                fontSize: bold ? 16 : 14)),
        Text(value,
            style: TextStyle(
                fontWeight: bold ? FontWeight.bold : FontWeight.normal,
                fontSize: bold ? 16 : 14,
                color: valueColor)),
      ],
    );
  }

  Widget _statusBadge(OrderStatus s) {
    final (color, label) = _statusInfo(s);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(label,
          style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.bold)),
    );
  }

  (Color, String) _statusInfo(OrderStatus s) {
    switch (s) {
      case OrderStatus.paymentPending: return (Colors.orange, 'Pending Payment');
      case OrderStatus.paid:           return (Colors.blue, 'New Order');
      case OrderStatus.accepted:       return (Colors.indigo, 'Accepted');
      case OrderStatus.preparing:      return (Colors.orange, 'Preparing');
      case OrderStatus.shipped:        return (Colors.blue, 'Shipped');
      case OrderStatus.delivered:      return (Colors.teal, 'Delivered');
      case OrderStatus.completed:      return (Colors.green, 'Completed');
      case OrderStatus.cancelled:      return (Colors.red, 'Cancelled');
      case OrderStatus.refunded:       return (Colors.purple, 'Refunded');
      case OrderStatus.disputed:       return (Colors.red, 'Disputed');
      default:                         return (Colors.grey, s.toJson());
    }
  }

  Widget _productPlaceholder() => Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.shopping_bag,
            color: AppTheme.primaryColor.withValues(alpha: 0.5)),
      );
}

class _Step {
  final String label;
  final DateTime? time;
  final bool done;
  _Step(this.label, this.time, this.done);
}
