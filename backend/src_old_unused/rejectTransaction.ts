/**
 * Reject Transaction - Admin Action
 * 
 * Manually reject a pending transaction and refund user
 */

import * as admin from 'firebase-admin';
import { CallableContext, HttpsError } from '../types/callable.types';
import {
  TransactionStatus,
} from '../types/stroWallet.types';
import {
  refundWallet,
} from '../helpers/transactionHelpers';
import {
  awardPoints,
} from '../helpers/zealpointHelper';

const db = admin.firestore();

interface RejectTransactionRequest {
  transaction_id: string;
  resolution_note?: string;
}

interface RejectTransactionResponse {
  success: boolean;
  message: string;
  transaction_id: string;
}

/**
 * Reject a pending transaction and refund user
 */
export const rejectTransaction = async (
  data: RejectTransactionRequest,
  context: CallableContext
): Promise<RejectTransactionResponse> => {
  // Verify admin authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const adminId = context.auth.uid;

  // Verify admin role
  const adminDoc = await db.collection('users').doc(adminId).get();
  if (!adminDoc.exists || adminDoc.data()!.role !== 'admin') {
    throw new HttpsError(
      'permission-denied',
      'Only admins can reject transactions'
    );
  }

  const { transaction_id, resolution_note } = data;

  if (!transaction_id) {
    throw new HttpsError(
      'invalid-argument',
      'Transaction ID is required'
    );
  }

    console.log(`Admin ${adminId} rejecting transaction: ${transaction_id}`);

    try {
      // Get transaction
      const txnRef = db.collection('bill_payment_transactions').doc(transaction_id);
      const txnDoc = await txnRef.get();

      if (!txnDoc.exists) {
        throw new HttpsError(
          'not-found',
          'Transaction not found'
        );
      }

      const txn = txnDoc.data()!;

      // Verify transaction is pending
      if (txn.status !== TransactionStatus.PENDING && txn.status !== 'pending') {
        throw new HttpsError(
          'failed-precondition',
          `Transaction is ${txn.status}, not pending`
        );
      }

      const userId = txn.user_id;
      const totalCharged = txn.total_charged;
      const zealPointsUsed = txn.metadata?.zealpoints_used || 0;
      const originalAmount = txn.metadata?.original_amount || txn.amount;

      // Update transaction to FAILED
      await txnRef.update({
        status: TransactionStatus.FAILED,
        requires_review: false,
        admin_reviewed_by: adminId,
        admin_reviewed_at: admin.firestore.Timestamp.now(),
        admin_resolution_note: resolution_note || 'Manually rejected by admin',
        resolution_method: 'manual',
        error_message: 'Transaction rejected by admin after review',
      });

      console.log(`❌ Transaction ${transaction_id} marked as FAILED`);

      // Refund wallet
      await refundWallet(
        userId,
        totalCharged,
        transaction_id,
        `Transaction rejected: ${resolution_note || 'Admin review'}`
      );

      console.log(`💸 Refunded ₦${totalCharged} to user ${userId}`);

      // Refund ZealPoints if used
      if (zealPointsUsed > 0) {
        const category = txn.category;
        await awardPoints(
          db,
          userId,
          zealPointsUsed,
          category === 'data' ? 'data' : 'airtime',
          transaction_id,
          originalAmount
        );
        console.log(`💎 Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
      }

      // Send notification to user
      const userDoc = await db.collection('users').doc(userId).get();
      if (userDoc.exists) {
        const userData = userDoc.data()!;
        const fcmToken = userData.fcm_token || userData.fcmToken;

        if (fcmToken) {
          const categoryName = txn.category === 'data' ? 'Data Purchase' : 
                              txn.category === 'airtime' ? 'Airtime Purchase' : 
                              'Bill Payment';

          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: `${categoryName} Failed`,
              body: `Your transaction has been refunded. ₦${totalCharged} returned to your wallet.`,
            },
            data: {
              type: 'bill_payment',
              category: txn.category,
              transaction_id: transaction_id,
              status: 'refunded',
            },
            android: {
              priority: 'high',
              notification: {
                sound: 'default',
                channelId: 'bill_payments',
              },
            },
          });

          console.log(`✅ Refund notification sent to user ${userId}`);
        }
      }

      return {
        success: true,
        message: 'Transaction rejected and refunded successfully',
        transaction_id,
      };

    } catch (error: any) {
      console.error('Error rejecting transaction:', error);

      if (error instanceof HttpsError) {
        throw error;
      }

      throw new HttpsError(
        'internal',
        'Failed to reject transaction',
        error.message
      );
    }
  };
