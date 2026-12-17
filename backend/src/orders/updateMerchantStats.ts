import * as functions from 'firebase-functions/v2';
import * as admin from 'firebase-admin';
import { OrderStatus, Order } from './types';

const db = admin.firestore();

/**
 * Firestore trigger that updates merchant stats whenever an order is created or updated
 * Recalculates:
 * - acceptance_rate, rejection_rate, completion_rate
 * - avg_response_time, responsiveness_score
 * - total_revenue, avg_order_value
 * - rank_score (composite ranking)
 * 
 * NOTE: This Firestore trigger won't work on Railway.
 * TODO: Convert to webhook or scheduled function
 */
/* DISABLED FOR RAILWAY - Firestore triggers not supported
export const updateMerchantStats = functions.firestore.onDocumentWritten(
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

    const merchantId = afterData.merchant_id;
    if (!merchantId) {
      console.log('⚠️ [MERCHANT STATS] No merchant_id in order');
      return;
    }

    // Check if status changed or new order created
    const statusChanged = !beforeData || beforeData.status !== afterData.status;
    const isNewOrder = !beforeData;

    if (!statusChanged && !isNewOrder) {
      console.log('⚠️ [MERCHANT STATS] No relevant changes, skipping stats update');
      return;
    }

    console.log(`📊 [MERCHANT STATS] Updating stats for merchant ${merchantId}`);

    try {
      await recalculateMerchantStats(merchantId);
      console.log(`✅ [MERCHANT STATS] Successfully updated stats for merchant ${merchantId}`);
    } catch (error) {
      console.error(`❌ [MERCHANT STATS] Error updating stats for merchant ${merchantId}:`, error);
      throw error;
    }
  }
);

/**
 * Recalculate all merchant stats from scratch
 */
async function recalculateMerchantStats(merchantId: string) {
  // Fetch all orders for this merchant
  const ordersSnapshot = await db
    .collection('orders')
    .where('merchant_id', '==', merchantId)
    .get();

  if (ordersSnapshot.empty) {
    console.log(`📊 [MERCHANT STATS] No orders found for merchant ${merchantId}`);
    return;
  }

  const orders = ordersSnapshot.docs.map(doc => ({ id: doc.id, ...doc.data() } as Order));

  // Initialize counters
  let totalOrders = 0;
  let ordersAccepted = 0;
  let ordersRejected = 0;
  let ordersCompleted = 0;
  let autoRejections = 0;
  let totalResponseTime = 0; // seconds
  let responseTimeCount = 0;
  let totalRevenue = 0;
  let revenueOrderCount = 0;

  // Process each order
  for (const order of orders) {
    // Count total orders (exclude cancelled by customer)
    if (order.status !== OrderStatus.CANCELLED || order.cancellation_reason !== 'customer_cancelled') {
      totalOrders++;
    }

    // Count accepted orders
    if (order.accepted_at) {
      ordersAccepted++;
    }

    // Count rejections and auto-rejections
    if (order.status === OrderStatus.CANCELLED && order.cancellation_reason) {
      ordersRejected++;
      
      if (order.cancellation_reason.includes('failed to respond') || 
          order.cancellation_reason.includes('Unresponsive')) {
        autoRejections++;
      }
    }

    // Count completed orders
    if (order.status === OrderStatus.COMPLETED) {
      ordersCompleted++;
      
      // Add to revenue
      totalRevenue += order.total_amount || 0;
      revenueOrderCount++;
    }

    // Calculate response time
    if (order.responded_at && order.created_at) {
      const responseTime = Math.floor(
        (order.responded_at.toMillis() - order.created_at.toMillis()) / 1000
      );
      totalResponseTime += responseTime;
      responseTimeCount++;
    }
  }

  // Calculate rates
  const acceptanceRate = totalOrders > 0 ? (ordersAccepted / totalOrders) * 100 : 0;
  const rejectionRate = totalOrders > 0 ? (ordersRejected / totalOrders) * 100 : 0;
  const completionRate = ordersAccepted > 0 ? (ordersCompleted / ordersAccepted) * 100 : 0;
  const avgResponseTime = responseTimeCount > 0 ? Math.floor(totalResponseTime / responseTimeCount) : 0;
  const avgOrderValue = revenueOrderCount > 0 ? totalRevenue / revenueOrderCount : 0;

  // Calculate responsiveness score (0-100)
  // Factors: avg response time, auto-rejections
  let responsivenessScore = 100;
  
  // Penalty for slow response (5h = 18000s max, exponential penalty)
  if (avgResponseTime > 0) {
    const responseTimePenalty = Math.min(50, (avgResponseTime / 18000) * 50);
    responsivenessScore -= responseTimePenalty;
  }
  
  // Penalty for auto-rejections (10 points per auto-rejection, max 50 points)
  const autoRejectionPenalty = Math.min(50, autoRejections * 10);
  responsivenessScore -= autoRejectionPenalty;
  
  responsivenessScore = Math.max(0, Math.round(responsivenessScore));

  // Get merchant's current rating (from reviews)
  const merchantDoc = await db.collection('merchants').doc(merchantId).get();
  const merchantData = merchantDoc.data();
  const rating = merchantData?.rating || 0;

  // Calculate rank score (composite score for listing order)
  // Formula: acceptance_rate * 30 + responsiveness_score * 25 + completion_rate * 20 + rating * 20 + (1 - rejection_rate) * 5
  const rankScore = Math.round(
    (acceptanceRate * 0.30) +
    (responsivenessScore * 0.25) +
    (completionRate * 0.20) +
    (rating * 4) + // rating is 1-5, multiply by 4 to get max 20 points
    ((100 - rejectionRate) * 0.05)
  );

  // Update merchant document
  const now = admin.firestore.Timestamp.now();
  await db.collection('merchants').doc(merchantId).set(
    {
      stats: {
        // Order counts
        total_orders: totalOrders,
        orders_accepted: ordersAccepted,
        orders_rejected: ordersRejected,
        orders_completed: ordersCompleted,
        auto_rejections: autoRejections,

        // Performance metrics
        acceptance_rate: Math.round(acceptanceRate * 100) / 100, // 2 decimal places
        rejection_rate: Math.round(rejectionRate * 100) / 100,
        completion_rate: Math.round(completionRate * 100) / 100,
        avg_response_time: avgResponseTime,
        responsiveness_score: responsivenessScore,

        // Financial
        total_revenue: Math.round(totalRevenue * 100) / 100,
        avg_order_value: Math.round(avgOrderValue * 100) / 100,

        // Ranking
        rank_score: rankScore,

        // Timestamps
        stats_updated_at: now,
        last_order_at: orders.length > 0 ? orders[0].created_at : null,
      },
    },
    { merge: true }
  );

  console.log(`📊 [MERCHANT STATS] Stats for ${merchantId}:`, {
    totalOrders,
    ordersAccepted,
    ordersRejected,
    ordersCompleted,
    autoRejections,
    acceptanceRate: `${acceptanceRate.toFixed(2)}%`,
    rejectionRate: `${rejectionRate.toFixed(2)}%`,
    completionRate: `${completionRate.toFixed(2)}%`,
    avgResponseTime: `${avgResponseTime}s`,
    responsivenessScore,
    totalRevenue: `₦${totalRevenue.toFixed(2)}`,
    avgOrderValue: `₦${avgOrderValue.toFixed(2)}`,
    rankScore,
  });
}
// End of disabled Firestore trigger - updateMerchantStats
// */
