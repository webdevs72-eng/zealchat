/**
 * Purchase Electricity Cloud Function
 * 
 * Callable function to purchase electricity/buy PHCN token
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  PurchaseElectricityCallableRequest,
  BillCategory,
  TransactionStatus,
  MeterType,
  ProcessBillPaymentRequest,
} from '../types/stroWallet.types';
import {
  validateMeterNumber,
  validatePhoneNumber,
} from '../helpers/stroWalletClient';
import {
  buyElectricityPayscribe,
} from '../helpers/payscribeClient';
import {
  hasSufficientBalance,
  debitWallet,
  refundWallet,
  calculateProfit,
  createBillPaymentTransaction,
  updateBillPaymentTransaction,
  recordLedgerEntry,
} from '../helpers/transactionHelpers';

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Purchase electricity token
 */
export const purchaseElectricity = functions.https.onCall(
  async (data: PurchaseElectricityCallableRequest, context) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to purchase electricity'
      );
    }

    const userId = context.auth.uid;
    const { meter_number, service_id, meter_type, amount, phone, customer_name, pin } = data;
    
    // TODO: Add ZealPoints redemption support (data.zealpoints_to_use)

    // Validate input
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

    if (!pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'PIN is required'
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

    // Validate meter type
    if (meter_type !== MeterType.PREPAID && meter_type !== MeterType.POSTPAID) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Meter type must be either prepaid or postpaid'
      );
    }

    console.log(`Purchasing electricity: user=${userId}, meter=${meter_number}, provider=${service_id}, type=${meter_type}, amount=${amount}`);

    let transactionId: string | undefined;

    try {
      // Calculate profit
      const profit = await calculateProfit({
        bill_amount: amount,
        category: BillCategory.ELECTRICITY,
        provider: service_id,
      });

      console.log(`Profit calculated: ${profit.profit_amount}, Total: ${profit.total_charged}`);

      // Check sufficient balance
      const balanceCheck = await hasSufficientBalance(userId, profit.total_charged);
      if (!balanceCheck.sufficient) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          `Insufficient balance. Required: ₦${profit.total_charged}, Available: ₦${balanceCheck.current_balance}`
        );
      }

      // Create transaction record
      const request: ProcessBillPaymentRequest = {
        user_id: userId,
        category: BillCategory.ELECTRICITY,
        provider: service_id,
        recipient: meter_number,
        amount,
        variation_code: meter_type,
        metadata: {
          meter_type,
          phone: formattedPhone,
        },
      };

      transactionId = await createBillPaymentTransaction(request, profit, TransactionStatus.PROCESSING);

      // Debit wallet
      const debitResult = await debitWallet({
        user_id: userId,
        amount: profit.total_charged,
        reference: transactionId,
        description: `Electricity: ${service_id} ${meter_type} ₦${amount}`,
        metadata: {
          transaction_id: transactionId,
          category: BillCategory.ELECTRICITY,
          meter_number,
          service_id,
          meter_type,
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

      console.log(`Wallet debited: ${debitResult.transaction_id}, New balance: ${debitResult.new_balance}`);

      // Call Payscribe API
      // Note: Payscribe requires customerName from validation
      console.log(`📞 Calling Payscribe API: buyElectricityPayscribe(${meter_number}, ${meter_type}, ${amount}, ${service_id}, ${customer_name})`);
      
      try {
        const payscribeResponse = await buyElectricityPayscribe(
          meter_number, 
          meter_type, 
          amount, 
          service_id, 
          customer_name,
          transactionId, // reference
          formattedPhone
        );
        console.log(`📥 Payscribe response received:`, JSON.stringify(payscribeResponse));

        // Import response logger
        const {
          isRecognizedSuccessResponse,
          isRecognizedFailureResponse,
          logUnsupportedAPIResponse,
          extractTransactionId,
          extractStatus,
        } = await import('../helpers/unsupportedResponseLogger');

        // Check if response is recognized
        const isSuccess = isRecognizedSuccessResponse(payscribeResponse);
        const isFailure = isRecognizedFailureResponse(payscribeResponse);

        if (!isSuccess && !isFailure) {
          // UNRECOGNIZED RESPONSE - Log it and set transaction to PENDING with review flag
          console.warn(`⚠️ Unrecognized Payscribe response format - logging for admin review`);
          
          await logUnsupportedAPIResponse({
            bill_category: 'ELECTRICITY',
            provider: service_id,
            api_endpoint: '/electricity/vend',
            request_payload: {
              meter_number,
              meter_type,
              amount,
              service_id,
              customer_name,
              ref: transactionId,
              phone: formattedPhone,
            },
            response_payload: payscribeResponse,
            transaction_id: transactionId,
            user_id: userId,
            amount,
            reason: 'unrecognized_response_format',
            error_message: `Response does not match known success or failure patterns`,
          });

          // Update transaction to PENDING with requires_review flag
          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.PENDING,
            metadata: {
              ...request.metadata,
              payscribe_response: payscribeResponse,
              requires_review: true,
              review_reason: 'unrecognized_api_response',
              awaiting_admin_action: true,
              customer_name,
            },
          });

          return {
            success: false,
            transaction_id: transactionId,
            reference: transactionId,
            status: TransactionStatus.PENDING,
            new_balance: debitResult.new_balance,
            requires_review: true,
            message: 'Transaction is pending review. You will be notified once it is verified.',
          };
        }

        // Extract reference and token from Payscribe response
        const payscribeTransactionId = extractTransactionId(payscribeResponse) || transactionId;
        const payscribeStatus = extractStatus(payscribeResponse) || 'unknown';
        const payscribeRef = payscribeResponse.reference || 
                            payscribeTransactionId ||
                            transactionId;
        
        const token = payscribeResponse.token || payscribeResponse.meter_token || undefined;

        // If recognized as success
        if (isSuccess) {
          // ========================================================================
          // 3-WAY VERIFICATION SYSTEM (like data purchases)
          // ========================================================================
          // On initial success, mark as COMPLETED
          // Webhook will verify and update if needed
          // Admin review handles any stuck transactions
          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.COMPLETED,
            payscribe_reference: payscribeRef,
            token: token,
            completed_at: admin.firestore.Timestamp.now(),
            metadata: {
              ...request.metadata,
              awaiting_webhook_confirmation: true, // Flag for webhook
              payscribe_transaction_id: payscribeTransactionId,
              payscribe_status: payscribeStatus,
              customer_name,
            },
          });

        // Record ledger entry
        await recordLedgerEntry(
          transactionId,
          BillCategory.ELECTRICITY,
          service_id,
          amount,
          profit.total_charged,
          profit.profit_amount,
          profit.profit_mode,
          profit.profit_value
        );

        console.log(`Electricity purchase completed: ${transactionId}${token ? `, Token: ${token}` : ''}`);
        console.log(`⚠️ Transaction awaiting webhook confirmation from Payscribe`);

        return {
          success: true,
          transaction_id: transactionId,
          reference: payscribeRef,
          token: token,
          status: TransactionStatus.COMPLETED,
          new_balance: debitResult.new_balance,
          requires_review: false, // Will be updated by webhook if issues
        };
        }

        // If recognized as failure, refund user
        if (isFailure) {
          const errorMsg = payscribeResponse.error || 
                          payscribeResponse.message || 
                          payscribeResponse.remark ||
                          'Transaction failed at provider';
          
          console.error(`❌ Payscribe API returned failure: ${errorMsg}`);

          await updateBillPaymentTransaction(transactionId, {
            status: TransactionStatus.FAILED,
            payscribe_reference: payscribeRef,
            error_message: errorMsg,
            metadata: {
              ...request.metadata,
              payscribe_transaction_id: payscribeTransactionId,
              payscribe_status: payscribeStatus,
              payscribe_response: payscribeResponse,
              customer_name,
            },
          });

          // Refund wallet
          await refundWallet(
            userId,
            profit.total_charged,
            transactionId,
            `Electricity purchase failed: ${errorMsg}`
          );

          throw new functions.https.HttpsError(
            'internal',
            `Electricity purchase failed: ${errorMsg}`
          );
        }

        // Should never reach here - all paths above return or throw
        throw new functions.https.HttpsError(
          'internal',
          'Unexpected state: Payscribe response validation failed'
        );
      } catch (payscribeError: any) {
        // Payscribe API failed - refund user
        const errorMessage = payscribeError.message || 'Payscribe API error';
        console.error('Payscribe API error:', errorMessage, payscribeError);

        await updateBillPaymentTransaction(transactionId, {
          status: TransactionStatus.FAILED,
          error_message: errorMessage,
        });

        // Refund wallet
        await refundWallet(
          userId,
          profit.total_charged,
          transactionId,
          `Electricity purchase failed: ${errorMessage}`
        );

        throw new functions.https.HttpsError(
          'internal',
          `Electricity purchase failed: ${errorMessage}`
        );
      }
    } catch (error: any) {
      console.error('Error purchasing electricity:', error);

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
        'Failed to purchase electricity',
        error.message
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
