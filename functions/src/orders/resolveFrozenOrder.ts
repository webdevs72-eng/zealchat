import * as functions from 'firebase-functions/v2';
import * as admin from 'firebase-admin';
import { OrderStatus } from './types';

const db = admin.firestore();

interface ResolveFrozenOrderData {
  orderId: string;
  resolution: 'complete' | 'refund' | 'partial_refund';
  adminNotes?: string;
  partialRefundAmount?: number; // For partial_refund option
}

/**
 * HTTPS Callable function for admins to resolve frozen orders
 * Resolutions:
 * - complete: Release escrow to merchant, mark order as completed
 * - refund: Refund escrow to customer, mark order as cancelled
 * - partial_refund: Partial refund to customer, rest to merchant
 */
export const resolveFrozenOrder = functions.https.onCall(
  {
    region: 'europe-west1',
  },
  async (request) => {
    const data = request.data as ResolveFrozenOrderData;
    const uid = request.auth?.uid;

    console.log(`🛠️ [RESOLVE FROZEN] Admin ${uid} resolving order ${data.orderId}`);

    // Verify admin authentication
    if (!uid) {
      console.error('❌ [RESOLVE FROZEN] No authentication');
      throw new functions.https.HttpsError(
        'unauthenticated',
        'You must be authenticated to resolve frozen orders'
      );
    }

    // Check if user is admin
    const isAdmin = await checkAdminStatus(uid);
    if (!isAdmin) {
      console.error(`❌ [RESOLVE FROZEN] User ${uid} is not an admin`);
      throw new functions.https.HttpsError(
        'permission-denied',
        'Only admins can resolve frozen orders'
      );
    }

    // Validate input
    if (!data.orderId || !data.resolution) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'orderId and resolution are required'
      );
    }

    if (!['complete', 'refund', 'partial_refund'].includes(data.resolution)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Invalid resolution type. Must be: complete, refund, or partial_refund'
      );
    }

    if (data.resolution === 'partial_refund' && !data.partialRefundAmount) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'partialRefundAmount is required for partial_refund resolution'
      );
    }

    try {
      // Get order
      const orderRef = db.collection('orders').doc(data.orderId);
      const orderDoc = await orderRef.get();

      if (!orderDoc.exists) {
        throw new functions.https.HttpsError('not-found', 'Order not found');
      }

      const order = orderDoc.data()!;

      // Verify order is frozen
      if (order.status !== 'frozen') {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Order is not frozen. Current status: ${order.status}`
        );
      }

      console.log(`🔄 [RESOLVE FROZEN] Resolving with: ${data.resolution}`);

      const now = admin.firestore.Timestamp.now();
      const batch = db.batch();

      // Handle resolution based on type
      switch (data.resolution) {
        case 'complete':
          await resolveAsComplete(batch, orderRef, order, uid, data.adminNotes, now);
          break;

        case 'refund':
          await resolveAsRefund(batch, orderRef, order, uid, data.adminNotes, now);
          break;

        case 'partial_refund':
          await resolveAsPartialRefund(
            batch,
            orderRef,
            order,
            uid,
            data.adminNotes,
            data.partialRefundAmount!,
            now
          );
          break;
      }

      // Commit all changes
      await batch.commit();

      // Send FCM notifications
      await sendResolutionNotifications(order, data.orderId, data.resolution, data.adminNotes);

      console.log(`✅ [RESOLVE FROZEN] Order ${data.orderId} resolved as ${data.resolution}`);

      return {
        success: true,
        message: `Order resolved: ${data.resolution}`,
        orderId: data.orderId,
        resolution: data.resolution,
      };
    } catch (error: any) {
      console.error(`❌ [RESOLVE FROZEN] Error:`, error);
      
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      
      throw new functions.https.HttpsError('internal', error.message || 'Failed to resolve frozen order');
    }
  }
);

/**
 * Check if user is an admin
 */
async function checkAdminStatus(uid: string): Promise<boolean> {
  try {
    // Check admins collection
    const adminDoc = await db.collection('admins').doc(uid).get();
    if (adminDoc.exists) {
      return true;
    }

    // Check users collection for is_admin flag
    const userDoc = await db.collection('users').doc(uid).get();
    if (userDoc.exists && userDoc.data()?.is_admin === true) {
      return true;
    }

    return false;
  } catch (error) {
    console.error('Error checking admin status:', error);
    return false;
  }
}

/**
 * Resolve as complete - Release escrow to merchant
 */
async function resolveAsComplete(
  batch: admin.firestore.WriteBatch,
  orderRef: admin.firestore.DocumentReference,
  order: any,
  adminId: string,
  notes: string | undefined,
  now: admin.firestore.Timestamp
) {
  // Update order to completed
  batch.update(orderRef, {
    status: OrderStatus.COMPLETED,
    delivered_at: now,
    completed_at: now,
    resolution: 'complete',
    resolved_by: adminId,
    admin_notes: notes || 'Admin verified delivery and released payment to merchant',
    resolved_at: now,
    updated_at: now,
  });

  // Credit merchant wallet
  const merchantWalletRef = db.collection('merchant_wallets').doc(order.merchant_id);
  batch.set(
    merchantWalletRef,
    {
      merchant_id: order.merchant_id,
      balance: admin.firestore.FieldValue.increment(order.total_amount),
      total_earnings: admin.firestore.FieldValue.increment(order.total_amount),
      orders_completed: admin.firestore.FieldValue.increment(1),
      updated_at: now,
    },
    { merge: true }
  );

  // Create merchant transaction record
  const txRef = db.collection('merchant_wallet_transactions').doc();
  batch.set(txRef, {
    merchant_id: order.merchant_id,
    type: 'order_payment',
    amount: order.total_amount,
    balance_before: 0, // Will be calculated
    balance_after: 0, // Will be calculated
    description: `Payment for completed order (admin resolved)`,
    reference: order.id,
    metadata: {
      order_id: order.id,
      customer_id: order.user_id,
      product_id: order.product_id,
      resolution_type: 'admin_complete',
      resolved_by: adminId,
    },
    created_at: now,
  });

  console.log(`💰 [RESOLVE COMPLETE] Released ₦${order.total_amount} to merchant ${order.merchant_id}`);
}

/**
 * Resolve as refund - Refund escrow to customer
 */
async function resolveAsRefund(
  batch: admin.firestore.WriteBatch,
  orderRef: admin.firestore.DocumentReference,
  order: any,
  adminId: string,
  notes: string | undefined,
  now: admin.firestore.Timestamp
) {
  // Update order to cancelled
  batch.update(orderRef, {
    status: OrderStatus.CANCELLED,
    cancelled_at: now,
    cancellation_reason: 'Admin resolved frozen order - Full refund issued',
    resolution: 'refund',
    resolved_by: adminId,
    admin_notes: notes || 'Admin issued full refund to customer',
    resolved_at: now,
    updated_at: now,
  });

  // Refund customer wallet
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
  const txRef = db.collection('wallet_transactions').doc();
  batch.set(txRef, {
    user_id: order.user_id,
    type: 'order_refund',
    amount: order.total_amount,
    description: `Full refund for frozen order (admin resolved)`,
    reference: order.id,
    metadata: {
      order_id: order.id,
      merchant_id: order.merchant_id,
      resolution_type: 'admin_refund',
      resolved_by: adminId,
    },
    created_at: now,
  });

  console.log(`💸 [RESOLVE REFUND] Refunded ₦${order.total_amount} to customer ${order.user_id}`);
}

/**
 * Resolve as partial refund - Split payment between customer and merchant
 */
async function resolveAsPartialRefund(
  batch: admin.firestore.WriteBatch,
  orderRef: admin.firestore.DocumentReference,
  order: any,
  adminId: string,
  notes: string | undefined,
  refundAmount: number,
  now: admin.firestore.Timestamp
) {
  // Validate amounts
  if (refundAmount <= 0 || refundAmount >= order.total_amount) {
    throw new functions.https.HttpsError(
      'invalid-argument',
      'Partial refund amount must be between 0 and total order amount'
    );
  }

  const merchantAmount = order.total_amount - refundAmount;

  // Update order to completed with partial refund
  batch.update(orderRef, {
    status: OrderStatus.COMPLETED,
    delivered_at: now,
    completed_at: now,
    resolution: 'partial_refund',
    resolved_by: adminId,
    admin_notes: notes || `Admin issued partial refund. Customer: ₦${refundAmount}, Merchant: ₦${merchantAmount}`,
    partial_refund_amount: refundAmount,
    merchant_payment_amount: merchantAmount,
    resolved_at: now,
    updated_at: now,
  });

  // Refund customer
  const customerWalletRef = db.collection('wallet_balances').doc(order.user_id);
  batch.set(
    customerWalletRef,
    {
      balance: admin.firestore.FieldValue.increment(refundAmount),
      updated_at: now,
    },
    { merge: true }
  );

  // Create customer refund transaction
  const customerTxRef = db.collection('wallet_transactions').doc();
  batch.set(customerTxRef, {
    user_id: order.user_id,
    type: 'order_partial_refund',
    amount: refundAmount,
    description: `Partial refund for frozen order (admin resolved)`,
    reference: order.id,
    metadata: {
      order_id: order.id,
      merchant_id: order.merchant_id,
      merchant_amount: merchantAmount,
      resolution_type: 'admin_partial_refund',
      resolved_by: adminId,
    },
    created_at: now,
  });

  // Pay merchant
  const merchantWalletRef = db.collection('merchant_wallets').doc(order.merchant_id);
  batch.set(
    merchantWalletRef,
    {
      merchant_id: order.merchant_id,
      balance: admin.firestore.FieldValue.increment(merchantAmount),
      total_earnings: admin.firestore.FieldValue.increment(merchantAmount),
      orders_completed: admin.firestore.FieldValue.increment(1),
      updated_at: now,
    },
    { merge: true }
  );

  // Create merchant transaction
  const merchantTxRef = db.collection('merchant_wallet_transactions').doc();
  batch.set(merchantTxRef, {
    merchant_id: order.merchant_id,
    type: 'order_partial_payment',
    amount: merchantAmount,
    balance_before: 0,
    balance_after: 0,
    description: `Partial payment for frozen order (admin resolved)`,
    reference: order.id,
    metadata: {
      order_id: order.id,
      customer_id: order.user_id,
      product_id: order.product_id,
      customer_refund_amount: refundAmount,
      resolution_type: 'admin_partial_refund',
      resolved_by: adminId,
    },
    created_at: now,
  });

  console.log(
    `💰 [RESOLVE PARTIAL] Customer refund: ₦${refundAmount}, Merchant payment: ₦${merchantAmount}`
  );
}

/**
 * Send FCM notifications about resolution to all parties
 */
async function sendResolutionNotifications(
  order: any,
  orderId: string,
  resolution: string,
  notes?: string
) {
  try {
    const [customerDoc, merchantDoc] = await Promise.all([
      db.collection('users').doc(order.user_id).get(),
      db.collection('users').doc(order.merchant_id).get(),
    ]);

    const customerToken = customerDoc.data()?.fcm_token;
    const merchantToken = merchantDoc.data()?.fcm_token;
    const orderRef = `ORD-${orderId.substring(0, 8).toUpperCase()}`;

    const promises: Promise<any>[] = [];

    // Customer notification
    if (customerToken) {
      let customerMessage = '';
      if (resolution === 'complete') {
        customerMessage = `Order ${orderRef} has been confirmed as delivered by admin. Thank you!`;
      } else if (resolution === 'refund') {
        customerMessage = `Order ${orderRef} has been refunded by admin. Amount credited to your wallet.`;
      } else {
        customerMessage = `Order ${orderRef} has been resolved by admin. Check details for payment breakdown.`;
      }

      promises.push(
        admin.messaging().send({
          token: customerToken,
          notification: {
            title: '✅ Order Resolved',
            body: customerMessage,
          },
          data: {
            type: 'frozen_order_resolved',
            order_id: orderId,
            resolution,
          },
        })
      );
    }

    // Merchant notification
    if (merchantToken) {
      let merchantMessage = '';
      if (resolution === 'complete') {
        merchantMessage = `Order ${orderRef} payment released by admin. Amount credited to your merchant wallet.`;
      } else if (resolution === 'refund') {
        merchantMessage = `Order ${orderRef} was refunded to customer by admin decision.`;
      } else {
        merchantMessage = `Order ${orderRef} resolved by admin. Partial payment credited to your wallet.`;
      }

      promises.push(
        admin.messaging().send({
          token: merchantToken,
          notification: {
            title: '✅ Order Resolved',
            body: merchantMessage,
          },
          data: {
            type: 'frozen_order_resolved',
            order_id: orderId,
            resolution,
          },
        })
      );
    }

    // Admin topic notification
    promises.push(
      admin.messaging().send({
        topic: 'admin_order_notifications',
        notification: {
          title: '✅ Frozen Order Resolved',
          body: `Order ${orderRef} resolved as: ${resolution}${notes ? ` - ${notes}` : ''}`,
        },
        data: {
          type: 'frozen_order_resolved',
          order_id: orderId,
          resolution,
        },
      })
    );

    await Promise.all(promises);
    console.log(`📱 [RESOLVE FCM] Sent notifications for order ${orderId}`);
  } catch (error) {
    console.error(`❌ [RESOLVE FCM] Failed for order ${orderId}:`, error);
  }
}
