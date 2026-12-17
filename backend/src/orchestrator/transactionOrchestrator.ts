/**
 * Transaction Orchestrator
 * 
 * Coordinates the entire bill payment flow:
 * 1. Security checks
 * 2. Amount calculations
 * 3. Balance validations
 * 4. Provider calls
 * 5. Response evaluation
 * 6. Status updates
 * 7. Rollback on failure
 */

import * as admin from 'firebase-admin';
import { BillType } from '../constants/billTypes';
import { TransactionStatus, Environment } from '../constants/statuses';
import { ProviderId } from '../constants/providers';
import { COLLECTIONS } from '../constants/collections';
import { 
  BillTransaction, 
  CreateTransactionRequest, 
  ProcessBillPaymentResponse 
} from '../types/transaction.types';
import { ProviderBillRequest, ProviderBillResponse } from '../types/provider.types';

// Security imports
import { validateUserAccess } from '../core/security/authCheck';
import { verifyPin } from '../core/security/pinVerification';
import { checkWalletFreeze } from '../core/security/walletFreezeCheck';
import { validateAndCheckIdempotency } from '../core/security/idempotencyCheck';

// Wallet imports
import { debitWallet, refundWallet, hasSufficientBalance } from '../core/wallet/walletService';
import { calculateProfit } from '../core/wallet/profitCalculation';

// ZealPoints imports
import { 
  validateRedemption, 
  calculateDiscountFromPoints, 
  redeemPoints, 
  refundPoints,
  awardPoints,
  calculatePointsEarned,
} from '../core/zealpoints/zealPointsService';

// Response engine imports
import { evaluateResponse } from '../core/responseEngine/ruleEvaluator';
import { addToReviewQueue } from '../core/responseEngine/reviewQueueManager';

/**
 * Process a bill payment transaction (main entry point)
 * 
 * @param request - Transaction request
 * @param authToken - Firebase ID token
 * @returns Processing result
 */
export async function processBillPayment(
  request: CreateTransactionRequest,
  authToken: string
): Promise<ProcessBillPaymentResponse> {
  const startTime = Date.now();
  let transactionId: string | null = null;
  
  try {
    console.log('=== BILL PAYMENT STARTED ===', {
      userId: request.userId,
      billType: request.billType,
      amount: request.amount,
    });
    
    // ========================================================================
    // PHASE 1: SECURITY CHECKS
    // ========================================================================
    
    // 1.1 Verify authentication
    const authCheck = await validateUserAccess(authToken);
    if (!authCheck.success || !authCheck.userId) {
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: authCheck.error || 'Authentication failed',
        error: authCheck.error || undefined,
      };
    }
    
    // 1.2 Verify user ID matches token
    if (authCheck.userId !== request.userId) {
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: 'User ID mismatch',
        error: 'Unauthorized',
      };
    }
    
    // 1.3 Verify PIN
    const pinCheck = await verifyPin(request.userId, request.pin);
    if (!pinCheck.valid) {
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: pinCheck.error || 'Invalid PIN',
        error: pinCheck.error || undefined,
      };
    }
    
    // 1.4 Check wallet freeze
    const freezeCheck = await checkWalletFreeze(request.userId);
    if (freezeCheck.frozen) {
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: freezeCheck.reason || 'Wallet is frozen',
        error: freezeCheck.reason || undefined,
      };
    }
    
    // 1.5 Check idempotency
    const idemCheck = await validateAndCheckIdempotency(
      request.userId,
      request.idempotencyKey
    );
    if (idemCheck.isDuplicate && idemCheck.existingTransactionId) {
      return {
        success: false,
        transactionId: idemCheck.existingTransactionId,
        status: TransactionStatus.FAILED,
        message: 'Duplicate request detected',
        error: idemCheck.error || undefined,
      };
    }
    
    console.log('✅ Security checks passed');
    
    // ========================================================================
    // PHASE 2: AMOUNT CALCULATIONS
    // ========================================================================
    
    const amount = request.amount;
    const pointsToRedeem = request.pointsToRedeem || 0;
    
    // 2.1 Calculate profit
    const profitAmount = await calculateProfit(request.billType, amount);
    
    // 2.2 Calculate discount from points
    let discountAmount = 0;
    if (pointsToRedeem > 0) {
      const redemptionValidation = await validateRedemption(
        request.userId,
        pointsToRedeem,
        amount
      );
      
      if (!redemptionValidation.valid) {
        return {
          success: false,
          transactionId: '',
          status: TransactionStatus.FAILED,
          message: redemptionValidation.error || 'Invalid points redemption',
          error: redemptionValidation.error,
        };
      }
      
      discountAmount = await calculateDiscountFromPoints(pointsToRedeem);
    }
    
    // 2.3 Calculate final amounts
    const payableAmount = amount - discountAmount;
    const totalCharged = payableAmount + profitAmount;
    
    console.log('💰 Amounts calculated', {
      amount,
      discountAmount,
      payableAmount,
      profitAmount,
      totalCharged,
    });
    
    // 2.4 Check sufficient balance
    const hasBalance = await hasSufficientBalance(request.userId, totalCharged);
    if (!hasBalance) {
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: `Insufficient balance. Required: ₦${totalCharged.toFixed(2)}`,
        error: 'Insufficient balance',
      };
    }
    
    // ========================================================================
    // PHASE 3: CREATE TRANSACTION DOCUMENT
    // ========================================================================
    
    transactionId = `TXN_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
    
    // Get provider routing
    const providerId = await getProviderForBillType(request.billType);
    const environment = await getProviderEnvironment(providerId);
    
    const transaction: BillTransaction = {
      transactionId,
      idempotencyKey: request.idempotencyKey,
      userId: request.userId,
      billType: request.billType,
      providerId,
      environment,
      amount,
      discountAmount,
      payableAmount,
      profitAmount,
      totalCharged,
      recipient: request.recipient,
      variationCode: request.variationCode || null,
      status: TransactionStatus.INITIATED,
      needsReview: false,
      matchedRuleId: null,
      providerReference: null,
      rawResponse: null,
      errorMessage: null,
      pointsEarned: 0,
      pointsRedeemed: pointsToRedeem,
      metadata: request.metadata || {},
      createdAt: admin.firestore.FieldValue.serverTimestamp() as any,
      updatedAt: admin.firestore.FieldValue.serverTimestamp() as any,
      completedAt: null,
    };
    
    await admin
      .firestore()
      .collection(COLLECTIONS.BILL_TRANSACTIONS)
      .doc(transactionId)
      .set(transaction);
    
    console.log('📄 Transaction document created:', transactionId);
    
    // ========================================================================
    // PHASE 4: REDEEM ZEALPOINTS & DEBIT WALLET
    // ========================================================================
    
    // 4.1 Redeem ZealPoints (if any)
    if (pointsToRedeem > 0) {
      const redemption = await redeemPoints(
        request.userId,
        pointsToRedeem,
        transactionId,
        `${request.billType} bill payment`
      );
      
      if (!redemption.success) {
        // Rollback: Delete transaction
        await deleteTransaction(transactionId);
        
        return {
          success: false,
          transactionId,
          status: TransactionStatus.FAILED,
          message: redemption.error || 'Failed to redeem points',
          error: redemption.error,
        };
      }
      
      console.log('🎁 Points redeemed:', pointsToRedeem);
    }
    
    // 4.2 Debit wallet
    const debitResult = await debitWallet(
      request.userId,
      totalCharged,
      transactionId,
      `${request.billType} bill payment`
    );
    
    if (!debitResult.success) {
      // Rollback: Refund points, delete transaction
      if (pointsToRedeem > 0) {
        await refundPoints(request.userId, pointsToRedeem, transactionId);
      }
      await deleteTransaction(transactionId);
      
      return {
        success: false,
        transactionId,
        status: TransactionStatus.FAILED,
        message: debitResult.error || 'Failed to debit wallet',
        error: debitResult.error || undefined,
      };
    }
    
    console.log('💸 Wallet debited:', totalCharged);
    
    // ========================================================================
    // PHASE 5: CALL PROVIDER
    // ========================================================================
    
    // Update status to PENDING
    await updateTransactionStatus(transactionId, TransactionStatus.PENDING);
    
    // Build provider request
    const providerRequest: ProviderBillRequest = {
      transactionId,
      billType: request.billType,
      environment,
      action: 'purchase',
      recipient: request.recipient,
      amount: payableAmount, // Send payable amount (after discount)
      variationCode: request.variationCode || null,
      metadata: request.metadata || {},
    };
    
    // Call provider function
    const providerResponse = await callProviderFunction(
      providerId,
      providerRequest
    );
    
    console.log('📡 Provider response received', {
      success: providerResponse.success,
      status: providerResponse.status,
    });
    
    // Store raw response
    await updateTransaction(transactionId, {
      rawResponse: providerResponse.rawResponse,
      providerReference: providerResponse.providerReference,
    });
    
    // ========================================================================
    // PHASE 6: EVALUATE RESPONSE
    // ========================================================================
    
    const evaluation = await evaluateResponse(
      providerId,
      request.billType,
      providerResponse.rawResponse
    );
    
    console.log('🔍 Response evaluated', {
      matched: evaluation.matched,
      resolvedStatus: evaluation.resolvedStatus,
      needsReview: evaluation.needsReview,
    });
    
    // ========================================================================
    // PHASE 7: FINALIZE TRANSACTION
    // ========================================================================
    
    if (evaluation.matched && evaluation.resolvedStatus) {
      // Rule matched - finalize based on status
      const finalStatus = mapRuleOutcomeToTransactionStatus(evaluation.resolvedStatus);
      
      await updateTransaction(transactionId, {
        status: finalStatus,
        matchedRuleId: evaluation.matchedRuleId,
        needsReview: false,
        completedAt: admin.firestore.FieldValue.serverTimestamp() as any,
      });
      
      // Handle success case
      if (finalStatus === TransactionStatus.SUCCESS) {
        // Award ZealPoints
        const pointsEarned = await calculatePointsEarned(amount);
        if (pointsEarned > 0) {
          await awardPoints(
            request.userId,
            pointsEarned,
            transactionId,
            `${request.billType} bill payment`
          );
          
          await updateTransaction(transactionId, { pointsEarned });
          console.log('🎁 Points awarded:', pointsEarned);
        }
        
        const duration = Date.now() - startTime;
        console.log(`=== BILL PAYMENT SUCCESS (${duration}ms) ===`);
        
        return {
          success: true,
          transactionId,
          status: TransactionStatus.SUCCESS,
          message: 'Transaction successful',
        };
      }
      
      // Handle failure case
      if (finalStatus === TransactionStatus.FAILED) {
        // Refund wallet and points
        await refundWallet(request.userId, totalCharged, transactionId);
        if (pointsToRedeem > 0) {
          await refundPoints(request.userId, pointsToRedeem, transactionId);
        }
        
        console.log('💸 Refunded wallet and points');
        
        return {
          success: false,
          transactionId,
          status: TransactionStatus.FAILED,
          message: providerResponse.providerMessage || 'Transaction failed',
          error: providerResponse.error,
        };
      }
      
      // Handle pending case
      return {
        success: true,
        transactionId,
        status: TransactionStatus.PENDING,
        message: 'Transaction is pending confirmation',
      };
    } else {
      // No rule matched - add to review queue
      await addToReviewQueue(
        transactionId,
        providerId,
        request.billType,
        environment,
        request.userId,
        amount,
        request.recipient,
        providerResponse.rawResponse || {},
        providerResponse.httpStatus
      );
      
      await updateTransaction(transactionId, {
        status: TransactionStatus.PENDING,
        needsReview: true,
      });
      
      console.log('⚠️ Response needs admin review');
      
      return {
        success: true,
        transactionId,
        status: TransactionStatus.PENDING,
        message: 'Transaction is being reviewed',
        needsReview: true,
      };
    }
  } catch (error: any) {
    console.error('❌ Transaction orchestrator error:', error);
    
    // Attempt rollback
    if (transactionId) {
      try {
        await refundWallet(request.userId, 0, transactionId); // Will calculate from ledger
        if (request.pointsToRedeem && request.pointsToRedeem > 0) {
          await refundPoints(request.userId, request.pointsToRedeem, transactionId);
        }
        await updateTransactionStatus(transactionId, TransactionStatus.FAILED);
      } catch (rollbackError) {
        console.error('Rollback error:', rollbackError);
      }
    }
    
    return {
      success: false,
      transactionId: transactionId || '',
      status: TransactionStatus.FAILED,
      message: 'Transaction processing error',
      error: error.message,
    };
  }
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Get provider ID for bill type
 */
async function getProviderForBillType(billType: BillType): Promise<ProviderId> {
  try {
    const ruleDoc = await admin
      .firestore()
      .collection(COLLECTIONS.BILL_ROUTING_RULES)
      .doc(billType)
      .get();
    
    if (ruleDoc.exists) {
      const rule = ruleDoc.data()!;
      return rule.primaryProviderId as ProviderId;
    }
    
    // Default to VTU.ng
    return ProviderId.VTUNG;
  } catch (error) {
    console.error('Get provider error:', error);
    return ProviderId.VTUNG;
  }
}

/**
 * Get provider environment
 */
async function getProviderEnvironment(providerId: ProviderId): Promise<Environment> {
  try {
    const configDoc = await admin
      .firestore()
      .collection(COLLECTIONS.PROVIDER_CONFIGS)
      .doc(providerId)
      .get();
    
    if (configDoc.exists) {
      const config = configDoc.data()!;
      return config.activeEnvironment as Environment;
    }
    
    // Default to sandbox
    return Environment.SANDBOX;
  } catch (error) {
    console.error('Get environment error:', error);
    return Environment.SANDBOX;
  }
}

/**
 * Call provider function
 */
async function callProviderFunction(
  providerId: ProviderId,
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  // Import provider router dynamically to avoid circular dependencies
  const { routeToProvider } = await import('../providers/providerRouter');
  
  try {
    console.log(`Calling provider: ${providerId}`);
    
    // Route to appropriate provider
    return await routeToProvider(providerId, request);
  } catch (error: any) {
    console.error('Call provider function error:', error);
    return {
      success: false,
      status: 'failed',
      providerReference: null,
      providerMessage: error.message,
      rawResponse: null,
      extractedFields: {},
      httpStatus: 500,
      responseTime: 0,
      error: error.message,
    };
  }
}

/**
 * Update transaction document
 */
async function updateTransaction(
  transactionId: string,
  updates: Partial<BillTransaction>
): Promise<void> {
  await admin
    .firestore()
    .collection(COLLECTIONS.BILL_TRANSACTIONS)
    .doc(transactionId)
    .update({
      ...updates,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });
}

/**
 * Update transaction status
 */
async function updateTransactionStatus(
  transactionId: string,
  status: TransactionStatus
): Promise<void> {
  await updateTransaction(transactionId, { status });
}

/**
 * Delete transaction (rollback)
 */
async function deleteTransaction(transactionId: string): Promise<void> {
  await admin
    .firestore()
    .collection(COLLECTIONS.BILL_TRANSACTIONS)
    .doc(transactionId)
    .delete();
}

/**
 * Map rule outcome to transaction status
 */
function mapRuleOutcomeToTransactionStatus(outcome: string): TransactionStatus {
  switch (outcome) {
    case 'success':
      return TransactionStatus.SUCCESS;
    case 'failed':
      return TransactionStatus.FAILED;
    case 'pending':
      return TransactionStatus.PENDING;
    default:
      return TransactionStatus.PENDING;
  }
}
