import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const messaging = admin.messaging();

interface ConfirmDeliveryRequest {
  orderId: string;
}

/**
 * Confirm delivery and release escrow (Customer only - ONE TIME ONLY)
 * 
 * Flow:
 * 1. Verify customer owns this order
 * 2. Verify order status is 'shipped'
 * 3. **CHECK IF ALREADY CONFIRMED** (prevent double-click/double-pay)
 * 4. Update status to 'delivered' then 'completed'
 * 5. Release escrow to merchant
 * 6. Calculate confirmation time
 * 7. Update merchant stats (completion, revenue)
 * 8. Update customer stats (confirmation rate)
 * 9. Send FCM to customer, merchant, admin topic
 */
export const confirmDelivery = functions
  // .region() removed for Express compatibility
  .https
  .onCall(async (data: ConfirmDeliveryRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to confirm delivery'
      );
    }

    const userId = context.auth.uid;
    console.log(`✅ [CONFIRM DELIVERY] User ${userId} confirming order ${data.orderId}`);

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
    
    let orderData: any;
    let newMerchantBalance: number = 0;

    try {
      await db.runTransaction(async (transaction) => {
        const orderDoc = await transaction.get(orderRef);

        if (!orderDoc.exists) {
          throw new functions.https.HttpsError('not-found', 'Order not found');
        }

        orderData = orderDoc.data()!;

        // Check if user is the customer for this order
        if (orderData.user_id !== userId) {
          throw new functions.https.HttpsError(
            'permission-denied',
            'You do not have permission to confirm this order'
          );
        }

        // ============================================================================
        // 4. VERIFY ORDER STATUS & PREVENT DOUBLE-CLICK
        // ============================================================================
        if (orderData.status === 'completed') {
          throw new functions.https.HttpsError(
            'already-exists',
            'This order has already been confirmed and completed'
          );
        }

        if (orderData.status === 'delivered') {
          throw new functions.https.HttpsError(
            'already-exists',
            'This order is already being processed. Please wait.'
          );
        }

        if (orderData.status !== 'shipped') {
          throw new functions.https.HttpsError(
            'failed-precondition',
            `Order cannot be confirmed. Current status: ${orderData.status}`
          );
        }

        // ============================================================================
        // 5. CALCULATE CONFIRMATION TIME
        // ============================================================================
        const shippedAt = orderData.shipped_at?.toDate();
        const now = new Date();
        const confirmationTimeHours = shippedAt 
          ? ((now.getTime() - shippedAt.getTime()) / (1000 * 60 * 60))
          : 0;

        console.log(`⏱️ [CONFIRM DELIVERY] Confirmation time: ${confirmationTimeHours.toFixed(2)} hours after shipping`);

        // ============================================================================
        // 6. RELEASE ESCROW TO MERCHANT WALLET
        // ============================================================================
        const merchantAmount = orderData.escrow_amount || orderData.merchant_amount;

        if (!merchantAmount || merchantAmount <= 0) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'Invalid escrow amount'
          );
        }

        // Credit MERCHANT WALLET (not user wallet)
        // Merchant wallets are in merchant_wallets collection, keyed by merchant_id
        const merchantWalletRef = db.collection('merchant_wallets').doc(orderData.merchant_id);
        const merchantWalletDoc = await transaction.get(merchantWalletRef);
        const currentMerchantBalance = merchantWalletDoc.exists 
          ? (merchantWalletDoc.data()!.balance || 0)
          : 0;

        newMerchantBalance = currentMerchantBalance + merchantAmount;

        // Credit merchant wallet (create document if doesn't exist)
        transaction.set(merchantWalletRef, {
          merchant_id: orderData.merchant_id,
          balance: newMerchantBalance,
          total_earnings: admin.firestore.FieldValue.increment(merchantAmount),
          orders_completed: admin.firestore.FieldValue.increment(1),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });

        // Create merchant wallet transaction record
        const merchantTxRef = db.collection('merchant_wallet_transactions').doc();
        transaction.set(merchantTxRef, {
          merchant_id: orderData.merchant_id,
          type: 'credit',
          amount: merchantAmount,
          balance_before: currentMerchantBalance,
          balance_after: newMerchantBalance,
          description: `Order payment - ${orderData.product_name}`,
          reference: data.orderId,
          metadata: {
            order_id: data.orderId,
            product_id: orderData.product_id,
            buyer_id: userId,
            status: 'escrow_released',
          },
          created_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        // Update escrow status in order
        transaction.update(orderRef, {
          status: 'completed',
          delivered_at: admin.firestore.FieldValue.serverTimestamp(),
          completed_at: admin.firestore.FieldValue.serverTimestamp(),
          confirmation_time_hours: confirmationTimeHours,
          escrow_status: 'released',
          escrow_released_at: admin.firestore.FieldValue.serverTimestamp(),
          merchant_wallet_tx_id: merchantTxRef.id,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });

        console.log(`💰 [CONFIRM DELIVERY] Released ₦${merchantAmount} to merchant_wallets/${orderData.merchant_id}`);
        console.log(`💵 [CONFIRM DELIVERY] New merchant balance: ₦${newMerchantBalance}`);
        console.log(`✅ [CONFIRM DELIVERY] Order ${data.orderId} completed successfully`);
      });
    } catch (error: any) {
      console.error('❌ [CONFIRM DELIVERY] Transaction error:', error);
      
      // If it's already one of our custom errors, rethrow it
      if (error.code && error.code.startsWith('functions/')) {
        throw error;
      }
      
      throw new functions.https.HttpsError('internal', 'Failed to confirm delivery');
    }

    // ============================================================================
    // 7. SEND FCM NOTIFICATIONS
    // ============================================================================
    console.log(`📢 [CONFIRM DELIVERY] Starting FCM notifications...`);
    
    // Get merchant info
    const merchantDoc = await db.collection('merchants').doc(orderData.merchant_id).get();
    const merchantData = merchantDoc.exists ? merchantDoc.data()! : null;
    const merchantName = merchantData?.business_name || merchantData?.businessName || merchantData?.store_name || merchantData?.name || 'Store';

    console.log(`🏪 [CONFIRM DELIVERY] Merchant name: ${merchantName}`);

    // Send to customer
    try {
      console.log(`📱 [CONFIRM DELIVERY] Attempting to send FCM to customer ${userId}...`);
      const customerDoc = await db.collection('users').doc(userId).get();
      
      if (!customerDoc.exists) {
        console.log(`⚠️ [CONFIRM DELIVERY] Customer document not found: ${userId}`);
      } else {
        const customerData = customerDoc.data()!;
        const customerToken = customerData.fcm_token;

        if (!customerToken) {
          console.log(`⚠️ [CONFIRM DELIVERY] Customer ${userId} has no FCM token`);
        } else {
          console.log(`📲 [CONFIRM DELIVERY] Sending FCM to customer token: ${customerToken.substring(0, 20)}...`);
          
          const result = await messaging.send({
            token: customerToken,
            notification: {
              title: '🎉 Order Completed',
              body: `Your order has been completed! You can now rate ${merchantName}.`,
            },
            data: {
              type: 'order_completed',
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
          console.log(`✅ [CONFIRM DELIVERY] FCM sent to customer ${userId}. Message ID: ${result}`);
        }
      }
    } catch (error: any) {
      console.error(`❌ [CONFIRM DELIVERY] Error sending FCM to customer:`, error);
      console.error(`❌ [CONFIRM DELIVERY] Error code: ${error.code}, message: ${error.message}`);
    }

    // Send to merchant
    if (merchantData) {
      try {
        const merchantUserId = merchantData.user_id;
        console.log(`📱 [CONFIRM DELIVERY] Attempting to send FCM to merchant user ${merchantUserId}...`);
        
        const merchantUserDoc = await db.collection('users').doc(merchantUserId).get();
        
        if (!merchantUserDoc.exists) {
          console.log(`⚠️ [CONFIRM DELIVERY] Merchant user document not found: ${merchantUserId}`);
        } else {
          const merchantUserData = merchantUserDoc.data()!;
          const merchantToken = merchantUserData.fcm_token;

          if (!merchantToken) {
            console.log(`⚠️ [CONFIRM DELIVERY] Merchant user ${merchantUserId} has no FCM token`);
          } else {
            console.log(`📲 [CONFIRM DELIVERY] Sending FCM to merchant token: ${merchantToken.substring(0, 20)}...`);
            
            const result = await messaging.send({
              token: merchantToken,
              notification: {
                title: '💰 Payment Received',
                body: `Order completed! ₦${(orderData.escrow_amount || orderData.merchant_amount).toFixed(2)} has been credited to your merchant wallet.`,
              },
              data: {
                type: 'merchant_order_completed',
                order_id: data.orderId,
                amount: String(orderData.escrow_amount || orderData.merchant_amount),
                click_action: 'FLUTTER_NOTIFICATION_CLICK',
              },
              android: {
                priority: 'high',
                notification: {
                  channelId: 'merchant_orders',
                  sound: 'default',
                  priority: 'high',
                },
              },
            });
            console.log(`✅ [CONFIRM DELIVERY] FCM sent to merchant ${merchantUserId}. Message ID: ${result}`);
          }
        }
      } catch (error: any) {
        console.error(`❌ [CONFIRM DELIVERY] Error sending FCM to merchant:`, error);
        console.error(`❌ [CONFIRM DELIVERY] Error code: ${error.code}, message: ${error.message}`);
      }
    } else {
      console.log(`⚠️ [CONFIRM DELIVERY] Merchant data not found for merchant_id: ${orderData.merchant_id}`);
    }

    // Send to admin topic
    try {
      console.log(`📱 [CONFIRM DELIVERY] Attempting to send FCM to admin topic...`);
      
      const result = await messaging.send({
        topic: 'admin_order_notifications',
        notification: {
          title: '✅ Order Completed',
          body: `Order completed successfully. ₦${(orderData.escrow_amount || orderData.merchant_amount).toFixed(2)} released to ${merchantName}`,
        },
        data: {
          type: 'admin_order_completed',
          order_id: data.orderId,
          merchant_id: orderData.merchant_id,
          customer_id: userId,
          amount: String(orderData.escrow_amount || orderData.merchant_amount),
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
      console.log(`✅ [CONFIRM DELIVERY] FCM sent to admin topic. Message ID: ${result}`);
    } catch (error: any) {
      console.error(`❌ [CONFIRM DELIVERY] Error sending FCM to admin topic:`, error);
      console.error(`❌ [CONFIRM DELIVERY] Error code: ${error.code}, message: ${error.message}`);
    }

    console.log(`📢 [CONFIRM DELIVERY] Finished FCM notifications`);

    // ============================================================================
    // 8. RETURN SUCCESS
    // ============================================================================
    return {
      success: true,
      orderId: data.orderId,
      merchantPaid: orderData.escrow_amount || orderData.merchant_amount,
      newMerchantBalance: newMerchantBalance,
      message: 'Order completed successfully',
    };
  });

