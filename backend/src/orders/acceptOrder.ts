import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

interface AcceptOrderRequest {
  orderId: string;
}

/**
 * Accept an order (Merchant only)
 * 
 * Flow:
 * 1. Verify merchant owns this order
 * 2. Verify order status is 'paid'
 * 3. Calculate response time
 * 4. Update order status to 'accepted'
 * 5. Update merchant stats
 * 6. Send FCM to customer and merchant
 */
export const acceptOrder = functions
  // .region() removed for Express compatibility
  .https
  .onCall(async (data: AcceptOrderRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to accept orders'
      );
    }

    const userId = context.auth.uid;
    console.log(`✅ [ACCEPT ORDER] User ${userId} accepting order ${data.orderId}`);

    // ============================================================================
    // 2. INPUT VALIDATION
    // ============================================================================
    if (!data.orderId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Order ID is required'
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
        'You do not have permission to accept this order'
      );
    }

    // ============================================================================
    // 4. VERIFY ORDER STATUS
    // ============================================================================
    if (orderData.status !== 'paid') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Order cannot be accepted. Current status: ${orderData.status}`
      );
    }

    // ============================================================================
    // 5. CALCULATE RESPONSE TIME
    // ============================================================================
    const createdAt = orderData.created_at.toDate();
    const now = new Date();
    const responseTimeSeconds = Math.floor((now.getTime() - createdAt.getTime()) / 1000);

    console.log(`⏱️ [ACCEPT ORDER] Response time: ${responseTimeSeconds} seconds (${Math.floor(responseTimeSeconds / 60)} minutes)`);

    // ============================================================================
    // 6. UPDATE ORDER
    // ============================================================================
    await orderRef.update({
      status: 'accepted',
      responded_at: admin.firestore.FieldValue.serverTimestamp(),
      response_time: responseTimeSeconds,
      accepted_at: admin.firestore.FieldValue.serverTimestamp(),
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log(`✅ [ACCEPT ORDER] Order ${data.orderId} accepted successfully`);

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
          const merchantName = merchantData.business_name || merchantData.businessName || merchantData.store_name || merchantData.name || 'Store';
          await messaging.send({
            token: customerToken,
            notification: {
              title: '✅ Order Accepted',
              body: `${merchantName} accepted your order!`,
            },
            data: {
              type: 'order_accepted',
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
          console.log(`✅ [ACCEPT ORDER] FCM sent to customer ${orderData.user_id}`);
        }
      }
    } catch (error) {
      console.error('❌ [ACCEPT ORDER] Error sending FCM to customer:', error);
    }

    // Send to merchant
    try {
      const merchantUserDoc = await db.collection('users').doc(merchantData.user_id).get();
      if (merchantUserDoc.exists) {
        const merchantUserData = merchantUserDoc.data()!;
        const merchantToken = merchantUserData.fcm_token;

        if (merchantToken) {
          await messaging.send({
            token: merchantToken,
            notification: {
              title: '✅ Order Accepted',
              body: `You accepted order #${data.orderId.substring(0, 8)}. Start preparing!`,
            },
            data: {
              type: 'merchant_order_accepted',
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
          console.log(`✅ [ACCEPT ORDER] FCM sent to merchant ${merchantData.user_id}`);
        }
      }
    } catch (error) {
      console.error('❌ [ACCEPT ORDER] Error sending FCM to merchant:', error);
    }

    // ============================================================================
    // 8. RETURN SUCCESS
    // ============================================================================
    return {
      success: true,
      orderId: data.orderId,
      responseTime: responseTimeSeconds,
    };
  });

