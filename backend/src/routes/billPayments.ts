/**
 * Bill Payment Routes
 * Handles bill payments, validation, and requery
 */

import { Router, Request, Response } from 'express';
import { verifyAuth, AuthRequest } from '../middleware/auth';

const router = Router();

// All routes require authentication
router.use(verifyAuth);

/**
 * POST /api/bill-payments/process
 * Main bill payment processing endpoint
 * Replaces: processBillPaymentV2 Cloud Function
 */
router.post('/process', async (req: AuthRequest, res: Response) => {
  try {
    console.log('📝 Bill payment request:', {
      user: req.user?.uid,
      billType: req.body.billType,
      amount: req.body.amount,
    });

    // TODO: Import the actual function logic when ready
    // const { processBillPayment } = await import('../../../functions/src/orchestrator/transactionOrchestrator');
    
    // Validate request
    const { userId, billType, recipient, amount, pin, idempotencyKey } = req.body;

    if (!userId || !billType || !recipient || !amount) {
      res.status(400).json({
        error: 'Invalid Request',
        message: 'Missing required fields: userId, billType, recipient, amount',
      });
      return;
    }

    if (!pin) {
      res.status(400).json({
        error: 'Invalid Request',
        message: 'Transaction PIN is required',
      });
      return;
    }

    if (!idempotencyKey) {
      res.status(400).json({
        error: 'Invalid Request',
        message: 'Idempotency key is required',
      });
      return;
    }

    // Verify user owns this transaction
    if (userId !== req.user?.uid) {
      res.status(403).json({
        error: 'Forbidden',
        message: 'Cannot process payment for another user',
      });
      return;
    }

    // Process payment
    const result = await processBillPayment(req.body, req.user.uid);

    res.json(result);
  } catch (error: any) {
    console.error('Bill payment error:', error);
    res.status(error.statusCode || 500).json({
      error: error.name || 'Error',
      message: error.message || 'Payment processing failed',
    });
  }
});

/**
 * POST /api/bill-payments/validate
 * Validates bill recipient (meter number, smartcard, etc.)
 * Replaces: validateBillRecipient Cloud Function
 */
router.post('/validate', async (req: AuthRequest, res: Response) => {
  try {
    const { billType, recipient, variationCode, metadata } = req.body;

    if (!billType || !recipient) {
      res.status(400).json({
        error: 'Invalid Request',
        message: 'Bill type and recipient are required',
      });
      return;
    }

    // Import provider router
    const { routeToProvider } = await import('../../../functions/src/providers/providerRouter');
    const { ProviderId } = await import('../../../functions/src/constants/providers');
    const { Environment } = await import('../../../functions/src/constants/statuses');

    // Build validation request
    const request = {
      transactionId: `VAL_${Date.now()}`,
      billType,
      environment: Environment.SANDBOX,
      action: 'validate' as const,
      recipient,
      amount: 0,
      variationCode: variationCode || null,
      metadata: metadata || {},
    };

    // Validate with provider
    const result = await routeToProvider(ProviderId.VTUNG, request);

    res.json({
      valid: result.success,
      customerName: result.extractedFields.customerName,
      message: result.providerMessage,
    });
  } catch (error: any) {
    console.error('Validation error:', error);
    res.status(500).json({
      error: 'Validation Failed',
      message: error.message || 'Could not validate recipient',
    });
  }
});

/**
 * POST /api/bill-payments/requery
 * Manually requery a pending transaction
 * Replaces: requeryTransactionStatus Cloud Function
 */
router.post('/requery', async (req: AuthRequest, res: Response) => {
  try {
    const { transactionId } = req.body;

    if (!transactionId) {
      res.status(400).json({
        error: 'Invalid Request',
        message: 'Transaction ID is required',
      });
      return;
    }

    // Import dependencies
    const admin = await import('firebase-admin');
    const db = admin.firestore();
    const { COLLECTIONS } = await import('../../../functions/src/constants/collections');

    // Fetch transaction
    const txnDoc = await db
      .collection(COLLECTIONS.BILL_TRANSACTIONS)
      .doc(transactionId)
      .get();

    if (!txnDoc.exists) {
      res.status(404).json({
        error: 'Not Found',
        message: 'Transaction not found',
      });
      return;
    }

    const txnData = txnDoc.data()!;

    // Verify user owns this transaction
    if (txnData.userId !== req.user?.uid) {
      res.status(403).json({
        error: 'Forbidden',
        message: 'Cannot requery another user\'s transaction',
      });
      return;
    }

    // Import provider router
    const { routeToProvider } = await import('../../../functions/src/providers/providerRouter');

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

    // Update transaction if successful
    if (result.success) {
      const { evaluateResponse } = await import('../../../functions/src/core/responseEngine/ruleEvaluator');
      const evaluation = await evaluateResponse(
        txnData.providerId,
        txnData.billType,
        result.rawResponse
      );

      if (evaluation.matched) {
        const { TransactionStatus } = await import('../../../functions/src/constants/statuses');
        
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

    res.json({
      success: result.success,
      status: result.status,
      message: result.providerMessage,
    });
  } catch (error: any) {
    console.error('Requery error:', error);
    res.status(500).json({
      error: 'Requery Failed',
      message: error.message || 'Could not requery transaction',
    });
  }
});

export default router;
