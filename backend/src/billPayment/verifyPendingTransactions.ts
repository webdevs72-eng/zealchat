/**
 * Verify Pending Transactions
 * 
 * Scheduled function that runs every 10 minutes to check status of pending transactions
 * Uses Payscribe's verification API to check transaction status
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import { TransactionStatus } from '../types/stroWallet.types';
import { verifyTransactionPayscribe } from '../helpers/payscribeClient';
import { refundWallet } from '../helpers/transactionHelpers';
import { awardPoints, updateDailyStats } from '../helpers/zealpointHelper';

const db = admin.firestore();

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
      ? `${transactionType} Completed` 
      : `${transactionType} Failed`;
    
    const body = status === 'success'
      ? `₦${amount} ${transactionType.toLowerCase()} to ${recipient} has been confirmed!`
      : `₦${amount} ${transactionType.toLowerCase()} to ${recipient} failed. Refund processed.`;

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
// VERIFY SINGLE TRANSACTION
// ============================================================================

/**
 * Verify a single pending transaction
 */
async function verifySingleTransaction(
  transactionId: string,
  transaction: any
): Promise<void> {
  console.log(`🔍 Verifying transaction: ${transactionId}`);

  try {
    const payscribeRef = transaction.payscribe_reference || transactionId;
    
    // Call Payscribe verification API
    const verificationResult = await verifyTransactionPayscribe(payscribeRef);
    console.log(`📥 Verification result for ${transactionId}:`, JSON.stringify(verificationResult));

    // Extract status from verification response
    const verifiedStatus = (
      verificationResult.transaction_status || 
      verificationResult.status || 
      ''
    ).toString().toLowerCase();

    console.log(`📝 Verified status: "${verifiedStatus}"`);

    let newStatus: TransactionStatus | null = null;
    let shouldRefund = false;
    let shouldNotify = false;

    // Map verified status
    if (verifiedStatus === 'success' || 
        verifiedStatus === 'successful' || 
        verifiedStatus === 'completed' ||
        verifiedStatus === 'delivered' ||
        verificationResult.success === true) {
      
      newStatus = TransactionStatus.COMPLETED;
      shouldNotify = true;
      console.log(`✅ Transaction COMPLETED`);

    } else if (verifiedStatus === 'failed' || 
               verifiedStatus === 'failure' || 
               verifiedStatus === 'error' ||
               verifiedStatus === 'declined' ||
               verificationResult.success === false) {
      
      newStatus = TransactionStatus.FAILED;
      shouldRefund = true;
      shouldNotify = true;
      console.log(`❌ Transaction FAILED`);

    } else {
      // Still pending/unknown - check how long it's been pending
      const createdAt = transaction.created_at?.toDate();
      const now = new Date();
      const hoursPending = createdAt 
        ? (now.getTime() - createdAt.getTime()) / (1000 * 60 * 60)
        : 0;

      if (hoursPending > 24) {
        // After 24 hours, flag for admin review instead of auto-refunding
        console.log(`⏰ Transaction pending for ${hoursPending.toFixed(1)} hours - flagging for admin review`);
        
        await db.collection('bill_payment_transactions').doc(transactionId).update({
          requires_review: true,
          review_reason: `Pending for ${hoursPending.toFixed(1)} hours without status update`,
          flagged_at: admin.firestore.Timestamp.now(),
          verification_attempts: admin.firestore.FieldValue.increment(1),
          last_verification_at: admin.firestore.Timestamp.now(),
        });

        // Notify admins about long-pending transaction
        try {
          const { notifyAdmins } = await import('../helpers/adminNotificationHelper');
          
          const userDoc = await db.collection('users').doc(transaction.user_id).get();
          const userData = userDoc.data();
          const userName = `${userData?.firstName || ''} ${userData?.lastName || ''}`.trim() || 
                          userData?.phone_number || 
                          userData?.email?.split('@')[0] || 
                          'User';
          
          await notifyAdmins(
            'system_alerts',
            '⚠️ Transaction Needs Review',
            `${userName}'s ${transaction.category} payment (₦${transaction.amount}) has been pending for ${hoursPending.toFixed(0)} hours`,
            {
              user_id: transaction.user_id,
              user_name: userName,
              transaction_id: transactionId,
              category: transaction.category,
              amount: transaction.amount.toString(),
              recipient: transaction.recipient,
              hours_pending: hoursPending.toFixed(1),
              payscribe_reference: transaction.payscribe_reference,
              created_at: transaction.created_at?.toDate().toISOString(),
              reason: 'long_pending',
            }
          );

          console.log('✅ Admin notification sent for long-pending transaction');
        } catch (notifError) {
          console.warn('⚠️ Failed to send admin notification:', notifError);
        }

        return; // Don't auto-refund, let admin handle it
      } else {
        console.log(`⏳ Transaction still pending (${hoursPending.toFixed(1)} hours) - will retry later`);
        
        // Increment verification attempts
        await db.collection('bill_payment_transactions').doc(transactionId).update({
          verification_attempts: admin.firestore.FieldValue.increment(1),
          last_verification_at: admin.firestore.Timestamp.now(),
        });
        
        return; // Don't update status yet
      }
    }

    if (newStatus) {
      // Update transaction status
      await db.collection('bill_payment_transactions').doc(transactionId).update({
        status: newStatus,
        payscribe_status: verifiedStatus,
        payscribe_message: verificationResult.message || verificationResult.description || '',
        verified_at: admin.firestore.Timestamp.now(),
        verification_attempts: admin.firestore.FieldValue.increment(1),
        last_verification_at: admin.firestore.Timestamp.now(),
        requires_review: false,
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
          `Bill payment failed after verification: ${verificationResult.message || 'Service provider error'}`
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
      }

      // Send notification
      if (shouldNotify) {
        await sendStatusUpdateNotification(
          transaction.user_id,
          newStatus === TransactionStatus.COMPLETED ? 'success' : 'failed',
          transaction.category,
          transaction.amount,
          transaction.recipient
        );
      }
    }

  } catch (error: any) {
    console.error(`❌ Error verifying transaction ${transactionId}:`, error);
    
    // Increment failed verification attempts
    await db.collection('bill_payment_transactions').doc(transactionId).update({
      verification_attempts: admin.firestore.FieldValue.increment(1),
      last_verification_at: admin.firestore.Timestamp.now(),
      last_verification_error: error.message,
    });
  }
}

// ============================================================================
// SCHEDULED FUNCTION
// ============================================================================

/**
 * Scheduled function to verify pending transactions
 * Runs every 10 minutes
 */
export const verifyPendingTransactions = functions.pubsub
  .schedule('*/10 * * * *') // Every 10 minutes
  // .timeZone('Africa/Lagos') // Nigerian timezone - removed for Express compatibility
  .onRun(async (context: any) => {
    console.log('🔄 Starting pending transaction verification job');

    try {
      // Get all PENDING transactions created in the last 48 hours
      const twoDaysAgo = new Date();
      twoDaysAgo.setHours(twoDaysAgo.getHours() - 48);

      const pendingTransactions = await db.collection('bill_payment_transactions')
        .where('status', '==', TransactionStatus.PENDING)
        .where('created_at', '>=', admin.firestore.Timestamp.fromDate(twoDaysAgo))
        .limit(50) // Process max 50 at a time
        .get();

      console.log(`📊 Found ${pendingTransactions.size} pending transactions`);

      if (pendingTransactions.empty) {
        console.log('✅ No pending transactions to verify');
        return null;
      }

      // Verify each transaction sequentially (to avoid rate limiting)
      const verificationPromises: Promise<void>[] = [];
      
      for (const doc of pendingTransactions.docs) {
        const transaction = doc.data();
        verificationPromises.push(verifySingleTransaction(doc.id, transaction));
        
        // Add 1 second delay between verifications to avoid rate limiting
        await new Promise(resolve => setTimeout(resolve, 1000));
      }

      await Promise.allSettled(verificationPromises);

      console.log('✅ Pending transaction verification job completed');
      return null;

    } catch (error) {
      console.error('❌ Error in verification job:', error);
      return null;
    }
  });

// ============================================================================
// MANUAL VERIFICATION (Callable Function)
// ============================================================================

/**
 * Manually verify a specific transaction (for admin use)
 */
export const manuallyVerifyTransaction = functions.https.onCall(
  async (data: { transaction_id: string }, context) => {
    console.log('🔍 Manual verification requested');

    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // Verify admin role (optional - add admin check here if needed)
    // const userId = context.auth.uid;
    // const userDoc = await db.collection('users').doc(userId).get();
    // if (!userDoc.data()?.is_admin) {
    //   throw new functions.https.HttpsError(
    //     'permission-denied',
    //     'Admin access required'
    //   );
    // }

    const { transaction_id } = data;

    if (!transaction_id) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'transaction_id is required'
      );
    }

    try {
      // Get transaction
      const transactionDoc = await db.collection('bill_payment_transactions')
        .doc(transaction_id)
        .get();

      if (!transactionDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'Transaction not found'
        );
      }

      const transaction = transactionDoc.data()!;

      // Verify the transaction
      await verifySingleTransaction(transaction_id, transaction);

      // Return updated transaction
      const updatedDoc = await db.collection('bill_payment_transactions')
        .doc(transaction_id)
        .get();

      return {
        success: true,
        transaction: updatedDoc.data(),
      };

    } catch (error: any) {
      console.error('❌ Error in manual verification:', error);
      
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to verify transaction',
        error.message
      );
    }
  }
);

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  verifyPendingTransactions,
  manuallyVerifyTransaction,
};

