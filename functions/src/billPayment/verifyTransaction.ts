/**
 * Verify Transaction Cloud Function
 * 
 * Verifies pending transactions with the provider
 * Can be run as:
 * - Manual check (callable function)
 * - Scheduled function (every 15 minutes)
 * 
 * Updates transaction status based on provider response
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { ProviderFactory } from './providers/ProviderFactory';

interface VerifyTransactionRequest {
  transactionId: string;
}

interface VerifyTransactionResponse {
  success: boolean;
  transactionId: string;
  status: 'completed' | 'pending' | 'failed' | 'processing';
  message: string;
  updated: boolean;
}

/**
 * Verify Single Transaction - Callable Function
 */
export const verifyTransaction = functions.https.onCall(
  async (
    data: VerifyTransactionRequest,
    context
  ): Promise<VerifyTransactionResponse> => {
    console.log('🔍 verifyTransaction called:', {
      transactionId: data.transactionId,
    });

    // ========================================================================
    // STEP 1: AUTHENTICATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // ========================================================================
    // STEP 2: VALIDATE INPUT
    // ========================================================================
    if (!data.transactionId) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Transaction ID is required'
      );
    }

    const db = admin.firestore();
    const userId = context.auth.uid;

    try {
      // ========================================================================
      // STEP 3: GET TRANSACTION
      // ========================================================================
      const transactionRef = db
        .collection('bill_payment_transactions')
        .doc(data.transactionId);

      const transactionDoc = await transactionRef.get();

      if (!transactionDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'Transaction not found'
        );
      }

      const transactionData = transactionDoc.data()!;

      // Check ownership
      if (transactionData.user_id !== userId) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'You do not have permission to verify this transaction'
        );
      }

      // Check if already completed or failed
      if (
        transactionData.status === 'completed' ||
        transactionData.status === 'failed'
      ) {
        return {
          success: transactionData.status === 'completed',
          transactionId: data.transactionId,
          status: transactionData.status,
          message: 'Transaction already finalized',
          updated: false,
        };
      }

      // ========================================================================
      // STEP 4: GET ACTIVE PROVIDER
      // ========================================================================
      console.log('🏭 Getting active payment provider...');
      const provider = await ProviderFactory.getActiveProvider();

      // ========================================================================
      // STEP 5: VERIFY WITH PROVIDER
      // ========================================================================
      const verificationResult = await provider.verifyTransaction(
        data.transactionId
      );

      console.log('📥 Verification result:', verificationResult);

      // ========================================================================
      // STEP 6: UPDATE TRANSACTION STATUS
      // ========================================================================
      let updated = false;

      if (verificationResult.status !== transactionData.status) {
        await transactionRef.update({
          status: verificationResult.status,
          message: verificationResult.message,
          verified_at: admin.firestore.FieldValue.serverTimestamp(),
          completed_at:
            verificationResult.status === 'completed'
              ? admin.firestore.FieldValue.serverTimestamp()
              : transactionData.completed_at,
        });

        updated = true;
        console.log(
          `✅ Transaction status updated: ${transactionData.status} → ${verificationResult.status}`
        );

        // If transaction completed, award points and send notification
        if (verificationResult.status === 'completed') {
          // TODO: Award ZealPoints
          // TODO: Send notification
        }

        // If transaction failed, refund wallet
        if (verificationResult.status === 'failed') {
          // TODO: Refund wallet
        }
      }

      return {
        success: verificationResult.success,
        transactionId: data.transactionId,
        status: verificationResult.status,
        message: verificationResult.message || 'Transaction verified',
        updated: updated,
      };
    } catch (error: any) {
      console.error('❌ Error verifying transaction:', error);

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to verify transaction'
      );
    }
  }
);

/**
 * Verify Pending Transactions - Scheduled Function
 * Runs every 15 minutes to check pending transactions
 */
export const verifyPendingTransactions = functions.pubsub
  .schedule('every 15 minutes')
  .onRun(async (context) => {
    console.log('⏰ Scheduled: verifyPendingTransactions');

    const db = admin.firestore();

    try {
      // ========================================================================
      // STEP 1: GET PENDING TRANSACTIONS (last 24 hours)
      // ========================================================================
      const twentyFourHoursAgo = new Date(Date.now() - 24 * 60 * 60 * 1000);

      const pendingTransactions = await db
        .collection('bill_payment_transactions')
        .where('status', 'in', ['pending', 'processing'])
        .where('created_at', '>', twentyFourHoursAgo)
        .limit(50) // Process max 50 at a time
        .get();

      if (pendingTransactions.empty) {
        console.log('✅ No pending transactions to verify');
        return;
      }

      console.log(
        `📋 Found ${pendingTransactions.size} pending transactions to verify`
      );

      // ========================================================================
      // STEP 2: GET ACTIVE PROVIDER
      // ========================================================================
      const provider = await ProviderFactory.getActiveProvider();

      // ========================================================================
      // STEP 3: VERIFY EACH TRANSACTION
      // ========================================================================
      let verifiedCount = 0;
      let completedCount = 0;
      let failedCount = 0;

      for (const doc of pendingTransactions.docs) {
        const transactionId = doc.id;
        const transactionData = doc.data();

        try {
          console.log(`🔍 Verifying transaction: ${transactionId}`);

          const verificationResult = await provider.verifyTransaction(
            transactionId
          );

          // Update if status changed
          if (verificationResult.status !== transactionData.status) {
            await doc.ref.update({
              status: verificationResult.status,
              message: verificationResult.message,
              verified_at: admin.firestore.FieldValue.serverTimestamp(),
              completed_at:
                verificationResult.status === 'completed'
                  ? admin.firestore.FieldValue.serverTimestamp()
                  : transactionData.completed_at,
            });

            verifiedCount++;

            if (verificationResult.status === 'completed') {
              completedCount++;
              // TODO: Award points and send notification
            } else if (verificationResult.status === 'failed') {
              failedCount++;
              // TODO: Refund wallet
            }

            console.log(
              `✅ Updated ${transactionId}: ${transactionData.status} → ${verificationResult.status}`
            );
          }
        } catch (error) {
          console.error(
            `❌ Error verifying transaction ${transactionId}:`,
            error
          );
          // Continue with next transaction
        }
      }

      console.log('📊 Verification Summary:', {
        total: pendingTransactions.size,
        verified: verifiedCount,
        completed: completedCount,
        failed: failedCount,
      });
    } catch (error) {
      console.error('❌ Error in scheduled verification:', error);
    }
  });
