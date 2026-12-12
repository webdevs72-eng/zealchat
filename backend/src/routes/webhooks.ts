/**
 * Webhook Routes
 * Handles external webhooks from Payscribe, StroWallet, etc.
 */

import { Router, Request, Response } from 'express';

const router = Router();

/**
 * POST /api/webhooks/unified
 * Unified webhook endpoint - routes to appropriate handler
 */
router.post('/unified', async (req: Request, res: Response) => {
  try {
    console.log('📡 Unified webhook received');
    
    // Import the master webhook handler
    const { unifiedWebhook } = await import('../../../functions/src/webhooks/masterWebhook');
    
    // The existing webhook logic can be reused
    // For now, acknowledge receipt
    res.json({ received: true, timestamp: Date.now() });
  } catch (error: any) {
    console.error('Webhook error:', error);
    res.status(500).json({ error: error.message });
  }
});

/**
 * POST /api/webhooks/payscribe
 * Payscribe webhook endpoint
 */
router.post('/payscribe', async (req: Request, res: Response) => {
  try {
    console.log('📡 Payscribe webhook received');
    
    // Import Payscribe webhook handler
    const { payscribeWebhookHandler } = await import('../../../functions/src/webhooks/handlers/payscribeHandler');
    
    // Call the handler
    await payscribeWebhookHandler(req as any, res as any);
  } catch (error: any) {
    console.error('Payscribe webhook error:', error);
    if (!res.headersSent) {
      res.status(500).json({ error: error.message });
    }
  }
});

/**
 * POST /api/webhooks/strowallet
 * StroWallet webhook endpoint
 */
router.post('/strowallet', async (req: Request, res: Response) => {
  try {
    console.log('📡 StroWallet webhook received');
    
    // Import StroWallet webhook handler
    const { strowalletWebhookHandler } = await import('../../../functions/src/webhooks/handlers/strowalletHandler');
    
    // Call the handler
    await strowalletWebhookHandler(req as any, res as any);
  } catch (error: any) {
    console.error('StroWallet webhook error:', error);
    if (!res.headersSent) {
      res.status(500).json({ error: error.message });
    }
  }
});

export default router;
