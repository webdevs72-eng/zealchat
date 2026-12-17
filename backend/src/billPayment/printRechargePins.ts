/**
 * Print Recharge Cards (ePINs) - VTU.ng Implementation
 * 
 * Migrated from Payscribe to VTU.ng following perfected template
 * 
 * Features:
 * - PIN verification before processing
 * - ZealPoints rewards (0.2% cashback)
 * - Profit margin calculation (2%)
 * - Wallet balance check & debit
 * - VTU.ng API integration with 3-way security
 * - Transaction recording with proper status handling
 * - Admin alerts on VTU.ng insufficient balance
 * - FCM push notifications
 * - Automatic wallet refund on failure
 * - Returns success:true for COMPLETED/PROCESSING/UNKNOWN (navigation fix)
 * - Supports 4 networks (MTN, Airtel, Glo, 9mobile)
 * - Denominations: ₦100, ₦200, ₦500
 * - Quantity: 1-40 PINs per request
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import {
  purchaseEPINs as purchaseEPINsVTU,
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
import { generateRechargePinsPDF } from '../helpers/rechargePinsPdfGenerator';

const db = admin.firestore();

// ============================================================================
// INTERFACES
// ============================================================================

interface PrintRechargePinsRequest {
  service_id: string; // 'mtn', 'airtel', 'glo', '9mobile'
  value: number; // Denomination: 100, 200, 500
  quantity: number; // 1-40 PINs
  pin: string;
}

interface PrintRechargePinsResponse {
  success: boolean;
  transaction_id: string;
  status: 'COMPLETED' | 'PROCESSING' | 'PENDING' | 'FAILED';
  vtu_order_id?: string;
  new_balance: number;
  zealpoints_earned?: number;
  quantity: number;
  value: number;
  total_amount: number;
  epins?: Array<{
    amount: string;
    pin: string;
    serial: string;
    instruction: string;
  }>;
  pdf_url?: string;
  message?: string;
}

// ============================================================================
// MAIN FUNCTION
// ============================================================================

export const printRechargePins = functions.https.onCall(
  async (data: PrintRechargePinsRequest, context): Promise<PrintRechargePinsResponse> => {
    const requestId = `epins-${Date.now()}-${Math.random().toString(36).substr(2, 9)}`;
    
    console.log('═══════════════════════════════════════════════════════════');
    console.log(`📇 [EPINS PURCHASE] Starting - ${requestId}`);
    console.log('═══════════════════════════════════════════════════════════');

    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError('unauthenticated', 'User must be authenticated');
    }

    const userId = context.auth.uid;
    const { service_id, value, quantity, pin } = data;

    // Validate required fields
    if (!service_id || !value || !quantity || !pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Service ID, value, quantity, and PIN are required'
      );
    }

    // Validate service_id
    const validServices = ['mtn', 'airtel', 'glo', '9mobile'];
    if (!validServices.includes(service_id.toLowerCase())) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid service_id. Must be one of: ${validServices.join(', ')}`
      );
    }

    // Validate value (denomination)
    const validValues = [100, 200, 500];
    if (!validValues.includes(value)) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid value. Must be one of: ${validValues.join(', ')}`
      );
    }

    // Validate quantity
    if (quantity < 1 || quantity > 40) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Quantity must be between 1 and 40'
      );
    }

    const totalAmount = value * quantity;

    console.log(`📇 User: ${userId}`);
    console.log(`📇 Network: ${service_id}`);
    console.log(`📇 Value: ₦${value}`);
    console.log(`📇 Quantity: ${quantity}`);
    console.log(`📇 Total: ₦${totalAmount}`);

    let transactionId: string | undefined;
    let walletDebited = false;
    let walletRefunded = false; // Track if we already refunded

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
      // STEP 2: Calculate ZealPoints Reward (0.2% cashback)
      // ================================================================
      console.log('💎 [STEP 2] Calculating ZealPoints...');
      
      const zealPointsRate = 0.002; // 0.2%
      const zealPointsEarned = Math.floor(totalAmount * zealPointsRate);
      
      console.log(`💎 ZealPoints to be awarded: ${zealPointsEarned}`);

      // ================================================================
      // STEP 3: Calculate Profit (2% margin)
      // ================================================================
      console.log('💰 [STEP 3] Calculating profit...');
      
      const profitRate = 0.02; // 2%
      const profitAmount = totalAmount * profitRate;
      const totalCharged = totalAmount; // User pays the total amount
      
      console.log(`💰 Profit: ₦${profitAmount.toFixed(2)} (${(profitRate * 100)}%)`);
      console.log(`💰 Total charged: ₦${totalCharged}`);

      // ================================================================
      // STEP 4: Check Wallet Balance
      // ================================================================
      console.log('💳 [STEP 4] Checking wallet balance...');
      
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
      // STEP 5: Create Transaction Record
      // ================================================================
      console.log('📝 [STEP 5] Creating transaction record...');
      
      const transaction = {
        user_id: userId,
        type: 'bill_payment',
        category: 'EPINS',
        provider: service_id.toUpperCase(),
        recipient: `${quantity}x ₦${value} PINs`,
        amount: totalAmount,
        profit_amount: profitAmount,
        total_charged: totalCharged,
        zealpoints_earned: zealPointsEarned,
        value,
        quantity,
        status: 'PROCESSING',
        vtu_request_id: requestId,
        created_at: admin.firestore.Timestamp.now(),
        updated_at: admin.firestore.Timestamp.now(),
      };

      const transactionRef = await db.collection('transactions').add(transaction);
      transactionId = transactionRef.id;

      console.log(`✅ Transaction created: ${transactionId}`);

      // ================================================================
      // STEP 6: Debit Wallet
      // ================================================================
      console.log('💸 [STEP 6] Debiting wallet...');
      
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
        description: `ePINs: ${service_id.toUpperCase()} - ${quantity}x ₦${value}`,
        created_at: admin.firestore.Timestamp.now(),
      });

      // ================================================================
      // STEP 7: Call VTU.ng API
      // ================================================================
      console.log('🌐 [STEP 7] Calling VTU.ng ePINs API...');
      
      try {
        const vtuResponse = await purchaseEPINsVTU(
          requestId,
          service_id.toLowerCase(),
          value,
          quantity
        );

        console.log('📥 VTU.ng response received:', JSON.stringify(vtuResponse));

        const vtuOrderId = extractOrderId(vtuResponse);
        const vtuStatus = extractStatus(vtuResponse);
        const epins = vtuResponse?.data?.epins || [];

        // ================================================================
        // STEP 8: 3-Way Verification Pattern
        // ================================================================
        console.log('🔍 [STEP 8] Verifying VTU.ng response...');

        // ✅ RECOGNIZED SUCCESS - Order completed
        if (isRecognizedSuccess(vtuResponse)) {
          console.log('✅ VTU.ng reported SUCCESS - Order completed');

          await transactionRef.update({
            status: 'COMPLETED',
            vtu_order_id: vtuOrderId,
            vtu_status: vtuStatus,
            vtu_response: vtuResponse,
            epins: epins, // Store ePINs
            completed_at: admin.firestore.Timestamp.now(),
            updated_at: admin.firestore.Timestamp.now(),
          });

          // ================================================================
          // Generate PDF with branded recharge cards
          // ================================================================
          let pdfUrl: string | undefined;
          
          if (epins.length > 0) {
            try {
              console.log('📄 Generating branded PDF for recharge cards...');
              
              pdfUrl = await generateRechargePinsPDF({
                epins,
                network: service_id.toUpperCase(),
                transactionId,
                userId,
                quantity,
                generatedAt: new Date(),
              });

              // Update transaction with PDF URL
              await transactionRef.update({
                pdf_url: pdfUrl,
                updated_at: admin.firestore.Timestamp.now(),
              });

              console.log('✅ PDF generated and stored:', pdfUrl);
            } catch (pdfError) {
              console.error('⚠️ PDF generation failed (non-critical):', pdfError);
              // Don't fail the transaction if PDF generation fails
            }
          }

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
              source: 'epins_purchase',
              reference: transactionId,
              description: `Earned from ePINs purchase: ${service_id.toUpperCase()}`,
              created_at: admin.firestore.Timestamp.now(),
            });

            console.log(`💎 ZealPoints awarded: ${zealPointsEarned}`);
          }

          // Send success notification
          await sendUserNotification(userId, {
            title: '✅ Recharge Cards Generated',
            body: `${quantity}x ₦${value} ${service_id.toUpperCase()} PINs - Total: ₦${totalAmount}`,
            transaction_id: transactionId,
            type: 'epins_success',
          });

          console.log('═══════════════════════════════════════════════════════════');
          console.log('✅ [SUCCESS] ePINs purchase completed');
          console.log('═══════════════════════════════════════════════════════════');

          return {
            success: true,
            transaction_id: transactionId,
            status: 'COMPLETED',
            vtu_order_id: vtuOrderId || undefined,
            new_balance: newBalance,
            zealpoints_earned: zealPointsEarned,
            quantity,
            value,
            total_amount: totalAmount,
            epins: epins.length > 0 ? epins : undefined,
            pdf_url: pdfUrl,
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
            description: `Refund: ePINs purchase failed - ${errorMessage}`,
            created_at: admin.firestore.Timestamp.now(),
          });

          walletRefunded = true; // Mark that we refunded
          console.log('✅ Wallet refunded');

          // Send failure notification
          await sendUserNotification(userId, {
            title: '❌ Recharge Cards Failed',
            body: errorMessage,
            transaction_id: transactionId,
            type: 'epins_failed',
          });

          throw new functions.https.HttpsError('internal', `ePINs purchase failed: ${errorMessage}`);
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
          console.log('⏳ [PROCESSING] ePINs purchase pending - awaiting webhook');
          console.log('═══════════════════════════════════════════════════════════');

          return {
            success: true, // ✅ Allow navigation to receipt
            transaction_id: transactionId,
            status: 'PROCESSING',
            vtu_order_id: vtuOrderId || undefined,
            new_balance: newBalance,
            quantity,
            value,
            total_amount: totalAmount,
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
          endpoint: '/api/v2/epins',
          bill_category: 'EPINS',
          provider: service_id,
          transaction_id: transactionId,
          user_id: userId,
          request_payload: {
            request_id: requestId,
            service_id,
            value,
            quantity,
          },
          response_payload: vtuResponse,
          reason: 'unknown_response_format',
          created_at: admin.firestore.Timestamp.now(),
        });

        console.log('═══════════════════════════════════════════════════════════');
        console.log('⚠️ [PENDING] ePINs purchase requires admin review');
        console.log('═══════════════════════════════════════════════════════════');

        return {
          success: true, // ✅ Allow navigation to receipt
          transaction_id: transactionId,
          status: 'PENDING',
          vtu_order_id: vtuOrderId || undefined,
          new_balance: newBalance,
          quantity,
          value,
          total_amount: totalAmount,
          message: 'Transaction is pending review. You will be notified once verified.',
        };

      } catch (vtuError: any) {
        console.error('❌ VTU.ng API error:', vtuError.message);

        // Check if it's an insufficient balance error
        if (isInsufficientBalanceError('VTU.ng', vtuError)) {
          console.log('🚨 Detected VTU.ng insufficient balance - sending admin alert');

          const userPhone = await extractUserPhone(userId);

          await sendInsufficientBalanceAlert({
            api_provider: 'VTU.ng',
            user_id: userId,
            user_phone: userPhone,
            transaction_type: `ePINs - ${service_id.toUpperCase()}`,
            amount: totalAmount,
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
          description: `Refund: ePINs API error - ${vtuError.message}`,
          created_at: admin.firestore.Timestamp.now(),
        });

        walletRefunded = true; // Mark that we refunded
        console.log('✅ Wallet refunded');

        throw new functions.https.HttpsError('internal', `ePINs purchase failed: ${vtuError.message}`);
      }

    } catch (error: any) {
      console.error('❌ [ERROR] ePINs purchase failed:', error);

      // Refund wallet if it was debited AND not already refunded
      if (walletDebited && !walletRefunded && transactionId) {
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
            description: `Refund: ePINs purchase error - ${error.message}`,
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

      throw new functions.https.HttpsError('internal', `ePINs purchase failed: ${error.message}`);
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
  printRechargePins,
};
