/**
 * Transfer Routes
 * Money transfer operations - bank transfers, account resolution, chat transfers
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import transfer functions
import { initiateTransfer } from '../transfer/initiateTransfer';
import { resolveAccountNumber } from '../transfer/resolveAccountNumber';
import { listBanks } from '../transfer/listBanks';
import { chatTransfer } from '../wallet/chatTransfer';

const router = Router();

/**
 * POST /api/v1/transfers/listBanks (matches Flutter call exactly)
 * Get list of supported banks
 */
router.post('/listBanks', convertCallableToExpress(listBanks));

/**
 * POST /api/v1/transfers/resolveAccount (matches Flutter call exactly)
 * Resolve account number to get account name
 */
router.post('/resolveAccount', convertCallableToExpress(resolveAccountNumber));

/**
 * POST /api/v1/transfers/initiate (matches Flutter call exactly)
 * Initiate bank transfer
 */
router.post('/initiate', convertCallableToExpress(initiateTransfer));

/**
 * POST /api/v1/transfers/chat (NEW - chat P2P transfer)
 * Send money to another user via chat
 */
router.post('/chat', convertCallableToExpress(chatTransfer));

export default router;
