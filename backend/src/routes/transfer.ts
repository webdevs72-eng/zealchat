/**
 * Transfer Routes
 * Money transfer operations - bank transfers, account resolution
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import transfer functions
import { initiateTransfer } from '../transfer/initiateTransfer';
import { resolveAccountNumber } from '../transfer/resolveAccountNumber';
import { listBanks } from '../transfer/listBanks';

const router = Router();

/**
 * POST /api/v1/transfer/initiate
 * Initiate bank transfer
 */
router.post('/initiate', convertCallableToExpress(initiateTransfer));

/**
 * POST /api/v1/transfer/resolve-account
 * Resolve account number to get account name
 */
router.post('/resolve-account', convertCallableToExpress(resolveAccountNumber));

/**
 * GET /api/v1/transfer/banks
 * Get list of supported banks
 */
router.get('/banks', convertCallableToExpress(listBanks));

export default router;
