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
 * POST /api/v1/zealpoints/getBalance (matches Flutter call exactly)
 */
router.post('/getBalance', convertCallableToExpress(getZealPointBalance));

/**
 * POST /api/v1/zealpoints/getTransactions (matches Flutter call exactly)
 */
router.post('/getTransactions', convertCallableToExpress(getZealPointTransactions));

/**
 * POST /api/v1/zealpoints/getStats (matches Flutter call exactly)
 */
router.post('/getStats', convertCallableToExpress(getZealPointStats));

/**
 * POST /api/v1/zealpoints/calculateDiscount (matches Flutter call exactly)
 */
router.post('/calculateDiscount', convertCallableToExpress(calculateZealPointDiscount));

/**
 * POST /api/v1/zealpoints/gift (matches Flutter call exactly)
 */
router.post('/gift', convertCallableToExpress(giftZealPoints));

/**
 * POST /api/v1/zealpoints/revoke (matches Flutter call exactly)
 */
router.post('/revoke', convertCallableToExpress(revokeZealPoints));

/**
 * POST /api/v1/zealpoints/updateSettings (matches Flutter call exactly)
 */
router.post('/updateSettings', convertCallableToExpress(updateZealPointSettings));

export default router;
