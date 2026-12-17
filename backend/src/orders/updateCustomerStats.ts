import * as functions from 'firebase-functions/v2';
import * as admin from 'firebase-admin';
import { OrderStatus, Order } from './types';

const db = admin.firestore();

/**
 * Firestore trigger that updates customer stats whenever an order is created or updated
 * Recalculates:
 * - confirmation_rate, avg_confirmation_time
 * - late_confirmations, frozen_orders
 * - customer_rating (0-100 reliability score)
 * - is_problematic flag (true if rating < 50)
 * 
 * NOTE: This Firestore trigger won't work on Railway.
 * TODO: Convert to webhook or scheduled function
 */
/* DISABLED FOR RAILWAY - Firestore triggers not supported
export const updateCustomerStats = functions.firestore.onDocumentWritten(
  {
    document: 'orders/{orderId}',
    region: 'europe-west1',
  },
  async (event: any) => {
    const beforeData = event.data?.before?.data();
    const afterData = event.data?.after?.data();

    // Skip if document was deleted or no after data
    if (!afterData) {
      return;
    }

    const customerId = afterData.user_id;
    if (!customerId) {
      console.log('⚠️ [CUSTOMER STATS] No user_id in order');
      return;
    }

    // Check if status changed or new order created
    const statusChanged = !beforeData || beforeData.status !== afterData.status;
    const isNewOrder = !beforeData;

    if (!statusChanged && !isNewOrder) {
      console.log('⚠️ [CUSTOMER STATS] No relevant changes, skipping stats update');
      return;
    }

    console.log(`📊 [CUSTOMER STATS] Updating stats for customer ${customerId}`);

    try {
      await recalculateCustomerStats(customerId);
      console.log(`✅ [CUSTOMER STATS] Successfully updated stats for customer ${customerId}`);
    } catch (error) {
      console.error(`❌ [CUSTOMER STATS] Error updating stats for customer ${customerId}:`, error);
      throw error;
    }
  }
);

/**
 * Recalculate all customer stats from scratch
 */
async function recalculateCustomerStats(customerId: string) {
  // Fetch all orders for this customer
  const ordersSnapshot = await db
    .collection('orders')
    .where('user_id', '==', customerId)
    .get();

  if (ordersSnapshot.empty) {
    console.log(`📊 [CUSTOMER STATS] No orders found for customer ${customerId}`);
    return;
  }

  const orders = ordersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() } as Order));

  // Initialize counters
  let totalOrders = 0;
  let completedOrders = 0;
  let cancelledOrders = 0;
  let disputedOrders = 0;
  let frozenOrders = 0;
  let totalConfirmationTime = 0; // hours
  let confirmationTimeCount = 0;
  let lateConfirmations = 0;
  let warningsCount = 0;

  // Process each order
  for (const order of orders) {
    totalOrders++;

    // Count completed orders
    if (order.status === OrderStatus.COMPLETED) {
      completedOrders++;

      // Calculate confirmation time (from shipped to completed)
      if (order.shipped_at && order.completed_at) {
        const confirmationTime = 
          (order.completed_at.toMillis() - order.shipped_at.toMillis()) / (1000 * 60 * 60); // hours
        totalConfirmationTime += confirmationTime;
        confirmationTimeCount++;

        // Check if late (past expected delivery + 6h grace)
        if (order.expected_delivery_max) {
          const expectedMaxTime = order.expected_delivery_max.toMillis();
          const graceWindow = 6 * 60 * 60 * 1000; // 6 hours in ms
          
          if (order.completed_at.toMillis() > expectedMaxTime + graceWindow) {
            lateConfirmations++;
          }
        }
      }
    }

    // Count cancelled orders (by customer)
    if (order.status === OrderStatus.CANCELLED && 
        order.cancellation_reason === 'customer_cancelled') {
      cancelledOrders++;
    }

    // Count disputed orders
    if (order.status === OrderStatus.DISPUTED) {
      disputedOrders++;
    }

    // Count frozen orders
    if (order.status === 'frozen') {
      frozenOrders++;
      warningsCount++; // Each frozen order is a warning
    }
  }

  // Calculate rates
  const confirmationRate = totalOrders > 0 ? (completedOrders / totalOrders) * 100 : 100;
  const avgConfirmationTime = confirmationTimeCount > 0 
    ? totalConfirmationTime / confirmationTimeCount 
    : 0;

  // Calculate customer rating (0-100 reliability score)
  // Formula: confirmation_rate * 40 + (1 - frozen/total) * 30 + (1 - disputed/total) * 20 + (1 - cancelled/total) * 10
  const frozenPenalty = totalOrders > 0 ? (frozenOrders / totalOrders) * 100 : 0;
  const disputedPenalty = totalOrders > 0 ? (disputedOrders / totalOrders) * 100 : 0;
  const cancelledPenalty = totalOrders > 0 ? (cancelledOrders / totalOrders) * 100 : 0;

  const customerRating = Math.round(
    (confirmationRate * 0.40) +
    ((100 - frozenPenalty) * 0.30) +
    ((100 - disputedPenalty) * 0.20) +
    ((100 - cancelledPenalty) * 0.10)
  );

  // Check if problematic (rating < 50 or 2+ frozen orders)
  const isProblematic = customerRating < 50 || frozenOrders >= 2;

  // Get user's last order timestamp
  const sortedOrders = orders.sort((a, b) => 
    b.created_at.toMillis() - a.created_at.toMillis()
  );
  const lastOrderAt = sortedOrders.length > 0 ? sortedOrders[0].created_at : null;

  // Update user document
  const now = admin.firestore.Timestamp.now();
  await db.collection('users').doc(customerId).set(
    {
      order_stats: {
        // Order counts
        total_orders: totalOrders,
        completed_orders: completedOrders,
        cancelled_orders: cancelledOrders,
        disputed_orders: disputedOrders,
        frozen_orders: frozenOrders,

        // Reliability metrics
        confirmation_rate: Math.round(confirmationRate * 100) / 100, // 2 decimal places
        avg_confirmation_time: Math.round(avgConfirmationTime * 100) / 100, // hours
        late_confirmations: lateConfirmations,

        // Rating
        customer_rating: customerRating,

        // Behavior flags
        is_problematic: isProblematic,
        warnings_count: warningsCount,

        // Timestamps
        last_order_at: lastOrderAt,
        stats_updated_at: now,
      },
    },
    { merge: true }
  );

  console.log(`📊 [CUSTOMER STATS] Stats for ${customerId}:`, {
    totalOrders,
    completedOrders,
    cancelledOrders,
    disputedOrders,
    frozenOrders,
    confirmationRate: `${confirmationRate.toFixed(2)}%`,
    avgConfirmationTime: `${avgConfirmationTime.toFixed(2)}h`,
    lateConfirmations,
    customerRating,
    isProblematic,
    warningsCount,
  });

  // Send warning notification if newly marked as problematic
  if (isProblematic && warningsCount > 0) {
    await sendProblematicCustomerWarning(customerId, customerRating, frozenOrders);
  }
}

/**
 * Send warning notification to problematic customers
 */
async function sendProblematicCustomerWarning(
  customerId: string,
  rating: number,
  frozenOrders: number
) {
  try {
    const userDoc = await db.collection('users').doc(customerId).get();
    const fcmToken = userDoc.data()?.fcm_token;

    if (!fcmToken) {
      console.log(`⚠️ [CUSTOMER WARNING] No FCM token for customer ${customerId}`);
      return;
    }

    let warningMessage = '';
    if (frozenOrders >= 2) {
      warningMessage = `You have ${frozenOrders} frozen orders requiring resolution. Please contact support or confirm your deliveries on time.`;
    } else {
      warningMessage = `Your customer reliability score is ${rating}/100. Please confirm deliveries promptly to maintain good standing.`;
    }

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: '⚠️ Account Warning',
        body: warningMessage,
      },
      data: {
        type: 'customer_warning',
        customer_rating: rating.toString(),
        frozen_orders: frozenOrders.toString(),
      },
    });

    console.log(`📱 [CUSTOMER WARNING] Sent warning to customer ${customerId}`);
  } catch (error) {
    console.error(`❌ [CUSTOMER WARNING] Failed to send warning to ${customerId}:`, error);
  }
}
// End of disabled Firestore trigger - updateCustomerStats
// */
