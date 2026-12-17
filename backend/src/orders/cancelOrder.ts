import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

interface CancelOrderRequest {
  orderId: string;
  reason: string;
}

/**
 * Cancel an order (Customer only - within 2 hour window)
 * 
 * Flow:
 * 1. Verify customer owns this order
 * 2. Verify order status is 'paid' or 'accepted' (not 'preparing' or beyond)
 * 3. Verify within 2 hour window
 * 4. Refund escrow to customer
 * 5. Update order status to 'cancelled'
 * 6. Update customer stats
 * 7. Send FCM to merchant, admin topic
 */
export const cancelOrder = functions
  // .region() removed for Express compatibility
  .https
  .onCall(async (data: CancelOrderRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to cancel orders'
      );
    }

    const userId = context.auth.uid;
    console.log(`❌ [CANCEL ORDER] User ${userId} cancelling order ${data.orderId}`);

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
        'Cancellation reason is required'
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

    // Check if user is the customer for this order
    if (orderData.user_id !== userId) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'You do not have permission to cancel this order'
      );
    }

    // ============================================================================
    // 4. VERIFY ORDER STATUS
    // ============================================================================
    const allowedStatuses = ['paid', 'accepted'];
    if (!allowedStatuses.includes(orderData.status)) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Order cannot be cancelled. It is already in '${orderData.status}' status.`
      );
    }

    // ============================================================================
    // 5. VERIFY 2-HOUR WINDOW
    // ============================================================================
    const createdAt = orderData.created_at.toDate();
    const now = new Date();
    const hoursSinceCreation = (now.getTime() - createdAt.getTime()) / (1000 * 60 * 60);

    console.log(`⏱️ [CANCEL ORDER] Hours since creation: ${hoursSinceCreation.toFixed(2)}`);

    if (hoursSinceCreation > 2) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'Cancellation window has closed. Orders can only be cancelled within 2 hours of placement.'
      );
    }

    // ============================================================================
    // 6. REFUND ESCROW TO CUSTOMER
    // ============================================================================
    try {
      await db.runTransaction(async (transaction) => {
        // Get customer wallet
        const customerWalletRef = db.collection('wallet_balances').doc(userId);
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
          user_id: userId,
          type: 'credit',
          amount: refundAmount,
          balance_before: currentBalance,
          balance_after: newBalance,
          description: `Order refund - ${orderData.product_name} (Cancelled by you)`,
          reference: data.orderId,
          metadata: {
            order_id: data.orderId,
            merchant_id: orderData.merchant_id,
            reason: 'customer_cancelled',
            cancellation_reason: data.reason,
          },
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Update order
        transaction.update(orderRef, {
          status: 'cancelled',
          cancelled_at: admin.firestore.FieldValue.serverTimestamp(),
          cancelled_by: 'customer',
          cancellation_reason: data.reason,
          refunded_at: admin.firestore.FieldValue.serverTimestamp(),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      });

      console.log(`💰 [CANCEL ORDER] Refunded ₦${orderData.total_amount} to customer ${userId}`);
    } catch (error) {
      console.error('❌ [CANCEL ORDER] Error processing refund:', error);
      throw new functions.https.HttpsError('internal', 'Failed to process refund');
    }

    // ============================================================================
    // 7. SEND FCM NOTIFICATIONS
    // ============================================================================
    // Get merchant info
    const merchantDoc = await db.collection('merchants').doc(orderData.merchant_id).get();
    const merchantData = merchantDoc.exists ? merchantDoc.data()! : null;

    // Send to merchant
    if (merchantData) {
      try {
        const merchantUserDoc = await db.collection('users').doc(merchantData.user_id).get();
        if (merchantUserDoc.exists) {
          const merchantUserData = merchantUserDoc.data()!;
          const merchantToken = merchantUserData.fcm_token;

          if (merchantToken) {
            await messaging.send({
              token: merchantToken,
              notification: {
                title: '❌ Order Cancelled',
                body: `Customer cancelled order #${data.orderId.substring(0, 8)} for ₦${orderData.total_amount.toFixed(2)}`,
              },
              data: {
                type: 'merchant_order_cancelled',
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
            console.log(`✅ [CANCEL ORDER] FCM sent to merchant ${merchantData.user_id}`);
          }
        }
      } catch (error) {
        console.error('❌ [CANCEL ORDER] Error sending FCM to merchant:', error);
      }
    }

    // Send to admin topic
    try {
      await messaging.send({
        topic: 'admin_order_notifications',
        notification: {
          title: '❌ Order Cancelled',
          body: `Customer cancelled an order for ₦${orderData.total_amount.toFixed(2)}. Reason: ${data.reason}`,
        },
        data: {
          type: 'admin_order_cancelled',
          order_id: data.orderId,
          merchant_id: orderData.merchant_id,
          customer_id: userId,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'normal',
          notification: {
            channelId: 'admin_alerts',
            sound: 'default',
            priority: 'low',
          },
        },
      });
      console.log(`✅ [CANCEL ORDER] FCM sent to admin topic`);
    } catch (error) {
      console.error('❌ [CANCEL ORDER] Error sending FCM to admin topic:', error);
    }

    // ============================================================================
    // 8. RETURN SUCCESS
    // ============================================================================
    return {
      success: true,
      orderId: data.orderId,
      refundAmount: orderData.total_amount,
    };
  });

