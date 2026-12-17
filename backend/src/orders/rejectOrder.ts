import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

interface RejectOrderRequest {
  orderId: string;
  reason: string;
}

/**
 * Reject an order and refund customer (Merchant only)
 * 
 * Flow:
 * 1. Verify merchant owns this order
 * 2. Verify order status is 'paid'
 * 3. Calculate response time
 * 4. Refund escrow to customer
 * 5. Update order status to 'cancelled'
 * 6. Update merchant stats (rejection)
 * 7. Send FCM to customer, merchant, admin topic
 */
export const rejectOrder = functions
  // .region() removed for Express compatibility
  .https
  .onCall(async (data: RejectOrderRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to reject orders'
      );
    }

    const userId = context.auth.uid;
    console.log(`❌ [REJECT ORDER] User ${userId} rejecting order ${data.orderId}`);

    // ============================================================================
    // 2. INPUT VALIDATION
    // ============================================================================
    if (!data.orderId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Order ID is required'
      );
    }

    if (!data.reason || data.reason.trim().length === 0) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Rejection reason is required'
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
        'You do not have permission to reject this order'
      );
    }

    // ============================================================================
    // 4. VERIFY ORDER STATUS
    // ============================================================================
    if (orderData.status !== 'paid') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Order cannot be rejected. Current status: ${orderData.status}`
      );
    }

    // ============================================================================
    // 5. CALCULATE RESPONSE TIME
    // ============================================================================
    const createdAt = orderData.created_at.toDate();
    const now = new Date();
    const responseTimeSeconds = Math.floor((now.getTime() - createdAt.getTime()) / 1000);

    console.log(`⏱️ [REJECT ORDER] Response time: ${responseTimeSeconds} seconds`);

    // ============================================================================
    // 6. REFUND ESCROW TO CUSTOMER
    // ============================================================================
    try {
      await db.runTransaction(async (transaction) => {
        // Get customer wallet
        const customerWalletRef = db.collection('wallet_balances').doc(orderData.user_id);
        const customerWalletDoc = await transaction.get(customerWalletRef);
        const currentBalance = customerWalletDoc.exists 
          ? (customerWalletDoc.data()!.balance || 0)
          : 0;

        const refundAmount = orderData.total_amount;
        const newBalance = currentBalance + refundAmount;

        // Credit customer wallet
        transaction.set(customerWalletRef, {
          balance: newBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });

        // Create refund transaction
        const refundTxRef = db.collection('wallet_transactions').doc();
        transaction.set(refundTxRef, {
          user_id: orderData.user_id,
          type: 'credit',
          amount: refundAmount,
          balance_before: currentBalance,
          balance_after: newBalance,
          description: `Order refund - ${orderData.product_name} (Order rejected by merchant)`,
          reference: data.orderId,
          metadata: {
            order_id: data.orderId,
            merchant_id: orderData.merchant_id,
            reason: 'order_rejected',
            rejection_reason: data.reason,
          },
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Update order
        transaction.update(orderRef, {
          status: 'cancelled',
          responded_at: admin.firestore.FieldValue.serverTimestamp(),
          response_time: responseTimeSeconds,
          cancelled_at: admin.firestore.FieldValue.serverTimestamp(),
          cancelled_by: 'merchant',
          cancellation_reason: data.reason,
          refunded_at: admin.firestore.FieldValue.serverTimestamp(),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      console.log(`💰 [REJECT ORDER] Refunded ₦${orderData.total_amount} to customer ${orderData.user_id}`);
    } catch (error) {
      console.error('❌ [REJECT ORDER] Error processing refund:', error);
      throw new functions.https.HttpsError('internal', 'Failed to process refund');
    }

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
              title: '❌ Order Cancelled',
              body: `${merchantName} cancelled your order. You've been refunded ₦${orderData.total_amount.toFixed(2)}`,
            },
            data: {
              type: 'order_rejected',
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
          console.log(`✅ [REJECT ORDER] FCM sent to customer ${orderData.user_id}`);
        }
      }
    } catch (error) {
      console.error('❌ [REJECT ORDER] Error sending FCM to customer:', error);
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
              title: '❌ Order Rejected',
              body: `You rejected order #${data.orderId.substring(0, 8)}. Customer has been refunded.`,
            },
            data: {
              type: 'merchant_order_rejected',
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
          console.log(`✅ [REJECT ORDER] FCM sent to merchant ${merchantData.user_id}`);
        }
      }
    } catch (error) {
      console.error('❌ [REJECT ORDER] Error sending FCM to merchant:', error);
    }

    // Send to admin topic
    try {
      const merchantName = merchantData.business_name || merchantData.businessName || merchantData.store_name || merchantData.name || 'Store';
      await messaging.send({
        topic: 'admin_order_notifications',
        notification: {
          title: '❌ Order Rejected',
          body: `${merchantName} rejected an order for ₦${orderData.total_amount.toFixed(2)}. Reason: ${data.reason}`,
        },
        data: {
          type: 'admin_order_rejected',
          order_id: data.orderId,
          merchant_id: orderData.merchant_id,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'normal',
          notification: {
            channelId: 'admin_alerts',
            sound: 'default',
            priority: 'default',
          },
        },
      });
      console.log(`✅ [REJECT ORDER] FCM sent to admin topic`);
    } catch (error) {
      console.error('❌ [REJECT ORDER] Error sending FCM to admin topic:', error);
    }

    // ============================================================================
    // 8. RETURN SUCCESS
    // ============================================================================
    return {
      success: true,
      orderId: data.orderId,
      refundAmount: orderData.total_amount,
      responseTime: responseTimeSeconds,
    };
  });

