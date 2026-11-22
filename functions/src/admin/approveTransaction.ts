/**
 * Approve Transaction - Admin Action
 * 
 * Manually approve a pending transaction after verification
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  TransactionStatus,
  BillCategory,
} from '../types/stroWallet.types';
import {
  awardPoints,
  updateDailyStats,
  getZealPointSettings,
  calculatePointsEarned,
} from '../helpers/zealpointHelper';
import {
  recordLedgerEntry,
} from '../helpers/transactionHelpers';

const db = admin.firestore();

interface ApproveTransactionRequest {
  transaction_id: string;
  resolution_note?: string;
}

interface ApproveTransactionResponse {
  success: boolean;
  message: string;
  transaction_id: string;
}

/**
 * Approve a pending transaction
 */
export const approveTransaction = functions.https.onCall(
  async (data: ApproveTransactionRequest, context): Promise<ApproveTransactionResponse> => {
    // Verify admin authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const adminId = context.auth.uid;

    // Verify admin role
    const adminDoc = await db.collection('users').doc(adminId).get();
    if (!adminDoc.exists || adminDoc.data()!.role !== 'admin') {
      throw new functions.https.HttpsError(
        'permission-denied',
        'Only admins can approve transactions'
      );
    }

    const { transaction_id, resolution_note } = data;

    if (!transaction_id) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Transaction ID is required'
      );
    }

    console.log(`Admin ${adminId} approving transaction: ${transaction_id}`);

    try {
      // Get transaction
      const txnRef = db.collection('bill_payment_transactions').doc(transaction_id);
      const txnDoc = await txnRef.get();

      if (!txnDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'Transaction not found'
        );
      }

      const txn = txnDoc.data()!;

      // Verify transaction is pending
      if (txn.status !== TransactionStatus.PENDING && txn.status !== 'pending') {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Transaction is ${txn.status}, not pending`
        );
      }

      // Update transaction to COMPLETED
      await txnRef.update({
        status: TransactionStatus.COMPLETED,
        completed_at: admin.firestore.Timestamp.now(),
        requires_review: false,
        admin_reviewed_by: adminId,
        admin_reviewed_at: admin.firestore.Timestamp.now(),
        admin_resolution_note: resolution_note || 'Manually approved by admin',
        resolution_method: 'manual',
      });

      console.log(`✅ Transaction ${transaction_id} marked as COMPLETED`);

      // Record ledger entry
      const category = txn.category as BillCategory;
      const provider = txn.provider;
      const amount = txn.amount;
      const totalCharged = txn.total_charged;
      const profitAmount = txn.profit_amount || 0;
      const profitMode = txn.profit_mode || 'fixed';
      const profitValue = txn.profit_value || 0;

      await recordLedgerEntry(
        transaction_id,
        category,
        provider,
        amount,
        totalCharged,
        profitAmount,
        profitMode,
        profitValue
      );

      console.log(`✅ Ledger entry recorded for ${transaction_id}`);

      // Award ZealPoints if applicable
      const userId = txn.user_id;
      const zealPointSettings = await getZealPointSettings(db);

      if (zealPointSettings.system_enabled) {
        let categoryConfig;
        
        if (category === BillCategory.DATA && zealPointSettings.data.enabled) {
          categoryConfig = zealPointSettings.data;
        } else if (category === BillCategory.AIRTIME && zealPointSettings.airtime.enabled) {
          categoryConfig = zealPointSettings.airtime;
        }

        if (categoryConfig) {
          const pointsEarned = calculatePointsEarned(amount, categoryConfig);

          if (pointsEarned > 0) {
            await awardPoints(
              db,
              userId,
              pointsEarned,
              category === BillCategory.DATA ? 'data' : 'airtime',
              transaction_id,
              amount
            );
            await updateDailyStats(db, 'earned', pointsEarned);
            console.log(`✅ Awarded ${pointsEarned} ZealPoints to user ${userId}`);
          }
        }
      }

      // Send notification to user
      const userDoc = await db.collection('users').doc(userId).get();
      if (userDoc.exists) {
        const userData = userDoc.data()!;
        const fcmToken = userData.fcm_token || userData.fcmToken;

        if (fcmToken) {
          const categoryName = category === BillCategory.DATA ? 'Data Purchase' : 
                              category === BillCategory.AIRTIME ? 'Airtime Purchase' : 
                              'Bill Payment';

          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: `${categoryName} Successful`,
              body: `Your transaction has been confirmed and completed.`,
            },
            data: {
              type: 'bill_payment',
              category: category,
              transaction_id: transaction_id,
            },
            android: {
              priority: 'high',
              notification: {
                sound: 'default',
                channelId: 'bill_payments',
              },
            },
          });

          console.log(`✅ Notification sent to user ${userId}`);
        }
      }

      return {
        success: true,
        message: 'Transaction approved successfully',
        transaction_id,
      };

    } catch (error: any) {
      console.error('Error approving transaction:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to approve transaction',
        error.message
      );
    }
  }
);
