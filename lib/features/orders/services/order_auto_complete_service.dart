import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/logger.dart';
import '../../notifications/models/app_notification.dart';
import '../../notifications/services/notification_service.dart';
// Wallet service removed - no longer needed
import '../models/order.dart' as order_model;

/// Service to auto-complete orders and send delivery reminders
class OrderAutoCompleteService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final NotificationService _notificationService = NotificationService();
  // Wallet service removed

  OrderAutoCompleteService();

  /// Check and auto-complete overdue shipped orders
  /// Call this when app launches or when viewing orders
  Future<void> processOverdueOrders() async {
    appLogger.i('Checking for overdue orders to auto-complete');
    
    try {
      final now = DateTime.now();
      
      // Find all shipped orders where auto_complete_date has passed
      final querySnapshot = await _firestore
          .collection('orders')
          .where('status', isEqualTo: 'shipped')
          .where('auto_complete_date', isLessThan: Timestamp.fromDate(now))
          .limit(50) // Process in batches
          .get();

      appLogger.i('Found ${querySnapshot.docs.length} overdue orders');

      for (final doc in querySnapshot.docs) {
        try {
          final order = order_model.Order.fromJson({...doc.data(), 'id': doc.id});
          await _autoCompleteOrder(order);
        } catch (e) {
          appLogger.e('Failed to auto-complete order ${doc.id}', error: e);
          // Continue with next order
        }
      }
    } catch (e) {
      appLogger.e('Error processing overdue orders', error: e);
    }
  }

  /// Auto-complete a single order (mark as delivered + release escrow)
  Future<void> _autoCompleteOrder(order_model.Order order) async {
    appLogger.i('Auto-completing order: ${order.id}');
    
    final batch = _firestore.batch();
    
    try {
      // 1. Mark order as delivered and completed
      final orderRef = _firestore.collection('orders').doc(order.id);
      batch.update(orderRef, {
        'status': order_model.OrderStatus.completed.toJson(),
        'delivered_at': FieldValue.serverTimestamp(),
        'completed_at': FieldValue.serverTimestamp(),
        'auto_completed': true,
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Escrow release logic removed - StroWallet handles payments directly
      // TODO: Implement StroWallet merchant payout flow if needed
      appLogger.i('Order ${order.id} auto-completed - wallet escrow removed');
      
      // Commit batch
      await batch.commit();
      
      // 5. Send notification to customer
      await _notificationService.createNotification(
        userId: order.userId,
        type: NotificationType.orderUpdate,
        title: '✅ Order Auto-Completed',
        body: 'Your order has been automatically marked as delivered. '
              'Payment has been released to the merchant. You can now leave a review!',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'status': 'completed',
          'auto_completed': true,
        },
      );
      
      // 6. Send notification to merchant
      await _notificationService.createNotification(
        userId: order.merchantId,
        type: NotificationType.orderUpdate,
        title: '💰 Payment Released',
        body: 'Order ${order.id.substring(0, 8)} has been completed. Payment has been processed.',
        relatedId: order.id,
        metadata: {
          'order_id': order.id,
          'amount': order.totalAmount,
          'auto_completed': true,
        },
      );

      appLogger.i('Order ${order.id} auto-completed successfully');
    } catch (e) {
      appLogger.e('Failed to auto-complete order ${order.id}', error: e);
      rethrow;
    }
  }

  /// Send delivery reminder notifications for orders nearing estimated delivery
  Future<void> sendDeliveryReminders() async {
    appLogger.i('Checking for delivery reminders');
    
    try {
      final now = DateTime.now();
      final reminderWindow = now.add(const Duration(hours: 6)); // Remind 6 hours before
      
      // Find shipped orders where estimated_delivery_date is within 6 hours
      final querySnapshot = await _firestore
          .collection('orders')
          .where('status', isEqualTo: 'shipped')
          .where('estimated_delivery_date', isLessThan: Timestamp.fromDate(reminderWindow))
          .where('estimated_delivery_date', isGreaterThan: Timestamp.fromDate(now))
          .limit(20)
          .get();

      for (final doc in querySnapshot.docs) {
        try {
          final order = order_model.Order.fromJson({...doc.data(), 'id': doc.id});
          
          // Check if reminder already sent (check metadata)
          final metadata = doc.data()['metadata'] as Map<String, dynamic>?;
          if (metadata?['reminder_sent'] == true) continue;
          
          await _sendDeliveryReminder(order);
          
          // Mark reminder as sent
          await _firestore.collection('orders').doc(order.id).update({
            'metadata.reminder_sent': true,
          });
        } catch (e) {
          appLogger.e('Failed to send reminder for order ${doc.id}', error: e);
        }
      }
    } catch (e) {
      appLogger.e('Error sending delivery reminders', error: e);
    }
  }

  Future<void> _sendDeliveryReminder(order_model.Order order) async {
    if (order.estimatedDeliveryDate == null) return;
    
    final timeLeft = order.estimatedDeliveryDate!.difference(DateTime.now());
    String timeText;
    
    if (timeLeft.inHours < 1) {
      timeText = 'within the next hour';
    } else if (timeLeft.inHours < 6) {
      timeText = 'in about ${timeLeft.inHours} hours';
    } else {
      timeText = 'soon';
    }
    
    await _notificationService.createNotification(
      userId: order.userId,
      type: NotificationType.orderUpdate,
      title: '🚚 Order Arriving Soon!',
      body: 'Your order is expected to arrive $timeText. '
            'Please confirm delivery once you receive it.',
      relatedId: order.id,
      metadata: {
        'order_id': order.id,
        'status': 'shipped',
        'reminder_type': 'delivery_soon',
      },
    );
  }

  /// Send forgotten delivery confirmation reminders
  /// For orders that are past estimated delivery but not confirmed
  Future<void> sendForgottenConfirmationReminders() async {
    appLogger.i('Checking for forgotten confirmations');
    
    try {
      final now = DateTime.now();
      final reminderThreshold = now.subtract(const Duration(days: 1)); // 1 day after estimated delivery
      
      // Find shipped orders where estimated_delivery_date has passed by 1+ day
      final querySnapshot = await _firestore
          .collection('orders')
          .where('status', isEqualTo: 'shipped')
          .where('estimated_delivery_date', isLessThan: Timestamp.fromDate(reminderThreshold))
          .limit(20)
          .get();

      for (final doc in querySnapshot.docs) {
        try {
          final order = order_model.Order.fromJson({...doc.data(), 'id': doc.id});
          
          // Check if forgotten reminder already sent
          final metadata = doc.data()['metadata'] as Map<String, dynamic>?;
          if (metadata?['forgotten_reminder_sent'] == true) continue;
          
          await _sendForgottenReminder(order);
          
          // Mark reminder as sent
          await _firestore.collection('orders').doc(order.id).update({
            'metadata.forgotten_reminder_sent': true,
          });
        } catch (e) {
          appLogger.e('Failed to send forgotten reminder for order ${doc.id}', error: e);
        }
      }
    } catch (e) {
      appLogger.e('Error sending forgotten reminders', error: e);
    }
  }

  Future<void> _sendForgottenReminder(order_model.Order order) async {
    if (order.estimatedDeliveryDate == null) return;
    
    final daysPast = DateTime.now().difference(order.estimatedDeliveryDate!).inDays;
    
    await _notificationService.createNotification(
      userId: order.userId,
      type: NotificationType.orderUpdate,
      title: '📦 Did You Receive Your Order?',
      body: 'Your order was expected ${daysPast == 0 ? "today" : "$daysPast day(s) ago"}. '
            'If you\'ve received it, please confirm delivery. If not, contact the merchant.',
      relatedId: order.id,
      metadata: {
        'order_id': order.id,
        'status': 'shipped',
        'reminder_type': 'forgotten_confirmation',
      },
    );
  }

  /// Main entry point - call this periodically (app launch, background task, etc.)
  Future<void> processAll() async {
    appLogger.i('Processing order auto-complete and reminders');
    
    try {
      // Run all checks in parallel
      await Future.wait([
        processOverdueOrders(),
        sendDeliveryReminders(),
        sendForgottenConfirmationReminders(),
      ]);
      
      appLogger.i('Order processing completed');
    } catch (e) {
      appLogger.e('Error in order processing', error: e);
    }
  }
}
