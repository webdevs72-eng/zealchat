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
    
    console.log('🔒 PHASE 1: Security checks starting...');
    
    // 1.1 Verify authentication
    console.log('   1.1 Verifying authentication token...');
    const authCheck = await validateUserAccess(authToken);
    console.log('   1.1 Auth check result:', { success: authCheck.success, userId: authCheck.userId?.substring(0, 10) + '...' });
    if (!authCheck.success || !authCheck.userId) {
      console.log('   ❌ Authentication failed:', authCheck.error);
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: authCheck.error || 'Authentication failed',
        error: authCheck.error || undefined,
      };
    }
    
    // 1.2 Verify user ID matches token
    console.log('   1.2 Verifying user ID match...');
    if (authCheck.userId !== request.userId) {
      console.log('   ❌ User ID mismatch:', { tokenUserId: authCheck.userId, requestUserId: request.userId });
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: 'User ID mismatch',
        error: 'Unauthorized',
      };
    }
    console.log('   ✅ User ID matched');
    
    // 1.3 Verify PIN
    console.log('   1.3 Verifying transaction PIN...');
    const pinCheck = await verifyPin(request.userId, request.pin);
    console.log('   1.3 PIN check result:', { valid: pinCheck.valid, error: pinCheck.error || 'none' });
    if (!pinCheck.valid) {
      console.log('   ❌ PIN verification failed');
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: pinCheck.error || 'Invalid PIN',
        error: pinCheck.error || undefined,
      };
    }
    console.log('   ✅ PIN verified');
    
    // 1.4 Check wallet freeze
    console.log('   1.4 Checking wallet freeze status...');
    const freezeCheck = await checkWalletFreeze(request.userId);
    console.log('   1.4 Freeze check result:', { frozen: freezeCheck.frozen, reason: freezeCheck.reason || 'none' });
    if (freezeCheck.frozen) {
      console.log('   ❌ Wallet is frozen');
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: freezeCheck.reason || 'Wallet is frozen',
        error: freezeCheck.reason || undefined,
      };
    }
    console.log('   ✅ Wallet not frozen');
    
    // 1.5 Check idempotency
    console.log('   1.5 Checking idempotency...');
    const idemCheck = await validateAndCheckIdempotency(
      request.userId,
      request.idempotencyKey
    );
    console.log('   1.5 Idempotency result:', { isDuplicate: idemCheck.isDuplicate, existingTxn: idemCheck.existingTransactionId || 'none' });
    if (idemCheck.isDuplicate && idemCheck.existingTransactionId) {
      console.log('   ❌ Duplicate request detected');
      return {
        success: false,
        transactionId: idemCheck.existingTransactionId,
        status: TransactionStatus.FAILED,
        message: 'Duplicate request detected',
        error: idemCheck.error || undefined,
      };
    }
    
    console.log('✅ PHASE 1 COMPLETE: All security checks passed');
    
    // ========================================================================
    // PHASE 2: AMOUNT CALCULATIONS
    // ========================================================================
    
    console.log('💰 PHASE 2: Amount calculations starting...');
    const amount = request.amount;
    const pointsToRedeem = request.pointsToRedeem || 0;
    console.log('   Base amount:', amount, '| Points to redeem:', pointsToRedeem);
    
    // 2.1 Calculate profit
    console.log('   2.1 Calculating profit...');
    const profitAmount = await calculateProfit(request.billType, amount);
    console.log('   2.1 Profit amount:', profitAmount);
    
    // 2.2 Calculate discount from points
    let discountAmount = 0;
    if (pointsToRedeem > 0) {
      console.log('   2.2 Validating points redemption...');
      const redemptionValidation = await validateRedemption(
        request.userId,
        pointsToRedeem,
        amount
      );
      console.log('   2.2 Redemption validation:', { valid: redemptionValidation.valid, error: redemptionValidation.error || 'none' });
      
      if (!redemptionValidation.valid) {
        console.log('   ❌ Points redemption invalid');
        return {
          success: false,
          transactionId: '',
          status: TransactionStatus.FAILED,
          message: redemptionValidation.error || 'Invalid points redemption',
          error: redemptionValidation.error,
        };
      }
      
      discountAmount = await calculateDiscountFromPoints(pointsToRedeem);
      console.log('   2.2 Discount from points:', discountAmount);
    }
    
    // 2.3 Calculate final amounts
    const payableAmount = amount - discountAmount;
    const totalCharged = payableAmount + profitAmount;
    
    console.log('   2.3 Final calculations:', {
      originalAmount: amount,
      discount: discountAmount,
      payable: payableAmount,
      profit: profitAmount,
      totalCharged: totalCharged,
    });
    
    // 2.4 Check sufficient balance
    console.log('   2.4 Checking wallet balance...');
    const hasBalance = await hasSufficientBalance(request.userId, totalCharged);
    console.log('   2.4 Balance check result:', hasBalance ? 'SUFFICIENT' : 'INSUFFICIENT');
    if (!hasBalance) {
      console.log('   ❌ Insufficient wallet balance');
      return {
        success: false,
        transactionId: '',
        status: TransactionStatus.FAILED,
        message: 'Insufficient wallet balance',
        error: 'INSUFFICIENT_BALANCE',
      };
    }
    
    console.log('✅ PHASE 2 COMPLETE: Amount calculations done');
    
    // ========================================================================
    // PHASE 3: CREATE TRANSACTION DOCUMENT
    // ========================================================================
    
    console.log('📝 PHASE 3: Creating transaction document...');
    transactionId = `TXN_${Date.now()}_${Math.random().toString(36).substr(2, 9)}`;
    console.log('   Generated transaction ID:', transactionId);
    
    // Get provider routing
    console.log('   Getting provider routing...');
    const providerId = await getProviderForBillType(request.billType);
    console.log('   Selected provider:', providerId);
    const environment = await getProviderEnvironment(providerId);
    console.log('   Environment:', environment);
    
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
    console.log('');
    console.log('   🔍 ============ PROVIDER LOOKUP START ============');
    console.log('   📥 Input billType:', billType);
    console.log('   📥 Looking in collection:', COLLECTIONS.BILL_ROUTING_RULES);
    console.log('   📥 Looking for document ID:', billType);
    
    const ruleDoc = await admin
      .firestore()
      .collection(COLLECTIONS.BILL_ROUTING_RULES)
      .doc(billType)
      .get();
    
    console.log('   📊 Document exists:', ruleDoc.exists);
    
    if (ruleDoc.exists) {
      const rule = ruleDoc.data()!;
      console.log('   ✅ Found routing rule document');
      console.log('   📄 Document data:', JSON.stringify(rule));
      console.log('   📄 primaryProviderId:', rule.primaryProviderId);
      console.log('   🎯 RETURNING PROVIDER:', rule.primaryProviderId);
      console.log('   🔍 ============ PROVIDER LOOKUP END ============');
      console.log('');
      return rule.primaryProviderId as ProviderId;
    }
    
    console.log('   ⚠️  NO ROUTING RULE DOCUMENT FOUND');
    console.log('   ⚠️  DEFAULTING TO: VTUNG');
    console.log('   🔍 ============ PROVIDER LOOKUP END ============');
    console.log('');
    return ProviderId.VTUNG;
  } catch (error) {
    console.error('   ❌ ============ PROVIDER LOOKUP ERROR ============');
    console.error('   ❌ Error:', error);
    console.error('   ❌ DEFAULTING TO: VTUNG');
    console.error('   🔍 ============ PROVIDER LOOKUP END ============');
    console.log('');
    return ProviderId.VTUNG;
  }
}

/**
 * Get provider environment
 */
async function getProviderEnvironment(providerId: ProviderId): Promise<Environment> {
  try {
    console.log(`   🔍 Getting environment for provider: ${providerId}`);
    const configDoc = await admin
      .firestore()
      .collection(COLLECTIONS.PROVIDER_CONFIGS)
      .doc(providerId)
      .get();
    
    console.log(`   📋 Provider config exists: ${configDoc.exists}`);
    if (configDoc.exists) {
      const config = configDoc.data()!;
      console.log(`   ✅ Provider config:`, { 
        activeEnvironment: config.activeEnvironment,
        isEnabled: config.isEnabled,
        isActive: config.isActive 
      });
      return config.activeEnvironment as Environment;
    }
    
    console.log(`   ⚠️  No provider config found, defaulting to SANDBOX`);
    // Default to sandbox
    return Environment.SANDBOX;
  } catch (error) {
    console.error('   ❌ Get environment error:', error);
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
    console.log(`   📡 Calling provider: ${providerId}`);
    console.log(`   📦 Request details:`, { 
      transactionId: request.transactionId, 
      billType: request.billType,
      amount: request.amount 
    });
    
    // Route to appropriate provider
    const response = await routeToProvider(providerId, request);
    console.log(`   📬 Provider response:`, { 
      success: response.success, 
      status: response.status,
      providerMessage: response.providerMessage 
    });
    return response;
  } catch (error: any) {
    console.error(`   ❌ Provider call failed:`, error.message);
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
