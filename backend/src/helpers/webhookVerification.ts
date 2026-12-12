/**
 * Webhook Verification Helper
 * 
 * Verifies incoming webhooks from StroWallet
 * Validates payload structure and optional signature verification
 */

import * as crypto from 'crypto';
import { getWebhookSecret } from '../config/stroWallet.config';
import {
  StroWalletWebhookPayload,
  WebhookVerificationResult,
} from '../types/stroWallet.types';

// ============================================================================
// WEBHOOK PAYLOAD VALIDATION
// ============================================================================

/**
 * Validate webhook payload structure
 */
export function validateWebhookPayload(payload: any): WebhookVerificationResult {
  if (!payload) {
    return {
      isValid: false,
      error: 'Webhook payload is empty',
    };
  }

  // Required fields
  const requiredFields = [
    'sessionId',
    'accountNumber',
    'transactionAmount',
    'settledAmount',
    'sourceAccountNumber',
    'sourceAccountName',
    'sourceBankName',
    'tranDateTime',
  ];

  for (const field of requiredFields) {
    if (!payload[field]) {
      return {
        isValid: false,
        error: `Missing required field: ${field}`,
      };
    }
  }

  // Validate amount is a number
  if (typeof payload.transactionAmount !== 'number' || payload.transactionAmount <= 0) {
    return {
      isValid: false,
      error: 'Invalid transaction amount',
    };
  }

  if (typeof payload.settledAmount !== 'number' || payload.settledAmount < 0) {
    return {
      isValid: false,
      error: 'Invalid settled amount',
    };
  }

  // Validate sessionId format (should be unique)
  if (typeof payload.sessionId !== 'string' || payload.sessionId.length === 0) {
    return {
      isValid: false,
      error: 'Invalid sessionId',
    };
  }

  // Validate account number format
  if (typeof payload.accountNumber !== 'string' || payload.accountNumber.length < 10) {
    return {
      isValid: false,
      error: 'Invalid account number',
    };
  }

  // All validations passed
  return {
    isValid: true,
    payload: payload as StroWalletWebhookPayload,
  };
}

// ============================================================================
// SIGNATURE VERIFICATION (Optional)
// ============================================================================

/**
 * Verify webhook signature using HMAC-SHA512
 * Note: StroWallet may or may not provide signature verification
 * This is implemented for future compatibility
 */
export async function verifyWebhookSignature(
  rawBody: string,
  signature: string
): Promise<boolean> {
  try {
    const webhookSecret = await getWebhookSecret();

    // If no webhook secret is configured, skip signature verification
    if (!webhookSecret) {
      console.warn('Webhook secret not configured - skipping signature verification');
      return true;
    }

    if (!signature) {
      console.warn('No signature provided in webhook request');
      return false;
    }

    // Calculate expected signature using HMAC-SHA512
    const expectedSignature = crypto
      .createHmac('sha512', webhookSecret)
      .update(rawBody)
      .digest('hex');

    // Use timing-safe comparison to prevent timing attacks
    const isValid = crypto.timingSafeEqual(
      Buffer.from(signature),
      Buffer.from(expectedSignature)
    );

    if (!isValid) {
      console.error('Webhook signature verification failed');
    }

    return isValid;
  } catch (error) {
    console.error('Error verifying webhook signature:', error);
    return false;
  }
}

/**
 * Calculate webhook signature for testing purposes
 * @param payload Webhook payload as string
 * @param secret Webhook secret
 * @returns HMAC-SHA512 signature
 */
export function calculateWebhookSignature(payload: string, secret: string): string {
  return crypto
    .createHmac('sha512', secret)
    .update(payload)
    .digest('hex');
}

// ============================================================================
// IP WHITELIST VERIFICATION (Optional)
// ============================================================================

/**
 * Verify if request IP is from StroWallet
 * Note: StroWallet may provide IP whitelist in documentation
 * This is implemented for future compatibility
 */
export function verifyWebhookIP(requestIP: string, allowedIPs: string[] = []): boolean {
  // If no IP whitelist is configured, allow all IPs
  if (allowedIPs.length === 0) {
    console.warn('No IP whitelist configured - allowing all IPs');
    return true;
  }

  const isAllowed = allowedIPs.includes(requestIP);

  if (!isAllowed) {
    console.warn(`Webhook from unauthorized IP: ${requestIP}`);
  }

  return isAllowed;
}

// ============================================================================
// COMPLETE WEBHOOK VERIFICATION
// ============================================================================

/**
 * Perform complete webhook verification
 * Validates payload structure, signature (if configured), and IP (if configured)
 */
export async function verifyWebhook(
  rawBody: string,
  parsedPayload: any,
  signature?: string,
  requestIP?: string,
  allowedIPs?: string[]
): Promise<WebhookVerificationResult> {
  // Step 1: Validate payload structure
  const payloadValidation = validateWebhookPayload(parsedPayload);
  if (!payloadValidation.isValid) {
    return payloadValidation;
  }

  // Step 2: Verify signature (if provided)
  if (signature) {
    const signatureValid = await verifyWebhookSignature(rawBody, signature);
    if (!signatureValid) {
      return {
        isValid: false,
        error: 'Invalid webhook signature',
      };
    }
  }

  // Step 3: Verify IP (if configured)
  if (requestIP && allowedIPs && allowedIPs.length > 0) {
    const ipValid = verifyWebhookIP(requestIP, allowedIPs);
    if (!ipValid) {
      return {
        isValid: false,
        error: 'Unauthorized IP address',
      };
    }
  }

  // All verifications passed
  return {
    isValid: true,
    payload: payloadValidation.payload,
  };
}

// ============================================================================
// WEBHOOK PAYLOAD HELPERS
// ============================================================================

/**
 * Extract user ID from webhook payload
 * Note: User ID might be encoded in account name or reference
 */
export function extractUserIdFromPayload(payload: StroWalletWebhookPayload): string | null {
  // The account number is linked to a user in the virtual_accounts collection
  // We'll need to query Firestore to get the user_id
  // This function is a placeholder - actual extraction happens in webhook handler
  return null;
}

/**
 * Extract deposit amount from webhook payload
 * Uses settledAmount (after fees) as the amount to credit
 */
export function extractDepositAmount(payload: StroWalletWebhookPayload): number {
  // Use settledAmount as it represents the actual amount after StroWallet fees
  return payload.settledAmount;
}

/**
 * Extract fee amount from webhook payload
 */
export function extractFeeAmount(payload: StroWalletWebhookPayload): number {
  return payload.feeAmount || 0;
}

/**
 * Format webhook payload for logging (remove sensitive data)
 */
export function sanitizeWebhookPayload(payload: StroWalletWebhookPayload): any {
  return {
    sessionId: payload.sessionId,
    accountNumber: `***${payload.accountNumber.slice(-4)}`,
    transactionAmount: payload.transactionAmount,
    settledAmount: payload.settledAmount,
    sourceBank: payload.sourceBankName,
    tranDateTime: payload.tranDateTime,
  };
}

/**
 * Check if webhook is a duplicate based on sessionId
 * Note: Actual duplicate check is done in databaseHelpers
 * This is a placeholder for validation logic
 */
export function isDuplicateWebhook(sessionId: string, processedSessions: Set<string>): boolean {
  return processedSessions.has(sessionId);
}

// ============================================================================
// WEBHOOK RESPONSE HELPERS
// ============================================================================

/**
 * Create successful webhook response
 */
export function createWebhookSuccessResponse(): {
  statusCode: number;
  body: string;
} {
  return {
    statusCode: 200,
    body: JSON.stringify({
      status: 'success',
      message: 'Webhook processed successfully',
    }),
  };
}

/**
 * Create webhook error response
 */
export function createWebhookErrorResponse(error: string, statusCode: number = 400): {
  statusCode: number;
  body: string;
} {
  return {
    statusCode,
    body: JSON.stringify({
      status: 'error',
      message: error,
    }),
  };
}

// ============================================================================
// TESTING HELPERS
// ============================================================================

/**
 * Generate test webhook payload for development
 */
export function generateTestWebhookPayload(
  accountNumber: string,
  amount: number = 1000
): StroWalletWebhookPayload {
  const sessionId = `TEST_${Date.now()}_${Math.random().toString(36).substring(7)}`;
  const feeAmount = 25; // StroWallet typical fee

  return {
    sessionId,
    accountNumber,
    tranRemarks: 'Test deposit',
    transactionAmount: amount,
    settledAmount: amount - feeAmount,
    feeAmount,
    vatAmount: 0,
    currency: 'NGN',
    initiationTranRef: `FT${Date.now()}`,
    settlementId: `SET${Date.now()}`,
    sourceAccountNumber: '0123456789',
    sourceAccountName: 'Test User',
    sourceBankName: 'Test Bank',
    channelId: '2',
    tranDateTime: new Date().toISOString(),
  };
}

/**
 * Validate webhook response time
 * Webhooks should respond within 5 seconds
 */
export function validateWebhookResponseTime(startTime: number): boolean {
  const duration = Date.now() - startTime;
  const MAX_RESPONSE_TIME = 5000; // 5 seconds

  if (duration > MAX_RESPONSE_TIME) {
    console.warn(`Webhook processing took ${duration}ms (max: ${MAX_RESPONSE_TIME}ms)`);
    return false;
  }

  return true;
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  // Validation
  validateWebhookPayload,
  verifyWebhookSignature,
  verifyWebhookIP,
  verifyWebhook,
  
  // Helpers
  extractUserIdFromPayload,
  extractDepositAmount,
  extractFeeAmount,
  sanitizeWebhookPayload,
  isDuplicateWebhook,
  
  // Response Helpers
  createWebhookSuccessResponse,
  createWebhookErrorResponse,
  
  // Testing
  generateTestWebhookPayload,
  calculateWebhookSignature,
  validateWebhookResponseTime,
};
