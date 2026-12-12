/**
 * ============================================================================
 * PAYSCRIBE WEBHOOK HANDLER V2
 * ============================================================================
 * 
 * Clean, maintainable webhook handler for Payscribe bill payment events.
 * 
 * FEATURES:
 * - Signature verification (HMAC-SHA256)
 * - Duplicate prevention
 * - Event routing (success/failed)
 * - Automatic refunds on failure
 * - Push notifications
 * - Comprehensive logging
 * - Idempotency
 * 
 * ENDPOINTS:
 * - POST /webhooks/payscribe/v2
 * 
 * EVENTS HANDLED:
 * 1. bills.created - Bill payment initiated (LOGGING ONLY - doesn't change status)
 * 2. bills.payment.success - Payment completed successfully
 * 3. bills.status - Payment status update (success/failed)
 * 
 * SECURITY:
 * - Webhook signature verification using HMAC-SHA256
 * - Header: X-Payscribe-Signature
 * - Formula: HMAC-SHA256(secret_key, raw_request_body)
 * 
 * ============================================================================
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import * as crypto from 'crypto';
import { TransactionStatus } from '../../types/stroWallet.types';

const db = admin.firestore();

// ============================================================================
// TYPES
// ============================================================================

/**
 * Payscribe webhook event types
 */
type PayscribeEvent = 'bills.created' | 'bills.payment.success' | 'bills.status';

/**
 * Payscribe webhook status values
 */
type PayscribeStatus = 'success' | 'successful' | 'completed' | 'failed' | 'failure' | 'error' | 'pending' | 'processing';

/**
 * Base webhook payload structure
 */
interface PayscribeWebhookPayload {
  event: PayscribeEvent;
  trans_id: string;        // Payscribe's transaction ID
  ref: string;             // Our transaction reference
  service: string;         // dstv, electricity, airtime, etc.
  amount: number;
  currency: string;        // NGN, USD, etc.
  status: PayscribeStatus;
  created_at: string;
  customer_id?: string;    // Payscribe customer ID
  reason?: string;         // Failure reason
}

/**
 * Created event payload (initial webhook when bill is created)
 */
interface PayscribeCreatedPayload extends Omit<PayscribeWebhookPayload, 'event'> {
  event_type: 'bills.created';
  event_id: string;
  category: string;
  discount?: number;
  processed?: Array<{
    amount: number;
    id: string;
    number: string;
    response: string;
    product: string;
    ref: string;
    total_charge: number;
    trans_id: string;
    transaction_status: string;
  }>;
  product?: string;
  total_charge?: number;
}

/**
 * Success event payload
 */
interface PayscribeSuccessPayload extends PayscribeWebhookPayload {
  event: 'bills.payment.success';
}

/**
 * Status event payload  
 */
interface PayscribeStatusPayload extends PayscribeWebhookPayload {
  event: 'bills.status';
  reason?: string;
}

/**
 * Response sent back to Payscribe
 */
interface WebhookResponse {
  success: boolean;
  transaction_id?: string;
  status?: TransactionStatus;
  message?: string;
}

// ============================================================================
// SECURITY: SIGNATURE VERIFICATION
// ============================================================================

/**
 * Verify webhook signature to ensure request is from Payscribe
 * 
 * @param rawBody - Raw request body as string
 * @param signature - Signature from X-Payscribe-Signature header
 * @param secretKey - Payscribe secret key
 * @returns true if signature is valid
 */
function verifyWebhookSignature(
  rawBody: string,
  signature: string,
  secretKey: string
): boolean {
  try {
    // Create HMAC using secret key
    const hmac = crypto.createHmac('sha256', secretKey);
    hmac.update(rawBody);
    const computedSignature = hmac.digest('hex');
    
    // Convert to buffers for timing-safe comparison
    const signatureBuffer = Buffer.from(signature, 'hex');
    const computedBuffer = Buffer.from(computedSignature, 'hex');
    
    // Check lengths match
    if (signatureBuffer.length !== computedBuffer.length) {
      console.error('❌ Signature length mismatch');
      return false;
    }
    
    // Timing-safe comparison to prevent timing attacks
    const isValid = crypto.timingSafeEqual(signatureBuffer, computedBuffer);
    
    if (isValid) {
      console.log('✅ Webhook signature verified');
    } else {
      console.error('❌ Webhook signature invalid');
    }
    
    return isValid;
  } catch (error) {
    console.error('❌ Error verifying signature:', error);
    return false;
  }
}

// ============================================================================
// HELPERS: TRANSACTION LOOKUP
// ============================================================================

/**
 * Find transaction by reference or Payscribe trans_id
 * 
 * @param ourRef - Our transaction reference
 * @param payscribeId - Payscribe transaction ID
 * @returns Transaction document or null
 */
async function findTransaction(
  ourRef: string,
  payscribeId: string
): Promise<FirebaseFirestore.DocumentSnapshot | null> {
  try {
    // Try our reference first (fastest)
    if (ourRef) {
      const doc = await db.collection('bill_payment_transactions').doc(ourRef).get();
      if (doc.exists) {
        console.log(`✅ Found transaction by reference: ${ourRef}`);
        return doc;
      }
    }
    
    // Try Payscribe ID
    if (payscribeId) {
      const query = await db.collection('bill_payment_transactions')
        .where('payscribe_reference', '==', payscribeId)
        .limit(1)
        .get();
      
      if (!query.empty) {
        console.log(`✅ Found transaction by Payscribe ID: ${payscribeId}`);
        return query.docs[0];
      }
    }
    
    console.error(`❌ Transaction not found: ref=${ourRef}, payscribe_id=${payscribeId}`);
    return null;
  } catch (error) {
    console.error('❌ Error finding transaction:', error);
    return null;
  }
}

/**
 * Check if webhook was already processed (idempotency)
 * 
 * @param transactionId - Transaction document ID
 * @param webhookEvent - Event type
 * @param payscribeId - Payscribe transaction ID
 * @returns true if already processed
 */
async function isWebhookDuplicate(
  transactionId: string,
  webhookEvent: string,
  payscribeId: string
): Promise<boolean> {
  try {
    const webhookLog = await db.collection('webhook_logs')
      .where('transaction_id', '==', transactionId)
      .where('event', '==', webhookEvent)
      .where('payscribe_trans_id', '==', payscribeId)
      .limit(1)
      .get();
    
    if (!webhookLog.empty) {
      console.warn(`⚠️ Duplicate webhook detected: ${webhookEvent} for ${transactionId}`);
      return true;
    }
    
    return false;
  } catch (error) {
    console.error('❌ Error checking duplicate:', error);
    return false; // Fail open to avoid blocking legitimate webhooks
  }
}

/**
 * Log webhook for debugging and duplicate detection
 * 
 * @param payload - Webhook payload
 * @param transactionId - Transaction ID
 * @param success - Whether processing succeeded
 */
async function logWebhook(
  payload: PayscribeWebhookPayload,
  transactionId: string | null,
  success: boolean
): Promise<void> {
  try {
    await db.collection('webhook_logs').add({
      event: payload.event,
      payscribe_trans_id: payload.trans_id,
      our_reference: payload.ref,
      transaction_id: transactionId,
      status: payload.status,
      service: payload.service,
      amount: payload.amount,
      success,
      payload,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (error) {
    console.error('❌ Error logging webhook:', error);
    // Don't fail webhook processing if logging fails
  }
}

// ============================================================================
// HELPERS: NOTIFICATIONS
// ============================================================================

/**
 * Send push notification to user about transaction status
 * 
 * @param userId - User ID
 * @param status - success or failed
 * @param service - Service type (airtime, data, etc.)
 * @param amount - Amount
 * @param recipient - Recipient (phone, meter number, etc.)
 */
async function sendNotification(
  userId: string,
  status: 'success' | 'failed',
  service: string,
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

    // Format service name
    const serviceName = service.charAt(0).toUpperCase() + service.slice(1);
    
    // Build notification
    const isSuccess = status === 'success';
    const title = isSuccess ? `${serviceName} Successful` : `${serviceName} Failed`;
    const body = isSuccess
      ? `₦${amount} ${serviceName.toLowerCase()} to ${recipient} completed successfully`
      : `₦${amount} ${serviceName.toLowerCase()} to ${recipient} failed. Your wallet has been refunded.`;

    // Send notification
    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title,
        body,
      },
      data: {
        type: 'bill_payment_update',
        status,
        service,
        amount: amount.toString(),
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

    console.log(`✅ Notification sent to user: ${userId}`);
  } catch (error) {
    console.error('❌ Error sending notification:', error);
    // Don't fail webhook if notification fails
  }
}

// ============================================================================
// HELPERS: REFUNDS
// ============================================================================

/**
 * Refund failed transaction to user's wallet
 * 
 * @param userId - User ID
 * @param amount - Amount to refund
 * @param transactionId - Transaction ID
 * @param reason - Failure reason
 */
async function refundTransaction(
  userId: string,
  amount: number,
  transactionId: string,
  reason: string
): Promise<void> {
  try {
    console.log(`💸 Refunding ${amount} to user ${userId} for transaction ${transactionId}`);
    
    await db.runTransaction(async (transaction) => {
      const balanceRef = db.collection('wallet_balances').doc(userId);
      const balanceDoc = await transaction.get(balanceRef);

      let currentBalance = 0;
      if (balanceDoc.exists) {
        currentBalance = balanceDoc.data()?.balance || 0;
      }

      const newBalance = currentBalance + amount;

      // Update balance
      transaction.set(
        balanceRef,
        {
          balance: newBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      // Record refund transaction
      const refundRef = db.collection('wallet_transactions').doc();
      transaction.set(refundRef, {
        id: refundRef.id,
        user_id: userId,
        type: 'credit',
        amount: amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference: `REFUND_${transactionId}`,
        source: 'refund',
        status: 'completed',
        description: `Refund for failed bill payment: ${reason}`,
        metadata: {
          original_transaction: transactionId,
          reason,
        },
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`✅ Refunded ₦${amount} to user ${userId}. New balance: ₦${newBalance}`);
    });
  } catch (error) {
    console.error('❌ Error processing refund:', error);
    throw error; // Re-throw to mark webhook as failed
  }
}

// ============================================================================
// STATUS MAPPING
// ============================================================================

/**
 * Map Payscribe status to our TransactionStatus enum
 * 
 * @param webhookStatus - Status from webhook
 * @returns Our TransactionStatus and whether to refund
 */
function mapStatus(webhookStatus: PayscribeStatus): {
  status: TransactionStatus;
  shouldRefund: boolean;
  shouldNotify: boolean;
  isFinal: boolean;
} {
  const normalized = webhookStatus.toString().toLowerCase();
  
  // Success states
  if (normalized === 'success' || normalized === 'successful' || normalized === 'completed') {
    return {
      status: TransactionStatus.COMPLETED,
      shouldRefund: false,
      shouldNotify: true,
      isFinal: true,
    };
  }
  
  // Failure states
  if (normalized === 'failed' || normalized === 'failure' || normalized === 'error') {
    return {
      status: TransactionStatus.FAILED,
      shouldRefund: true,
      shouldNotify: true,
      isFinal: true,
    };
  }
  
  // Pending/Processing states
  return {
    status: TransactionStatus.PENDING,
    shouldRefund: false,
    shouldNotify: false,
    isFinal: false,
  };
}

// ============================================================================
// EVENT HANDLERS
// ============================================================================

/**
 * Handle bills.created event
 * 
 * This is the INITIAL webhook when a bill payment is created.
 * Status is usually "processing" - we just log it and DON'T change transaction status.
 * Wait for bills.payment.success or bills.status for final status.
 */
async function handleBillCreated(
  payload: any,
  transactionDoc: FirebaseFirestore.DocumentSnapshot
): Promise<WebhookResponse> {
  const transactionId = transactionDoc.id;
  const transaction = transactionDoc.data()!;
  
  console.log(`📝 Processing CREATED webhook for: ${transactionId}`);
  console.log(`   Status: ${payload.transaction_status || 'processing'}`);
  console.log(`   This is LOGGING ONLY - waiting for final status webhook`);
  
  // Update transaction with Payscribe reference if not already set
  const updates: any = {
    payscribe_status: payload.transaction_status || 'processing',
    payscribe_message: 'Bill payment created - processing',
    webhook_received_at: admin.firestore.Timestamp.now(),
  };
  
  // Set payscribe_reference if not already set
  if (!transaction.payscribe_reference && payload.trans_id) {
    updates.payscribe_reference = payload.trans_id;
  }
  
  await db.collection('bill_payment_transactions').doc(transactionId).update(updates);
  
  console.log(`✅ CREATED webhook logged: ${transactionId}`);
  console.log(`   Transaction status remains: ${transaction.status}`);
  console.log(`   Waiting for bills.payment.success or bills.status webhook`);
  
  return {
    success: true,
    transaction_id: transactionId,
    status: transaction.status, // Keep current status
    message: 'Bill created - awaiting final status',
  };
}

/**
 * Handle bills.payment.success event
 */
async function handlePaymentSuccess(
  payload: PayscribeSuccessPayload,
  transactionDoc: FirebaseFirestore.DocumentSnapshot
): Promise<WebhookResponse> {
  const transactionId = transactionDoc.id;
  const transaction = transactionDoc.data()!;
  
  console.log(`✅ Processing SUCCESS webhook for: ${transactionId}`);
  
  // Check if already completed
  if (transaction.status === TransactionStatus.COMPLETED) {
    console.log(`⚠️ Transaction already completed: ${transactionId}`);
    return {
      success: true,
      transaction_id: transactionId,
      status: TransactionStatus.COMPLETED,
      message: 'Already completed',
    };
  }
  
  // Update transaction
  await db.collection('bill_payment_transactions').doc(transactionId).update({
    status: TransactionStatus.COMPLETED,
    payscribe_status: payload.status,
    payscribe_message: 'Payment successful',
    webhook_received_at: admin.firestore.Timestamp.now(),
    completed_at: admin.firestore.Timestamp.now(),
    requires_review: false,
  });
  
  // Send notification
  await sendNotification(
    transaction.user_id,
    'success',
    transaction.category || payload.service,
    transaction.amount,
    transaction.recipient || 'account'
  );
  
  console.log(`✅ SUCCESS webhook processed: ${transactionId}`);
  
  return {
    success: true,
    transaction_id: transactionId,
    status: TransactionStatus.COMPLETED,
  };
}

/**
 * Handle bills.status event
 */
async function handleStatusUpdate(
  payload: PayscribeStatusPayload,
  transactionDoc: FirebaseFirestore.DocumentSnapshot
): Promise<WebhookResponse> {
  const transactionId = transactionDoc.id;
  const transaction = transactionDoc.data()!;
  
  console.log(`📝 Processing STATUS webhook for: ${transactionId}, status: ${payload.status}`);
  
  // Check if already finalized
  if (transaction.status === TransactionStatus.COMPLETED || 
      transaction.status === TransactionStatus.FAILED) {
    console.log(`⚠️ Transaction already finalized: ${transaction.status}`);
    return {
      success: true,
      transaction_id: transactionId,
      status: transaction.status,
      message: 'Already finalized',
    };
  }
  
  // Map status
  const { status: newStatus, shouldRefund, shouldNotify, isFinal } = mapStatus(payload.status);
  
  if (!isFinal) {
    console.log(`⚠️ Status still not final: ${payload.status}`);
    return {
      success: true,
      transaction_id: transactionId,
      message: 'Status not final yet',
    };
  }
  
  // Update transaction
  await db.collection('bill_payment_transactions').doc(transactionId).update({
    status: newStatus,
    payscribe_status: payload.status,
    payscribe_message: payload.reason || 'Status updated via webhook',
    webhook_received_at: admin.firestore.Timestamp.now(),
    requires_review: false,
    ...(newStatus === TransactionStatus.COMPLETED && {
      completed_at: admin.firestore.Timestamp.now(),
    }),
  });
  
  // Handle refund if failed
  if (shouldRefund) {
    console.log(`💸 Transaction failed, initiating refund: ${transactionId}`);
    
    const refundAmount = transaction.total_charged || transaction.amount;
    await refundTransaction(
      transaction.user_id,
      refundAmount,
      transactionId,
      payload.reason || 'Service provider error'
    );
    
    // Refund ZealPoints if used
    const zealPointsUsed = transaction.zealpoints_used || 0;
    if (zealPointsUsed > 0) {
      // Award back the points
      await db.collection('zealpoint_transactions').add({
        user_id: transaction.user_id,
        type: 'earned',
        points: zealPointsUsed,
        source: 'refund',
        description: `Refund for failed ${transaction.category} payment`,
        transaction_id: transactionId,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      // Update user's points balance
      const userRef = db.collection('users').doc(transaction.user_id);
      await userRef.update({
        zealpoints: admin.firestore.FieldValue.increment(zealPointsUsed),
      });
      
      console.log(`✅ Refunded ${zealPointsUsed} ZealPoints to user`);
    }
  }
  
  // Send notification
  if (shouldNotify) {
    await sendNotification(
      transaction.user_id,
      newStatus === TransactionStatus.COMPLETED ? 'success' : 'failed',
      transaction.category || payload.service,
      transaction.amount,
      transaction.recipient || 'account'
    );
  }
  
  console.log(`✅ STATUS webhook processed: ${transactionId}, new status: ${newStatus}`);
  
  return {
    success: true,
    transaction_id: transactionId,
    status: newStatus,
  };
}

// ============================================================================
// MAIN WEBHOOK HANDLER
// ============================================================================

/**
 * Payscribe webhook handler (called by master webhook)
 * This is NOT a standalone endpoint - it's called by masterWebhook.ts
 */
export async function payscribeWebhookHandler(
  req: functions.https.Request,
  res: functions.Response
): Promise<void> {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('📥 PAYSCRIBE WEBHOOK RECEIVED');
  console.log('═══════════════════════════════════════════════════════════');
  console.log('Method:', req.method);
  console.log('Headers:', JSON.stringify(req.headers, null, 2));
  console.log('Body:', JSON.stringify(req.body, null, 2));
  console.log('═══════════════════════════════════════════════════════════');

  // Only accept POST
  if (req.method !== 'POST') {
    console.log('❌ Invalid method:', req.method);
    res.status(405).json({ error: 'Method Not Allowed' });
    return;
  }

  try {
    // ========================================================================
    // STEP 1: Get secret key
    // ========================================================================
    const secretKey = functions.config().payscribe?.secret_key;
    
    if (!secretKey) {
      console.error('❌ Payscribe secret key not configured');
      res.status(500).json({ error: 'Server configuration error' });
      return;
    }

    // ========================================================================
    // STEP 2: Verify signature
    // ========================================================================
    const signature = req.get('X-Payscribe-Signature') || 
                     req.get('x-payscribe-signature') || '';
    const rawBody = JSON.stringify(req.body);
    
    if (!signature) {
      console.error('❌ Missing webhook signature');
      res.status(401).json({ error: 'Missing signature' });
      return;
    }
    
    const isValid = verifyWebhookSignature(rawBody, signature, secretKey);
    
    if (!isValid) {
      console.error('❌ Invalid webhook signature');
      res.status(401).json({ error: 'Invalid signature' });
      return;
    }

    // ========================================================================
    // STEP 3: Parse payload
    // ========================================================================
    const payload: PayscribeWebhookPayload = req.body;
    
    if (!payload.event || !payload.trans_id || !payload.ref) {
      console.error('❌ Invalid payload structure');
      res.status(400).json({ error: 'Invalid payload' });
      return;
    }

    console.log(`📝 Event: ${payload.event}`);
    console.log(`📝 Payscribe ID: ${payload.trans_id}`);
    console.log(`📝 Our Reference: ${payload.ref}`);
    console.log(`📝 Status: ${payload.status}`);

    // ========================================================================
    // STEP 4: Find transaction
    // ========================================================================
    const transactionDoc = await findTransaction(payload.ref, payload.trans_id);
    
    if (!transactionDoc) {
      console.error('❌ Transaction not found');
      await logWebhook(payload, null, false);
      res.status(404).json({ error: 'Transaction not found' });
      return;
    }
    
    const transactionId = transactionDoc.id;

    // ========================================================================
    // STEP 5: Check for duplicates
    // ========================================================================
    const isDuplicate = await isWebhookDuplicate(
      transactionId,
      payload.event,
      payload.trans_id
    );
    
    if (isDuplicate) {
      console.warn('⚠️ Duplicate webhook - already processed');
      res.status(200).json({ 
        success: true, 
        message: 'Already processed' 
      });
      return;
    }

    // ========================================================================
    // STEP 6: Route to event handler
    // ========================================================================
    let result: WebhookResponse;
    
    // Extract event type (handle both 'event' and 'event_type' fields)
    const eventType = payload.event || (req.body as any).event_type;
    
    switch (eventType) {
      case 'bills.created':
        result = await handleBillCreated(req.body, transactionDoc);
        break;
        
      case 'bills.payment.success':
        result = await handlePaymentSuccess(payload as PayscribeSuccessPayload, transactionDoc);
        break;
        
      case 'bills.status':
        result = await handleStatusUpdate(payload as PayscribeStatusPayload, transactionDoc);
        break;
        
      default:
        console.warn(`⚠️ Unhandled event type: ${eventType}`);
        await logWebhook(payload, transactionId, false);
        res.status(200).json({ message: 'Event type not handled' });
        return;
    }

    // ========================================================================
    // STEP 7: Log webhook
    // ========================================================================
    await logWebhook(payload, transactionId, true);

    // ========================================================================
    // STEP 8: Respond
    // ========================================================================
    console.log('═══════════════════════════════════════════════════════════');
    console.log('✅ WEBHOOK PROCESSED SUCCESSFULLY');
    console.log('═══════════════════════════════════════════════════════════');
    
    res.status(200).json(result);

  } catch (error: any) {
    console.error('═══════════════════════════════════════════════════════════');
    console.error('❌ WEBHOOK PROCESSING ERROR');
    console.error('═══════════════════════════════════════════════════════════');
    console.error(error);
    console.error('═══════════════════════════════════════════════════════════');
    
    res.status(500).json({ 
      error: 'Internal server error',
      message: error.message 
    });
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

// Export handler function (for master webhook)
// Note: Function is declared above as payscribeWebhookHandler

// Legacy standalone endpoint (deprecated - use master webhook)
export const payscribeWebhookV2 = functions.https.onRequest(payscribeWebhookHandler);

export default {
  payscribeWebhookHandler,
  payscribeWebhookV2, // Legacy
};
