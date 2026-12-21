/**
 * Wallet Routes
 * Wallet operations - chat transfers, merchant withdrawals
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import wallet functions
import { chatTransfer } from '../wallet/chatTransfer';
import { merchantWithdrawToWallet } from '../wallet/merchantWithdrawToWallet';
import { generateCheckoutLink } from '../checkout/generateCheckoutLink';

const router = Router();

/**
 * POST /api/v1/wallet/chat-transfer
 * Transfer funds to another user via chat
 */
router.post('/chat-transfer', convertCallableToExpress(chatTransfer));

/**
 * POST /api/v1/wallet/merchant-withdraw
 * Merchant withdrawal to main wallet
 */
router.post('/merchant-withdraw', convertCallableToExpress(merchantWithdrawToWallet));

/**
 * POST /api/v1/wallet/generatePaymentLink
 * Generate payment link (Flutter legacy route - redirects to checkout)
 */
router.post('/generatePaymentLink', convertCallableToExpress(generateCheckoutLink));

export default router;
