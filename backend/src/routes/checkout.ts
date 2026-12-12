/**
 * Checkout Routes
 * Payment checkout operations - generate links, handle webhooks
 */

import { Router } from 'express';
import { convertCallableToExpress } from '../utils/convertCallable';

// Import checkout functions
import { generateCheckoutLink } from '../checkout/generateCheckoutLink';

const router = Router();

/**
 * POST /api/v1/checkout/generate-link
 * Generate payment checkout link
 */
router.post('/generate-link', convertCallableToExpress(generateCheckoutLink));

// Note: Webhook handlers (payscribeVirtualAccountWebhook, strowalletCheckoutWebhook)
// are already Express functions and mounted in routes/webhooks.ts

export default router;
