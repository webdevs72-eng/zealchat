import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

interface UpdateOrderStatusRequest {
  orderId: string;
  status: 'preparing' | 'shipped';
  deliveryTimeframe?: string; // Required for 'shipped' - e.g., "3-5 hours", "1-2 days"
  trackingNumber?: string; // Optional for 'shipped'
}

/**
 * Update order status (Merchant only)
 * 
 * Valid transitions:
 * - accepted → preparing
 * - preparing → shipped (requires deliveryTimeframe)
 * 
 * Flow:
 * 1. Verify merchant owns this order
 * 2. Verify valid status transition
 * 3. If shipped: Calculate delivery deadline, store timeframe
 * 4. Update order
 * 5. Send FCM to customer and merchant
 */
export const updateOrderStatus = functions
  // .region() removed for Express compatibility
  .https
  .onCall(async (data: UpdateOrderStatusRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to update order status'
      );
    }

    const userId = context.auth.uid;
    console.log(`🔄 [UPDATE STATUS] User ${userId} updating order ${data.orderId} to ${data.status}`);

    // ============================================================================
    // 2. INPUT VALIDATION
    // ============================================================================
    if (!data.orderId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Order ID is required'
      );
    }

    if (!['preparing', 'shipped'].includes(data.status)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Status must be either "preparing" or "shipped"'
      );
    }

    if (data.status === 'shipped' && !data.deliveryTimeframe) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Delivery timeframe is required when marking order as shipped'
      );
    }

    // ============================================================================
    // 3. FETCH ORDER & VERIFY OWNERSHIP
    // ============================================================================
    const orderRef = db.collection('orders').doc(data.orderId);
    const orderDoc = await orderRef.get();

    if (!orderDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Order not found');
    }

    const orderData = orderDoc.data()!;

    // Check if user is the merchant for this order
    const merchantRef = db.collection('merchants').doc(orderData.merchant_id);
    const merchantDoc = await merchantRef.get();

    if (!merchantDoc.exists) {
      throw new functions.https.HttpsError('not-found', 'Merchant not found');
    }

    const merchantData = merchantDoc.data()!;

    if (merchantData.user_id !== userId) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'You do not have permission to update this order'
      );
    }

    // ============================================================================
    // 4. VERIFY VALID STATUS TRANSITION
    // ============================================================================
    const currentStatus = orderData.status;

    if (data.status === 'preparing' && currentStatus !== 'accepted') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Cannot change status to 'preparing' from '${currentStatus}'. Order must be in 'accepted' status.`
      );
    }

    if (data.status === 'shipped' && currentStatus !== 'preparing') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Cannot change status to 'shipped' from '${currentStatus}'. Order must be in 'preparing' status.`
      );
    }

    // ============================================================================
    // 5. BUILD UPDATE DATA
    // ============================================================================
    const updateData: any = {
      status: data.status,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    };

    // For 'preparing' status
    if (data.status === 'preparing') {
      updateData.preparing_at = admin.firestore.FieldValue.serverTimestamp();
    }

    // For 'shipped' status
    if (data.status === 'shipped') {
      updateData.shipped_at = admin.firestore.FieldValue.serverTimestamp();
      updateData.delivery_timeframe = data.deliveryTimeframe;
      
      if (data.trackingNumber) {
        updateData.tracking_number = data.trackingNumber;
      }

      // Parse delivery timeframe and calculate deadline
      // Examples: "3-5 hours", "1-2 days", "2-3 days"
      const timeframeMatch = data.deliveryTimeframe?.match(/(\d+)-(\d+)\s+(hour|day)/i);
      
      if (timeframeMatch) {
        const minTime = parseInt(timeframeMatch[1]);
        const maxTime = parseInt(timeframeMatch[2]);
        const unit = timeframeMatch[3].toLowerCase();
        
        const now = Date.now();
        const hourInMs = 60 * 60 * 1000;
        const dayInMs = 24 * hourInMs;
        
        const multiplier = unit === 'hour' ? hourInMs : dayInMs;
        
        updateData.expected_delivery_min = admin.firestore.Timestamp.fromMillis(
          now + (minTime * multiplier)
        );
        updateData.expected_delivery_max = admin.firestore.Timestamp.fromMillis(
          now + (maxTime * multiplier)
        );
        
        // Add 24-hour grace period to max time
        updateData.delivery_confirmation_deadline = admin.firestore.Timestamp.fromMillis(
          now + (maxTime * multiplier) + (24 * hourInMs)
        );
        
        console.log(`📅 [UPDATE STATUS] Delivery window: ${minTime}-${maxTime} ${unit}s`);
        console.log(`⏰ [UPDATE STATUS] Confirmation deadline: ${new Date(now + (maxTime * multiplier) + (24 * hourInMs)).toISOString()}`);
      }
      
      // Initialize reminder counter
      updateData.confirmation_reminders_sent = 0;
    }

    // ============================================================================
    // 6. UPDATE ORDER
    // ============================================================================
    await orderRef.update(updateData);
    console.log(`✅ [UPDATE STATUS] Order ${data.orderId} updated to ${data.status}`);

    // ============================================================================
    // 7. SEND FCM NOTIFICATIONS
    // ============================================================================
    // Send to customer
    try {
      const customerDoc = await db.collection('users').doc(orderData.user_id).get();
      if (customerDoc.exists) {
        const customerData = customerDoc.data()!;
        const customerToken = customerData.fcm_token;

        if (customerToken) {
          let title = '';
          let body = '';

          if (data.status === 'preparing') {
            title = '👨‍🍳 Order Being Prepared';
            const merchantName = merchantData.business_name || merchantData.businessName || merchantData.store_name || merchantData.name || 'Store';
            body = `${merchantName} is preparing your order!`;
          } else if (data.status === 'shipped') {
            title = '🚚 Order Shipped';
            body = `Your order has been shipped! Expected delivery: ${data.deliveryTimeframe}`;
          }

          await messaging.send({
            token: customerToken,
            notification: {
              title,
              body,
            },
            data: {
              type: `order_${data.status}`,
              order_id: data.orderId,
              click_action: 'FLUTTER_NOTIFICATION_CLICK',
            },
            android: {
              priority: 'high',
              notification: {
                channelId: 'orders',
                sound: 'default',
                priority: 'high',
              },
            },
          });
          console.log(`✅ [UPDATE STATUS] FCM sent to customer ${orderData.user_id}`);
        }
      }
    } catch (error) {
      console.error('❌ [UPDATE STATUS] Error sending FCM to customer:', error);
    }

    // Send to merchant
    try {
      const merchantUserDoc = await db.collection('users').doc(merchantData.user_id).get();
      if (merchantUserDoc.exists) {
        const merchantUserData = merchantUserDoc.data()!;
        const merchantToken = merchantUserData.fcm_token;

        if (merchantToken) {
          let title = '';
          let body = '';

          if (data.status === 'preparing') {
            title = '👨‍🍳 Preparing Order';
            body = `Order #${data.orderId.substring(0, 8)} marked as preparing`;
          } else if (data.status === 'shipped') {
            title = '🚚 Order Shipped';
            body = `Order #${data.orderId.substring(0, 8)} marked as shipped`;
          }

          await messaging.send({
            token: merchantToken,
            notification: {
              title,
              body,
            },
            data: {
              type: `merchant_order_${data.status}`,
              order_id: data.orderId,
              click_action: 'FLUTTER_NOTIFICATION_CLICK',
            },
            android: {
              priority: 'normal',
              notification: {
                channelId: 'merchant_orders',
                sound: 'default',
                priority: 'default',
              },
            },
          });
          console.log(`✅ [UPDATE STATUS] FCM sent to merchant ${merchantData.user_id}`);
        }
      }
    } catch (error) {
      console.error('❌ [UPDATE STATUS] Error sending FCM to merchant:', error);
    }

    // ============================================================================
    // 8. RETURN SUCCESS
    // ============================================================================
    return {
      success: true,
      orderId: data.orderId,
      newStatus: data.status,
      deliveryTimeframe: data.deliveryTimeframe || null,
    };
  });

