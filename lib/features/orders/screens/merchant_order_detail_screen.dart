import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Order;
import 'package:intl/intl.dart';
import 'package:shimmer/shimmer.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'dart:async';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../products/providers/product_providers.dart';
import '../models/order.dart' as order_model;
import '../models/order.dart';
import '../providers/order_providers.dart';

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
  Timer? _countdownTimer;
  Duration? _timeRemaining;

  Order get order => widget.order;

  @override
  void initState() {
    super.initState();
    _startCountdownTimer();
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  void _startCountdownTimer() {
    if (order.status == order_model.OrderStatus.paid) {
      // Calculate time remaining (5 hours from created_at)
      final deadline = order.createdAt.add(const Duration(hours: 5));
      final now = DateTime.now();
      
      if (deadline.isAfter(now)) {
        setState(() {
          _timeRemaining = deadline.difference(now);
        });

        _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
          final now = DateTime.now();
          final remaining = deadline.difference(now);

          if (remaining.isNegative || remaining.inSeconds <= 0) {
            timer.cancel();
            setState(() {
              _timeRemaining = Duration.zero;
            });
          } else {
            setState(() {
              _timeRemaining = remaining;
            });
          }
        });
      } else {
        setState(() {
          _timeRemaining = Duration.zero;
        });
      }
    }
  }

  // ============================================================================
  // CLOUD FUNCTION CALLS
  // ============================================================================

  /// Accept order via Cloud Function
  Future<void> _acceptOrder() async {
    print('🟢 [MERCHANT] Accepting order ${order.id}');
    setState(() => _actionLoading = true);
    
    try {
      final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
      final callable = functions.httpsCallable('acceptOrder');
      
      print('☁️ [MERCHANT] Calling acceptOrder Cloud Function...');
      final result = await callable.call({'orderId': order.id});
      
      print('✅ [MERCHANT] Order accepted: ${result.data}');
      appLogger.i('Order accepted successfully: ${result.data}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Order accepted successfully'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Refresh order data
      ref.invalidate(orderByIdProvider(order.id));
    } on FirebaseFunctionsException catch (e) {
      print('❌ [MERCHANT] FirebaseFunctionsException: ${e.code} - ${e.message}');
      appLogger.e('Failed to accept order', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${e.message ?? 'Failed to accept order'}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('❌ [MERCHANT] Unexpected error: $e');
      appLogger.e('Unexpected error accepting order', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  /// Reject order via Cloud Function
  Future<void> _rejectOrder() async {
    // Show reason dialog
    final reasonController = TextEditingController();
    
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reject Order'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('Please provide a reason for rejecting this order:'),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'Rejection Reason',
                border: OutlineInputBorder(),
                hintText: 'e.g., Out of stock, Cannot fulfill',
              ),
              maxLines: 3,
              maxLength: 200,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (reasonController.text.trim().isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a reason')),
                );
                return;
              }
              Navigator.pop(context, reasonController.text.trim());
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Reject Order'),
          ),
        ],
      ),
    );

    if (reason == null || reason.isEmpty) return;

    print('🔴 [MERCHANT] Rejecting order ${order.id} with reason: $reason');
    setState(() => _actionLoading = true);
    
    try {
      final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
      final callable = functions.httpsCallable('rejectOrder');
      
      print('☁️ [MERCHANT] Calling rejectOrder Cloud Function...');
      final result = await callable.call({
        'orderId': order.id,
        'reason': reason,
      });
      
      print('✅ [MERCHANT] Order rejected: ${result.data}');
      appLogger.i('Order rejected successfully: ${result.data}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Order rejected and customer refunded'),
            backgroundColor: Colors.orange,
            duration: Duration(seconds: 3),
          ),
        );
      }

      // Refresh order data
      ref.invalidate(orderByIdProvider(order.id));
    } on FirebaseFunctionsException catch (e) {
      print('❌ [MERCHANT] FirebaseFunctionsException: ${e.code} - ${e.message}');
      appLogger.e('Failed to reject order', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${e.message ?? 'Failed to reject order'}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('❌ [MERCHANT] Unexpected error: $e');
      appLogger.e('Unexpected error rejecting order', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  /// Update to preparing status via Cloud Function
  Future<void> _updateToPreparing() async {
    print('🔶 [MERCHANT] Updating order ${order.id} to preparing');
    setState(() => _actionLoading = true);
    
    try {
      final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
      final callable = functions.httpsCallable('updateOrderStatus');
      
      print('☁️ [MERCHANT] Calling updateOrderStatus Cloud Function...');
      final result = await callable.call({
        'orderId': order.id,
        'status': 'preparing',
      });
      
      print('✅ [MERCHANT] Order updated to preparing: ${result.data}');
      appLogger.i('Order updated to preparing: ${result.data}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Order marked as preparing'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

      // Refresh order data
      ref.invalidate(orderByIdProvider(order.id));
    } on FirebaseFunctionsException catch (e) {
      print('❌ [MERCHANT] FirebaseFunctionsException: ${e.code} - ${e.message}');
      appLogger.e('Failed to update order status', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${e.message ?? 'Failed to update order'}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('❌ [MERCHANT] Unexpected error: $e');
      appLogger.e('Unexpected error updating order', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  /// Ship order with delivery timeframe via Cloud Function
  Future<void> _shipOrder() async {
    // Show delivery timeframe dialog
    String? selectedTimeframe;
    final trackingController = TextEditingController();

    final result = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Mark as Shipped'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Select delivery timeframe:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                decoration: const InputDecoration(
                  border: OutlineInputBorder(),
                  labelText: 'Delivery Timeframe',
                ),
                initialValue: selectedTimeframe,
                items: const [
                  DropdownMenuItem(value: '2-4 hours', child: Text('2-4 hours')),
                  DropdownMenuItem(value: '4-6 hours', child: Text('4-6 hours')),
                  DropdownMenuItem(value: '6-12 hours', child: Text('6-12 hours')),
                  DropdownMenuItem(value: '1-2 days', child: Text('1-2 days')),
                  DropdownMenuItem(value: '2-3 days', child: Text('2-3 days')),
                  DropdownMenuItem(value: '3-5 days', child: Text('3-5 days')),
                  DropdownMenuItem(value: '5-7 days', child: Text('5-7 days')),
                ],
                onChanged: (value) {
                  setDialogState(() => selectedTimeframe = value);
                },
              ),
              const SizedBox(height: 16),
              TextField(
                controller: trackingController,
                decoration: const InputDecoration(
                  labelText: 'Tracking Number (Optional)',
                  border: OutlineInputBorder(),
                  hintText: 'Enter tracking number',
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  border: Border.all(color: Colors.orange[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.orange[700]),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Keep proof of shipment documented',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (selectedTimeframe == null) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Please select a delivery timeframe')),
                  );
                  return;
                }
                Navigator.pop(context, {
                  'timeframe': selectedTimeframe!,
                  'tracking': trackingController.text.trim(),
                });
              },
              style: ElevatedButton.styleFrom(backgroundColor: AppTheme.primaryColor),
              child: const Text('Mark as Shipped'),
            ),
          ],
        ),
      ),
    );

    if (result == null) return;

    print('🚚 [MERCHANT] Shipping order ${order.id} with timeframe: ${result['timeframe']}');
    setState(() => _actionLoading = true);
    
    try {
      final functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
      final callable = functions.httpsCallable('updateOrderStatus');
      
      print('☁️ [MERCHANT] Calling updateOrderStatus Cloud Function...');
      final callResult = await callable.call({
        'orderId': order.id,
        'status': 'shipped',
        'deliveryTimeframe': result['timeframe'],
        if (result['tracking']?.isNotEmpty == true) 'trackingNumber': result['tracking'],
      });
      
      print('✅ [MERCHANT] Order marked as shipped: ${callResult.data}');
      appLogger.i('Order marked as shipped: ${callResult.data}');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Order shipped! ETA: ${result['timeframe']}'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

      // Refresh order data
      ref.invalidate(orderByIdProvider(order.id));
    } on FirebaseFunctionsException catch (e) {
      print('❌ [MERCHANT] FirebaseFunctionsException: ${e.code} - ${e.message}');
      appLogger.e('Failed to mark as shipped', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ ${e.message ?? 'Failed to ship order'}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      print('❌ [MERCHANT] Unexpected error: $e');
      appLogger.e('Unexpected error shipping order', error: e);
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error: $e'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _actionLoading = false);
    }
  }

  // ============================================================================
  // UI BUILD METHODS
  // ============================================================================

  @override
  Widget build(BuildContext context) {
    final productAsync = ref.watch(productByIdProvider(order.productId));

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Order Header
        _buildOrderHeader(),
        const SizedBox(height: 16),

        // Product Info
        productAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (e, _) => const Text('Failed to load product'),
          data: (product) => _buildProductCard(product),
        ),
        const SizedBox(height: 16),

        // Customer Info
        _buildCustomerInfo(),
        const SizedBox(height: 16),

        // Order Summary
        _buildOrderSummary(),
        const SizedBox(height: 16),

        // Delivery Timeframe (if shipped) - will be added when Order model is updated
        // if (order.deliveryTimeframe != null) ...[
        //   _buildDeliveryInfo(),
        //   const SizedBox(height: 16),
        // ],

        // Action Buttons
        _buildActionButtons(),
        const SizedBox(height: 16),

        // Order Timeline
        _buildTimeline(),
      ],
    );
  }

  Widget _buildOrderHeader() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${order.id.substring(0, 8)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              _buildStatusBadge(order.status),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Placed: ${DateFormat.yMMMd().add_jm().format(order.createdAt)}',
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(OrderStatus status) {
    Color color;
    String label;

    switch (status) {
      case OrderStatus.paid:
        color = Colors.blue;
        label = 'New Order';
        break;
      case OrderStatus.accepted:
        color = Colors.indigo;
        label = 'Accepted';
        break;
      case OrderStatus.preparing:
        color = Colors.orange;
        label = 'Preparing';
        break;
      case OrderStatus.shipped:
        color = Colors.purple;
        label = 'Shipped';
        break;
      case OrderStatus.completed:
        color = Colors.green;
        label = 'Completed';
        break;
      case OrderStatus.cancelled:
        color = Colors.red;
        label = 'Cancelled';
        break;
      default:
        color = Colors.grey;
        label = status.toJson().replaceAll('_', ' ');
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12,
        ),
      ),
    );
  }

  Widget _buildProductCard(dynamic product) {
    return GestureDetector(
      onTap: () {
        // Navigate to product details screen
        context.push('/product/${product.id}');
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withValues(alpha: 0.1),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Product',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.blue.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.info_outline, size: 14, color: Colors.blue),
                      const SizedBox(width: 4),
                      Text(
                        'View Details',
                        style: TextStyle(
                          color: Colors.blue[700],
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                if (product.images.isNotEmpty)
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      image: DecorationImage(
                        image: NetworkImage(product.images.first),
                        fit: BoxFit.cover,
                      ),
                    ),
                  ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        product.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 4),
                      Text('Quantity: ${order.quantity}'),
                      const SizedBox(height: 4),
                      Text(
                        NumberFormat.currency(symbol: '₦', decimalDigits: 2)
                            .format(order.unitPrice),
                        style: const TextStyle(
                          color: AppTheme.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Customer Info',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              // Customer Rating Badge
              _buildCustomerRatingBadge(),
            ],
          ),
          const SizedBox(height: 12),
          
          // Full customer details
          FutureBuilder<Map<String, dynamic>?>(
            future: _getCustomerDetails(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(
                  height: 60,
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (!snapshot.hasData || snapshot.data == null) {
                return Text('Customer ID: ${order.userId.substring(0, 8)}...');
              }

              final customer = snapshot.data!;
              final name = customer['full_name'] as String? ?? 
                           customer['display_name'] as String? ?? 
                           'Unknown';
              final email = customer['email'] as String?;
              final phone = customer['phone_number'] as String?;

              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.person, size: 16, color: Colors.blue),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (phone != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.phone, size: 16, color: Colors.green),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            phone,
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                        ),
                      ],
                    ),
                  ],
                  if (email != null) ...[
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        const Icon(Icons.email, size: 16, color: Colors.orange),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            email,
                            style: TextStyle(color: Colors.grey[700]),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.fingerprint, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'ID: ${order.userId.substring(0, 12)}...',
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
          
          // Shipping Address
          if (order.shippingAddressId != null) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            const Row(
              children: [
                Icon(Icons.location_on, size: 18, color: Colors.blue),
                SizedBox(width: 8),
                Text(
                  'Delivery Address',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 8),
            _buildShippingAddress(),
          ],
          
          if (order.customerNotes?.isNotEmpty == true) ...[
            const SizedBox(height: 12),
            const Divider(),
            const SizedBox(height: 8),
            const Text(
              'Customer Notes:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
            const SizedBox(height: 4),
            Text(
              order.customerNotes!,
              style: TextStyle(color: Colors.grey[700]),
            ),
          ],
        ],
      ),
    );
  }

  /// Build customer rating badge showing reliability score
  Widget _buildCustomerRatingBadge() {
    return FutureBuilder<Map<String, dynamic>>(
      future: _getCustomerStats(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox(width: 80, height: 28);
        }

        final stats = snapshot.data!;
        final rating = stats['customer_rating'] as int? ?? 100;
        final isProblematic = stats['is_problematic'] as bool? ?? false;

        Color badgeColor;
        IconData icon;
        String label;

        if (isProblematic) {
          badgeColor = Colors.red;
          icon = Icons.warning;
          label = 'Warning';
        } else if (rating >= 80) {
          badgeColor = Colors.green;
          icon = Icons.verified;
          label = 'Reliable';
        } else if (rating >= 60) {
          badgeColor = Colors.orange;
          icon = Icons.info;
          label = 'Fair';
        } else {
          badgeColor = Colors.orange;
          icon = Icons.priority_high;
          label = 'Monitor';
        }

        return Tooltip(
          message: 'Customer reliability: $rating/100',
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: badgeColor, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: badgeColor),
                const SizedBox(width: 4),
                Text(
                  label,
                  style: TextStyle(
                    color: badgeColor,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Fetch customer stats from Firestore
  Future<Map<String, dynamic>> _getCustomerStats() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(order.userId)
          .get();

      if (userDoc.exists) {
        final data = userDoc.data();
        return data?['order_stats'] as Map<String, dynamic>? ?? {};
      }
      return {};
    } catch (e) {
      appLogger.e('Failed to fetch customer stats', error: e);
      return {};
    }
  }

  /// Fetch full customer details (name, email, phone)
  Future<Map<String, dynamic>?> _getCustomerDetails() async {
    try {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(order.userId)
          .get();

      if (userDoc.exists) {
        return userDoc.data();
      }
      return null;
    } catch (e) {
      appLogger.e('Failed to fetch customer details', error: e);
      return null;
    }
  }

  /// Build shipping address widget (fetches from Firestore)
  Widget _buildShippingAddress() {
    return FutureBuilder<Map<String, dynamic>?>(
      future: _getShippingAddress(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 60,
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || snapshot.data == null) {
          return Text(
            'Address not available',
            style: TextStyle(color: Colors.grey[600]),
          );
        }

        final address = snapshot.data!;
        final street = address['street'] ?? '';
        final city = address['city'] ?? '';
        final state = address['state'] ?? '';
        final country = address['country'] ?? 'Nigeria';
        final phone = address['phone'] ?? '';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (street.isNotEmpty)
              Text(
                street,
                style: const TextStyle(fontSize: 14),
              ),
            const SizedBox(height: 2),
            Text(
              '$city, $state',
              style: TextStyle(fontSize: 14, color: Colors.grey[700]),
            ),
            if (country.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                country,
                style: TextStyle(fontSize: 14, color: Colors.grey[700]),
              ),
            ],
            if (phone.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.phone, size: 14, color: Colors.grey[600]),
                  const SizedBox(width: 6),
                  Text(
                    phone,
                    style: TextStyle(fontSize: 14, color: Colors.grey[700]),
                  ),
                ],
              ),
            ],
          ],
        );
      },
    );
  }

  /// Fetch shipping address from Firestore
  Future<Map<String, dynamic>?> _getShippingAddress() async {
    if (order.shippingAddressId == null) return null;

    try {
      final addressDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(order.userId)
          .collection('addresses')
          .doc(order.shippingAddressId)
          .get();

      if (addressDoc.exists) {
        return addressDoc.data();
      }
      return null;
    } catch (e) {
      appLogger.e('Failed to fetch shipping address', error: e);
      return null;
    }
  }

  Widget _buildOrderSummary() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          _summaryRow('Subtotal', order.unitPrice * order.quantity),
          const SizedBox(height: 8),
          _summaryRow('Delivery Fee', order.deliveryFee),
          if (order.discountAmount > 0) ...[
            const SizedBox(height: 8),
            _summaryRow('Discount', -order.discountAmount),
          ],
          const Divider(height: 24),
          _summaryRow('Total', order.totalAmount, isTotal: true),
          const SizedBox(height: 8),
          _summaryRow(
            'Your Earnings',
            order.totalAmount - order.deliveryFee,
            isEarnings: true,
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, double amount,
      {bool isTotal = false, bool isEarnings = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isTotal || isEarnings ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal || isEarnings ? 16 : 14,
            color: isEarnings ? Colors.green[700] : null,
          ),
        ),
        Text(
          NumberFormat.currency(symbol: '₦', decimalDigits: 2).format(amount),
          style: TextStyle(
            fontWeight: isTotal || isEarnings ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal || isEarnings ? 16 : 14,
            color: isEarnings
                ? Colors.green[700]
                : isTotal
                    ? AppTheme.primaryColor
                    : null,
          ),
        ),
      ],
    );
  }

  Widget _buildDeliveryInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.blue[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue[300]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.local_shipping, color: Colors.blue[700]),
              const SizedBox(width: 12),
              const Text(
                'Shipment Tracking',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Tracking Number: '),
              Expanded(
                child: Text(
                  order.trackingNumber!,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.copy, size: 18),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: order.trackingNumber!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Tracking number copied')),
                  );
                },
              ),
            ],
          ),
          if (order.shippedAt != null) ...[
            const SizedBox(height: 8),
            Text(
              'Shipped: ${DateFormat.yMMMd().add_jm().format(order.shippedAt!)}',
              style: TextStyle(fontSize: 13, color: Colors.grey[600]),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    if (_actionLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    // New order - show Accept/Reject
    if (order.status == OrderStatus.paid) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _rejectOrder,
                  icon: const Icon(Icons.close),
                  label: const Text('Reject'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.red,
                    side: const BorderSide(color: Colors.red),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _acceptOrder,
                  icon: const Icon(Icons.check_circle_outline),
                  label: const Text('Accept'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _timeRemaining != null && _timeRemaining!.inHours < 1 
                ? Colors.red[50] 
                : Colors.orange[50],
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _timeRemaining != null && _timeRemaining!.inHours < 1 
                  ? Colors.red[300]! 
                  : Colors.orange[300]!
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer,
                  color: _timeRemaining != null && _timeRemaining!.inHours < 1 
                    ? Colors.red[700] 
                    : Colors.orange[700],
                  size: 20
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _timeRemaining != null 
                          ? 'Time left to respond: ${_formatDuration(_timeRemaining!)}'
                          : 'Response deadline passed',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: _timeRemaining != null && _timeRemaining!.inHours < 1 
                            ? Colors.red[900] 
                            : Colors.orange[900],
                        ),
                      ),
                      if (_timeRemaining != null && _timeRemaining!.inMinutes < 30)
                        Text(
                          '⚠️ Urgent! Order will auto-reject soon',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.red[700],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    // Accepted - show Mark as Preparing
    if (order.status == OrderStatus.accepted) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _updateToPreparing,
          icon: const Icon(Icons.construction_outlined),
          label: const Text('Mark as Preparing'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      );
    }

    // Preparing - show Mark as Shipped
    if (order.status == OrderStatus.preparing) {
      return SizedBox(
        width: double.infinity,
        child: ElevatedButton.icon(
          onPressed: _shipOrder,
          icon: const Icon(Icons.local_shipping_outlined),
          label: const Text('Mark as Shipped'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
        ),
      );
    }

    // Shipped, Completed, Cancelled - no actions
    return const SizedBox.shrink();
  }

  Widget _buildTimeline() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Timeline',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 16),
          _timelineStep('Order Placed', order.createdAt, true),
          _timelineStep(
            'Payment Confirmed', 
            order.paidAt ?? order.createdAt, 
            order.status == OrderStatus.paid || 
            order.status == OrderStatus.accepted || 
            order.status == OrderStatus.preparing || 
            order.status == OrderStatus.shipped || 
            order.status == OrderStatus.delivered ||
            order.status == OrderStatus.completed
          ),
          _timelineStep('Accepted', order.acceptedAt, order.acceptedAt != null),
          _timelineStep(
              'Preparing', order.preparingAt, order.status == OrderStatus.preparing || order.status == OrderStatus.shipped || order.status == OrderStatus.completed),
          _timelineStep('Shipped', order.shippedAt, order.shippedAt != null),
          _timelineStep('Completed', order.completedAt, order.completedAt != null,
              isLast: true),
        ],
      ),
    );
  }

  Widget _timelineStep(String title, DateTime? date, bool isActive,
      {bool isLast = false}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: isActive ? AppTheme.primaryColor : Colors.grey[300],
                shape: BoxShape.circle,
              ),
              child: isActive
                  ? const Icon(Icons.check, color: Colors.white, size: 16)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2,
                height: 40,
                color: isActive ? AppTheme.primaryColor : Colors.grey[300],
              ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.black : Colors.grey,
                ),
              ),
              if (date != null)
                Text(
                  DateFormat.yMMMd().add_jm().format(date),
                  style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ],
    );
  }
}

  String _formatDuration(Duration duration) {
    if (duration.isNegative || duration.inSeconds <= 0) {
      return '0h 0m 0s';
    }

    final hours = duration.inHours;
    final minutes = duration.inMinutes.remainder(60);
    final seconds = duration.inSeconds.remainder(60);

    return '${hours}h ${minutes}m ${seconds}s';
  }
