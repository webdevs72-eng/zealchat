/**
 * Purchase Data Cloud Function
 * 
 * Callable function to purchase data bundles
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
  buyDataPayscribe,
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
import {
  getZealPointSettings,
  getUserBalance,
  calculatePointDiscount,
  calculatePointsEarned,
  awardPoints,
  deductPoints,
  updateDailyStats,
} from '../helpers/zealpointHelper';

const db = admin.firestore();

// ============================================================================
// HELPER FUNCTIONS - NOTIFICATION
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

    console.log(`✅ Notification sent to user: ${userId}`);
  } catch (error) {
    console.error('Error sending user notification:', error);
    throw error;
  }
}

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Purchase data bundle
 */
export const purchaseData = functions.https.onCall(
  async (data: PurchaseDataCallableRequest, context): Promise<PurchaseDataCallableResponse> => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to purchase data'
      );
    }

    const userId = context.auth.uid;
    const { phone, service_id, variation_code, amount, zealpoints_to_use } = data;

    console.log(`📱 Data purchase request: user=${userId}, phone=${phone}, amount=${amount}, service=${service_id}, plan=${variation_code}, zealpoints=${zealpoints_to_use || 0}`);

    // Validate input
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

    // Map service to enum
    const serviceEnum = mapDataServiceToEnum(service_id);
    if (!serviceEnum) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid data service: ${service_id}`
      );
    }

    console.log(`Purchasing data: user=${userId}, phone=${formattedPhone}, service=${service_id}, plan=${variation_code}, amount=${amount}`);

    let transactionId: string | undefined;
    let planName: string | undefined;
    let zealPointsUsed = 0;
    let zealPointDiscount = 0;

    // Get ZealPoint settings
    const zealPointSettings = await getZealPointSettings(db);

    try {
      // ========================================================================
      // STEP 1: ZEALPOINTS - Calculate discount if user wants to use points
      // ========================================================================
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
            `Insufficient ZealPoints. Available: ${userBalance?.balance || 0}, Requested: ${zealpoints_to_use}`
          );
        }

        if (zealpoints_to_use < zealPointSettings.min_redemption_points) {
          throw new functions.https.HttpsError(
            'invalid-argument',
            `Minimum ${zealPointSettings.min_redemption_points} points required for redemption`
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

        console.log(`ZealPoints: Using ${zealPointsUsed} points for ₦${zealPointDiscount} discount`);
      }

      // Get plan details
      const planDetails = await getDataPlanDetails(service_id, variation_code);
      planName = planDetails?.name || `Data Plan ${variation_code}`;

      console.log(`Plan details: ${planName} - ₦${planDetails?.amount || amount}`);

      // Calculate profit on finalBillAmount (after ZealPoint discount)
      const profit = await calculateProfit({
        bill_amount: finalBillAmount,
        category: BillCategory.DATA,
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
        category: BillCategory.DATA,
        provider: service_id,
        recipient: formattedPhone,
        amount,
        variation_code,
        metadata: {
          service_id: serviceEnum,
          plan_name: planName,
          original_amount: amount,
          zealpoints_used: zealPointsUsed,
          zealpoint_discount: zealPointDiscount,
        },
      };

      transactionId = await createBillPaymentTransaction(request, profit, TransactionStatus.PROCESSING);

      // Deduct ZealPoints if used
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
        console.log(`Deducted ${zealPointsUsed} ZealPoints from user ${userId}`);
      }

      // Debit wallet
      const debitResult = await debitWallet({
        user_id: userId,
        amount: profit.total_charged,
        reference: transactionId,
        description: `Data purchase: ${planName || variation_code} ₦${amount}${zealPointsUsed > 0 ? ` (${zealPointsUsed} points used)` : ''}`,
        metadata: {
          transaction_id: transactionId,
          category: BillCategory.DATA,
          phone: formattedPhone,
          service_id: serviceEnum,
          plan_name: planName,
          zealpoints_used: zealPointsUsed,
        },
      });

      if (!debitResult.success) {
        // Refund ZealPoints if wallet debit failed
        if (zealPointsUsed > 0) {
          await awardPoints(
            db,
            userId,
            zealPointsUsed,
            'data',
            transactionId,
            amount
          );
          console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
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

      console.log(`Wallet debited: ${debitResult.transaction_id}, New balance: ${debitResult.new_balance}`);

      // Call Payscribe API
      // Payscribe requires: plan (variation_code), recipient (phone), network, ref
      console.log(`📞 Calling Payscribe API: buyDataPayscribe(${formattedPhone}, ${variation_code}, ${service_id}, ${transactionId})`);
      
      try {
        const payscribeResponse = await buyDataPayscribe(
          formattedPhone, 
          variation_code, // planId
          service_id, // network
          transactionId // reference
        );
        console.log(`📥 Payscribe response received:`, JSON.stringify(payscribeResponse));

        // Extract reference from Payscribe response
        const payscribeRef = payscribeResponse.reference || 
                            payscribeResponse.transaction_id ||
                            payscribeResponse.transactionId ||
                            transactionId;

        // Extract and normalize Payscribe status
        // Payscribe returns either 'status' or 'transaction_status'
        const payscribeStatus = (
          payscribeResponse.transaction_status || 
          payscribeResponse.status || 
          ''
        ).toString().toLowerCase();
        const payscribeMessage = payscribeResponse.message || payscribeResponse.description || '';

        console.log(`Payscribe Status: "${payscribeStatus}", Message: "${payscribeMessage}"`);

        // Determine transaction status based on Payscribe response
        let finalStatus: TransactionStatus;
        let shouldNotifyUser = false;
        let shouldAwardPoints = false;
        let shouldRefund = false;
        let requiresReview = false;

        // Known SUCCESS statuses (add more as discovered)
        // Check both string status and boolean success field
        if (payscribeStatus === 'success' || 
            payscribeStatus === 'successful' || 
            payscribeStatus === 'completed' ||
            payscribeStatus === 'delivered' ||
            payscribeStatus === 'true' ||
            payscribeResponse.success === true ||
            payscribeResponse.status === true) {
          
          finalStatus = TransactionStatus.COMPLETED;
          shouldNotifyUser = true;
          shouldAwardPoints = true;
          console.log(`✅ Transaction COMPLETED - recognized success status`);

        // Known FAILURE statuses (add more as discovered)
        } else if (payscribeStatus === 'failed' || 
                   payscribeStatus === 'failure' || 
                   payscribeStatus === 'error' ||
                   payscribeStatus === 'declined' ||
                   payscribeStatus === 'rejected' ||
                   payscribeResponse.success === false) {
          
          finalStatus = TransactionStatus.FAILED;
          shouldRefund = true;
          console.log(`❌ Transaction FAILED - recognized failure status`);

        // UNKNOWN/UNRECOGNIZED statuses - HOLD for admin review
        } else {
          finalStatus = TransactionStatus.PENDING;
          requiresReview = true;
          console.log(`⚠️ Transaction PENDING - Unrecognized status: "${payscribeStatus}". REQUIRES ADMIN REVIEW.`);
          console.log(`⚠️ DO NOT REFUND. Money and points remain debited until admin resolves.`);
        }

        // Update transaction with appropriate status
        const updateData: any = {
          status: finalStatus,
          payscribe_reference: payscribeRef,
          payscribe_status: payscribeStatus,
          payscribe_message: payscribeMessage,
          payscribe_raw_response: payscribeResponse,
          requires_review: requiresReview,
        };

        if (finalStatus === TransactionStatus.COMPLETED) {
          updateData.completed_at = admin.firestore.Timestamp.now();
        }

        await updateBillPaymentTransaction(transactionId, updateData);

        // Handle refund ONLY if transaction clearly failed
        if (shouldRefund) {
          console.log(`💸 Refunding failed transaction ${transactionId}`);
          
          await refundWallet(
            userId,
            profit.total_charged,
            transactionId,
            `Data purchase failed: ${payscribeMessage}`
          );

          if (zealPointsUsed > 0) {
            await awardPoints(db, userId, zealPointsUsed, 'data', transactionId, amount);
            console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
          }

          throw new functions.https.HttpsError(
            'internal',
            `Data purchase failed: ${payscribeMessage}`
          );
        }

        // Record ledger entry only if completed
        if (finalStatus === TransactionStatus.COMPLETED) {
          await recordLedgerEntry(
            transactionId,
            BillCategory.DATA,
            service_id,
            amount,
            profit.total_charged,
            profit.profit_amount,
            profit.profit_mode,
            profit.profit_value
          );
        }

        console.log(`Data purchase final status: ${finalStatus} - ${transactionId}`);

        // Send notification based on status
        if (shouldNotifyUser) {
          // Success notification
          sendUserNotification(
            userId,
            'Data Purchase Successful',
            `${planName || 'Data bundle'} for ${formattedPhone} - ₦${amount}`,
            {
              type: 'bill_payment',
              category: 'data',
              transaction_id: transactionId,
              amount: amount.toString(),
            }
          ).catch((error) => {
            console.error('Error sending user notification:', error);
          });
        } else if (requiresReview) {
          // Pending notification
          sendUserNotification(
            userId,
            'Data Purchase Processing',
            `${planName || 'Data bundle'} for ${formattedPhone} - ₦${amount}\nWe're confirming delivery. You'll be notified once complete.`,
            {
              type: 'bill_payment',
              category: 'data',
              transaction_id: transactionId,
              status: 'pending',
            }
          ).catch((error) => {
            console.error('Error sending user notification:', error);
          });
        }

        // Award points ONLY if completed
        if (shouldAwardPoints && zealPointSettings.system_enabled && zealPointSettings.data.enabled) {
          const pointsEarned = calculatePointsEarned(
            amount, // Award based on original amount
            zealPointSettings.data
          );

          if (pointsEarned > 0) {
            // Run in background - don't await
            awardPoints(
              db,
              userId,
              pointsEarned,
              'data',
              transactionId,
              amount
            ).then(async () => {
              await updateDailyStats(db, 'earned', pointsEarned);
              console.log(`Awarded ${pointsEarned} ZealPoints to user ${userId}`);
            }).catch((error) => {
              console.error('Error awarding points:', error);
            });
          }
        }

        return {
          success: true,
          transaction_id: transactionId,
          reference: payscribeRef,
          status: finalStatus,
          new_balance: debitResult.new_balance,
          plan_name: planName,
          zealpoints_used: zealPointsUsed,
          zealpoint_discount: zealPointDiscount,
          requires_review: requiresReview,
        };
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
          `Data purchase failed: ${errorMessage}`
        );

        // Refund ZealPoints if used
        if (zealPointsUsed > 0) {
          await awardPoints(
            db,
            userId,
            zealPointsUsed,
            'data',
            transactionId,
            amount
          );
          console.log(`Refunded ${zealPointsUsed} ZealPoints to user ${userId}`);
        }

        throw new functions.https.HttpsError(
          'internal',
          `Data purchase failed: ${errorMessage}`
        );
      }
    } catch (error: any) {
      console.error('Error purchasing data:', error);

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
        'Failed to purchase data',
        error.message
      );
    }
  }
);

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Get data plan details from cache
 */
async function getDataPlanDetails(
  serviceId: string,
  variationCode: string
): Promise<{ name: string; amount: number } | null> {
  try {
    // First try bill_products collection (legacy)
    const productId = `data_${serviceId}_${variationCode}`;
    const productDoc = await db.collection('bill_products').doc(productId).get();

    if (productDoc.exists) {
      const product = productDoc.data();
      return {
        name: product!.name,
        amount: product!.amount,
      };
    }

    // Fall back to payscribe_cache collection
    const cacheKey = `data_plans_${serviceId}`;
    const cacheDoc = await db.collection('payscribe_cache').doc(cacheKey).get();
    
    if (cacheDoc.exists) {
      const cacheData = cacheDoc.data();
      const plans = cacheData?.plans || [];
      
      // Find the plan with matching code
      const plan = plans.find((p: any) => p.code === variationCode);
      
      if (plan) {
        console.log(`Found plan in cache: ${plan.name} - ₦${plan.amount}`);
        return {
          name: plan.name,
          amount: plan.amount,
        };
      }
    }

    console.warn(`Plan not found: ${serviceId} - ${variationCode}`);
    return null;
  } catch (error) {
    console.error('Error fetching data plan details:', error);
    return null;
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  purchaseData,
};
