/**
 * Purchase Electricity Cloud Function (VTU.ng)
 * 
 * Callable function to purchase electricity/PHCN tokens using VTU.ng API
 * 
 * Architecture Pattern: Follows betting/airtime/data system template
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
  PurchaseElectricityCallableRequest,
  BillCategory,
  TransactionStatus,
  ProcessBillPaymentRequest,
} from '../types/stroWallet.types';
import {
  validateMeterNumber,
  validatePhoneNumber,
} from '../helpers/stroWalletClient';
import {
  purchaseElectricity as vtuPurchaseElectricity,
  verifyCustomer as vtuVerifyCustomer,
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
 * Purchase electricity using VTU.ng API
 */
export const purchaseElectricity = functions.https.onCall(
  async (data: PurchaseElectricityCallableRequest, context) => {
    console.log('🎯 purchaseElectricity called:', JSON.stringify({ ...data, pin: '****' }));
    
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
    const { 
      meter_number, 
      service_id, 
      meter_type, 
      amount, 
      phone, 
      customer_name,
      pin, 
      zealpoints_to_use 
    } = data;
    
    // customer_address might not be in the type, extract it separately
    const customer_address = (data as any).customer_address;

    // ========================================================================
    // STEP 2: INPUT VALIDATION
    // ========================================================================
    if (!meter_number || !service_id || !meter_type || !amount) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Meter number, service_id, meter_type, and amount are required'
      );
    }

    if (!customer_name) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Customer name is required. Please validate meter first.'
      );
    }

    if (amount <= 0) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Amount must be greater than zero'
      );
    }

    // Validate meter number
    const meterValidation = validateMeterNumber(meter_number);
    if (!meterValidation.isValid) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        meterValidation.error || 'Invalid meter number'
      );
    }

    // Validate phone number if provided
    let formattedPhone: string | undefined;
    if (phone) {
      const phoneValidation = validatePhoneNumber(phone);
      if (!phoneValidation.isValid) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          `Invalid phone number: ${phoneValidation.error}`
        );
      }
      formattedPhone = phoneValidation.formatted!;
    }

    // VTU.ng variation_id: "prepaid" or "postpaid"
    const variationId = meter_type.toLowerCase();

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
      // STEP 4: CUSTOMER VERIFICATION (Optional but recommended)
      // ========================================================================
      let verifiedCustomerName = customer_name;
      let verifiedCustomerAddress = customer_address || undefined;
      let minAmount: number | undefined;
      let maxAmount: number | undefined;

      try {
        console.log(`🔍 Verifying customer: ${meter_number} with ${service_id}`);
        
        const verifyResponse = await vtuVerifyCustomer(
          meter_number,
          service_id,
          variationId  // prepaid or postpaid
        );

        if (verifyResponse.code === 'success' && verifyResponse.data) {
          verifiedCustomerName = verifyResponse.data.customer_name || customer_name;
          verifiedCustomerAddress = verifyResponse.data.customer_address || verifiedCustomerAddress;
          minAmount = verifyResponse.data.min_purchase_amount || verifyResponse.data.minimum_amount;
          maxAmount = verifyResponse.data.max_purchase_amount || verifyResponse.data.maximum_amount;

          console.log(`✅ Customer verified: ${verifiedCustomerName}`);

          // Check minimum amount
          if (minAmount && amount < minAmount) {
            throw new functions.https.HttpsError(
              'invalid-argument',
              `Amount below minimum (₦${minAmount})`
            );
          }

          // Check maximum amount
          if (maxAmount && amount > maxAmount) {
            throw new functions.https.HttpsError(
              'invalid-argument',
              `Amount above maximum (₦${maxAmount})`
            );
          }

          // Check for arrears
          const arrears = verifyResponse.data.customer_arrears || verifyResponse.data.outstanding || 0;
          if (arrears > 0) {
            console.log(`⚠️ Customer has arrears: ₦${arrears}`);
            if (amount < arrears) {
              throw new functions.https.HttpsError(
                'invalid-argument',
                `Amount below customer arrears (₦${arrears}). Please pay at least ₦${arrears}`
              );
            }
          }
        }
      } catch (verifyError: any) {
        console.warn('⚠️ Customer verification failed (continuing):', verifyError.message);
        // Continue with provided customer_name - verification is optional
      }

      // ========================================================================
      // STEP 5: ZEALPOINTS - Calculate discount if user wants to use points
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
        category: BillCategory.ELECTRICITY,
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
        service_id,
        meter_number,
        meter_type: variationId,
        customer_name: verifiedCustomerName,  // Use verified name
        original_amount: amount,
      };

      if (verifiedCustomerAddress) {
        metadata.customer_address = verifiedCustomerAddress;
      }

      if (formattedPhone) {
        metadata.phone = formattedPhone;
      }

      if (zealPointsUsed > 0) {
        metadata.zealpoints_used = zealPointsUsed;
        metadata.zealpoint_discount = zealPointDiscount;
      }

      const request: ProcessBillPaymentRequest = {
        user_id: userId,
        category: BillCategory.ELECTRICITY,
        provider: service_id,
        recipient: meter_number,
        amount: finalBillAmount,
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
          'electricity',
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
        description: `Electricity: ${service_id} ${meter_number} ₦${amount}${zealPointsUsed > 0 ? ` (${zealPointsUsed} pts)` : ''}`,
        metadata: {
          transaction_id: transactionId,
          category: BillCategory.ELECTRICITY,
          meter_number,
          service_id,
          meter_type: variationId,
          zealpoints_used: zealPointsUsed,
        },
      });

      if (!debitResult.success) {
        // Refund ZealPoints if wallet debit failed
        if (zealPointsUsed > 0) {
          await awardPoints(db, userId, zealPointsUsed, 'electricity', transactionId, amount);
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
      console.log(`📞 Calling VTU.ng API: purchaseElectricity`);
      
      try {
        const vtuResponse = await vtuPurchaseElectricity(
          transactionId,      // Use transaction ID as request_id
          meter_number,
          service_id,
          variationId,        // prepaid or postpaid
          amount              // VTU.ng expects original amount, not discounted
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

          // Extract token and units from VTU.ng response
          const token = vtuResponse.data?.token || null;
          const units = vtuResponse.data?.units || null;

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
              token,
              units,
              band: vtuResponse.data?.band,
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
            BillCategory.ELECTRICITY,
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
            'Electricity Purchase Successful',
            `₦${amount} ${service_id} - ${meter_number}${token ? `\nToken: ${token}` : ''}`,
            {
              type: 'bill_payment',
              category: 'electricity',
              transaction_id: transactionId,
              amount: amount.toString(),
            }
          ).catch(console.error);

          // Award ZealPoints
          if (zealPointSettings.system_enabled && zealPointSettings.electricity.enabled) {
            const pointsEarned = calculatePointsEarned(amount, zealPointSettings.electricity);

            if (pointsEarned > 0) {
              awardPoints(db, userId, pointsEarned, 'electricity', transactionId, amount)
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
            token,
            units,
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
            `Electricity failed: ${errorMsg}`
          );

          // Refund ZealPoints
          if (zealPointsUsed > 0) {
            await awardPoints(db, userId, zealPointsUsed, 'electricity', transactionId, amount);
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
            'Electricity Purchase Processing',
            `₦${amount} for ${meter_number}\nYou'll be notified once complete.`,
            {
              type: 'bill_payment',
              category: 'electricity',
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
          bill_category: 'ELECTRICITY',
          provider: service_id,
          api_endpoint: '/api/v2/electricity',
          request_payload: {
            request_id: transactionId,
            customer_id: meter_number,
            service_id,
            variation_id: variationId,
            amount,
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
          'Electricity Purchase Under Review',
          `₦${amount} for ${meter_number}\nUnder verification. You'll be notified.`,
          {
            type: 'bill_payment',
            category: 'electricity',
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

          const userPhone = await extractUserPhone(userId, { phone: formattedPhone, recipient: meter_number });

          sendInsufficientBalanceAlert({
            api_provider: 'VTU.ng',
            user_id: userId,
            user_phone: userPhone,
            transaction_type: `Electricity - ${service_id}`,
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
          `Electricity failed: ${vtuError.message}`
        );

        // Refund ZealPoints
        if (zealPointsUsed > 0) {
          await awardPoints(db, userId, zealPointsUsed, 'electricity', transactionId, amount);
          console.log(`💎 Refunded ${zealPointsUsed} ZealPoints`);
        }

        throw new functions.https.HttpsError(
          'internal',
          'Transaction failed. Your wallet has been refunded.'
        );
      }

    } catch (error: any) {
      console.error('❌ Error purchasing electricity:', error);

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
  purchaseElectricity,
};
