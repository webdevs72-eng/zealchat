import '../../../core/utils/logger.dart';
import '../models/app_notification.dart';
import '../services/notification_service.dart';
import '../../orders/models/order.dart';

/// Helper class for creating notifications at various platform events
class NotificationHelper {
  final NotificationService _notificationService = NotificationService();

  NotificationHelper();

  // ═══════════════════════════════════════════════════════════════════════════
  // ORDER NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Notify merchant when a new order is placed
  Future<void> notifyOrderPlaced(Order order, String productName) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      await _notificationService.createNotification(
        userId: order.merchantId,
        type: NotificationType.orderUpdate,
        title: '🛒 New Order Received!',
        body: 'You have a new order for "$productName" ($orderRef). Total: ₦${order.totalAmount.toStringAsFixed(2)}',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'customer_id': order.userId,
          'amount': order.totalAmount,
          'status': 'paid',
          'notification_type': 'order_placed',
        },
      );
      appLogger.i('Sent order placed notification to merchant ${order.merchantId}');
    } catch (e) {
      appLogger.e('Failed to send order placed notification', error: e);
    }
  }

  /// Notify customer when payment is confirmed and held in escrow
  Future<void> notifyPaymentEscrowed(Order order, String productName) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.orderUpdate,
        title: '✅ Payment Confirmed',
        body: 'Your payment of ₦${order.totalAmount.toStringAsFixed(2)} for "$productName" is confirmed and held securely. '
              'The merchant will process your order soon. Order: $orderRef',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'merchant_id': order.merchantId,
          'amount': order.totalAmount,
          'status': 'paid',
          'escrow_status': 'held',
          'notification_type': 'payment_escrowed',
        },
      );
      appLogger.i('Sent payment escrowed notification to customer ${order.userId}');
    } catch (e) {
      appLogger.e('Failed to send payment escrowed notification', error: e);
    }
  }

  /// Notify customer when merchant accepts the order
  Future<void> notifyOrderAccepted(Order order, String productName) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.orderUpdate,
        title: '👍 Order Accepted',
        body: 'Great news! The merchant has accepted your order for "$productName" ($orderRef). '
              'They will begin preparing it soon.',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'merchant_id': order.merchantId,
          'status': 'accepted',
          'notification_type': 'order_accepted',
        },
      );
      appLogger.i('Sent order accepted notification to customer ${order.userId}');
    } catch (e) {
      appLogger.e('Failed to send order accepted notification', error: e);
    }
  }

  /// Notify customer when order is being prepared
  Future<void> notifyOrderPreparing(Order order, String productName) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.orderUpdate,
        title: '🔨 Order is Being Prepared',
        body: 'Your order for "$productName" ($orderRef) is now being prepared by the merchant.',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'merchant_id': order.merchantId,
          'status': 'preparing',
          'notification_type': 'order_preparing',
        },
      );
      appLogger.i('Sent order preparing notification to customer ${order.userId}');
    } catch (e) {
      appLogger.e('Failed to send order preparing notification', error: e);
    }
  }

  /// Notify customer when escrow is released to merchant (already handled in _markAsShipped)
  Future<void> notifyEscrowReleased(Order order, String productName) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      
      // Notify customer
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.orderUpdate,
        title: '✅ Order Completed',
        body: 'Your order for "$productName" ($orderRef) is complete. Payment has been released to the merchant. '
              'You can now leave a review!',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'merchant_id': order.merchantId,
          'status': 'completed',
          'escrow_status': 'released',
          'notification_type': 'escrow_released',
        },
      );
      
      appLogger.i('Sent escrow released notifications for order ${order.id}');
    } catch (e) {
      appLogger.e('Failed to send escrow released notification', error: e);
    }
  }

  /// Notify both parties when order is cancelled
  Future<void> notifyOrderCancelled({
    required Order order,
    required String productName,
    required String cancelledBy,
    required String reason,
  }) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      final isMerchantCancelled = cancelledBy == order.merchantId;
      
      // Notify customer
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.orderUpdate,
        title: '❌ Order Cancelled',
        body: isMerchantCancelled
            ? 'The merchant has cancelled your order for "$productName" ($orderRef). '
              'Reason: $reason. Your payment will be refunded.'
            : 'Your order for "$productName" ($orderRef) has been cancelled. '
              'Your payment of ₦${order.totalAmount.toStringAsFixed(2)} will be refunded.',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'cancelled_by': cancelledBy,
          'reason': reason,
          'status': 'cancelled',
          'notification_type': 'order_cancelled',
        },
      );
      
      // Notify merchant
      await _notificationService.createNotification(
        userId: order.merchantId,
        type: NotificationType.orderUpdate,
        title: '❌ Order Cancelled',
        body: isMerchantCancelled
            ? 'You cancelled order $orderRef for "$productName".'
            : 'Customer cancelled order $orderRef for "$productName". Reason: $reason',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'cancelled_by': cancelledBy,
          'reason': reason,
          'status': 'cancelled',
          'notification_type': 'order_cancelled',
        },
      );
      
      appLogger.i('Sent order cancelled notifications for order ${order.id}');
    } catch (e) {
      appLogger.e('Failed to send order cancelled notifications', error: e);
    }
  }

  /// Notify both parties when a dispute is opened
  Future<void> notifyDisputeOpened({
    required Order order,
    required String productName,
    required String openedBy,
    required String reason,
  }) async {
    try {
      final orderRef = 'ORD-${order.id.substring(0, 8).toUpperCase()}';
      final isCustomerDispute = openedBy == order.userId;
      
      // Notify customer
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.dispute,
        title: '⚠️ Dispute Opened',
        body: isCustomerDispute
            ? 'Your dispute for order $orderRef has been submitted. Our team will review it shortly.'
            : 'A dispute has been opened for your order $orderRef. Our support team will investigate.',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'opened_by': openedBy,
          'reason': reason,
          'status': 'disputed',
          'notification_type': 'dispute_opened',
        },
      );
      
      // Notify merchant
      await _notificationService.createNotification(
        userId: order.merchantId,
        type: NotificationType.dispute,
        title: '⚠️ Dispute Opened',
        body: isCustomerDispute
            ? 'Customer opened a dispute for order $orderRef. Reason: $reason. '
              'Our support team will contact you.'
            : 'You opened a dispute for order $orderRef.',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'product_name': productName,
          'opened_by': openedBy,
          'reason': reason,
          'status': 'disputed',
          'notification_type': 'dispute_opened',
        },
      );
      
      appLogger.i('Sent dispute opened notifications for order ${order.id}');
    } catch (e) {
      appLogger.e('Failed to send dispute opened notifications', error: e);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // REVIEW NOTIFICATIONS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Notify merchant when customer leaves a product review
  Future<void> notifyProductReviewReceived({
    required String merchantId,
    required String customerId,
    required String productName,
    required int rating,
    String? comment,
  }) async {
    try {
      final stars = '⭐' * rating;
      await _notificationService.createNotification(
        userId: merchantId,
        type: NotificationType.review,
        title: '⭐ New Product Review',
        body: 'A customer left a $rating-star review for "$productName". $stars'
              '${comment != null && comment.isNotEmpty ? '\n"$comment"' : ''}',
        relatedId: productName,
        metadata: {
          'product_name': productName,
          'customer_id': customerId,
          'rating': rating,
          'comment': comment,
          'notification_type': 'product_review',
        },
      );
      appLogger.i('Sent product review notification to merchant $merchantId');
    } catch (e) {
      appLogger.e('Failed to send product review notification', error: e);
    }
  }

  /// Notify merchant when customer leaves a store review
  Future<void> notifyStoreReviewReceived({
    required String merchantId,
    required String customerId,
    required String storeName,
    required int rating,
    String? comment,
  }) async {
    try {
      final stars = '⭐' * rating;
      await _notificationService.createNotification(
        userId: merchantId,
        type: NotificationType.review,
        title: '⭐ New Store Review',
        body: 'A customer rated your store $rating stars! $stars'
              '${comment != null && comment.isNotEmpty ? '\n"$comment"' : ''}',
        relatedId: merchantId,
        metadata: {
          'store_name': storeName,
          'customer_id': customerId,
          'rating': rating,
          'comment': comment,
          'notification_type': 'store_review',
        },
      );
      appLogger.i('Sent store review notification to merchant $merchantId');
    } catch (e) {
      appLogger.e('Failed to send store review notification', error: e);
    }
  }

  /// Notify customer when merchant responds to their review (future feature)
  Future<void> notifyReviewResponse({
    required String customerId,
    required String merchantName,
    required String productName,
    required String response,
  }) async {
    try {
      await _notificationService.createNotification(
        userId: customerId,
        type: NotificationType.review,
        title: '💬 Merchant Responded to Your Review',
        body: '$merchantName responded to your review of "$productName": "$response"',
        relatedId: productName,
        metadata: {
          'merchant_name': merchantName,
          'product_name': productName,
          'response': response,
          'notification_type': 'review_response',
        },
      );
      appLogger.i('Sent review response notification to customer $customerId');
    } catch (e) {
      appLogger.e('Failed to send review response notification', error: e);
    }
  }
}
