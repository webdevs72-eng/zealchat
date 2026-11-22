/**
 * Purchase Cable TV Subscription - VTU.ng Implementation
 * 
 * Migrated from Payscribe to VTU.ng following perfected template
 * 
 * Features:
 * - PIN verification before processing
 * - Customer verification (smartcard validation)
 * - ZealPoints rewards (0.2% cashback)
 * - Profit margin calculation (2%)
 * - Wallet balance check & debit
 * - VTU.ng API integration with 3-way security
 * - Transaction recording with proper status handling
 * - Admin alerts on VTU.ng insufficient balance
 * - FCM push notifications
 * - Automatic wallet refund on failure
 * - Returns success:true for COMPLETED/PROCESSING/UNKNOWN (navigation fix)
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  verifyCustomer,
  purchaseCableTV as purchaseCableTVVTU,
  isRecognizedSuccess,
  isRecognizedFailure,
  isProcessingStatus,
  extractOrderId,
  extractStatus,
  extractErrorMessage,
} from '../helpers/vtuNgClient';
import {
  sendInsufficientBalanceAlert,
  isInsufficientBalanceError,
  extractUserPhone,
} from '../helpers/adminAlerts';
import {
  getUserPINData,
  isPINLocked,
  verifyPIN as verifyPINHash,
  incrementFailedAttempts,
  resetFailedAttempts,
} from '../helpers/pinHelper';
import { PIN_VALIDATION } from '../types/pin.types';

const db = admin.firestore();

// ============================================================================
// INTERFACES
// ============================================================================

interface PurchaseCableTVRequest {
  smartcard_number: string;
  service_id: string; // 'dstv', 'gotv', 'startimes', 'showmax'
  variation_code: string; // variation_id from VTU.ng
  amount: number;
  subscription_type?: 'change' | 'renew'; // Optional: DStv/GOtv only
  plan_name?: string; // Optional: For display purposes
  pin: string;
}

interface PurchaseCableTVResponse {
  success: boolean;
  transaction_id: string;
  status: 'COMPLETED' | 'PROCESSING' | 'PENDING' | 'FAILED';
  vtu_order_id?: string;
  new_balance: number;
  zealpoints_earned?: number;
  customer_name?: string;
  plan_name?: string;
  message?: string;
}

// ============================================================================
// MAIN FUNCTION
// ============================================================================

export const purchaseCableTV = functions.https.onCall(
  async (data: PurchaseCableTVRequest, context): Promise<PurchaseCableTVResponse> => {
    const requestId = `cable-tv-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
    
    console.log('═══════════════════════════════════════════════════════════');
    console.log(`📺 [CABLE TV PURCHASE] Starting - ${requestId}`);
    console.log('═══════════════════════════════════════════════════════════');

    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const userId = context.auth.uid;
    const {
      smartcard_number,
      service_id,
      variation_code,
      amount,
      subscription_type,
      plan_name,
      pin,
    } = data;

    // Validate required fields
    if (!smartcard_number || !service_id || !variation_code || !amount || !pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Smartcard number, service_id, variation_code, amount, and PIN are required'
      );
    }

    if (amount <= 0) {
      throw new functions.https.HttpsError('invalid-argument', 'Amount must be greater than zero');
    }

    console.log(`📺 User: ${userId}`);
    console.log(`📺 Service: ${service_id}`);
    console.log(`📺 Smartcard: ${smartcard_number}`);
    console.log(`📺 Plan: ${plan_name || variation_code}`);
    console.log(`📺 Amount: ₦${amount}`);
    if (subscription_type) {
      console.log(`📺 Subscription Type: ${subscription_type}`);
    }

    let transactionId: string | undefined;
    let walletDebited = false;

    try {
      // ================================================================
      // STEP 1: Verify PIN
      // ================================================================
      console.log('🔐 [STEP 1] Verifying PIN...');
      
      // Try to get hashed PIN data first (new secure method)
      const pinData = await getUserPINData(db, userId);
      
      if (pinData) {
        // User has new hashed PIN - use secure verification
        if (isPINLocked(pinData)) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'PIN is locked due to too many failed attempts. Please try again later.'
          );
        }

        const isPINValid = await verifyPINHash(pin, pinData.pin_hash);
        if (!isPINValid) {
          const result = await incrementFailedAttempts(
            db,
            userId,
            pinData.pin_failed_attempts
          );

          throw new functions.https.HttpsError(
            'permission-denied',
            result.locked
              ? `Too many failed attempts. PIN locked for ${PIN_VALIDATION.LOCK_DURATION_MINUTES} minutes.`
              : `Invalid PIN. ${result.attemptsRemaining} attempt(s) remaining.`
          );
        }

        // PIN verified - reset failed attempts
        await resetFailedAttempts(db, userId);
      } else {
        // Fallback: Check for legacy plain-text PIN (for backward compatibility)
        console.log('⚠️ Using legacy plain-text PIN verification');
        const userDoc = await db.collection('users').doc(userId).get();
        
        if (!userDoc.exists) {
          throw new functions.https.HttpsError('not-found', 'User not found');
        }

        const userData = userDoc.data()!;
        const storedPin = userData.pin || userData.transaction_pin || userData.transactionPin;

        if (!storedPin) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'No PIN set. Please set up your transaction PIN first.'
          );
        }

        if (storedPin !== pin) {
          throw new functions.https.HttpsError('permission-denied', 'Invalid PIN');
        }
        
        console.log('✅ Legacy PIN verified');
      }

      console.log('✅ PIN verified');

      // ================================================================
      // STEP 2: Verify Customer (Smartcard)
      // ================================================================
      console.log('🔍 [STEP 2] Verifying smartcard with VTU.ng...');
      
      let customerName: string | undefined;
      let renewalAmount: number | undefined;
      
      try {
        // VTU.ng verifyCustomer for Cable TV doesn't require variation_id
        const verificationResponse = await verifyCustomer(
          smartcard_number,
          service_id
        );

        console.log('✅ VTU.ng verification response:', JSON.stringify(verificationResponse));

        if (verificationResponse.code === 'success' && verificationResponse.data) {
          customerName = verificationResponse.data.customer_name;
          renewalAmount = verificationResponse.data.renewal_amount;
          
          console.log(`✅ Smartcard verified: ${customerName}`);
          
          if (renewalAmount) {
            console.log(`ℹ️ Renewal amount available: ₦${renewalAmount}`);
          }
        } else {
          throw new Error('Invalid smartcard number or verification failed');
        }
      } catch (verifyError: any) {
        console.error('❌ Smartcard verification failed:', verifyError.message);
        throw new functions.https.HttpsError(
          'invalid-argument',
          `Smartcard verification failed: ${verifyError.message}`
        );
      }

      // ================================================================
      // STEP 3: Calculate ZealPoints Reward (0.2% cashback)
      // ================================================================
      console.log('💎 [STEP 3] Calculating ZealPoints...');
      
      const zealPointsRate = 0.002; // 0.2%
      const zealPointsEarned = Math.floor(amount * zealPointsRate);
      
      console.log(`💎 ZealPoints to be awarded: ${zealPointsEarned}`);

      // ================================================================
      // STEP 4: Calculate Profit (2% margin)
      // ================================================================
      console.log('💰 [STEP 4] Calculating profit...');
      
      const profitRate = 0.02; // 2%
      const profitAmount = amount * profitRate;
      const totalCharged = amount; // User pays the plan amount
      
      console.log(`💰 Profit: ₦${profitAmount.toFixed(2)} (${(profitRate * 100)}%)`);
      console.log(`💰 Total charged: ₦${totalCharged}`);

      // ================================================================
      // STEP 5: Check Wallet Balance
      // ================================================================
      console.log('💳 [STEP 5] Checking wallet balance...');
      
      const walletDoc = await db.collection('wallet_balances').doc(userId).get();
      
      if (!walletDoc.exists) {
        throw new functions.https.HttpsError('failed-precondition', 'Wallet not found');
      }

      const currentBalance = walletDoc.data()!.balance || 0;
      
      if (currentBalance < totalCharged) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient balance. Required: ₦${totalCharged}, Available: ₦${currentBalance}`
        );
      }

      console.log(`✅ Sufficient balance: ₦${currentBalance}`);

      // ================================================================
      // STEP 6: Create Transaction Record
      // ================================================================
      console.log('📝 [STEP 6] Creating transaction record...');
      
      const transaction = {
        user_id: userId,
        type: 'bill_payment',
        category: 'CABLE_TV',
        provider: service_id.toUpperCase(),
        recipient: smartcard_number,
        customer_name: customerName,
        amount,
        profit_amount: profitAmount,
        total_charged: totalCharged,
        zealpoints_earned: zealPointsEarned,
        variation_code,
        plan_name: plan_name || variation_code,
        subscription_type: subscription_type || 'change',
        status: 'PROCESSING',
        vtu_request_id: requestId,
        created_at: admin.firestore.Timestamp.now(),
        updated_at: admin.firestore.Timestamp.now(),
      };

      const transactionRef = await db.collection('transactions').add(transaction);
      transactionId = transactionRef.id;

      console.log(`✅ Transaction created: ${transactionId}`);

      // ================================================================
      // STEP 7: Debit Wallet
      // ================================================================
      console.log('💸 [STEP 7] Debiting wallet...');
      
      const newBalance = currentBalance - totalCharged;
      
      await db.collection('wallet_balances').doc(userId).update({
        balance: newBalance,
        updated_at: admin.firestore.Timestamp.now(),
      });

      walletDebited = true;
      console.log(`✅ Wallet debited. New balance: ₦${newBalance}`);

      // Record wallet transaction
      await db.collection('wallet_transactions').add({
        user_id: userId,
        type: 'debit',
        amount: totalCharged,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference: transactionId,
        description: `Cable TV: ${service_id.toUpperCase()} - ${plan_name || variation_code}`,
        created_at: admin.firestore.Timestamp.now(),
      });

      // ================================================================
      // STEP 8: Call VTU.ng API
      // ================================================================
      console.log('🌐 [STEP 8] Calling VTU.ng Cable TV API...');
      
      try {
        // Use renewal_amount if subscription_type is 'renew'
        const purchaseAmount = (subscription_type === 'renew' && renewalAmount) ? renewalAmount : undefined;
        
        const vtuResponse = await purchaseCableTVVTU(
          requestId,
          smartcard_number,
          service_id,
          variation_code,
          subscription_type,
          purchaseAmount
        );

        console.log('📥 VTU.ng response received:', JSON.stringify(vtuResponse));

        const vtuOrderId = extractOrderId(vtuResponse);
        const vtuStatus = extractStatus(vtuResponse);

        // ================================================================
        // STEP 9: 3-Way Verification Pattern
        // ================================================================
        console.log('🔍 [STEP 9] Verifying VTU.ng response...');

        // ✅ RECOGNIZED SUCCESS - Order completed
        if (isRecognizedSuccess(vtuResponse)) {
          console.log('✅ VTU.ng reported SUCCESS - Order completed');

          await transactionRef.update({
            status: 'COMPLETED',
            vtu_order_id: vtuOrderId,
            vtu_status: vtuStatus,
            vtu_response: vtuResponse,
            completed_at: admin.firestore.Timestamp.now(),
            updated_at: admin.firestore.Timestamp.now(),
          });

          // Award ZealPoints
          if (zealPointsEarned > 0) {
            const zealPointsDoc = await db.collection('zealpoints').doc(userId).get();
            const currentPoints = zealPointsDoc.exists ? (zealPointsDoc.data()!.balance || 0) : 0;
            const newPoints = currentPoints + zealPointsEarned;

            await db.collection('zealpoints').doc(userId).set({
              balance: newPoints,
              updated_at: admin.firestore.Timestamp.now(),
            }, { merge: true });

            await db.collection('zealpoints_transactions').add({
              user_id: userId,
              type: 'earned',
              amount: zealPointsEarned,
              balance_before: currentPoints,
              balance_after: newPoints,
              source: 'cable_tv_purchase',
              reference: transactionId,
              description: `Earned from Cable TV purchase: ${service_id.toUpperCase()}`,
              created_at: admin.firestore.Timestamp.now(),
            });

            console.log(`💎 ZealPoints awarded: ${zealPointsEarned}`);
          }

          // Send success notification
          await sendUserNotification(userId, {
            title: '✅ Cable TV Purchase Successful',
            body: `${service_id.toUpperCase()} - ${customerName || smartcard_number} - ₦${amount}`,
            transaction_id: transactionId,
            type: 'cable_tv_success',
          });

          console.log('═══════════════════════════════════════════════════════════');
          console.log('✅ [SUCCESS] Cable TV purchase completed');
          console.log('═══════════════════════════════════════════════════════════');

          return {
            success: true,
            transaction_id: transactionId,
            status: 'COMPLETED',
            vtu_order_id: vtuOrderId || undefined,
            new_balance: newBalance,
            zealpoints_earned: zealPointsEarned,
            customer_name: customerName,
            plan_name: plan_name || variation_code,
          };
        }

        // ❌ RECOGNIZED FAILURE - Refund and fail
        if (isRecognizedFailure(vtuResponse)) {
          const errorMessage = extractErrorMessage(vtuResponse);
          console.error('❌ VTU.ng reported FAILURE:', errorMessage);

          await transactionRef.update({
            status: 'FAILED',
            vtu_order_id: vtuOrderId,
            vtu_status: vtuStatus,
            vtu_response: vtuResponse,
            error_message: errorMessage,
            updated_at: admin.firestore.Timestamp.now(),
          });

          // Refund wallet
          console.log('💰 Refunding wallet...');
          await db.collection('wallet_balances').doc(userId).update({
            balance: currentBalance,
            updated_at: admin.firestore.Timestamp.now(),
          });

          await db.collection('wallet_transactions').add({
            user_id: userId,
            type: 'credit',
            amount: totalCharged,
            balance_before: newBalance,
            balance_after: currentBalance,
            reference: transactionId,
            description: `Refund: Cable TV purchase failed - ${errorMessage}`,
            created_at: admin.firestore.Timestamp.now(),
          });

          console.log('✅ Wallet refunded');

          // Send failure notification
          await sendUserNotification(userId, {
            title: '❌ Cable TV Purchase Failed',
            body: errorMessage,
            transaction_id: transactionId,
            type: 'cable_tv_failed',
          });

          throw new functions.https.HttpsError('internal', `Cable TV purchase failed: ${errorMessage}`);
        }

        // ⏳ PROCESSING STATUS - Return success, await webhook
        if (isProcessingStatus(vtuResponse)) {
          console.log('⏳ VTU.ng reported PROCESSING - Transaction pending');

          await transactionRef.update({
            status: 'PENDING',
            vtu_order_id: vtuOrderId,
            vtu_status: vtuStatus,
            vtu_response: vtuResponse,
            awaiting_webhook: true,
            updated_at: admin.firestore.Timestamp.now(),
          });

          console.log('═══════════════════════════════════════════════════════════');
          console.log('⏳ [PROCESSING] Cable TV purchase pending - awaiting webhook');
          console.log('═══════════════════════════════════════════════════════════');

          return {
            success: true, // ✅ Allow navigation to receipt
            transaction_id: transactionId,
            status: 'PROCESSING',
            vtu_order_id: vtuOrderId || undefined,
            new_balance: newBalance,
            customer_name: customerName,
            plan_name: plan_name || variation_code,
            message: 'Transaction is being processed. You will be notified once completed.',
          };
        }

        // ⚠️ UNKNOWN RESPONSE - Log for admin review, return success
        console.warn('⚠️ UNKNOWN VTU.ng response format - logging for admin review');

        await transactionRef.update({
          status: 'PENDING',
          vtu_order_id: vtuOrderId,
          vtu_status: vtuStatus,
          vtu_response: vtuResponse,
          requires_admin_review: true,
          review_reason: 'unknown_vtu_response_format',
          updated_at: admin.firestore.Timestamp.now(),
        });

        // Log unsupported response
        await db.collection('unsupported_api_responses').add({
          api_provider: 'VTU.ng',
          endpoint: '/api/v2/tv',
          bill_category: 'CABLE_TV',
          provider: service_id,
          transaction_id: transactionId,
          user_id: userId,
          request_payload: {
            request_id: requestId,
            customer_id: smartcard_number,
            service_id,
            variation_id: variation_code,
            subscription_type,
            amount: purchaseAmount,
          },
          response_payload: vtuResponse,
          reason: 'unknown_response_format',
          created_at: admin.firestore.Timestamp.now(),
        });

        console.log('═══════════════════════════════════════════════════════════');
        console.log('⚠️ [PENDING] Cable TV purchase requires admin review');
        console.log('═══════════════════════════════════════════════════════════');

        return {
          success: true, // ✅ Allow navigation to receipt
          transaction_id: transactionId,
          status: 'PENDING',
          vtu_order_id: vtuOrderId || undefined,
          new_balance: newBalance,
          customer_name: customerName,
          plan_name: plan_name || variation_code,
          message: 'Transaction is pending review. You will be notified once verified.',
        };

      } catch (vtuError: any) {
        console.error('❌ VTU.ng API error:', vtuError.message);

        // Check if it's an insufficient balance error
        if (isInsufficientBalanceError('VTU.ng', vtuError)) {
          console.log('🚨 Detected VTU.ng insufficient balance - sending admin alert');

          const userPhone = await extractUserPhone(userId, { smartcard: smartcard_number });

          await sendInsufficientBalanceAlert({
            api_provider: 'VTU.ng',
            user_id: userId,
            user_phone: userPhone,
            transaction_type: `Cable TV - ${service_id.toUpperCase()}`,
            amount,
            error_code: vtuError.response?.data?.code || 'insufficient_funds',
            error_message: vtuError.message,
            transaction_id: transactionId,
          });
        }

        // Update transaction as failed
        await transactionRef.update({
          status: 'FAILED',
          error_message: vtuError.message,
          vtu_error: vtuError.response?.data || vtuError.message,
          updated_at: admin.firestore.Timestamp.now(),
        });

        // Refund wallet
        console.log('💰 Refunding wallet due to API error...');
        await db.collection('wallet_balances').doc(userId).update({
          balance: currentBalance,
          updated_at: admin.firestore.Timestamp.now(),
        });

        await db.collection('wallet_transactions').add({
          user_id: userId,
          type: 'credit',
          amount: totalCharged,
          balance_before: newBalance,
          balance_after: currentBalance,
          reference: transactionId,
          description: `Refund: Cable TV API error - ${vtuError.message}`,
          created_at: admin.firestore.Timestamp.now(),
        });

        console.log('✅ Wallet refunded');

        throw new functions.https.HttpsError('internal', `Cable TV purchase failed: ${vtuError.message}`);
      }

    } catch (error: any) {
      console.error('❌ [ERROR] Cable TV purchase failed:', error);

      // Refund wallet if it was debited
      if (walletDebited && transactionId) {
        try {
          const walletDoc = await db.collection('wallet_balances').doc(userId).get();
          const currentBalance = walletDoc.data()!.balance || 0;
          const transactionDoc = await db.collection('transactions').doc(transactionId).get();
          const totalCharged = transactionDoc.data()!.total_charged || 0;

          await db.collection('wallet_balances').doc(userId).update({
            balance: currentBalance + totalCharged,
            updated_at: admin.firestore.Timestamp.now(),
          });

          await db.collection('wallet_transactions').add({
            user_id: userId,
            type: 'credit',
            amount: totalCharged,
            balance_before: currentBalance,
            balance_after: currentBalance + totalCharged,
            reference: transactionId,
            description: `Refund: Cable TV purchase error - ${error.message}`,
            created_at: admin.firestore.Timestamp.now(),
          });

          console.log('✅ Wallet refunded due to error');
        } catch (refundError) {
          console.error('❌ Failed to refund wallet:', refundError);
        }
      }

      // Update transaction status if created
      if (transactionId) {
        await db.collection('transactions').doc(transactionId).update({
          status: 'FAILED',
          error_message: error.message,
          updated_at: admin.firestore.Timestamp.now(),
        });
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError('internal', `Cable TV purchase failed: ${error.message}`);
    }
  }
);

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Send FCM push notification to user
 */
async function sendUserNotification(
  userId: string,
  notification: {
    title: string;
    body: string;
    transaction_id: string;
    type: string;
  }
): Promise<void> {
  try {
    const userDoc = await db.collection('users').doc(userId).get();
    if (!userDoc.exists) return;

    const fcmToken = userDoc.data()!.fcm_token || userDoc.data()!.fcmToken;
    if (!fcmToken) {
      console.log('⚠️ No FCM token found for user');
      return;
    }

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title: notification.title,
        body: notification.body,
      },
      data: {
        type: notification.type,
        transaction_id: notification.transaction_id,
        click_action: 'FLUTTER_NOTIFICATION_CLICK',
      },
      android: {
        priority: 'high',
        notification: {
          channelId: 'transactions',
          sound: 'default',
          priority: 'high',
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

    console.log('✅ Push notification sent');
  } catch (error) {
    console.error('Failed to send push notification:', error);
  }
}

export default {
  purchaseCableTV,
};
