/**
 * Payscribe SDK Wrapper
 * 
 * Centralized initialization and configuration for the official Payscribe SDK
 * Provides type-safe, secure access to Payscribe services
 */

import { Payscribe } from '@payscribe/sdk';
import { getPayscribeConfig } from '../config/payscribe.config';

/**
 * SDK instance cache to avoid re-initialization
 */
let sdkInstance: Payscribe | null = null;

/**
 * Initialize and return the Payscribe SDK instance
 * Uses cached instance if already initialized
 */
export async function getPayscribeSDK(): Promise<Payscribe> {
  if (sdkInstance) {
    return sdkInstance;
  }

  const config = await getPayscribeConfig();

  // Determine environment from base URL
  const environment = config.baseUrl.includes('sandbox') ? 'sandbox' : 'production';

  console.log(`🔧 Initializing Payscribe SDK (${environment})`);

  sdkInstance = new Payscribe({
    secretKey: config.publicKey, // Note: Payscribe uses "secretKey" param for auth key
    environment: environment,
  });

  return sdkInstance;
}

/**
 * Type exports for convenience
 */
export type {
  // Virtual Accounts
  CreateStaticVirtualAccountInput,
  CreateDynamicVirtualAccountInput,
  
  // Virtual Cards
  CreateVirtualCardInput,
  
  // Errors
  PayscribeApiError,
} from '@payscribe/sdk';

/**
 * Helper to handle SDK errors consistently
 */
export function handleSDKError(error: unknown, operation: string): never {
  if (error && typeof error === 'object' && 'statusCode' in error) {
    const apiError = error as { statusCode?: number; message?: string; response?: any };
    console.error(`❌ Payscribe SDK Error (${operation}):`, {
      status: apiError.statusCode,
      message: apiError.message,
      response: apiError.response,
    });
    
    throw new Error(`Payscribe ${operation} failed: ${apiError.message}`);
  }

  console.error(`❌ Unexpected error during ${operation}:`, error);
  throw error;
}

/**
 * Clear the cached SDK instance (useful for testing)
 */
export function clearSDKCache(): void {
  sdkInstance = null;
}
