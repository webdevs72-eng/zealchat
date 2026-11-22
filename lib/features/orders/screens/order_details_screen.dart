import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import 'package:go_router/go_router.dart';
import 'dart:async';
import '../../../../core/constants/app_theme.dart';
import '../../../../core/utils/logger.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../products/providers/product_providers.dart';
import '../../merchants/providers/merchant_providers.dart';
// Wallet providers removed - no longer needed
import '../../notifications/models/app_notification.dart';
import '../../notifications/providers/notification_providers.dart';
import '../models/order.dart';
import '../providers/order_providers.dart';
import '../../reviews/providers/review_providers.dart';

class OrderDetailsScreen extends ConsumerStatefulWidget {
  final String orderId;

  const OrderDetailsScreen({super.key, required this.orderId});

  @override
  ConsumerState<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends ConsumerState<OrderDetailsScreen> {
  late Timer _countdownTimer;

  @override
  void initState() {
    super.initState();
    // Setup countdown timer that refreshes every second for real-time updates
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() {}); // Trigger rebuild to update countdown
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final orderAsync = ref.watch(orderByIdProvider(widget.orderId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Details'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: orderAsync.when(
        loading: () => _buildLoadingState(),
        error: (error, stack) => _buildErrorState(context),
        data: (order) {
          return RefreshIndicator(
            onRefresh: () async {
              ref.invalidate(orderByIdProvider(widget.orderId));
            },
            child: order == null 
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.error_outline, size: 48, color: Colors.red),
                        const SizedBox(height: 16),
                        const Text('Order not found'),
                        const SizedBox(height: 16),
                        ElevatedButton(
                          onPressed: () {
                            ref.invalidate(orderByIdProvider(widget.orderId));
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                : _buildOrderDetails(context, ref, order),
          );
        },
      ),
    );
  }

  Widget _buildLoadingState() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Shimmer.fromColors(
          baseColor: Colors.grey[300]!,
          highlightColor: Colors.grey[100]!,
          child: Container(
            height: 200,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorState(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline,
              size: 64,
              color: Colors.grey[400],
            ),
            const SizedBox(height: 16),
            Text(
              'Failed to load order',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderDetails(BuildContext context, WidgetRef ref, Order order) {
    final productAsync = ref.watch(productByIdProvider(order.productId));
    final merchantAsync = ref.watch(merchantByIdProvider(order.merchantId));
    final paymentState = ref.watch(orderPaymentNotifierProvider);
    final isActionLoading = paymentState is AsyncLoading;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (order.status == OrderStatus.disputed ||
            order.status == OrderStatus.cancelled ||
            order.status == OrderStatus.refunded)
          ...[
            _buildStatusBanner(order),
            const SizedBox(height: 16),
          ],

        // Order Header
        _buildOrderHeader(order),
        const SizedBox(height: 24),

        // Product Info
        productAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, stack) => const Text('Failed to load product'),
          data: (product) {
            return _buildProductCard(product);
          },
        ),
        const SizedBox(height: 24),

        // Merchant Info
        merchantAsync.when(
          loading: () => const CircularProgressIndicator(),
          error: (error, stack) => const Text('Failed to load merchant'),
          data: (merchant) {
            return _buildMerchantCard(merchant);
          },
        ),
        const SizedBox(height: 24),

        // Order Summary
        _buildOrderSummary(order),
        const SizedBox(height: 24),

        // Tracking Info
        if (order.trackingNumber != null) ...[
          _buildTrackingInfoCard(context, order),
          const SizedBox(height: 24),
        ],

        // Customer Action Buttons
        _buildCustomerActionButtons(context, ref, order, isActionLoading),
        const SizedBox(height: 24),

        // Status Timeline
        if (order.status != OrderStatus.cancelled &&
            order.status != OrderStatus.refunded &&
            order.status != OrderStatus.disputed)
          _buildStatusTimeline(order),
      ],
    );
  }

  Widget _buildOrderHeader(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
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
            DateFormat.yMMMd().add_jm().format(order.createdAt),
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  Widget _buildProductCard(dynamic product) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Product',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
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
                    Text(
                      NumberFormat.currency(
                        symbol: '₦',
                        decimalDigits: 2,
                      ).format(product.price),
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
    );
  }

  Widget _buildMerchantCard(dynamic merchant) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Merchant',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              CircleAvatar(
                radius: 30,
                backgroundImage: merchant.businessLogoUrl != null
                    ? NetworkImage(merchant.businessLogoUrl!)
                    : null,
                child: merchant.businessLogoUrl == null
                    ? Icon(
                        Icons.store,
                        size: 30,
                        color: Colors.grey[400],
                      )
                    : null,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      merchant.businessName,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      merchant.businessAddress ?? 'No address',
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildOrderSummary(Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Summary',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          _buildSummaryRow('Subtotal', order.unitPrice * order.quantity),
          const SizedBox(height: 8),
          _buildSummaryRow('Delivery Fee', order.deliveryFee),
          if (order.discountAmount > 0) ...[
            const SizedBox(height: 8),
            _buildSummaryRow('Discount', -order.discountAmount),
          ],
          const Divider(height: 24),
          _buildSummaryRow('Total', order.totalAmount, isTotal: true),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, double amount, {bool isTotal = false}) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 16 : 14,
          ),
        ),
        Text(
          NumberFormat.currency(
            symbol: '₦',
            decimalDigits: 2,
          ).format(amount),
          style: TextStyle(
            fontWeight: isTotal ? FontWeight.bold : FontWeight.normal,
            fontSize: isTotal ? 16 : 14,
            color: isTotal ? AppTheme.primaryColor : null,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBanner(Order order) {
    if (order.status == OrderStatus.disputed) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.red[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.red[200]!),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, color: Colors.red[700]),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Order in dispute',
                style: TextStyle(
                  color: Colors.red[800],
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (order.status == OrderStatus.refunded) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.purple[50],
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.purple[200]!),
        ),
        child: Row(
          children: [
            Icon(Icons.undo, color: Colors.purple[700]),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Order Refunded',
                    style: TextStyle(
                      color: Colors.purple[800],
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (order.refundedAt != null)
                    Text(
                      'Refunded on ${DateFormat.yMMMd().add_jm().format(order.refundedAt!)}',
                      style: TextStyle(
                        color: Colors.purple[600],
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.cancel_outlined, color: Colors.red[700]),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Cancelled',
                  style: TextStyle(
                    color: Colors.red[800],
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cancelled by: ${order.cancellationReason ?? 'No reason provided'}',
                  style: TextStyle(
                    color: Colors.red[600],
                    fontSize: 12,
                  ),
                ),
                if (order.cancelledAt != null)
                  Text(
                    DateFormat.yMMMd().add_jm().format(order.cancelledAt!),
                    style: TextStyle(
                      color: Colors.red[500],
                      fontSize: 11,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTrackingInfoCard(BuildContext context, Order order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Shipment Tracking',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Icon(Icons.local_shipping_outlined, color: AppTheme.primaryColor),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Tracking Number',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      order.trackingNumber!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: order.trackingNumber!));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Tracking number copied to clipboard'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                icon: const Icon(Icons.copy, color: Colors.grey),
                tooltip: 'Copy tracking number',
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerActionButtons(
    BuildContext context,
    WidgetRef ref,
    Order order,
    bool isLoading,
  ) {
    // Calculate if order can still be cancelled
    final canBeCancelled = _canBeCancelled(order);
    final timeRemaining = _getTimeRemainingForCancellation(order);

    switch (order.status) {
      case OrderStatus.paymentPending:
        return SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: isLoading
                ? null
                : () => _handleCompletePayment(context, ref, order),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryColor,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            icon: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.payment),
            label: Text(
              isLoading ? 'Processing...' : 'Complete Payment',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );

      case OrderStatus.paid:
      case OrderStatus.accepted:
      case OrderStatus.preparing:
        return Column(
          children: [
            if (!canBeCancelled) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange[50],
                  border: Border.all(color: Colors.orange[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Cancel window closed',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.orange[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'This order can no longer be cancelled',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.orange[700],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (canBeCancelled && timeRemaining != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  border: Border.all(color: Colors.blue[300]!),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.blue[700]),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Can cancel until',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: Colors.blue[900],
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            timeRemaining,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.blue[700],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            SizedBox(
              width: double.infinity,
              child: TextButton.icon(
                onPressed: (!canBeCancelled || isLoading)
                    ? null
                    : () => _showCancelOrderDialog(context, ref, order),
                style: TextButton.styleFrom(
                  foregroundColor: canBeCancelled ? Colors.red : Colors.grey,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(
                      color: canBeCancelled ? Colors.red[200]! : Colors.grey[300]!,
                    ),
                  ),
                ),
                icon: const Icon(Icons.cancel_outlined),
                label: Text(
                  'Cancel Order',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: canBeCancelled ? Colors.red : Colors.grey,
                  ),
                ),
              ),
            ),
          ],
        );

      case OrderStatus.shipped:
        return Column(
          children: [
            // Confirm Received button — primary action
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: isLoading
                    ? null
                    : () => _handleConfirmReceived(context, ref, order),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.check_circle_outline),
                label: Text(
                  isLoading ? 'Confirming...' : 'Confirm Received',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            // Estimated delivery info
            if (order.estimatedDeliveryDate != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[200]!),
                ),
                child: Row(
                  children: [
                    Icon(Icons.schedule, color: Colors.blue[700], size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Expected by ${DateFormat.yMMMd().add_jm().format(order.estimatedDeliveryDate!)}',
                        style: TextStyle(color: Colors.blue[800], fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case OrderStatus.delivered:
        // Transitional state — escrow release in progress, will move to completed shortly
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.green[50],
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.green[200]!),
          ),
          child: Row(
            children: [
              const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Processing delivery confirmation...',
                  style: TextStyle(color: Colors.green[800], fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        );

      case OrderStatus.completed:
        final fortyEightHoursAgo = DateTime.now().subtract(const Duration(hours: 48));
        final canOpenDispute = order.completedAt != null &&
            order.completedAt!.isBefore(fortyEightHoursAgo);
        final user = ref.read(currentUserProvider);
        final reviewGuardAsync = user != null
            ? ref.watch(userReviewForOrderProvider((user.uid, order.id)))
            : const AsyncValue.data(null);
        final hasExistingReview = reviewGuardAsync.valueOrNull != null;
        
        // Check if user has already reviewed the store
        final storeReviewAsync = user != null
            ? ref.watch(userStoreReviewProvider((user.uid, order.merchantId)))
            : const AsyncValue.data(null);
        final hasStoreReview = storeReviewAsync.valueOrNull != null;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!hasExistingReview) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () {
                          context.push(
                            '/review/new?orderId=${Uri.encodeComponent(order.id)}&productId=${Uri.encodeComponent(order.productId)}&merchantId=${Uri.encodeComponent(order.merchantId)}',
                          );
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.rate_review_outlined),
                  label: const Text(
                    'Write a Review',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (!hasStoreReview) ...[
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => _showStoreReviewDialog(context, ref, order),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.store_mall_directory),
                  label: const Text(
                    'Rate Store',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (canOpenDispute)
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: isLoading
                      ? null
                      : () => _showOpenDisputeDialog(context, ref, order),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.orange,
                    side: const BorderSide(color: Colors.orange),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.report_problem_outlined),
                  label: const Text(
                    'Open Dispute',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  void _handleCompletePayment(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) async {
    // Wallet balance check removed - payment gateway handles this
    
    try {
      await ref
          .read(orderPaymentNotifierProvider.notifier)
          .retryExistingOrderPayment(order);
      if (context.mounted) {
        ref.invalidate(currentUserOrdersProvider);
        ref.invalidate(currentUserOrdersStreamProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment successful!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Payment failed: $e')),
        );
      }
    }
  }

  void _showCancelOrderDialog(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Cancel Order'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Are you sure you want to cancel this order? Please provide a reason.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: reasonController,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Reason for cancellation',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppTheme.primaryColor),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please provide a cancellation reason';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Go Back'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(dialogContext).pop();
                await _handleCancelOrder(context, ref, order, reasonController.text.trim());
                reasonController.dispose();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text('Confirm Cancel'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleCancelOrder(
    BuildContext context,
    WidgetRef ref,
    Order order,
    String reason,
  ) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    try {
      await ref.read(orderRepositoryProvider).cancelOrder(
            orderId: order.id,
            userId: user.uid,
            cancellationReason: reason,
          );
      
      // Send notifications
      try {
        final notificationHelper = ref.read(notificationHelperProvider);
        final productAsync = await ref.read(productByIdProvider(order.productId).future);
        final productName = productAsync.name;
        
        await notificationHelper.notifyOrderCancelled(
          order: order,
          productName: productName,
          cancelledBy: user.uid,
          reason: reason,
        );
      } catch (e) {
        appLogger.e('Failed to send cancel notification', error: e);
      }
      
      if (context.mounted) {
        ref.invalidate(currentUserOrdersProvider);
        ref.invalidate(currentUserOrdersStreamProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Order cancelled successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to cancel order: $e')),
        );
      }
    }
  }

  Future<void> _handleConfirmReceived(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) async {
    try {
      // Step 1: Mark as delivered
      await ref.read(orderRepositoryProvider).updateOrderStatus(
            order.id,
            OrderStatus.delivered,
          );
      
      // Step 2: Release escrow funds to merchant (removed - StroWallet handles this)
      // await ref.read(orderPaymentNotifierProvider.notifier).releaseEscrow(order);
      
      // Step 3: Mark as completed so customer can leave a review
      await ref.read(orderRepositoryProvider).updateOrderStatus(
            order.id,
            OrderStatus.completed,
          );

      // Step 4: Send notifications to both parties
      try {
        final notificationHelper = ref.read(notificationHelperProvider);
        final productAsync = await ref.read(productByIdProvider(order.productId).future);
        final productName = productAsync.name;
        
        // Notify customer - order complete
        await notificationHelper.notifyEscrowReleased(order, productName);
        
        // Notify merchant - payment received
        final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
        await ref.read(notificationRepositoryProvider).createNotification(
          userId: order.merchantId,
          type: NotificationType.wallet,
          title: '💰 Payment Received',
          body: 'Customer confirmed delivery of "$productName" ($orderRef). '
                '₦${order.totalAmount.toStringAsFixed(2)} has been credited to your merchant balance.',
          relatedId: order.id,
          metadata: {
            'order_id': order.id,
            'amount': order.totalAmount,
            'product_name': productName,
            'notification_type': 'payment_received',
          },
        );
      } catch (e) {
        appLogger.e('Failed to send delivery confirmation notifications', error: e);
      }
      
      // The stream provider auto-refreshes, but also invalidate the list providers
      if (context.mounted) {
        ref.invalidate(currentUserOrdersProvider);
        ref.invalidate(currentUserOrdersStreamProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Delivery confirmed! Payment released to merchant. You can now leave a review.'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to confirm delivery: $e')),
        );
      }
    }
  }

  void _showOpenDisputeDialog(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) {
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Open Dispute'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Please describe the issue with your order to open a dispute.',
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: reasonController,
                  maxLines: 5,
                  decoration: InputDecoration(
                    hintText: 'Describe the issue...',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey[300]!),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: const BorderSide(color: AppTheme.primaryColor),
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Please describe the issue';
                    }
                    return null;
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                Navigator.of(dialogContext).pop();
                await _handleOpenDispute(context, ref, order, reasonController.text.trim());
                reasonController.dispose();
              },
              style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
              child: const Text('Submit Dispute'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleOpenDispute(
    BuildContext context,
    WidgetRef ref,
    Order order,
    String reason,
  ) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    try {
      await ref.read(orderRepositoryProvider).openDispute(
            orderId: order.id,
            openedBy: user.uid,
            reason: reason,
          );
      
      // Send notifications
      try {
        final notificationHelper = ref.read(notificationHelperProvider);
        final productAsync = await ref.read(productByIdProvider(order.productId).future);
        final productName = productAsync.name;
        
        await notificationHelper.notifyDisputeOpened(
          order: order,
          productName: productName,
          openedBy: user.uid,
          reason: reason,
        );
      } catch (e) {
        appLogger.e('Failed to send dispute notification', error: e);
      }
      
      if (context.mounted) {
        ref.invalidate(currentUserOrdersProvider);
        ref.invalidate(currentUserOrdersStreamProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Dispute opened successfully'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open dispute: $e')),
        );
      }
    }
  }

  Widget _buildStatusTimeline(Order order) {
    final steps = _TimelineStep.allSteps(order);
    final currentStatusIndex = _getStatusIndex(order.status);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Order Status',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 16),
          Stepper(
            physics: const NeverScrollableScrollPhysics(),
            currentStep: currentStatusIndex.clamp(0, steps.length - 1),
            controlsBuilder: (context, controls) {
              return const SizedBox.shrink();
            },
            steps: steps.asMap().entries.map((entry) {
              final index = entry.key;
              final step = entry.value;
              final isCompleted = currentStatusIndex >= index;
              final isActive = currentStatusIndex == index;

              return Step(
                title: Text(
                  step.title,
                  style: TextStyle(
                    fontWeight: isCompleted || isActive ? FontWeight.bold : FontWeight.normal,
                    color: isCompleted
                        ? Colors.green
                        : isActive
                            ? AppTheme.primaryColor
                            : Colors.grey[600],
                  ),
                ),
                subtitle: step.timestamp != null
                    ? Text(
                        DateFormat.yMMMd().add_jm().format(step.timestamp!),
                        style: TextStyle(
                          color: Colors.grey[500],
                          fontSize: 12,
                        ),
                      )
                    : null,
                content: const SizedBox.shrink(),
                isActive: isCompleted || isActive,
                state: isCompleted
                    ? StepState.complete
                    : isActive
                        ? StepState.indexed
                        : StepState.disabled,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  int _getStatusIndex(OrderStatus status) {
    switch (status) {
      case OrderStatus.paymentPending:
        return 0;
      case OrderStatus.paymentFailed:
        return 0;
      case OrderStatus.paid:
        return 1;
      case OrderStatus.accepted:
        return 2;
      case OrderStatus.preparing:
        return 3;
      case OrderStatus.shipped:
        return 4;
      case OrderStatus.delivered:
        return 5;
      case OrderStatus.completed:
        return 6;
      default:
        return -1;
    }
  }

  Widget _buildStatusBadge(OrderStatus status) {
    Color color;
    String text;

    switch (status) {
      case OrderStatus.paymentPending:
        color = Colors.orange;
        text = 'Pending';
        break;
      case OrderStatus.paymentFailed:
        color = Colors.red;
        text = 'Failed';
        break;
      case OrderStatus.paid:
        color = Colors.blue;
        text = 'Paid';
        break;
      case OrderStatus.accepted:
        color = Colors.blue;
        text = 'Accepted';
        break;
      case OrderStatus.preparing:
        color = Colors.orange;
        text = 'Preparing';
        break;
      case OrderStatus.shipped:
        color = Colors.blue;
        text = 'Shipped';
        break;
      case OrderStatus.delivered:
        color = Colors.green;
        text = 'Delivered';
        break;
      case OrderStatus.completed:
        color = Colors.green;
        text = 'Completed';
        break;
      case OrderStatus.cancelled:
        color = Colors.red;
        text = 'Cancelled';
        break;
      case OrderStatus.refunded:
        color = Colors.purple;
        text = 'Refunded';
        break;
      case OrderStatus.disputed:
        color = Colors.red;
        text = 'Disputed';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  /// Check if order can still be cancelled
  /// Orders can be cancelled up to 2 hours after creation unless already shipped
  bool _canBeCancelled(Order order) {
    final now = DateTime.now();
    final createdAt = order.createdAt;
    final hoursSinceCreation = now.difference(createdAt).inHours;

    // Cannot cancel if already shipped or delivered
    if (order.status == OrderStatus.shipped ||
        order.status == OrderStatus.delivered ||
        order.status == OrderStatus.completed ||
        order.status == OrderStatus.cancelled ||
        order.status == OrderStatus.refunded) {
      return false;
    }

    // Can only cancel within 2 hours of creation
    return hoursSinceCreation < 2;
  }

  /// Get formatted time remaining before cancellation window closes
  String? _getTimeRemainingForCancellation(Order order) {
    if (!_canBeCancelled(order)) return null;

    final now = DateTime.now();
    final createdAt = order.createdAt;
    final cancellationDeadline = createdAt.add(const Duration(hours: 2));
    final timeRemaining = cancellationDeadline.difference(now);

    if (timeRemaining.isNegative) return null;

    final hours = timeRemaining.inHours;
    final minutes = timeRemaining.inMinutes % 60;

    if (hours > 0) {
      return '$hours h $minutes min remaining';
    } else {
      return '$minutes minutes remaining';
    }
  }

  void _showStoreReviewDialog(
    BuildContext context,
    WidgetRef ref,
    Order order,
  ) {
    double rating = 5.0;
    final reviewController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (statefulContext, setDialogState) {
            return AlertDialog(
              title: const Text('Rate This Store'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 8),
                    const Text(
                      'How would you rate this store?',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(5, (index) {
                        return IconButton(
                          icon: Icon(
                            index < rating.toInt() ? Icons.star : Icons.star_border,
                            color: Colors.amber,
                            size: 32,
                          ),
                          onPressed: () {
                            setDialogState(() {
                              rating = (index + 1).toDouble();
                            });
                          },
                        );
                      }),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Rating: ${rating.toStringAsFixed(0)} / 5',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Share your feedback (optional)',
                      style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                    ),
                    const SizedBox(height: 8),
                    TextFormField(
                      controller: reviewController,
                      maxLines: 3,
                      decoration: InputDecoration(
                        hintText: 'Tell us about your experience...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Colors.grey[300]!),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: const BorderSide(color: AppTheme.primaryColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    reviewController.dispose();
                    Navigator.of(dialogContext).pop();
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    Navigator.of(dialogContext).pop();
                    await _handleSubmitStoreReview(
                      context,
                      ref,
                      order,
                      rating.toInt(),
                      reviewController.text.trim(),
                    );
                    reviewController.dispose();
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                  ),
                  child: const Text('Submit'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _handleSubmitStoreReview(
    BuildContext context,
    WidgetRef ref,
    Order order,
    int rating,
    String review,
  ) async {
    final user = ref.read(currentUserProvider);
    if (user == null) return;

    try {
      await ref.read(storeReviewRepositoryProvider).submitStoreReview(
            merchantId: order.merchantId,
            userId: user.uid,
            rating: rating,
            review: review,
            orderId: order.id,
          );

      // Send notification to merchant
      try {
        final notificationHelper = ref.read(notificationHelperProvider);
        final merchantAsync = await ref.read(merchantByIdProvider(order.merchantId).future);
        
        await notificationHelper.notifyStoreReviewReceived(
          merchantId: order.merchantId,
          customerId: user.uid,
          storeName: merchantAsync.businessName,
          rating: rating,
          comment: review.isNotEmpty ? review : null,
        );
      } catch (e) {
        appLogger.e('Failed to send store review notification', error: e);
      }

      if (context.mounted) {
        ref.invalidate(userStoreReviewProvider);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Thank you for your review!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit review: $e')),
        );
      }
    }
  }
}

class _TimelineStep {
  final String title;
  final DateTime? timestamp;

  _TimelineStep({required this.title, required this.timestamp});

  static List<_TimelineStep> allSteps(Order order) {
    return [
      _TimelineStep(title: 'Order Placed',       timestamp: order.createdAt),
      _TimelineStep(title: 'Payment Confirmed',  timestamp: order.paidAt),
      _TimelineStep(title: 'Accepted',           timestamp: order.acceptedAt),
      _TimelineStep(title: 'Preparing',          timestamp: order.acceptedAt != null ? order.shippedAt ?? order.acceptedAt : null),
      _TimelineStep(title: 'Shipped',            timestamp: order.shippedAt),
      _TimelineStep(title: 'Delivered',          timestamp: order.deliveredAt),
      _TimelineStep(title: 'Completed',          timestamp: order.completedAt),
    ];
  }
}
