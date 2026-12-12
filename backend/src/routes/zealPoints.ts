/**
 * ZealPoints Routes
 * Loyalty points management - earn, redeem, gift, stats
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import zealpoints functions
import { getZealPointBalance } from '../zealpoints/getZealPointBalance';
import { getZealPointTransactions } from '../zealpoints/getZealPointTransactions';
import { getZealPointStats } from '../zealpoints/getZealPointStats';
import { calculateZealPointDiscount } from '../zealpoints/calculateZealPointDiscount';
import { giftZealPoints } from '../zealpoints/giftZealPoints';
import { revokeZealPoints } from '../zealpoints/revokeZealPoints';
import { updateZealPointSettings } from '../zealpoints/updateZealPointSettings';

const router = Router();

/**
 * GET /api/v1/zealpoints/balance
 * Get user's ZealPoints balance
 */
router.get('/balance', convertCallableToExpress(getZealPointBalance));

/**
 * GET /api/v1/zealpoints/transactions
 * Get ZealPoints transaction history
 */
router.get('/transactions', convertCallableToExpress(getZealPointTransactions));

/**
 * GET /api/v1/zealpoints/stats
 * Get ZealPoints statistics
 */
router.get('/stats', convertCallableToExpress(getZealPointStats));

/**
 * POST /api/v1/zealpoints/calculate-discount
 * Calculate discount for ZealPoints redemption
 */
router.post('/calculate-discount', convertCallableToExpress(calculateZealPointDiscount));

/**
 * POST /api/v1/zealpoints/gift
 * Gift ZealPoints to another user (admin)
 */
router.post('/gift', convertCallableToExpress(giftZealPoints));

/**
 * POST /api/v1/zealpoints/revoke
 * Revoke ZealPoints from user (admin)
 */
router.post('/revoke', convertCallableToExpress(revokeZealPoints));

/**
 * POST /api/v1/zealpoints/settings
 * Update ZealPoints settings (admin)
 */
router.post('/settings', convertCallableToExpress(updateZealPointSettings));

export default router;
