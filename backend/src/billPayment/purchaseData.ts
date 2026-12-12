/**
 * Purchase Data Cloud Function (VTU.ng)
 * 
 * Callable function to purchase data bundles using VTU.ng API
 * 
 * Architecture Pattern: Follows betting/airtime system template
 * - PIN verification
 * - Profit calculation
 * - Balance check
 * - Transaction creation
 * - Wallet debit
 * - VTU.ng API call
 * - 3-way verification (success/failure/processing/unknown)
 * - Admin alerts on insufficient_funds
 * - Automatic refunds on failure
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  PurchaseDataCallableRequest,
  PurchaseDataCallableResponse,
  BillCategory,
  TransactionStatus,
  ProcessBillPaymentRequest,
} from '../types/stroWallet.types';
import {
  validatePhoneNumber,
  mapDataServiceToEnum,
} from '../helpers/stroWalletClient';
import {
  purchaseData as vtuPurchaseData,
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
import { logUnsupportedAPIResponse } from '../helpers/unsupportedResponseLogger';
import {
  getUserPINData,
  isPINLocked,
  verifyPIN as verifyPINHash,
  incrementFailedAttempts,
  resetFailedAttempts,
} from '../helpers/pinHelper';
import { PIN_VALIDATION } from '../types/pin.types';
import {
  getZealPointSettings,
  getUserBalance,
  calculatePointsEarned,
  calculatePointDiscount,
  awardPoints,
  deductPoints,
  updateDailyStats,
} from '../helpers/zealpointHelper';
import {
  sendInsufficientBalanceAlert,
  isInsufficientBalanceError,
  extractUserPhone,
} from '../helpers/adminAlerts';

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Map network name to VTU.ng service_id
 * VTU.ng expects: mtn, airtel, glo, 9mobile, smile (lowercase)
 */
function mapNetworkToVTUServiceId(network: string): string {
  const normalizedNetwork = network.toLowerCase().trim();
  
  const mapping: Record<string, string> = {
    'mtn': 'mtn',
    'airtel': 'airtel',
    'glo': 'glo',
    '9mobile': '9mobile',
    'etisalat': '9mobile', // Legacy name
    'smile': 'smile',
  };
  
  return mapping[normalizedNetwork] || normalizedNetwork;
}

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
    const db = admin.firestore();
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

    console.log(`✅ Notification sent to user: ${userId}`);
  } catch (error) {
    console.error('Error sending user notification:', error);
  }
}

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Purchase data using VTU.ng API
 */
export const purchaseData = functions.https.onCall(
  async (data: PurchaseDataCallableRequest, context): Promise<PurchaseDataCallableResponse> => {
    console.log('🎯 purchaseData called:', JSON.stringify({ ...data, pin: '****' }));
    
    // ========================================================================
    // STEP 1: AUTHENTICATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = context.auth.uid;
    const { phone, service_id, variation_code, amount, pin, zealpoints_to_use } = data;

    // ========================================================================
    // STEP 2: INPUT VALIDATION
    // ========================================================================
    if (!phone || !service_id || !variation_code || !amount) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Phone, service_id, variation_code, and amount are required'
      );
    }

    if (amount <= 0) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Amount must be greater than zero'
      );
    }

    // Validate phone number
    const phoneValidation = validatePhoneNumber(phone);
    if (!phoneValidation.isValid) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        phoneValidation.error || 'Invalid phone number'
      );
    }

    const formattedPhone = phoneValidation.formatted!;

    // Map network to VTU.ng service_id
    const vtuServiceId = mapNetworkToVTUServiceId(service_id);
    
    // Also get enum for metadata
    const serviceEnum = mapDataServiceToEnum(service_id);
    if (!serviceEnum) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid service: ${service_id}`
      );
    }

    const db = admin.firestore();

    // ========================================================================
    // STEP 3: PIN VERIFICATION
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

    let transactionId: string | undefined;
    let zealPointsUsed = 0;
    let zealPointDiscount = 0;

    try {
      // ========================================================================
      // STEP 4: ZEALPOINTS - Calculate discount if user wants to use points
      // ========================================================================
      const zealPointSettings = await getZealPointSettings(db);
      let finalBillAmount = amount;

      if (zealpoints_to_use && zealpoints_to_use > 0) {
        if (!zealPointSettings.system_enabled || !zealPointSettings.allow_redemption) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            'ZealPoint redemption is currently disabled'
          );
        }

        const userBalance = await getUserBalance(db, userId);
        if (!userBalance || userBalance.balance < zealpoints_to_use) {
          throw new functions.https.HttpsError(
            'failed-precondition',
            `Insufficient ZealPoints. Available: ${userBalance?.balance || 0}`
          );
        }

        if (zealpoints_to_use < zealPointSettings.min_redemption_points) {
          throw new functions.https.HttpsError(
            'invalid-argument',
            `Minimum ${zealPointSettings.min_redemption_points} points required`
          );
        }

        const discountCalc = calculatePointDiscount(
          amount,
          zealpoints_to_use,
          zealPointSettings
        );

        zealPointsUsed = discountCalc.points_to_deduct;
        zealPointDiscount = discountCalc.discount_amount;
        finalBillAmount = discountCalc.final_bill_amount;

        console.log(`💎 ZealPoints: ${zealPointsUsed} points → ₦${zealPointDiscount} discount`);
      }

      // ========================================================================
      // STEP 5: PROFIT CALCULATION
      // ========================================================================
      const profit = await calculateProfit({
        bill_amount: finalBillAmount,
        category: BillCategory.DATA,
        provider: service_id,
      });

      console.log(`💰 Profit: ₦${profit.profit_amount}, Total: ₦${profit.total_charged}`);

      // ========================================================================
      // STEP 6: BALANCE CHECK
      // ========================================================================
      const balanceCheck = await hasSufficientBalance(userId, profit.total_charged);
      if (!balanceCheck.sufficient) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient balance. Required: ₦${profit.total_charged}, Available: ₦${balanceCheck.current_balance}`
        );
      }

      // ========================================================================
      // STEP 7: CREATE TRANSACTION RECORD
      // ========================================================================
      const metadata: any = {
        service: serviceEnum,
        service_id: vtuServiceId,
        variation_code,
        phone: formattedPhone,
        original_amount: amount,
      };

      if (zealPointsUsed > 0) {
        metadata.zealpoints_used = zealPointsUsed;
        metadata.zealpoint_discount = zealPointDiscount;
      }

      const request: ProcessBillPaymentRequest = {
        user_id: userId,
        category: BillCategory.DATA,
        provider: service_id,
        recipient: formattedPhone,
        amount: finalBillAmount,
        variation_code,
        metadata,
      };

      transactionId = await createBillPaymentTransaction(
        request,
        profit,
        TransactionStatus.PROCESSING
      );

      console.log(`📝 Transaction created: ${transactionId}`);

      // ========================================================================
      // STEP 8: DEBIT ZEALPOINTS (if used)
      // ========================================================================
      if (zealPointsUsed > 0) {
        await deductPoints(
          db,
          userId,
          zealPointsUsed,
          'data',
          transactionId,
          amount
        );
        await updateDailyStats(db, 'spent', zealPointsUsed);
        console.log(`💎 Deducted ${zealPointsUsed} ZealPoints`);
      }

      // ========================================================================
      // STEP 9: DEBIT WALLET
      // ========================================================================
      const debitResult = await debitWallet({
        user_id: userId,
        amount: profit.total_charged,
        reference: transactionId,
        description: `Data: ${service_id} ${formattedPhone} ₦${amount}${zealPointsUsed > 0 ? ` (${zealPointsUsed} pts)` : ''}`,
        metadata: {
          transaction_id: transactionId,
          category: BillCategory.DATA,
          phone: formattedPhone,
          service: serviceEnum,
          variation_code,
          zealpoints_used: zealPointsUsed,
        },
      });

      if (!debitResult.success) {
        // Refund ZealPoints if wallet debit failed
        if (zealPointsUsed > 0) {
          await awardPoints(db, userId, zealPointsUsed, 'data', transactionId, amount);
        }

        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: debitResult.error,
        });

        throw new functions.https.HttpsError(
          'internal',
          debitResult.error || 'Failed to debit wallet'
        );
      }

      console.log(`💳 Wallet debited: ₦${profit.total_charged}`);

      // ========================================================================
      // STEP 10: CALL VTU.NG API
      // ========================================================================
      console.log(`📞 Calling VTU.ng API: purchaseData`);
      
      try {
        const vtuResponse = await vtuPurchaseData(
          transactionId,      // Use transaction ID as request_id
          formattedPhone,
          vtuServiceId,
          variation_code      // VTU.ng uses variation_id (same as variation_code)
        );

        const vtuOrderId = extractOrderId(vtuResponse);
        const vtuStatus = extractStatus(vtuResponse);

        console.log(`📥 VTU.ng response: order_id=${vtuOrderId}, status=${vtuStatus}`);

        // ========================================================================
        // 3-WAY VERIFICATION SYSTEM
        // ========================================================================

        // CASE 1: Recognized Success (completed-api)
        if (isRecognizedSuccess(vtuResponse)) {
          console.log(`✅ Transaction COMPLETED - recognized success`);

          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.COMPLETED,
            payscribe_reference: vtuOrderId || undefined,
            completed_at: admin.firestore.Timestamp.now(),
            metadata: {
              ...metadata,
              vtu_order_id: vtuOrderId,
              vtu_status: vtuStatus,
              vtu_discount: vtuResponse.data?.discount,
              vtu_amount_charged: vtuResponse.data?.amount_charged,
              vtu_data_plan: vtuResponse.data?.data_plan,
              awaiting_webhook_confirmation: true,
            },
          });

          // Record profit in ledger
          const ledgerData: any = {
            bill_amount: finalBillAmount,
            total_charged: profit.total_charged,
            profit_amount: profit.profit_amount,
            profit_mode: profit.profit_mode,
            profit_value: profit.profit_value,
          };

          if (profit.api_discount_amount !== undefined) {
            ledgerData.api_discount_amount = profit.api_discount_amount;
          }
          if (profit.api_discount_mode) {
            ledgerData.api_discount_mode = profit.api_discount_mode;
          }
          if (profit.api_discount_value !== undefined) {
            ledgerData.api_discount_value = profit.api_discount_value;
          }

          await recordLedgerEntry(
            transactionId,
            BillCategory.DATA,
            service_id,
            ledgerData.bill_amount,
            ledgerData.total_charged,
            ledgerData.profit_amount,
            ledgerData.profit_mode,
            ledgerData.profit_value,
            ledgerData.api_discount_amount,
            ledgerData.api_discount_mode,
            ledgerData.api_discount_value
          );

          // Send success notification
          sendUserNotification(
            userId,
            'Data Purchase Successful',
            `Data bundle sent to ${formattedPhone}`,
            {
              type: 'bill_payment',
              category: 'data',
              transaction_id: transactionId,
              amount: amount.toString(),
            }
          ).catch(console.error);

          // Award ZealPoints
          if (zealPointSettings.system_enabled && zealPointSettings.data.enabled) {
            const pointsEarned = calculatePointsEarned(amount, zealPointSettings.data);

            if (pointsEarned > 0) {
              awardPoints(db, userId, pointsEarned, 'data', transactionId, amount)
                .then(async () => {
                  await updateDailyStats(db, 'earned', pointsEarned);
                  console.log(`💎 Awarded ${pointsEarned} ZealPoints`);
                })
                .catch(console.error);
            }
          }

          return {
            success: true,
            transaction_id: transactionId,
            reference: vtuOrderId || transactionId,
            status: TransactionStatus.COMPLETED,
            new_balance: debitResult.new_balance,
            zealpoints_used: zealPointsUsed,
            zealpoint_discount: zealPointDiscount,
            requires_review: true, // Webhook will finalize
          };
        }

        // CASE 2: Recognized Failure (refunded, insufficient_funds, etc.)
        if (isRecognizedFailure(vtuResponse)) {
          const errorMsg = extractErrorMessage(vtuResponse);
          console.log(`❌ Transaction FAILED: ${errorMsg}`);

          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.FAILED,
            error_message: errorMsg,
            metadata: {
              ...metadata,
              vtu_order_id: vtuOrderId,
              vtu_status: vtuStatus,
              vtu_error: errorMsg,
            },
          });

          // Refund wallet
          await refundWallet(
            userId,
            profit.total_charged,
            transactionId,
            `Data failed: ${errorMsg}`
          );

          // Refund ZealPoints
          if (zealPointsUsed > 0) {
            await awardPoints(db, userId, zealPointsUsed, 'data', transactionId, amount);
            console.log(`💎 Refunded ${zealPointsUsed} ZealPoints`);
          }

          throw new functions.https.HttpsError('internal', `Transaction failed: ${errorMsg}`);
        }

        // CASE 3: Processing Status (processing-api, queued-api)
        if (isProcessingStatus(vtuResponse)) {
          console.log(`⏳ Transaction PROCESSING - awaiting webhook`);

          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.PENDING,
            metadata: {
              ...metadata,
              vtu_order_id: vtuOrderId,
              vtu_status: vtuStatus,
              awaiting_webhook_confirmation: true,
              requires_review: true,
            },
          });

          sendUserNotification(
            userId,
            'Data Purchase Processing',
            `Data bundle for ${formattedPhone}\nYou'll be notified once complete.`,
            {
              type: 'bill_payment',
              category: 'data',
              transaction_id: transactionId,
              status: 'pending',
            }
          ).catch(console.error);

          return {
            success: true, // ✅ Navigate to receipt
            transaction_id: transactionId,
            reference: vtuOrderId || transactionId,
            status: TransactionStatus.PENDING,
            new_balance: debitResult.new_balance,
            zealpoints_used: zealPointsUsed,
            zealpoint_discount: zealPointDiscount,
            requires_review: false,
          };
        }

        // CASE 4: Unrecognized Response - Log for admin review
        console.warn('⚠️ UNRECOGNIZED VTU.ng response format');
        console.warn('Response:', JSON.stringify(vtuResponse));

        await logUnsupportedAPIResponse({
          bill_category: 'DATA',
          provider: service_id,
          api_endpoint: '/api/v2/data',
          request_payload: {
            request_id: transactionId,
            phone: formattedPhone,
            service_id: vtuServiceId,
            variation_id: variation_code,
          },
          response_payload: vtuResponse,
          transaction_id: transactionId,
          user_id: userId,
          amount: finalBillAmount,
          reason: 'unrecognized_response_format',
        });

        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.PENDING,
          metadata: {
            ...metadata,
            vtu_order_id: vtuOrderId,
            vtu_status: vtuStatus,
            requires_review: true,
            review_reason: 'unrecognized_api_response',
            awaiting_admin_action: true,
          },
        });

        sendUserNotification(
          userId,
          'Data Purchase Under Review',
          `Data for ${formattedPhone}\nUnder verification. You'll be notified.`,
          {
            type: 'bill_payment',
            category: 'data',
            transaction_id: transactionId,
            status: 'pending',
          }
        ).catch(console.error);

        return {
          success: true, // ✅ Navigate to receipt
          transaction_id: transactionId,
          reference: vtuOrderId || transactionId,
          status: TransactionStatus.PENDING,
          new_balance: debitResult.new_balance,
          zealpoints_used: zealPointsUsed,
          zealpoint_discount: zealPointDiscount,
          requires_review: true,
        };

      } catch (vtuError: any) {
        // ========================================================================
        // VTU.NG API ERROR HANDLING
        // ========================================================================
        console.error('❌ VTU.ng API error:', vtuError.response?.data || vtuError.message);

        // Check if insufficient API balance
        if (isInsufficientBalanceError('VTU.ng', vtuError)) {
          console.log('🚨 Insufficient VTU.ng balance - alerting admins');

          const userPhone = await extractUserPhone(userId, { phone: formattedPhone });

          sendInsufficientBalanceAlert({
            api_provider: 'VTU.ng',
            user_id: userId,
            user_phone: userPhone,
            transaction_type: `Data - ${service_id}`,
            amount,
            error_code: vtuError.response?.data?.code || 'insufficient_funds',
            error_message: vtuError.message,
            transaction_id: transactionId,
          }).catch(console.error);
        }

        // Update transaction
        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: vtuError.message || 'API error',
        });

        // Refund wallet
        await refundWallet(
          userId,
          profit.total_charged,
          transactionId,
          `Data failed: ${vtuError.message}`
        );

        // Refund ZealPoints
        if (zealPointsUsed > 0) {
          await awardPoints(db, userId, zealPointsUsed, 'data', transactionId, amount);
          console.log(`💎 Refunded ${zealPointsUsed} ZealPoints`);
        }

        throw new functions.https.HttpsError(
          'internal',
          'Transaction failed. Your wallet has been refunded.'
        );
      }

    } catch (error: any) {
      console.error('❌ Error purchasing data:', error);

      // If transaction exists and failed, ensure it's marked as failed
      if (transactionId) {
        const transactionDoc = await db.collection('bill_payment_transactions').doc(transactionId).get();
        const transaction = transactionDoc.data();

        // Don't override if already completed or pending
        if (transaction?.status === TransactionStatus.PROCESSING) {
          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.FAILED,
            error_message: error.message,
          });
        }
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Transaction failed. Please try again or contact support.'
      );
    }
  }
);

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  purchaseData,
};
