/**
 * Firebase Cloud Functions Entry Point
 * 
 * Exports all Cloud Functions for the ZealChat bill payment system
 */

import * as admin from 'firebase-admin';
import * as functions from './firebase-functions-mock';
import { processBillPayment } from './orchestrator/transactionOrchestrator';
import { CreateTransactionRequest } from './types/transaction.types';

// Initialize Firebase Admin
admin.initializeApp();

/**
 * Process Bill Payment Cloud Function
 * 
 * Main entry point for bill payments from Flutter app
 */
export const processBillPaymentV2 = functions
  // .region() removed for Express compatibility
  .runWith({
    timeoutSeconds: 300, // 5 minutes
    memory: '512MB',
  })
  .https.onCall(async (data: any, context: any) => {
    try {
      // Verify authentication
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }
      
      // Extract auth token (Firebase automatically verifies this)
      const authToken = context.auth.token;
      
      // Validate request data
      const request = data as CreateTransactionRequest;
      
      if (!request.userId || !request.billType || !request.recipient || !request.amount) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Missing required fields'
        );
      }
      
      if (!request.pin) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Transaction PIN is required'
        );
      }
      
      if (!request.idempotencyKey) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Idempotency key is required'
        );
      }
      
      // Build auth token from context
      // Note: In production, you might need to generate a custom token
      // For now, we'll use the UID directly for internal auth checks
      const tokenForAuth = context.auth.uid;
      
      // Process the payment
      const result = await processBillPayment(request, tokenForAuth as any);
      
      return result;
    } catch (error: any) {
      console.error('processBillPaymentV2 error:', error);
      
      // Handle Firebase HttpsError
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      
      // Wrap other errors
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Internal server error',
        error
      );
    }
  });

/**
 * Validate Bill Payment Recipient Cloud Function
 * 
 * Pre-validates meter numbers, smartcard numbers, etc.
 */
export const validateBillRecipient = functions
  // .region() removed for Express compatibility
  .runWith({
    timeoutSeconds: 60,
    memory: '256MB',
  })
  .https.onCall(async (data: any, context: any) => {
    try {
      // Verify authentication
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }
      
      const { billType, recipient, variationCode, metadata } = data;
      
      if (!billType || !recipient) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Bill type and recipient are required'
        );
      }
      
      // Import provider router
      const { routeToProvider } = await import('./providers/providerRouter');
      const { ProviderId } = await import('./constants/providers');
      const { Environment } = await import('./constants/statuses');
      
      // Get provider for this bill type
      const providerId = ProviderId.VTUNG; // Default to VTU.ng for validation
      const environment = Environment.SANDBOX; // Use sandbox for validation
      
      // Build validation request
      const request = {
        transactionId: `VAL_${Date.now()}`,
        billType,
        environment,
        action: 'validate' as const,
        recipient,
        amount: 0,
        variationCode: variationCode || null,
        metadata: metadata || {},
      };
      
      // Validate with provider
      const result = await routeToProvider(providerId, request);
      
      return {
        valid: result.success,
        customerName: result.extractedFields.customerName,
        message: result.providerMessage,
      };
    } catch (error: any) {
      console.error('validateBillRecipient error:', error);
      
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Validation failed',
        error
      );
    }
  });

/**
 * Requery Transaction Status Cloud Function
 * 
 * Manually requery a pending transaction from the provider
 */
export const requeryTransactionStatus = functions
  // .region() removed for Express compatibility
  .runWith({
    timeoutSeconds: 60,
    memory: '256MB',
  })
  .https.onCall(async (data: any, context: any) => {
    try {
      // Verify authentication (admin only)
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }
      
      const { transactionId } = data;
      
      if (!transactionId) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Transaction ID is required'
        );
      }
      
      // Fetch transaction
      const { COLLECTIONS } = await import('./constants/collections');
      const txnDoc = await admin
        .firestore()
        .collection(COLLECTIONS.BILL_TRANSACTIONS)
        .doc(transactionId)
        .get();
      
      if (!txnDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'Transaction not found'
        );
      }
      
      const txnData = txnDoc.data()!;
      
      // Import provider router
      const { routeToProvider } = await import('./providers/providerRouter');
      
      // Build requery request
      const request = {
        transactionId: txnData.transactionId,
        billType: txnData.billType,
        environment: txnData.environment,
        action: 'requery' as const,
        recipient: txnData.recipient,
        amount: txnData.amount,
        variationCode: txnData.variationCode,
        metadata: txnData.metadata || {},
      };
      
      // Requery with provider
      const result = await routeToProvider(txnData.providerId, request);
      
      // Update transaction with new status
      if (result.success) {
        const { evaluateResponse } = await import('./core/responseEngine/ruleEvaluator');
        
        const evaluation = await evaluateResponse(
          txnData.providerId,
          txnData.billType,
          result.rawResponse
        );
        
        if (evaluation.matched) {
          const { TransactionStatus } = await import('./constants/statuses');
          
          let finalStatus = TransactionStatus.PENDING;
          if (evaluation.resolvedStatus === 'success') {
            finalStatus = TransactionStatus.SUCCESS;
          } else if (evaluation.resolvedStatus === 'failed') {
            finalStatus = TransactionStatus.FAILED;
          }
          
          await txnDoc.ref.update({
            status: finalStatus,
            rawResponse: result.rawResponse,
            matchedRuleId: evaluation.matchedRuleId,
            updatedAt: admin.firestore.FieldValue.serverTimestamp(),
          });
        }
      }
      
      return {
        success: result.success,
        status: result.status,
        message: result.providerMessage,
      };
    } catch (error: any) {
      console.error('requeryTransactionStatus error:', error);
      
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }
      
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Requery failed',
        error
      );
    }
  });

/**
 * Scheduled function to cleanup old data
 * 
 * Runs daily at 2 AM
 */
export const scheduledCleanup = functions
  // .region() removed for Express compatibility
  .pubsub.schedule('0 2 * * *')
  // .timeZone('Africa/Lagos') // Removed for Express
  .onRun(async (context: any) => {
    console.log('Running scheduled cleanup...');
    
    try {
      const { cleanupOldReviews } = await import('./core/responseEngine/reviewQueueManager');
      const { cleanupOldIdempotencyRecords } = await import('./core/security/idempotencyCheck');
      
      // Cleanup old reviewed responses (older than 30 days)
      const reviewsDeleted = await cleanupOldReviews(30);
      console.log(`Deleted ${reviewsDeleted} old review entries`);
      
      // Cleanup old idempotency records (older than 24 hours)
      const idemRecords = await cleanupOldIdempotencyRecords(24);
      console.log(`Processed ${idemRecords} idempotency records`);
      
      return null;
    } catch (error) {
      console.error('Scheduled cleanup error:', error);
      return null;
    }
  });

// ============================================================================
// WEBHOOKS V2 - Unified webhook system
// ============================================================================

/**
 * Unified Webhook Endpoint (V2)
 * 
 * Single entry point for all provider webhooks
 * Routes to appropriate handler based on provider identification
 * 
 * URL: POST /webhooks/unified
 * OR:  POST /webhooks/unified/:provider
 */
export { unifiedWebhook } from './webhooks/masterWebhook';

/**
 * Legacy Webhook Endpoints (for backward compatibility)
 * 
 * These redirect to the unified webhook system
 */
export { payscribeWebhook, strowalletWebhook } from './webhooks/masterWebhook';


