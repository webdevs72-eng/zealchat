/**
 * ============================================================================
 * MASTER WEBHOOK ROUTER
 * ============================================================================
 * 
 * Single unified webhook endpoint that routes requests to provider-specific handlers.
 * 
 * ARCHITECTURE:
 * 
 *   External Provider (Payscribe/VTung/StroWallet)
 *              ↓
 *   POST /webhooks/unified
 *              ↓
 *   Master Webhook (this file)
 *       - Identifies provider
 *       - Routes to handler
 *              ↓
 *   Provider Handler (payscribe/vtung/strowallet)
 *       - Verifies signature
 *       - Processes event
 *       - Returns response
 * 
 * PROVIDERS SUPPORTED:
 * - Payscribe (bill payments)
 * - VTung (future)
 * - StroWallet (virtual account funding)
 * 
 * IDENTIFICATION:
 * - Header: X-Webhook-Provider (payscribe, vtung, strowallet)
 * - Signature header patterns
 * - URL path: /webhooks/unified/:provider
 * 
 * ============================================================================
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { payscribeWebhookHandler } from './handlers/payscribeHandler';
import { strowalletWebhookHandler } from './handlers/strowalletHandler';
// import { vtungWebhookHandler } from './handlers/vtungHandler'; // Future

const db = admin.firestore();

// ============================================================================
// TYPES
// ============================================================================

/**
 * Supported webhook providers
 */
export type WebhookProvider = 'payscribe' | 'strowallet' | 'vtung';

/**
 * Webhook handler function signature
 */
export type WebhookHandler = (
  req: functions.https.Request,
  res: functions.Response
) => Promise<void>;

/**
 * Provider identification result
 */
interface ProviderIdentification {
  provider: WebhookProvider | null;
  confidence: 'high' | 'medium' | 'low';
  method: 'header' | 'signature' | 'path' | 'payload';
}

// ============================================================================
// PROVIDER IDENTIFICATION
// ============================================================================

/**
 * Identify which provider sent the webhook
 * 
 * Uses multiple detection methods:
 * 1. Explicit header (X-Webhook-Provider)
 * 2. URL path parameter
 * 3. Signature header patterns
 * 4. Payload structure
 */
function identifyProvider(req: functions.https.Request): ProviderIdentification {
  // Method 1: Explicit header (highest confidence)
  const explicitProvider = req.get('X-Webhook-Provider')?.toLowerCase();
  if (explicitProvider && ['payscribe', 'strowallet', 'vtung'].includes(explicitProvider)) {
    console.log(`✅ Provider identified by header: ${explicitProvider}`);
    return {
      provider: explicitProvider as WebhookProvider,
      confidence: 'high',
      method: 'header',
    };
  }

  // Method 2: URL path parameter
  const pathMatch = req.path.match(/\/webhooks\/unified\/(\w+)/);
  if (pathMatch) {
    const pathProvider = pathMatch[1].toLowerCase();
    if (['payscribe', 'strowallet', 'vtung'].includes(pathProvider)) {
      console.log(`✅ Provider identified by path: ${pathProvider}`);
      return {
        provider: pathProvider as WebhookProvider,
        confidence: 'high',
        method: 'path',
      };
    }
  }

  // Method 3: Signature header patterns (medium confidence)
  const payscribeSignature = req.get('X-Payscribe-Signature') || req.get('x-payscribe-signature');
  if (payscribeSignature) {
    console.log(`✅ Provider identified by signature header: payscribe`);
    return {
      provider: 'payscribe',
      confidence: 'medium',
      method: 'signature',
    };
  }

  const strowalletSignature = req.get('X-StroWallet-Signature') || req.get('x-strowallet-signature');
  if (strowalletSignature) {
    console.log(`✅ Provider identified by signature header: strowallet`);
    return {
      provider: 'strowallet',
      confidence: 'medium',
      method: 'signature',
    };
  }

  // Method 4: Payload structure (low confidence)
  const payload = req.body;
  
  // Payscribe has 'event' field with 'bills.*' pattern
  if (payload.event && typeof payload.event === 'string' && payload.event.startsWith('bills.')) {
    console.log(`⚠️ Provider identified by payload (low confidence): payscribe`);
    return {
      provider: 'payscribe',
      confidence: 'low',
      method: 'payload',
    };
  }

  // StroWallet has 'account_number' field
  if (payload.account_number && payload.reference) {
    console.log(`⚠️ Provider identified by payload (low confidence): strowallet`);
    return {
      provider: 'strowallet',
      confidence: 'low',
      method: 'payload',
    };
  }

  console.error('❌ Could not identify webhook provider');
  return {
    provider: null,
    confidence: 'low',
    method: 'payload',
  };
}

// ============================================================================
// LOGGING
// ============================================================================

/**
 * Log incoming webhook for debugging
 */
async function logIncomingWebhook(
  provider: WebhookProvider | null,
  req: functions.https.Request,
  success: boolean,
  error?: string
): Promise<void> {
  try {
    await db.collection('webhook_master_logs').add({
      provider,
      method: req.method,
      path: req.path,
      headers: {
        'content-type': req.get('content-type'),
        'user-agent': req.get('user-agent'),
        'x-webhook-provider': req.get('X-Webhook-Provider'),
        'x-payscribe-signature': req.get('X-Payscribe-Signature') ? 'present' : 'absent',
        'x-strowallet-signature': req.get('X-StroWallet-Signature') ? 'present' : 'absent',
      },
      payload_sample: {
        event: req.body.event,
        trans_id: req.body.trans_id,
        ref: req.body.ref,
        account_number: req.body.account_number,
        reference: req.body.reference,
      },
      success,
      error,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
  } catch (err) {
    console.error('❌ Error logging webhook:', err);
  }
}

// ============================================================================
// ROUTER REGISTRY
// ============================================================================

/**
 * Provider handler registry
 * Maps provider name to handler function
 */
const WEBHOOK_HANDLERS: Record<WebhookProvider, WebhookHandler> = {
  payscribe: payscribeWebhookHandler,
  strowallet: strowalletWebhookHandler,
  vtung: async (req, res) => {
    // Placeholder for VTung handler
    console.warn('⚠️ VTung webhook handler not yet implemented');
    res.status(501).json({ error: 'VTung handler not implemented' });
  },
};

// ============================================================================
// MASTER WEBHOOK HANDLER
// ============================================================================

/**
 * Unified webhook endpoint
 * 
 * Routes:
 * - POST /webhooks/unified
 * - POST /webhooks/unified/:provider
 */
export const unifiedWebhook = functions.https.onRequest(async (req, res) => {
  console.log('═══════════════════════════════════════════════════════════');
  console.log('📡 UNIFIED WEBHOOK RECEIVED');
  console.log('═══════════════════════════════════════════════════════════');
  console.log('Timestamp:', new Date().toISOString());
  console.log('Method:', req.method);
  console.log('Path:', req.path);
  console.log('IP:', req.ip);
  console.log('User-Agent:', req.get('user-agent'));
  console.log('═══════════════════════════════════════════════════════════');

  // Only accept POST
  if (req.method !== 'POST') {
    console.log('❌ Invalid method:', req.method);
    await logIncomingWebhook(null, req, false, 'Invalid method');
    res.status(405).json({ error: 'Method Not Allowed' });
    return;
  }

  try {
    // ========================================================================
    // STEP 1: Identify provider
    // ========================================================================
    const identification = identifyProvider(req);
    
    if (!identification.provider) {
      console.error('❌ Could not identify webhook provider');
      console.log('Headers:', JSON.stringify(req.headers, null, 2));
      console.log('Body:', JSON.stringify(req.body, null, 2));
      await logIncomingWebhook(null, req, false, 'Unknown provider');
      res.status(400).json({ error: 'Could not identify webhook provider' });
      return;
    }

    console.log(`✅ Provider: ${identification.provider}`);
    console.log(`📊 Confidence: ${identification.confidence}`);
    console.log(`🔍 Method: ${identification.method}`);

    // ========================================================================
    // STEP 2: Get handler
    // ========================================================================
    const handler = WEBHOOK_HANDLERS[identification.provider];
    
    if (!handler) {
      console.error(`❌ No handler registered for: ${identification.provider}`);
      await logIncomingWebhook(identification.provider, req, false, 'No handler');
      res.status(501).json({ error: `Handler not implemented for ${identification.provider}` });
      return;
    }

    // ========================================================================
    // STEP 3: Route to handler
    // ========================================================================
    console.log(`🚀 Routing to ${identification.provider} handler...`);
    console.log('═══════════════════════════════════════════════════════════');
    
    await handler(req, res);
    
    // Log success (handler sends its own response)
    await logIncomingWebhook(identification.provider, req, true);

  } catch (error: any) {
    console.error('═══════════════════════════════════════════════════════════');
    console.error('❌ MASTER WEBHOOK ERROR');
    console.error('═══════════════════════════════════════════════════════════');
    console.error(error);
    console.error('═══════════════════════════════════════════════════════════');
    
    await logIncomingWebhook(null, req, false, error.message);
    
    // Only send error response if not already sent
    if (!res.headersSent) {
      res.status(500).json({ 
        error: 'Internal server error',
        message: error.message 
      });
    }
  }
});

// ============================================================================
// LEGACY ENDPOINTS (for backward compatibility)
// ============================================================================

/**
 * Legacy Payscribe endpoint
 * Redirects to unified webhook
 */
export const payscribeWebhook = functions.https.onRequest(async (req, res) => {
  console.log('⚠️ Legacy Payscribe endpoint called - routing to unified');
  
  // Add provider header
  req.headers['x-webhook-provider'] = 'payscribe';
  
  // Route to unified handler
  await unifiedWebhook(req, res);
});

/**
 * Legacy StroWallet endpoint
 * Redirects to unified webhook
 */
export const strowalletWebhook = functions.https.onRequest(async (req, res) => {
  console.log('⚠️ Legacy StroWallet endpoint called - routing to unified');
  
  // Add provider header
  req.headers['x-webhook-provider'] = 'strowallet';
  
  // Route to unified handler
  await unifiedWebhook(req, res);
});

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  unifiedWebhook,
  payscribeWebhook,  // Legacy
  strowalletWebhook, // Legacy
};
