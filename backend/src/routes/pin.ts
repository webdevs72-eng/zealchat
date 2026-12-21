/**
 * PIN Management Routes
 * Handles user PIN operations (set, verify, change, reset, check status)
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import original callable functions
import { setPIN } from '../pin/setPIN';
import { verifyPIN } from '../pin/verifyPIN';
import { changePIN } from '../pin/changePIN';
import { resetPIN } from '../pin/resetPIN';
import { checkPINStatus } from '../pin/checkPINStatus';

const router = Router();

/**
 * POST /api/v1/pin/set
 * Set initial transaction PIN for user
 */
router.post('/set', convertCallableToExpress(setPIN));

/**
 * POST /api/v1/pin/verify
 * Verify user's transaction PIN
 */
router.post('/verify', convertCallableToExpress(verifyPIN));

/**
 * POST /api/v1/pin/change
 * Change existing transaction PIN
 */
router.post('/change', convertCallableToExpress(changePIN));

/**
 * POST /api/v1/pin/reset
 * Reset PIN (admin only)
 */
router.post('/reset', convertCallableToExpress(resetPIN));

/**
 * POST /api/v1/pin/status
 * Check if user has PIN set and lock status
 */
router.post('/status', convertCallableToExpress(checkPINStatus));

/**
 * POST /api/v1/pin/checkStatus
 * Check PIN status (Flutter legacy route - Firebase callable name)
 */
router.post('/checkStatus', convertCallableToExpress(checkPINStatus));

export default router;
