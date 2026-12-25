/**
 * Webhook Routes
 * Handles external webhooks from Payscribe, StroWallet, etc.
 */

import { Router, Request, Response } from 'express';
import { unifiedWebhook } from '../webhooks/masterWebhook';

const router = Router();

/**
 * POST /webhooks/unified
 * Unified webhook endpoint - routes to appropriate handler
 */
router.post('/unified', async (req: Request, res: Response) => {
  try {
    console.log('📡 Unified webhook received:', {
      body: req.body,
      headers: req.headers,
    });
    
    await unifiedWebhook(req as any, res as any);
  } catch (error: any) {
    console.error('Webhook error:', error);
    if (!res.headersSent) {
      res.status(500).json({ 
        success: false,
        error: error.message 
      });
    }
  }
});

/**
 * POST /webhooks/payscribe
 * Payscribe webhook endpoint
 */
router.post('/payscribe', async (req: Request, res: Response) => {
  try {
    console.log('📡 Payscribe webhook received');
    
    // Import Payscribe webhook handler
    const { payscribeWebhookHandler } = await import('../webhooks/handlers/payscribeHandler');
    
    await payscribeWebhookHandler(req as any, res as any);
  } catch (error: any) {
    console.error('Payscribe webhook error:', error);
    if (!res.headersSent) {
      res.status(500).json({ 
        success: false,
        error: error.message 
      });
    }
  }
});

/**
 * POST /webhooks/strowallet
 * StroWallet webhook endpoint
 */
router.post('/strowallet', async (req: Request, res: Response) => {
  try {
    console.log('📡 StroWallet webhook received');
    
    // Import StroWallet webhook handler
    const { strowalletWebhookHandler } = await import('../webhooks/handlers/strowalletHandler');
    
    await strowalletWebhookHandler(req as any, res as any);
  } catch (error: any) {
    console.error('StroWallet webhook error:', error);
    if (!res.headersSent) {
      res.status(500).json({ 
        success: false,
        error: error.message 
      });
    }
  }
});

/**
 * POST /webhooks/payscribe/virtual-account
 * Payscribe Virtual Account webhook (deposits)
 */
router.post('/payscribe/virtual-account', async (req: Request, res: Response) => {
  try {
    console.log('📡 Payscribe Virtual Account webhook received');
    
// OLD/UNUSED:     const { payscribeVirtualAccountWebhook } = await import('../checkout/payscribeVirtualAccountWebhook');
// OLD/UNUSED:     await payscribeVirtualAccountWebhook(req as any, res as any);
  } catch (error: any) {
    console.error('Payscribe VA webhook error:', error);
    if (!res.headersSent) {
      res.status(500).json({ 
        success: false,
        error: error.message 
      });
    }
  }
});

export default router;
