import * as functions from 'firebase-functions/v2';
import * as admin from 'firebase-admin';
import { OrderStatus } from './types';

const db = admin.firestore();

/**
 * Scheduled function that runs every 1 minute to process order timeouts
 * Handles:
 * 1. Merchant response timeout (5h deadline)
 * 2. Merchant response countdown alerts (2h, 1h, 30m, 5m left)
 * 3. Delivery confirmation timeout (expected delivery + 24h grace period)
 * 4. Delivery reminders (every 6h after expected delivery)
 */
export const processOrderTimeouts = functions.scheduler.onSchedule(
  {
    schedule: 'every 1 minutes',
    timeZone: 'UTC',
    region: 'europe-west1',
  },
  async (event) => {
    const now = admin.firestore.Timestamp.now();
    console.log(`⏰ [TIMEOUT PROCESSOR] Running at ${now.toDate().toISOString()}`);

    try {
      await Promise.all([
        processMerchantResponseTimeouts(now),
        processMerchantResponseAlerts(now),
        processDeliveryConfirmationTimeouts(now),
        processDeliveryReminders(now),
      ]);

      console.log('✅ [TIMEOUT PROCESSOR] Completed successfully');
    } catch (error) {
      console.error('❌ [TIMEOUT PROCESSOR] Error:', error);
      throw error;
    }
  }
);

/**
 * Auto-reject orders where merchant hasn't responded within 5 hours
 */
async function processMerchantResponseTimeouts(now: admin.firestore.Timestamp) {
  console.log('🔍 [MERCHANT TIMEOUT] Checking for unresponsive merchants...');

  // Find orders that are still 'paid' and past the 5-hour deadline
  const expiredOrders = await db
    .collection('orders')
    .where('status', '==', 'paid')
    .where('merchant_response_deadline', '<=', now)
    .get();

  if (expiredOrders.empty) {
    console.log('✅ [MERCHANT TIMEOUT] No expired orders found');
    return;
  }

  console.log(`⚠️ [MERCHANT TIMEOUT] Found ${expiredOrders.size} expired order(s)`);

  const batch = db.batch();
  const notifications: Promise<void>[] = [];

  for (const orderDoc of expiredOrders.docs) {
    const order = orderDoc.data();
    const orderId = orderDoc.id;

    console.log(`🔄 [MERCHANT TIMEOUT] Auto-rejecting order ${orderId}`);

    // Update order to cancelled
    batch.update(orderDoc.ref, {
      status: OrderStatus.CANCELLED,
      cancelled_at: now,
      cancellation_reason: 'Merchant failed to respond within 5 hours',
      responded_at: now,
      response_time: 18000, // 5 hours in seconds (penalty)
      updated_at: now,
    });

    // Refund escrow to customer
    const customerWalletRef = db.collection('wallet_balances').doc(order.user_id);
    batch.set(
      customerWalletRef,
      {
        balance: admin.firestore.FieldValue.increment(order.total_amount),
        updated_at: now,
      },
      { merge: true }
    );

    // Create refund transaction
    const refundTxRef = db.collection('wallet_transactions').doc();
    batch.set(refundTxRef, {
      user_id: order.user_id,
      type: 'order_refund',
      amount: order.total_amount,
      description: `Refund for auto-cancelled order (unresponsive merchant)`,
      reference: orderId,
      metadata: {
        order_id: orderId,
        merchant_id: order.merchant_id,
        reason: 'merchant_timeout',
      },
      created_at: now,
    });

    // Update merchant stats (penalty)
    const merchantRef = db.collection('merchants').doc(order.merchant_id);
    batch.update(merchantRef, {
      'stats.auto_rejections': admin.firestore.FieldValue.increment(1),
      'stats.orders_rejected': admin.firestore.FieldValue.increment(1),
      'stats.responsiveness_score': admin.firestore.FieldValue.increment(-10), // Penalty
      'stats.stats_updated_at': now,
    });

    // Send FCM notifications
    notifications.push(sendAutoRejectionNotifications(order, orderId));
  }

  await batch.commit();
  await Promise.all(notifications);

  console.log(`✅ [MERCHANT TIMEOUT] Auto-rejected ${expiredOrders.size} order(s)`);
}

/**
 * Send countdown alerts to merchants (2h, 1h, 30m, 5m before deadline)
 */
async function processMerchantResponseAlerts(now: admin.firestore.Timestamp) {
  console.log('🔍 [MERCHANT ALERT] Checking for upcoming deadlines...');

  const alertIntervals = [
    { minutes: 120, label: '2 hours' },
    { minutes: 60, label: '1 hour' },
    { minutes: 30, label: '30 minutes' },
    { minutes: 5, label: '5 minutes' },
  ];

  for (const interval of alertIntervals) {
    const targetTime = new Date(now.toMillis() + interval.minutes * 60 * 1000);
    const windowStart = new Date(targetTime.getTime() - 30000); // 30s before
    const windowEnd = new Date(targetTime.getTime() + 90000); // 90s after (covers 2 min window)

    const ordersNeedingAlert = await db
      .collection('orders')
      .where('status', '==', 'paid')
      .where('merchant_response_deadline', '>=', admin.firestore.Timestamp.fromDate(windowStart))
      .where('merchant_response_deadline', '<=', admin.firestore.Timestamp.fromDate(windowEnd))
      .get();

    if (!ordersNeedingAlert.empty) {
      console.log(`⏰ [MERCHANT ALERT] Sending ${interval.label} alert to ${ordersNeedingAlert.size} merchant(s)`);

      for (const orderDoc of ordersNeedingAlert.docs) {
        const order = orderDoc.data();
        
        // Check if alert already sent for this interval
        const alertKey = `alert_${interval.minutes}m_sent`;
        if (order[alertKey]) {
          continue; // Skip if already sent
        }

        await sendMerchantCountdownAlert(order, orderDoc.id, interval.label);

        // Mark alert as sent
        await orderDoc.ref.update({ [alertKey]: true });
      }
    }
  }

  console.log('✅ [MERCHANT ALERT] Completed alert checks');
}

/**
 * Freeze orders that are past delivery confirmation deadline (expected + 24h)
 */
async function processDeliveryConfirmationTimeouts(now: admin.firestore.Timestamp) {
  console.log('🔍 [DELIVERY TIMEOUT] Checking for unconfirmed deliveries...');

  // Find shipped orders past the confirmation deadline
  const expiredDeliveries = await db
    .collection('orders')
    .where('status', '==', 'shipped')
    .where('delivery_confirmation_deadline', '<=', now)
    .get();

  if (expiredDeliveries.empty) {
    console.log('✅ [DELIVERY TIMEOUT] No expired deliveries found');
    return;
  }

  console.log(`⚠️ [DELIVERY TIMEOUT] Found ${expiredDeliveries.size} unconfirmed delivery(ies)`);

  const batch = db.batch();
  const notifications: Promise<void>[] = [];

  for (const orderDoc of expiredDeliveries.docs) {
    const order = orderDoc.data();
    const orderId = orderDoc.id;

    console.log(`❄️ [DELIVERY TIMEOUT] Freezing order ${orderId}`);

    // Update order to frozen
    batch.update(orderDoc.ref, {
      status: 'frozen',
      frozen_at: now,
      frozen_reason: 'Customer did not confirm delivery within deadline',
      updated_at: now,
    });

    // Send FCM to admin topic only
    notifications.push(sendFrozenOrderAdminAlert(order, orderId));
  }

  await batch.commit();
  await Promise.all(notifications);

  console.log(`✅ [DELIVERY TIMEOUT] Frozen ${expiredDeliveries.size} order(s)`);
}

/**
 * Send delivery reminders to customers every 6 hours after expected delivery
 */
async function processDeliveryReminders(now: admin.firestore.Timestamp) {
  console.log('🔍 [DELIVERY REMINDER] Checking for pending confirmations...');

  // Find shipped orders past expected delivery but not frozen yet
  const ordersNeedingReminder = await db
    .collection('orders')
    .where('status', '==', 'shipped')
    .where('expected_delivery_max', '<=', now)
    .get();

  if (ordersNeedingReminder.empty) {
    console.log('✅ [DELIVERY REMINDER] No reminders needed');
    return;
  }

  for (const orderDoc of ordersNeedingReminder.docs) {
    const order = orderDoc.data();
    const orderId = orderDoc.id;
    const remindersSent = order.confirmation_reminders_sent || 0;

    // Calculate hours since expected delivery
    const hoursSinceExpected = Math.floor(
      (now.toMillis() - order.expected_delivery_max.toMillis()) / (1000 * 60 * 60)
    );

    // Send reminder every 6 hours
    const shouldSendReminder = hoursSinceExpected > 0 && hoursSinceExpected % 6 === 0;
    const alreadySentThisInterval = remindersSent >= Math.floor(hoursSinceExpected / 6);

    if (shouldSendReminder && !alreadySentThisInterval) {
      console.log(`📬 [DELIVERY REMINDER] Sending reminder for order ${orderId} (${remindersSent + 1})`);

      await sendDeliveryReminder(order, orderId, remindersSent + 1);

      // Increment reminder count
      await orderDoc.ref.update({
        confirmation_reminders_sent: admin.firestore.FieldValue.increment(1),
      });
    }
  }

  console.log('✅ [DELIVERY REMINDER] Completed reminder checks');
}

// ============================================================================
// FCM NOTIFICATION HELPERS
// ============================================================================

async function sendAutoRejectionNotifications(order: any, orderId: string) {
  try {
    // Get tokens
    const [customerDoc, merchantDoc] = await Promise.all([
      db.collection('users').doc(order.user_id).get(),
      db.collection('users').doc(order.merchant_id).get(),
    ]);

    const customerToken = customerDoc.data()?.fcm_token;
    const merchantToken = merchantDoc.data()?.fcm_token;

    const orderRef = `ORD-${orderId.substring(0, 8).toUpperCase()}`;
    const promises: Promise<any>[] = [];

    // Notify customer - Full refund
    if (customerToken) {
      promises.push(
        admin.messaging().send({
          token: customerToken,
          notification: {
            title: '🔄 Order Cancelled',
            body: `Order ${orderRef} was cancelled due to merchant being unresponsive. Full refund issued.`,
          },
          data: {
            type: 'order_cancelled',
            order_id: orderId,
            reason: 'merchant_timeout',
          },
        })
      );
    }

    // Notify merchant - Warning about penalty
    if (merchantToken) {
      promises.push(
        admin.messaging().send({
          token: merchantToken,
          notification: {
            title: '⚠️ Order Auto-Cancelled',
            body: `Order ${orderRef} was auto-cancelled due to no response within 5 hours. Your responsiveness score has been reduced.`,
          },
          data: {
            type: 'order_auto_rejected',
            order_id: orderId,
            penalty: 'responsiveness_reduced',
          },
        })
      );
    }

    // Notify admin topic
    promises.push(
      admin.messaging().send({
        topic: 'admin_order_notifications',
        notification: {
          title: '⚠️ Order Auto-Cancelled',
          body: `Order ${orderRef} was auto-cancelled due to unresponsive merchant.`,
        },
        data: {
          type: 'order_auto_rejected',
          order_id: orderId,
          merchant_id: order.merchant_id,
        },
      })
    );

    await Promise.all(promises);
    console.log(`📱 [AUTO-REJECT FCM] Sent for order ${orderId}`);
  } catch (error) {
    console.error(`❌ [AUTO-REJECT FCM] Failed for order ${orderId}:`, error);
  }
}

async function sendMerchantCountdownAlert(order: any, orderId: string, timeLeft: string) {
  try {
    const merchantDoc = await db.collection('users').doc(order.merchant_id).get();
    const merchantToken = merchantDoc.data()?.fcm_token;

    if (!merchantToken) {
      console.log(`⚠️ [COUNTDOWN ALERT] No FCM token for merchant ${order.merchant_id}`);
      return;
    }

    const orderRef = `ORD-${orderId.substring(0, 8).toUpperCase()}`;

    await admin.messaging().send({
      token: merchantToken,
      notification: {
        title: `⏰ ${timeLeft} to Respond!`,
        body: `Order ${orderRef} requires your response. Auto-cancel in ${timeLeft} if no action taken.`,
      },
      data: {
        type: 'merchant_response_countdown',
        order_id: orderId,
        time_left: timeLeft,
      },
      android: {
        priority: 'high',
      },
      apns: {
        payload: {
          aps: {
            sound: 'default',
            badge: 1,
          },
        },
      },
    });

    console.log(`📱 [COUNTDOWN ALERT] Sent ${timeLeft} alert for order ${orderId}`);
  } catch (error) {
    console.error(`❌ [COUNTDOWN ALERT] Failed for order ${orderId}:`, error);
  }
}

async function sendFrozenOrderAdminAlert(order: any, orderId: string) {
  try {
    const orderRef = `ORD-${orderId.substring(0, 8).toUpperCase()}`;

    await admin.messaging().send({
      topic: 'admin_order_notifications',
      notification: {
        title: '❄️ Order Frozen',
        body: `Order ${orderRef} was frozen due to unconfirmed delivery. Admin review required.`,
      },
      data: {
        type: 'order_frozen',
        order_id: orderId,
        customer_id: order.user_id,
        merchant_id: order.merchant_id,
      },
    });

    console.log(`📱 [FROZEN ALERT] Sent admin alert for order ${orderId}`);
  } catch (error) {
    console.error(`❌ [FROZEN ALERT] Failed for order ${orderId}:`, error);
  }
}

async function sendDeliveryReminder(order: any, orderId: string, reminderNumber: number) {
  try {
    const customerDoc = await db.collection('users').doc(order.user_id).get();
    const customerToken = customerDoc.data()?.fcm_token;

    if (!customerToken) {
      console.log(`⚠️ [DELIVERY REMINDER] No FCM token for customer ${order.user_id}`);
      return;
    }

    const orderRef = `ORD-${orderId.substring(0, 8).toUpperCase()}`;

    await admin.messaging().send({
      token: customerToken,
      notification: {
        title: '📦 Did You Receive Your Order?',
        body: `Please confirm if you received order ${orderRef}. Tap to confirm delivery.`,
      },
      data: {
        type: 'delivery_reminder',
        order_id: orderId,
        reminder_number: reminderNumber.toString(),
      },
    });

    console.log(`📱 [DELIVERY REMINDER] Sent reminder #${reminderNumber} for order ${orderId}`);
  } catch (error) {
    console.error(`❌ [DELIVERY REMINDER] Failed for order ${orderId}:`, error);
  }
}
