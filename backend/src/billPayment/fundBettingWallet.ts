/**
 * Fund Betting Wallet Cloud Function
 * 
 * Callable function to fund betting platform wallets using VTU.ng API
 * Supports: Bet9ja, 1xBet, BetKing, SportyBet, NairaBet, BetWay, and more
 * 
 * 3-Way Verification System:
 * 1. Recognized success (completed-api) → Mark as COMPLETED
 * 2. Recognized failure (refunded, insufficient_funds) → Refund user
 * 3. Processing status (processing-api) → Wait for webhook
 * 4. Unrecognized response → Log and await admin review
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import {
  BillCategory,
  TransactionStatus,
  ProcessBillPaymentRequest,
} from '../types/stroWallet.types';
import {
  validatePhoneNumber,
} from '../helpers/stroWalletClient';
import {
  verifyCustomer as vtuVerifyCustomer,
  fundBettingAccount as vtuFundBetting,
  isRecognizedSuccess,
  isRecognizedFailure,
  isProcessingStatus,
  extractOrderId,
  extractStatus,
  extractErrorMessage,
} from '../helpers/vtuNgClient';
import {
  hasSufficientBalance,
  debitWallet,
  refundWallet,
  calculateProfit,
  createBillPaymentTransaction,
  updateBillPaymentTransaction,
  recordLedgerEntry,
} from '../helpers/transactionHelpers';
import {
  getUserPINData,
  isPINLocked,
  verifyPIN as verifyPINHash,
  incrementFailedAttempts,
  resetFailedAttempts,
} from '../helpers/pinHelper';
import { PIN_VALIDATION } from '../types/pin.types';
import {
  sendInsufficientBalanceAlert,
  isInsufficientBalanceError,
  extractUserPhone,
} from '../helpers/adminAlerts';

const db = admin.firestore();

// ============================================================================
// TYPES
// ============================================================================

export interface FundBettingWalletRequest {
  service_id: string; // 'Bet9ja', 'BetKing', 'SportyBet', etc.
  customer_id: string;
  amount: number;
  phone?: string;
  pin: string;
}

export interface FundBettingWalletResponse {
  success: boolean;
  transaction_id?: string;
  reference?: string;
  status?: TransactionStatus;
  new_balance?: number;
  requires_review?: boolean;
  error?: string;
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Send push notification to user
 */
async function sendUserNotification(
  userId: string,
  title: string,
  body: string,
  data?: Record<string, string>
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

    await admin.messaging().send({
      token: fcmToken,
      notification: {
        title,
        body,
      },
      data: data || {},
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

    console.log(`📬 Notification sent to user ${userId}`);
  } catch (error) {
    console.error(`Failed to send notification to ${userId}:`, error);
  }
}

/**
 * Log unsupported API response for admin review
 */
async function logUnsupportedAPIResponse(data: {
  bill_category: string;
  provider: string;
  api_endpoint: string;
  request_payload: any;
  response_payload: any;
  transaction_id: string;
  user_id: string;
  amount: number;
  reason: string;
  error_message?: string;
}): Promise<void> {
  try {
    await db.collection('unsupported_api_responses').add({
      ...data,
      created_at: admin.firestore.Timestamp.now(),
      resolved: false,
    });
    console.log('📝 Logged unsupported API response');
  } catch (error) {
    console.error('Failed to log unsupported API response:', error);
  }
}

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Fund betting wallet
 */
export const fundBettingWallet = functions.https.onCall(
  async (data: FundBettingWalletRequest, context): Promise<FundBettingWalletResponse> => {
    // Verify authentication
    if (!context.auth) {
      console.error('❌ Unauthenticated request');
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to fund betting wallet'
      );
    }

    const userId = context.auth.uid;
    const { service_id, customer_id, amount, phone, pin } = data;

    // Validate input
    if (!service_id || !customer_id || !amount) {
      console.error('❌ Missing required fields:', { service_id: !!service_id, customer_id: !!customer_id, amount: !!amount });
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Service ID, customer ID, and amount are required'
      );
    }

    if (amount < 100) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Minimum betting wallet funding amount is ₦100'
      );
    }

    if (amount > 100000) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Maximum betting wallet funding amount is ₦100,000 per transaction'
      );
    }

    // Validate phone number if provided
    let formattedPhone: string | undefined;
    if (phone) {
      const phoneValidation = validatePhoneNumber(phone);
      if (!phoneValidation.isValid) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          phoneValidation.error || 'Invalid phone number'
        );
      }
      formattedPhone = phoneValidation.formatted!;
    }

    // ========================================================================
    // PIN VERIFICATION
    // ========================================================================
    if (!pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'PIN is required for bill payment transactions'
      );
    }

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

    console.log(`✅ PIN verified for user ${userId}`);
    console.log(`Funding betting wallet: user=${userId}, service=${service_id}, customer=${customer_id}, amount=₦${amount}`);

    let transactionId: string | undefined;
    let customerName: string | undefined;

    try {
      // ======================================================================
      // STEP 1: Verify Customer (Optional but recommended)
      // ======================================================================
      try {
        console.log(`🔍 Verifying customer: ${service_id}:${customer_id}`);
        const verifyResponse = await vtuVerifyCustomer(customer_id, service_id);
        
        if (verifyResponse.code === 'success' && verifyResponse.data) {
          customerName = verifyResponse.data.customer_name || verifyResponse.data.customer_username;
          console.log(`✅ Customer verified: ${customerName}`);
          
          // Check amount limits
          const minAmount = verifyResponse.data.minimum_amount;
          const maxAmount = verifyResponse.data.maximum_amount;
          
          if (minAmount && amount < minAmount) {
            throw new functions.https.HttpsError(
              'invalid-argument',
              `Amount below minimum (₦${minAmount}) for this provider`
            );
          }
          
          if (maxAmount && amount > maxAmount) {
            throw new functions.https.HttpsError(
              'invalid-argument',
              `Amount above maximum (₦${maxAmount}) for this provider`
            );
          }
        }
      } catch (verifyError: any) {
        // If verification fails, log but continue (some providers may not support verification)
        console.warn('⚠️ Customer verification failed (continuing anyway):', verifyError.message);
      }

      // ======================================================================
      // STEP 2: Calculate Profit & Check Balance
      // ======================================================================
      const profit = await calculateProfit({
        bill_amount: amount,
        category: BillCategory.BETTING,
        provider: service_id,
      });

      console.log(`Profit calculated: ₦${profit.profit_amount}, Total: ₦${profit.total_charged}`);

      const balanceCheck = await hasSufficientBalance(userId, profit.total_charged);
      if (!balanceCheck.sufficient) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient balance. Required: ₦${profit.total_charged}, Available: ₦${balanceCheck.current_balance}`
        );
      }

      // ======================================================================
      // STEP 3: Create Transaction Record
      // ======================================================================
      const metadata: any = {
        service_id,
        customer_id,
        customer_name: customerName,
      };
      
      // Only include phone if it's provided
      if (formattedPhone) {
        metadata.phone = formattedPhone;
      }
      
      const request: ProcessBillPaymentRequest = {
        user_id: userId,
        category: BillCategory.BETTING,
        provider: service_id,
        recipient: customer_id,
        amount,
        variation_code: service_id,
        metadata,
      };

      transactionId = await createBillPaymentTransaction(request, profit, TransactionStatus.PROCESSING);

      // ======================================================================
      // STEP 4: Debit Wallet
      // ======================================================================
      const debitResult = await debitWallet({
        user_id: userId,
        amount: profit.total_charged,
        reference: transactionId,
        description: `Betting: ${service_id} - ${customer_id} ₦${amount}`,
        metadata: {
          transaction_id: transactionId,
          category: BillCategory.BETTING,
          service_id,
          customer_id,
          customer_name: customerName,
        },
      });

      if (!debitResult.success) {
        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: debitResult.error,
        });

        throw new functions.https.HttpsError(
          'internal',
          debitResult.error || 'Failed to debit wallet'
        );
      }

      console.log(`✅ Wallet debited: ${debitResult.transaction_id}, New balance: ₦${debitResult.new_balance}`);

      // ======================================================================
      // STEP 5: Call VTU.ng API
      // ======================================================================
      console.log(`📞 Calling VTU.ng API: fundBettingAccount`);
      
      try {
        const vtuResponse = await vtuFundBetting(
          transactionId, // request_id
          customer_id,
          service_id,
          amount
        );
        
        console.log(`📥 VTU.ng response received:`, JSON.stringify(vtuResponse));

        const vtuOrderId = extractOrderId(vtuResponse);
        const vtuStatus = extractStatus(vtuResponse);

        // ====================================================================
        // 3-WAY VERIFICATION SYSTEM
        // ====================================================================

        // CASE 1: Recognized Success (completed-api)
        if (isRecognizedSuccess(vtuResponse)) {
          console.log(`✅ Recognized SUCCESS response`);
          
          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.COMPLETED,
            payscribe_reference: vtuOrderId || transactionId,
            completed_at: admin.firestore.Timestamp.now(),
            metadata: {
              ...request.metadata,
              vtu_order_id: vtuOrderId,
              vtu_status: vtuStatus,
              vtu_response: vtuResponse,
              awaiting_webhook_confirmation: true,
            },
          });

          // Record ledger entry
          await recordLedgerEntry(
            transactionId,
            BillCategory.BETTING,
            service_id,
            amount,
            profit.total_charged,
            profit.profit_amount,
            profit.profit_mode,
            profit.profit_value
          );

          console.log(`✅ Betting wallet funding completed: ${transactionId}`);
          console.log(`⏳ Awaiting webhook confirmation for final verification`);

          // Send notification (async)
          sendUserNotification(
            userId,
            'Betting Wallet Funded',
            `₦${amount.toFixed(2)} added to your ${service_id} account (${customer_id})`,
            {
              type: 'bill_payment',
              category: 'betting',
              transaction_id: transactionId,
              amount: amount.toString(),
              service_id: service_id,
              customer_id: customer_id,
            }
          ).catch(console.error);

          return {
            success: true,
            transaction_id: transactionId,
            reference: vtuOrderId || transactionId,
            status: TransactionStatus.COMPLETED,
            new_balance: debitResult.new_balance,
            requires_review: true, // Webhook confirmation pending
          };
        }

        // CASE 2: Recognized Failure (refunded, insufficient_funds, etc.)
        if (isRecognizedFailure(vtuResponse)) {
          const errorMsg = extractErrorMessage(vtuResponse);
          console.error(`❌ Recognized FAILURE response: ${errorMsg}`);

          // Check if this is an insufficient balance error
          if (isInsufficientBalanceError('VTU.ng', vtuResponse)) {
            console.log('🚨 Insufficient API balance detected - alerting admins');
            
            const userPhone = await extractUserPhone(userId, { phone: formattedPhone, recipient: customer_id });
            
            sendInsufficientBalanceAlert({
              api_provider: 'VTU.ng',
              user_id: userId,
              user_phone: userPhone,
              transaction_type: `Betting - ${service_id}`,
              amount,
              error_code: vtuResponse.code || 'insufficient_funds',
              error_message: errorMsg,
              transaction_id: transactionId,
            }).catch(console.error);
          }

          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.FAILED,
            payscribe_reference: vtuOrderId || transactionId,
            error_message: errorMsg,
            metadata: {
              ...request.metadata,
              vtu_order_id: vtuOrderId,
              vtu_status: vtuStatus,
              vtu_response: vtuResponse,
            },
          });

          // Refund wallet
          await refundWallet(
            userId,
            profit.total_charged,
            transactionId,
            `Betting funding failed: ${errorMsg}`
          );

          throw new functions.https.HttpsError(
            'internal',
            `Transaction failed: ${errorMsg}`
          );
        }

        // CASE 3: Processing Status (processing-api, queued-api, etc.)
        if (isProcessingStatus(vtuResponse)) {
          console.log(`⏳ Transaction PROCESSING - awaiting webhook`);

          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.PENDING,
            payscribe_reference: vtuOrderId || transactionId,
            metadata: {
              ...request.metadata,
              vtu_order_id: vtuOrderId,
              vtu_status: vtuStatus,
              vtu_response: vtuResponse,
              awaiting_webhook_confirmation: true,
              requires_review: true,
            },
          });

          return {
            success: true, // ✅ Changed to true so user can see receipt
            transaction_id: transactionId,
            reference: vtuOrderId || transactionId,
            status: TransactionStatus.PENDING,
            new_balance: debitResult.new_balance,
            requires_review: false, // ✅ Don't show review message
          };
        }

        // CASE 4: Unrecognized Response - Log and await admin review
        console.warn(`⚠️ UNRECOGNIZED VTU.ng response format - logging for admin review`);
        
        await logUnsupportedAPIResponse({
          bill_category: 'BETTING',
          provider: service_id,
          api_endpoint: '/api/v2/betting',
          request_payload: {
            request_id: transactionId,
            customer_id,
            service_id,
            amount,
          },
          response_payload: vtuResponse,
          transaction_id: transactionId,
          user_id: userId,
          amount,
          reason: 'unrecognized_response_format',
          error_message: `Response does not match known success, failure, or processing patterns`,
        });

        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.PENDING,
          payscribe_reference: vtuOrderId || transactionId,
          metadata: {
            ...request.metadata,
            vtu_order_id: vtuOrderId,
            vtu_status: vtuStatus,
            vtu_response: vtuResponse,
            requires_review: true,
            review_reason: 'unrecognized_api_response',
            awaiting_admin_action: true,
          },
        });

        return {
          success: true, // ✅ Changed to true so user can see receipt
          transaction_id: transactionId,
          reference: vtuOrderId || transactionId,
          status: TransactionStatus.PENDING,
          new_balance: debitResult.new_balance,
          requires_review: true, // Keep true for admin attention
        };

      } catch (vtuError: any) {
        // VTU.ng API call failed - refund user
        const errorMessage = vtuError.message || 'VTU.ng API error';
        console.error('❌ VTU.ng API error:', errorMessage);
        
        // Log error structure for debugging
        console.log('Error structure check:', {
          hasCode: !!vtuError.code,
          code: vtuError.code,
          hasResponseData: !!vtuError.response?.data,
          responseDataCode: vtuError.response?.data?.code,
          responseDataMessage: vtuError.response?.data?.message,
        });

        // Check if this is an insufficient balance error
        const isInsufficient = isInsufficientBalanceError('VTU.ng', vtuError);
        console.log(`Is insufficient balance error: ${isInsufficient}`);
        
        if (isInsufficient) {
          console.log('🚨 Insufficient API balance detected - alerting admins');
          
          const userPhone = await extractUserPhone(userId, { phone: formattedPhone, recipient: customer_id });
          
          sendInsufficientBalanceAlert({
            api_provider: 'VTU.ng',
            user_id: userId,
            user_phone: userPhone,
            transaction_type: `Betting - ${service_id}`,
            amount,
            error_code: vtuError.code || vtuError.response?.data?.code || 'api_error',
            error_message: errorMessage,
            transaction_id: transactionId,
          }).catch(console.error);
        }

        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: errorMessage,
        });

        // Refund wallet
        await refundWallet(
          userId,
          profit.total_charged,
          transactionId,
          `Betting funding failed: ${errorMessage}`
        );

        throw new functions.https.HttpsError(
          'internal',
          'Unable to complete transaction. Your wallet has been refunded. Please try again or contact support if this persists.'
        );
      }
    } catch (error: any) {
      console.error('❌ Error funding betting wallet:', error);

      // Check if transaction was already completed
      if (transactionId) {
        const transactionDoc = await db.collection('bill_payment_transactions').doc(transactionId).get();
        const transaction = transactionDoc.data();
        
        if (transaction?.status === TransactionStatus.COMPLETED) {
          console.log('⚠️ Transaction already COMPLETED, not refunding');
          throw error instanceof functions.https.HttpsError ? error : new functions.https.HttpsError(
            'internal',
            'Transaction succeeded but post-processing failed'
          );
        }

        // Update transaction status
        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: error.message,
        });
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Transaction failed. Please try again or contact support if this persists.'
      );
    }
  }
);

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  fundBettingWallet,
};
