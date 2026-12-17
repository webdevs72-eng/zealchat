/**
 * Payscribe Webhook Handler
 * 
 * Receives webhook callbacks from Payscribe when bill payment status changes
 * 
 * Event: bills.status
 * Payload:
 * {
 *   "event": "bills.status",
 *   "trans_id": "uuid",
 *   "ref": "your-ref",
 *   "service": "electricity",
 *   "amount": 2000,
 *   "currency": "NGN",
 *   "reason": "Operator error",
 *   "status": "failed|success|pending",
 *   "created_at": "2026-04-09T10:01:00Z"
 * }
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import * as crypto from 'crypto';
import { TransactionStatus } from '../types/stroWallet.types';
import { refundWallet } from '../helpers/transactionHelpers';
import { awardPoints, updateDailyStats } from '../helpers/zealpointHelper';
import { getPayscribeCredentials } from '../config/payscribeSecrets';
import { Environment } from '../constants/statuses';

const db = admin.firestore();

// ============================================================================
// WEBHOOK SIGNATURE VERIFICATION
// ============================================================================

/**
 * Verify webhook signature
 * Payscribe sends X-Payscribe-Signature header: HMAC-SHA256(secret_key, raw_request_body)
 */
function verifyWebhookSignature(
  rawBody: string,
  signature: string,
  secretKey: string
): boolean {
  try {
    const hmac = crypto.createHmac('sha256', secretKey);
    hmac.update(rawBody);
    const computedSignature = hmac.digest('hex');
    
    // Use timingSafeEqual to prevent timing attacks
    const signatureBuffer = Buffer.from(signature, 'hex');
    const computedBuffer = Buffer.from(computedSignature, 'hex');
    
    if (signatureBuffer.length !== computedBuffer.length) {
      return false;
    }
    
    return crypto.timingSafeEqual(signatureBuffer, computedBuffer);
  } catch (error) {
    console.error('Error verifying webhook signature:', error);
    return false;
  }
}

// ============================================================================
// NOTIFICATION HELPER
// ============================================================================

/**
 * Send push notification to user about transaction status update
 */
async function sendStatusUpdateNotification(
  userId: string,
  status: 'success' | 'failed',
  transactionType: string,
  amount: number,
  recipient: string
): Promise<void> {
  try {
    const userDoc = await db.collection('users').doc(userId).get();
    
    if (!userDoc.exists) {
      console.log(`⚠️ User not found: ${userId}`);
      return;
    }

    const userData = userDoc.data()!;
    const fcmToken = userData.fcm_token || userData.fcmToken;

    if (!fcmToken) {
      console.log(`⚠️ No FCM token for user: ${userId}`);
      return;
    }

    const title = status === 'success' 
      ? `${transactionType} Successful` 
      : `${transactionType} Failed`;
    
    const body = status === 'success'
      ? `₦${amount} ${transactionType.toLowerCase()} to ${recipient} completed successfully`
      : `₦${amount} ${transactionType.toLowerCase()} to ${recipient} failed. Your wallet has been refunded.`;

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title,
        body,
      },
      data: {
        type: 'bill_payment_update',
        status,
      },
      android: {
        priority: 'high',
        notification: {
          sound: 'default',
          channelId: 'bill_payments',
        },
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

    console.log(`✅ Status update notification sent to user: ${userId}`);
  } catch (error) {
    console.error('Error sending status update notification:', error);
  }
}

// ============================================================================
// WEBHOOK HANDLER
// ============================================================================

/**
 * Payscribe Webhook Endpoint (Express-compatible)
 * POST /webhooks/payscribe
 */
export async function payscribeWebhook(req: any, res: any): Promise<void> {
  console.log('📥 Payscribe webhook received');
  console.log('Method:', req.method);
  console.log('Headers:', JSON.stringify(req.headers));
  console.log('Body:', JSON.stringify(req.body));

  // Only accept POST requests
  if (req.method !== 'POST') {
    console.log('❌ Invalid method:', req.method);
    res.status(405).send('Method Not Allowed');
    return;
  }

  try {
    // Get Payscribe secret key from environment
    // Use LIVE credentials for webhooks (they come from production)
    const credentials = getPayscribeCredentials(Environment.LIVE);
    const secretKey = credentials.secretKey;
    
    if (!secretKey) {
      console.error('❌ Payscribe secret key not configured');
      res.status(500).send('Server configuration error');
      return;
    }

    // Verify webhook signature
    const signature = req.get('X-Payscribe-Signature') || req.get('x-payscribe-signature') || '';
    const rawBody = JSON.stringify(req.body);
    
    const isValid = verifyWebhookSignature(rawBody, signature, secretKey);
    
    if (!isValid) {
      console.error('❌ Invalid webhook signature');
      res.status(401).send('Invalid signature');
      return;
    }

    console.log('✅ Webhook signature verified');

    // Parse webhook payload
    const {
      event,
      trans_id: payscribeTransId,
      ref: ourReference,
      status: webhookStatus,
      reason,
    } = req.body;

    // Validate event type
    if (event !== 'bills.status') {
      console.log(`⚠️ Unhandled event type: ${event}`);
      res.status(200).send('Event type not handled');
      return;
    }

    console.log(`📝 Processing webhook: ref=${ourReference}, payscribe_id=${payscribeTransId}, status=${webhookStatus}`);

    // Find transaction by our reference OR payscribe trans_id
    let transactionDoc;
    
    // First try our reference
    if (ourReference) {
      transactionDoc = await db.collection('bill_payment_transactions').doc(ourReference).get();
    }
    
    // If not found, try payscribe reference
    if (!transactionDoc || !transactionDoc.exists) {
      const query = await db.collection('bill_payment_transactions')
        .where('payscribe_reference', '==', payscribeTransId)
        .limit(1)
        .get();
      
      if (!query.empty) {
        transactionDoc = query.docs[0];
      }
    }

    if (!transactionDoc || !transactionDoc.exists) {
      console.error(`❌ Transaction not found: ref=${ourReference}, payscribe_id=${payscribeTransId}`);
      res.status(404).send('Transaction not found');
      return;
    }

    const transaction = transactionDoc.data()!;
    const transactionId = transactionDoc.id;

    console.log(`✅ Found transaction: ${transactionId}, current status: ${transaction.status}`);

    // Only update if transaction is still PENDING or PROCESSING
    if (transaction.status === TransactionStatus.COMPLETED || transaction.status === TransactionStatus.FAILED) {
      console.log(`⚠️ Transaction already finalized: ${transaction.status}`);
      res.status(200).send('Transaction already finalized');
      return;
    }

    // Normalize webhook status
    const normalizedStatus = webhookStatus.toString().toLowerCase();
    
    let newStatus: TransactionStatus;
    let shouldRefund = false;
    let shouldNotify = false;

    // Map webhook status to our status
    if (normalizedStatus === 'success' || normalizedStatus === 'successful' || normalizedStatus === 'completed') {
      newStatus = TransactionStatus.COMPLETED;
      shouldNotify = true;
      console.log(`✅ Webhook confirms SUCCESS`);
    } else if (normalizedStatus === 'failed' || normalizedStatus === 'failure' || normalizedStatus === 'error') {
      newStatus = TransactionStatus.FAILED;
      shouldRefund = true;
      shouldNotify = true;
      console.log(`❌ Webhook confirms FAILURE`);
    } else {
      // Still pending/processing
      console.log(`⚠️ Webhook status still uncertain: ${webhookStatus}`);
      res.status(200).send('Status still pending');
      return;
    }

    // Update transaction status
    await db.collection('bill_payment_transactions').doc(transactionId).update({
      status: newStatus,
      payscribe_status: webhookStatus,
      payscribe_message: reason || 'Updated via webhook',
      webhook_received_at: admin.firestore.Timestamp.now(),
      requires_review: false, // Clear review flag
      completed_at: newStatus === TransactionStatus.COMPLETED 
        ? admin.firestore.Timestamp.now() 
        : null,
    });

    console.log(`✅ Transaction ${transactionId} updated to ${newStatus}`);

    // Handle refund if failed
    if (shouldRefund) {
      console.log(`💸 Refunding failed transaction: ${transactionId}`);
      
      const totalCharged = transaction.total_charged || transaction.amount;
      const userId = transaction.user_id;

      // Refund wallet
      await refundWallet(
        userId,
        totalCharged,
        transactionId,
        `Bill payment failed: ${reason || 'Service provider error'}`
      );

      // Refund ZealPoints if used
      const zealPointsUsed = transaction.zealpoints_used || 0;
      if (zealPointsUsed > 0) {
        await awardPoints(
          db,
          userId,
          zealPointsUsed,
          transaction.category.toLowerCase(),
          transactionId,
          transaction.amount
        );
        // Note: updateDailyStats doesn't support 'refunded' type, using 'earned' instead
        await updateDailyStats(db, 'earned', zealPointsUsed);
        console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
      }

      // Send failure notification
      if (shouldNotify) {
        await sendStatusUpdateNotification(
          userId,
          'failed',
          transaction.category,
          transaction.amount,
          transaction.recipient
        );
      }
    }

    // Handle success
    if (newStatus === TransactionStatus.COMPLETED && shouldNotify) {
      // Send success notification
      await sendStatusUpdateNotification(
        transaction.user_id,
        'success',
        transaction.category,
        transaction.amount,
        transaction.recipient
      );

      // Award ZealPoints if not already awarded
      // (Check if points were already awarded when initially marked as success)
      // This prevents double-awarding if webhook arrives after initial success
    }

    // Respond with 200 to acknowledge webhook
    res.status(200).json({
      success: true,
      transaction_id: transactionId,
      status: newStatus,
    });

  } catch (error: any) {
    console.error('❌ Error processing webhook:', error);
    res.status(500).send('Internal server error');
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  payscribeWebhook,
};
