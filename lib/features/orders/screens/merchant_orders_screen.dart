import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/constants/app_theme.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../models/order.dart' as order_model;

/// Provider to stream merchant orders grouped by status
final merchantOrdersStreamProvider = StreamProvider.autoDispose<List<order_model.Order>>((ref) {
  final currentUser = ref.watch(currentUserProvider);
  
  if (currentUser == null) {
    return Stream.value([]);
  }

  // Get merchant ID for current user
  return FirebaseFirestore.instance
      .collection('merchants')
      .where('user_id', isEqualTo: currentUser.uid)
      .limit(1)
      .snapshots()
      .asyncMap((merchantSnapshot) async {
    if (merchantSnapshot.docs.isEmpty) {
      return <order_model.Order>[];
    }

    final merchantId = merchantSnapshot.docs.first.id;

    // Get all orders for this merchant
    final ordersSnapshot = await FirebaseFirestore.instance
        .collection('orders')
        .where('merchant_id', isEqualTo: merchantId)
        .orderBy('created_at', descending: true)
        .limit(100)
        .get();

    return ordersSnapshot.docs.map((doc) {
      return order_model.Order.fromJson({...doc.data(), 'id': doc.id});
    }).toList();
  });
});

class MerchantOrdersScreen extends ConsumerStatefulWidget {
  const MerchantOrdersScreen({super.key});

  @override
  ConsumerState<MerchantOrdersScreen> createState() => _MerchantOrdersScreenState();
}

class _MerchantOrdersScreenState extends ConsumerState<MerchantOrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 6, vsync: this);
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
        title: const Text('My Orders'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(text: 'New'),
            Tab(text: 'Accepted'),
            Tab(text: 'Preparing'),
            Tab(text: 'Shipped'),
            Tab(text: 'Completed'),
            Tab(text: 'Cancelled'),
          ],
        ),
      ),
      body: ordersAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (error, stack) => _buildError(error),
        data: (orders) {
          // Group orders by status (filter out nulls for safety)
          final newOrders = orders.where((o) => o.status == order_model.OrderStatus.paid).toList();
          final acceptedOrders = orders.where((o) => o.status == order_model.OrderStatus.accepted).toList();
          final preparingOrders = orders.where((o) => o.status == order_model.OrderStatus.preparing).toList();
          final shippedOrders = orders.where((o) => o.status == order_model.OrderStatus.shipped).toList();
          final completedOrders = orders.where((o) => o.status == order_model.OrderStatus.completed).toList();
          final cancelledOrders = orders.where((o) => o.status == order_model.OrderStatus.cancelled).toList();

          return TabBarView(
            controller: _tabController,
            children: [
              _buildOrderList(newOrders, 'No new orders'),
              _buildOrderList(acceptedOrders, 'No accepted orders'),
              _buildOrderList(preparingOrders, 'No orders being prepared'),
              _buildOrderList(shippedOrders, 'No shipped orders'),
              _buildOrderList(completedOrders, 'No completed orders'),
              _buildOrderList(cancelledOrders, 'No cancelled orders'),
            ],
          );
        },
      ),
    );
  }

  Widget _buildError(Object error) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error_outline, size: 64, color: Colors.grey[400]),
          const SizedBox(height: 16),
          Text(
            'Failed to load orders',
            style: TextStyle(color: Colors.grey[600]),
          ),
          const SizedBox(height: 8),
          Text(
            error.toString(),
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () => ref.invalidate(merchantOrdersStreamProvider),
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderList(List<order_model.Order> orders, String emptyMessage) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.inbox_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              emptyMessage,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () async {
        ref.invalidate(merchantOrdersStreamProvider);
        await Future.delayed(const Duration(milliseconds: 500));
      },
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: orders.length,
        itemBuilder: (context, index) {
          final order = orders[index];
          return _OrderCard(order: order);
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final order_model.Order order;

  const _OrderCard({required this.order});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: InkWell(
        onTap: () {
          context.push('/merchant/order/${order.id}');
        },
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
                  Text(
                    'Order #${order.id.substring(0, 8)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  _buildStatusBadge(order.status),
                ],
              ),
              const SizedBox(height: 12),

              // Order Details
              Row(
                children: [
                  const Icon(Icons.shopping_bag_outlined, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${order.quantity}x item(s)',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Amount
              Row(
                children: [
                  const Icon(Icons.payment_outlined, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    NumberFormat.currency(symbol: '₦', decimalDigits: 2)
                        .format(order.totalAmount),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    'Your earnings: ${NumberFormat.currency(symbol: '₦', decimalDigits: 2).format(order.totalAmount - order.deliveryFee)}',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.green[700],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Date
              Row(
                children: [
                  const Icon(Icons.access_time, size: 18, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat.yMMMd().add_jm().format(order.createdAt),
                    style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                  ),
                ],
              ),

              // Action hints based on status
              if (order.status == order_model.OrderStatus.paid) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.orange[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.orange[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.pending_actions, size: 16, color: Colors.orange[700]),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Waiting for your response',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (order.status == order_model.OrderStatus.accepted) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.blue[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.blue[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, size: 16, color: Colors.blue[700]),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Mark as preparing when ready',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (order.status == order_model.OrderStatus.preparing) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.purple[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.purple[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_shipping_outlined, size: 16, color: Colors.purple[700]),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Mark as shipped when sent',
                          style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              if (order.status == order_model.OrderStatus.shipped && order.trackingNumber != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.teal[50],
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.teal[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.local_shipping, size: 16, color: Colors.teal[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Tracking: ${order.trackingNumber}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatusBadge(order_model.OrderStatus status) {
    Color color;
    String label;
    IconData icon;

    switch (status) {
      case order_model.OrderStatus.paid:
        color = Colors.blue;
        label = 'New';
        icon = Icons.fiber_new;
        break;
      case order_model.OrderStatus.accepted:
        color = Colors.indigo;
        label = 'Accepted';
        icon = Icons.check_circle_outline;
        break;
      case order_model.OrderStatus.preparing:
        color = Colors.orange;
        label = 'Preparing';
        icon = Icons.construction_outlined;
        break;
      case order_model.OrderStatus.shipped:
        color = Colors.purple;
        label = 'Shipped';
        icon = Icons.local_shipping_outlined;
        break;
      case order_model.OrderStatus.completed:
        color = Colors.green;
        label = 'Completed';
        icon = Icons.check_circle;
        break;
      case order_model.OrderStatus.cancelled:
        color = Colors.red;
        label = 'Cancelled';
        icon = Icons.cancel_outlined;
        break;
      default:
        color = Colors.grey;
        label = status.toJson().replaceAll('_', ' ');
        icon = Icons.help_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}
