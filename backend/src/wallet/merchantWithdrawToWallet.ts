import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

interface WithdrawRequest {
  amount: number;
}

/**
 * Instant withdrawal from merchant wallet to user personal wallet
 * 
 * Flow:
 * 1. Verify merchant authentication
 * 2. Check merchant wallet balance
 * 3. Use transaction to prevent double-withdrawal
 * 4. Debit merchant wallet
 * 5. Credit user personal wallet
 * 6. Create transaction records for both wallets
 * 7. Send FCM notification
 */
export const merchantWithdrawToWallet = functions
  .region('europe-west1')
  .https
  .onCall(async (data: WithdrawRequest, context) => {
    // ============================================================================
    // 1. AUTHENTICATION CHECK
    // ============================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to withdraw funds'
      );
    }

    const userId = context.auth.uid;
    console.log(`💰 [MERCHANT WITHDRAW] User ${userId} requesting withdrawal of ₦${data.amount}`);

    // ============================================================================
    // 2. INPUT VALIDATION
    // ============================================================================
    if (!data.amount || data.amount <= 0) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Withdrawal amount must be greater than 0'
      );
    }

    if (data.amount < 100) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Minimum withdrawal is ₦100'
      );
    }

    // ============================================================================
    // 3. VERIFY MERCHANT STATUS
    // ============================================================================
    const merchantDoc = await db.collection('merchants').doc(userId).get();
    
    if (!merchantDoc.exists) {
      throw new functions.https.HttpsError(
        'failed-precondition',
        'You must be a merchant to withdraw funds'
      );
    }

    const merchantData = merchantDoc.data()!;
    // Check approval_status field (Firestore field name)
    const approvalStatus = merchantData.approval_status;

    console.log(`🔍 [MERCHANT WITHDRAW] Merchant approval_status: ${approvalStatus}`);

    if (approvalStatus !== 'approved') {
      throw new functions.https.HttpsError(
        'failed-precondition',
        `Only approved merchants can withdraw funds. Current status: ${approvalStatus || 'unknown'}`
      );
    }

    // ============================================================================
    // 4. USE TRANSACTION FOR ATOMIC WITHDRAWAL (PREVENT DOUBLE-CLICK)
    // ============================================================================
    try {
      const result = await db.runTransaction(async (transaction) => {
        const merchantWalletRef = db.collection('merchant_wallets').doc(userId);
        const userWalletRef = db.collection('wallet_balances').doc(userId);

        // Read merchant wallet balance
        const merchantWalletDoc = await transaction.get(merchantWalletRef);
        
        if (!merchantWalletDoc.exists) {
          throw new functions.https.HttpsError(
            'not-found',
            'Merchant wallet not found'
          );
        }

        const merchantWalletData = merchantWalletDoc.data()!;
        const currentBalance = (merchantWalletData.balance || 0) as number;

        // Check sufficient balance
        if (currentBalance < data.amount) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            `Insufficient merchant wallet balance. Available: ₦${currentBalance.toFixed(2)}, Requested: ₦${data.amount.toFixed(2)}`
          );
        }

        console.log(`✅ [MERCHANT WITHDRAW] Balance check passed. Current: ₦${currentBalance}, Withdrawing: ₦${data.amount}`);

        // Read user personal wallet balance
        const userWalletDoc = await transaction.get(userWalletRef);
        const userCurrentBalance = userWalletDoc.exists 
          ? ((userWalletDoc.data()!.balance || 0) as number) 
          : 0;

        const now = FieldValue.serverTimestamp();
        const merchantTxRef = db.collection('merchant_wallet_transactions').doc();
        const userTxRef = db.collection('wallet_transactions').doc();

        // 1. Debit merchant wallet
        transaction.update(merchantWalletRef, {
          balance: currentBalance - data.amount,
          updated_at: now,
        });

        // 2. Create merchant wallet transaction (debit)
        transaction.set(merchantTxRef, {
          merchant_id: userId,
          type: 'withdrawal',
          amount: data.amount,
          balance_before: currentBalance,
          balance_after: currentBalance - data.amount,
          description: 'Withdrawal to personal wallet',
          status: 'completed',
          created_at: now,
          updated_at: now,
        });

        // 3. Credit user personal wallet
        transaction.set(userWalletRef, {
          balance: userCurrentBalance + data.amount,
          updated_at: now,
        }, { merge: true });

        // 4. Create user wallet transaction (credit)
        transaction.set(userTxRef, {
          user_id: userId,
          type: 'credit',
          sub_type: 'merchant_withdrawal',
          amount: data.amount,
          balance_before: userCurrentBalance,
          balance_after: userCurrentBalance + data.amount,
          description: 'Transfer from merchant earnings',
          status: 'completed',
          reference: merchantTxRef.id,
          created_at: now,
          updated_at: now,
        });

        console.log(`✅ [MERCHANT WITHDRAW] Transaction committed successfully`);
        console.log(`   Merchant wallet: ₦${currentBalance} → ₦${currentBalance - data.amount}`);
        console.log(`   Personal wallet: ₦${userCurrentBalance} → ₦${userCurrentBalance + data.amount}`);

        return {
          merchantTxId: merchantTxRef.id,
          userTxId: userTxRef.id,
          newMerchantBalance: currentBalance - data.amount,
          newUserBalance: userCurrentBalance + data.amount,
        };
      });

      // ============================================================================
      // 5. SEND FCM NOTIFICATION
      // ============================================================================
      try {
        const userDoc = await db.collection('users').doc(userId).get();
        if (userDoc.exists) {
          const userData = userDoc.data()!;
          const fcmToken = userData.fcm_token;

          if (fcmToken) {
            await admin.messaging().send({
              token: fcmToken,
              notification: {
                title: '💰 Withdrawal Successful',
                body: `₦${data.amount.toFixed(2)} transferred to your personal wallet`,
              },
              data: {
                type: 'merchant_withdrawal',
                amount: data.amount.toString(),
                merchant_tx_id: result.merchantTxId,
                user_tx_id: result.userTxId,
              },
            });
            console.log(`📱 [MERCHANT WITHDRAW] FCM notification sent to user ${userId}`);
          }
        }
      } catch (notifError) {
        // Don't fail the withdrawal if notification fails
        console.error('⚠️ [MERCHANT WITHDRAW] Failed to send notification:', notifError);
      }

      // ============================================================================
      // 6. RETURN SUCCESS
      // ============================================================================
      return {
        success: true,
        message: `Successfully withdrawn ₦${data.amount.toFixed(2)} to your personal wallet`,
        merchantTransactionId: result.merchantTxId,
        userTransactionId: result.userTxId,
        newMerchantBalance: result.newMerchantBalance,
        newUserBalance: result.newUserBalance,
      };

    } catch (error: any) {
      console.error('❌ [MERCHANT WITHDRAW] Transaction failed:', error);
      
      // If it's already an HttpsError, rethrow it
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      // Otherwise, wrap it in an internal error
      throw new functions.https.HttpsError(
        'internal',
        `Withdrawal failed: ${error.message || 'Unknown error'}`
      );
    }
  });
