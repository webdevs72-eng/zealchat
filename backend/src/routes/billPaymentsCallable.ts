/**
 * Bill Payment Callable Routes
 * Production-ready endpoints for 100k users
 * 
 * Features:
 * - Rate limiting (10 requests/min per user)
 * - Idempotency (prevents duplicate transactions)
 * - Dynamic provider selection (Payscribe/VTU.ng)
 * - Full business logic via Transaction Orchestrator
 * - Automatic error mapping
 */

import { Router, Response } from 'express';
import { AuthRequest } from '../middleware/auth';
import { billPaymentLimiter } from '../middleware/rateLimiter';
import { idempotencyMiddleware } from '../middleware/idempotency';
import { processBillPayment } from '../orchestrator/transactionOrchestrator';
import { BillType } from '../constants/billTypes';

const router = Router();

// Apply production middleware to all routes
router.use(billPaymentLimiter); // Rate limit: 10 requests/min per user
router.use(idempotencyMiddleware); // Prevent duplicate transactions

/**
 * Helper: Extract Firebase ID token from Authorization header
 */
function getAuthToken(req: AuthRequest): string {
  const authHeader = req.headers.authorization;
  return authHeader?.startsWith('Bearer ') ? authHeader.substring(7) : '';
}

// ============================================================================
// PURCHASE ENDPOINTS - USING NEW ORCHESTRATOR WITH DYNAMIC PROVIDER SELECTION
// ============================================================================

/**
 * Purchase Airtime
 * POST /api/v1/bills/purchaseAirtime
 */
router.post('/purchaseAirtime', async (req: AuthRequest, res: Response) => {
  try {
    const { phone, amount, network, pin, zealPointsToUse } = req.body;
    
    if (!req.user) {
      return res.status(401).json({ success: false, error: 'Unauthorized' });
    }

    // Extract token from Authorization header for orchestrator
    const token = getAuthToken(req);

    const request = {
      userId: req.user.uid,
      billType: BillType.AIRTIME,
      recipient: phone,
      amount: parseFloat(amount),
      pin,
      pointsToRedeem: zealPointsToUse || 0,
      idempotencyKey: req.headers['x-idempotency-key'] as string || `${req.user.uid}_${Date.now()}`,
      metadata: {
        phone,
        network,
      },
    };

    const result = await processBillPayment(request, token);
    
    if (result.success) {
      return res.json(result);
    } else {
      return res.status(400).json(result);
    }
  } catch (error: any) {
    console.error('❌ Purchase airtime error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

/**
 * Purchase Data
 * POST /api/v1/bills/purchaseData
 */
router.post('/purchaseData', async (req: AuthRequest, res: Response) => {
  try {
    const { phone, planId, network, amount, pin, zealPointsToUse } = req.body;
    
    if (!req.user) {
      return res.status(401).json({ success: false, error: 'Unauthorized' });
    }

    const request = {
      userId: req.user.uid,
      billType: BillType.DATA,
      recipient: phone,
      amount: parseFloat(amount),
      pin,
      pointsToRedeem: zealPointsToUse || 0,
      idempotencyKey: req.headers['x-idempotency-key'] as string || `${req.user.uid}_${Date.now()}`,
      metadata: {
        phone,
        network,
        planId,
      },
    };

    const result = await processBillPayment(request, getAuthToken(req));
    
    if (result.success) {
      return res.json(result);
    } else {
      return res.status(400).json(result);
    }
  } catch (error: any) {
    console.error('❌ Purchase data error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

/**
 * Purchase Cable TV
 * POST /api/v1/bills/purchaseCableTV
 */
router.post('/purchaseCableTV', async (req: AuthRequest, res: Response) => {
  try {
    const { smartcard, provider, packageId, amount, pin, zealPointsToUse } = req.body;
    
    if (!req.user) {
      return res.status(401).json({ success: false, error: 'Unauthorized' });
    }

    const request = {
      userId: req.user.uid,
      billType: BillType.TV,
      recipient: smartcard,
      amount: parseFloat(amount),
      pin,
      pointsToRedeem: zealPointsToUse || 0,
      idempotencyKey: req.headers['x-idempotency-key'] as string || `${req.user.uid}_${Date.now()}`,
      metadata: {
        smartcard,
        provider,
        packageId,
      },
    };

    const result = await processBillPayment(request, getAuthToken(req));
    
    if (result.success) {
      return res.json(result);
    } else {
      return res.status(400).json(result);
    }
  } catch (error: any) {
    console.error('❌ Purchase cable error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

// Alias for purchaseCableTV
router.post('/payCableTv', async (req: AuthRequest, res: Response) => {
  const { smartcard, provider, packageId, amount, pin, zealPointsToUse } = req.body;
  
  if (!req.user) {
    return res.status(401).json({ success: false, error: 'Unauthorized' });
  }

  const request = {
    userId: req.user.uid,
    billType: BillType.TV,
    recipient: smartcard,
    amount: parseFloat(amount),
    pin,
    pointsToRedeem: zealPointsToUse || 0,
    idempotencyKey: req.headers['x-idempotency-key'] as string || `${req.user.uid}_${Date.now()}`,
    metadata: {
      smartcard,
      provider,
      packageId,
    },
  };

  try {
    const result = await processBillPayment(request, getAuthToken(req));
    
    if (result.success) {
      return res.json(result);
    } else {
      return res.status(400).json(result);
    }
  } catch (error: any) {
    console.error('❌ Purchase cable error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

/**
 * Purchase Electricity
 * POST /api/v1/bills/purchaseElectricity
 */
router.post('/purchaseElectricity', async (req: AuthRequest, res: Response) => {
  try {
    const { meterNumber, disco, meterType, amount, pin, zealPointsToUse } = req.body;
    
    if (!req.user) {
      return res.status(401).json({ success: false, error: 'Unauthorized' });
    }

    const request = {
      userId: req.user.uid,
      billType: BillType.POWER,
      recipient: meterNumber,
      amount: parseFloat(amount),
      pin,
      pointsToRedeem: zealPointsToUse || 0,
      idempotencyKey: req.headers['x-idempotency-key'] as string || `${req.user.uid}_${Date.now()}`,
      metadata: {
        meterNumber,
        disco,
        meterType,
      },
    };

    const result = await processBillPayment(request, getAuthToken(req));
    
    if (result.success) {
      return res.json(result);
    } else {
      return res.status(400).json(result);
    }
  } catch (error: any) {
    console.error('❌ Purchase electricity error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

// Alias for purchaseElectricity
router.post('/payElectricity', async (req: AuthRequest, res: Response) => {
  const { meterNumber, disco, meterType, amount, pin, zealPointsToUse } = req.body;
  
  if (!req.user) {
    return res.status(401).json({ success: false, error: 'Unauthorized' });
  }

  const request = {
    userId: req.user.uid,
    billType: BillType.POWER,
    recipient: meterNumber,
    amount: parseFloat(amount),
    pin,
    pointsToRedeem: zealPointsToUse || 0,
    idempotencyKey: req.headers['x-idempotency-key'] as string || `${req.user.uid}_${Date.now()}`,
    metadata: {
      meterNumber,
      disco,
      meterType,
    },
  };

  try {
    const result = await processBillPayment(request, getAuthToken(req));
    
    if (result.success) {
      return res.json(result);
    } else {
      return res.status(400).json(result);
    }
  } catch (error: any) {
    console.error('❌ Purchase electricity error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

/**
 * Fund Betting Wallet
 * POST /api/v1/bills/fundBettingWallet
 */
router.post('/fundBettingWallet', async (req: AuthRequest, res: Response) => {
  try {
    const { customerId, provider, amount, pin, zealPointsToUse } = req.body;
    
    if (!req.user) {
      return res.status(401).json({ success: false, error: 'Unauthorized' });
    }

    // Note: Betting wallet funding not supported in new BillType enum
    // This endpoint is kept for backwards compatibility but will return error
    return res.status(400).json({
      success: false,
      message: 'Betting wallet funding not available in this version',
      error: 'FEATURE_NOT_SUPPORTED',
    });
  } catch (error: any) {
    console.error('❌ Fund betting wallet error:', error);
    return res.status(500).json({
      success: false,
      message: error.message || 'Transaction failed',
      error: error.code || 'INTERNAL_ERROR',
    });
  }
});

// ============================================================================
// VALIDATION & QUERY ENDPOINTS - TEMPORARILY DISABLED
// TODO: Re-implement these endpoints with new provider system
// ============================================================================

// router.post('/validateBillCustomer', convertCallableToExpress(validateBillCustomer));
// router.post('/validateElectricityMeter', convertCallableToExpress(validateElectricityMeter));
// router.post('/validateCableSmartcard', convertCallableToExpress(validateCableSmartcard));
// router.post('/fetchDataPlans', convertCallableToExpress(fetchDataPlans));
// router.post('/fetchCableTVPlans', convertCallableToExpress(fetchCableTVPlans));
// router.post('/getBillCategories', convertCallableToExpress(getBillProducts));
// router.post('/getBillProducts', convertCallableToExpress(getBillProducts));
// router.post('/getWalletBalance', convertCallableToExpress(getWalletBalance));
// router.post('/createVirtualAccount', convertCallableToExpress(createVirtualAccount));

export default router;

