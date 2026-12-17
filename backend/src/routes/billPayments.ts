/**
 * Bill Payment Routes
 * Handles bill payments, validation, and requery
 */

import { Router, Response } from 'express';
import * as admin from 'firebase-admin';
import { AuthRequest } from '../middleware/auth';
import { processBillPayment } from '../orchestrator/transactionOrchestrator';
import { ValidationError } from '../middleware/errorHandler';

const router = Router();

/**
 * POST /api/v1/bills/process
 * Main bill payment processing endpoint
 */
router.post('/process', async (req: AuthRequest, res: Response) => {
  try {
    console.log('📝 Bill payment request:', {
      user: req.user?.uid,
      billType: req.body.billType,
      amount: req.body.amount,
    });
    
    const { userId, billType, recipient, amount, pin, idempotencyKey } = req.body;

    if (!userId || !billType || !recipient || !amount) {
      throw new ValidationError('Missing required fields: userId, billType, recipient, amount');
    }

    if (!pin) {
      throw new ValidationError('Transaction PIN is required');
    }

    if (!idempotencyKey) {
      throw new ValidationError('Idempotency key is required');
    }

    // Verify user owns this transaction
    if (userId !== req.user?.uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: 'FORBIDDEN',
          message: 'Cannot process payment for another user',
        },
      });
    }

    // Process payment
    if (!req.user) {
      return res.status(401).json({ error: 'Unauthorized' });
    }
    const result = await processBillPayment(req.body, req.user.uid);

    res.json(result);
  } catch (error: any) {
    console.error('Bill payment error:', error);
    res.status(error.statusCode || 500).json({
      success: false,
      error: {
        code: error.code || 'INTERNAL_ERROR',
        message: error.message || 'Payment processing failed',
      },
    });
  }
});

/**
 * POST /api/v1/bills/validate
 * Validates bill recipient (meter number, smartcard, etc.)
 */
router.post('/validate', async (req: AuthRequest, res: Response) => {
  try {
    const { billType, recipient, variationCode, metadata } = req.body;

    if (!billType || !recipient) {
      throw new ValidationError('Bill type and recipient are required');
    }

    // This will be implemented based on your provider logic
    // For now, return a placeholder
    res.json({
      success: true,
      valid: true,
      message: 'Validation endpoint - implementation pending',
    });
  } catch (error: any) {
    console.error('Validation error:', error);
    res.status(500).json({
      success: false,
      error: {
        code: 'VALIDATION_FAILED',
        message: error.message || 'Could not validate recipient',
      },
    });
  }
});

/**
 * POST /api/v1/bills/requery
 * Manually requery a pending transaction
 */
router.post('/requery', async (req: AuthRequest, res: Response) => {
  try {
    const { transactionId } = req.body;

    if (!transactionId) {
      throw new ValidationError('Transaction ID is required');
    }

    const db = admin.firestore();

    // Fetch transaction
    const txnDoc = await db
      .collection('bill_transactions')
      .doc(transactionId)
      .get();

    if (!txnDoc.exists) {
      return res.status(404).json({
        success: false,
        error: {
          code: 'NOT_FOUND',
          message: 'Transaction not found',
        },
      });
    }

    const txnData = txnDoc.data()!;

    // Verify user owns this transaction
    if (txnData.userId !== req.user?.uid) {
      return res.status(403).json({
        success: false,
        error: {
          code: 'FORBIDDEN',
          message: 'Cannot requery another user\'s transaction',
        },
      });
    }

    // Requery logic will be implemented
    res.json({
      success: true,
      message: 'Requery endpoint - implementation pending',
      transaction: txnData,
    });
  } catch (error: any) {
    console.error('Requery error:', error);
    res.status(500).json({
      success: false,
      error: {
        code: 'REQUERY_FAILED',
        message: error.message || 'Could not requery transaction',
      },
    });
  }
});

/**
 * GET /api/v1/bills/products
 * Get available bill products by category
 */
router.get('/products', async (req: AuthRequest, res: Response) => {
  try {
    const { category } = req.query;

    if (!category) {
      throw new ValidationError('Category parameter is required');
    }

    const db = admin.firestore();
    
    // Fetch products from Firestore
    const productsSnapshot = await db
      .collection('bill_products')
      .where('category', '==', category)
      .where('active', '==', true)
      .get();

    const products = productsSnapshot.docs.map(doc => ({
      id: doc.id,
      ...doc.data(),
    }));

    res.json({
      success: true,
      category,
      products,
    });
  } catch (error: any) {
    console.error('Get products error:', error);
    res.status(500).json({
      success: false,
      error: {
        code: 'FETCH_FAILED',
        message: error.message || 'Could not fetch products',
      },
    });
  }
});

/**
 * GET /api/v1/bills/history
 * Get user's bill payment history
 */
router.get('/history', async (req: AuthRequest, res: Response) => {
  try {
    const { limit = 20, startAfter } = req.query;
    const db = admin.firestore();

    let query = db
      .collection('bill_transactions')
      .where('userId', '==', req.user!.uid)
      .orderBy('createdAt', 'desc')
      .limit(Number(limit));

    if (startAfter) {
      const startDoc = await db
        .collection('bill_transactions')
        .doc(String(startAfter))
        .get();
      
      if (startDoc.exists) {
        query = query.startAfter(startDoc);
      }
    }

    const snapshot = await query.get();
    
    const transactions = snapshot.docs.map(doc => ({
      id: doc.id,
      ...doc.data(),
    }));

    res.json({
      success: true,
      transactions,
      hasMore: transactions.length === Number(limit),
    });
  } catch (error: any) {
    console.error('Get history error:', error);
    res.status(500).json({
      success: false,
      error: {
        code: 'FETCH_FAILED',
        message: error.message || 'Could not fetch history',
      },
    });
  }
});

export default router;
