/**
 * Convert Airtime to Cash Cloud Function
 * 
 * Callable function to convert excess airtime to wallet cash
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import {
  BillCategory,
  TransactionStatus,
  ProcessBillPaymentRequest,
  ProfitMode,
} from '../types/stroWallet.types';
import {
  validatePhoneNumber,
} from '../helpers/stroWalletClient';
import {
  lookupAirtimeToCashRates,
  convertAirtimeToCashPayscribe,
} from '../helpers/payscribeClient';
import {
  createBillPaymentTransaction,
  updateBillPaymentTransaction,
} from '../helpers/transactionHelpers';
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
// TYPES
// ============================================================================

export interface ConvertAirtimeToCashRequest {
  network: string; // 'mtn' | 'glo' | 'airtel' | '9mobile'
  amount: number; // ₦500 - ₦20,000
  from_phone: string; // User's phone number to send from
  pin: string;
}

export interface ConvertAirtimeToCashResponse {
  success: boolean;
  transaction_id?: string;
  reference?: string;
  status?: TransactionStatus;
  payscribe_phone?: string; // Phone to send airtime to
  amount_to_send?: number;
  amount_to_receive?: number; // After deducting fee
  rate?: number;
  instructions?: string;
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

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Convert airtime to cash
 */
export const convertAirtimeToCash = functions.https.onCall(
  async (data: ConvertAirtimeToCashRequest, context): Promise<ConvertAirtimeToCashResponse> => {
    // Verify authentication
    if (!context.auth) {
      console.error('❌ Unauthenticated request');
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to convert airtime to cash'
      );
    }

    const userId = context.auth.uid;
    const { network, amount, from_phone, pin } = data;

    // Validate input
    if (!network || !amount || !from_phone) {
      console.error('❌ Missing required fields:', { network: !!network, amount: !!amount, from_phone: !!from_phone });
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Network, amount, and phone number are required'
      );
    }

    if (amount < 500) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Minimum airtime conversion amount is ₦500'
      );
    }

    if (amount > 20000) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Maximum airtime conversion amount is ₦20,000 per transaction'
      );
    }

    // Validate phone number
    const phoneValidation = validatePhoneNumber(from_phone);
    if (!phoneValidation.isValid) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        phoneValidation.error || 'Invalid phone number'
      );
    }

    const formattedPhone = phoneValidation.formatted!;

    // ========================================================================
    // PIN VERIFICATION
    // ========================================================================
    if (!pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'PIN is required for airtime conversion'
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
    console.log(`Converting airtime to cash: user=${userId}, network=${network}, amount=${amount}, from=${formattedPhone}`);

    let transactionId: string | undefined;

    try {
      // Get rates and Payscribe phone number
      console.log(`📞 Looking up airtime-to-cash rates...`);
      const ratesResponse = await lookupAirtimeToCashRates();
      console.log(`📥 Rates response:`, JSON.stringify(ratesResponse));

      const networkData = ratesResponse.networks?.find(
        (n: any) => n.network.toLowerCase() === network.toLowerCase()
      );

      if (!networkData) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          `Network ${network} is not supported for airtime-to-cash conversion`
        );
      }

      const payscribePhone = networkData.phone;
      const conversionRate = networkData.rate; // e.g., 0.85 means 85% of airtime value

      const amountToReceive = amount * conversionRate;

      console.log(`Conversion rate: ${conversionRate * 100}%, Will receive: ₦${amountToReceive}`);

      // Create transaction record
      const request: ProcessBillPaymentRequest = {
        user_id: userId,
        category: BillCategory.AIRTIME_TO_CASH,
        provider: network,
        recipient: formattedPhone,
        amount: amount,
        variation_code: network,
        metadata: {
          network,
          from_phone: formattedPhone,
          payscribe_phone: payscribePhone,
          conversion_rate: conversionRate,
          amount_to_receive: amountToReceive,
        },
      };

      // Note: No profit calculation for airtime-to-cash (it's a service, not a purchase)
      const profit = {
        total_charged: 0, // User doesn't pay from wallet
        profit_amount: 0,
        profit_mode: ProfitMode.PERCENTAGE,
        profit_value: 0,
        api_discount_amount: 0,
        total_profit: 0,
      };

      transactionId = await createBillPaymentTransaction(request, profit, TransactionStatus.PROCESSING);

      // Call Payscribe API to initiate conversion
      console.log(`📞 Calling Payscribe API: convertAirtimeToCashPayscribe(${network}, ${amount}, ${payscribePhone}, ${formattedPhone})`);
      
      try {
        const payscribeResponse = await convertAirtimeToCashPayscribe(
          network,
          amount,
          payscribePhone,
          formattedPhone,
          transactionId
        );
        console.log(`📥 Payscribe response received:`, JSON.stringify(payscribeResponse));

        // Extract reference from Payscribe response
        const payscribeRef = payscribeResponse.reference || 
                            payscribeResponse.transaction_id ||
                            payscribeResponse.trans_id ||
                            transactionId;

        // Update transaction to PENDING (waiting for airtime transfer)
        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.PENDING,
          payscribe_reference: payscribeRef,
        });

        console.log(`Airtime-to-cash conversion initiated: ${transactionId}`);
        console.log(`⚠️ User must now transfer ₦${amount} airtime from ${formattedPhone} to ${payscribePhone}`);

        // Send notification with instructions
        sendUserNotification(
          userId,
          'Airtime Conversion Request Initiated',
          `Please transfer ₦${amount} airtime from ${formattedPhone} to ${payscribePhone}. You'll receive ₦${amountToReceive.toFixed(2)} after transfer.`,
          {
            type: 'bill_payment',
            category: 'airtime_to_cash',
            transaction_id: transactionId,
            amount: amount.toString(),
            payscribe_phone: payscribePhone,
          }
        ).catch((error) => {
          console.error('Error sending user notification:', error);
        });

        return {
          success: true,
          transaction_id: transactionId,
          reference: payscribeRef,
          status: TransactionStatus.PENDING,
          payscribe_phone: payscribePhone,
          amount_to_send: amount,
          amount_to_receive: amountToReceive,
          rate: conversionRate,
          instructions: `Please transfer ₦${amount} ${network.toUpperCase()} airtime from ${formattedPhone} to ${payscribePhone}. Once received, ₦${amountToReceive.toFixed(2)} will be credited to your wallet.`,
        };
      } catch (payscribeError: any) {
        // Payscribe API failed
        const errorMessage = payscribeError.message || 'Service provider error';
        console.error('Payscribe API error:', errorMessage, payscribeError);

        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: errorMessage,
        });

        throw new functions.https.HttpsError(
          'internal',
          'Unable to initiate conversion. Please try again or contact support if this persists.'
        );
      }
    } catch (error: any) {
      console.error('Error converting airtime to cash:', error);

      // Update transaction status if created
      if (transactionId) {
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
  convertAirtimeToCash,
};
