/**
 * Payscribe Credentials Loader
 * 
 * Loads Payscribe API credentials from Firebase Secret Manager
 * based on environment (sandbox vs live)
 */

import { Environment } from '../constants/statuses';
import {
  PAYSCRIBE_SANDBOX_API_KEY,
  PAYSCRIBE_SANDBOX_SECRET_KEY,
  PAYSCRIBE_SANDBOX_PUBLIC_KEY,
  PAYSCRIBE_LIVE_API_KEY,
  PAYSCRIBE_LIVE_SECRET_KEY,
  PAYSCRIBE_LIVE_PUBLIC_KEY,
} from './secretsManager';

export interface PayscribeCredentials {
  apiKey: string;
  secretKey: string;
  publicKey: string;
  baseUrl: string;
  environment: Environment;
}

/**
 * Get Payscribe credentials for specified environment
 * 
 * @param environment - 'sandbox' or 'live'
 * @returns Payscribe credentials with base URL
 */
export function getPayscribeCredentials(environment: Environment): PayscribeCredentials {
  if (environment === Environment.SANDBOX) {
    return {
      apiKey: PAYSCRIBE_SANDBOX_API_KEY.value(),
      secretKey: PAYSCRIBE_SANDBOX_SECRET_KEY.value(),
      publicKey: PAYSCRIBE_SANDBOX_PUBLIC_KEY.value(),
      baseUrl: 'https://sandbox.payscribe.ng/api/v1',
      environment: Environment.SANDBOX,
    };
  } else {
    return {
      apiKey: PAYSCRIBE_LIVE_API_KEY.value(),
      secretKey: PAYSCRIBE_LIVE_SECRET_KEY.value(),
      publicKey: PAYSCRIBE_LIVE_PUBLIC_KEY.value(),
      baseUrl: 'https://api.payscribe.ng/api/v1',
      environment: Environment.LIVE,
    };
  }
}

/**
 * Validate that all required secrets are configured
 * 
 * @param environment - Environment to validate
 * @throws Error if any secret is missing
 */
export function validatePayscribeSecrets(environment: Environment): void {
  try {
    const credentials = getPayscribeCredentials(environment);
    
    if (!credentials.apiKey || credentials.apiKey === '') {
      throw new Error(`Payscribe ${environment} API Key not configured`);
    }
    
    if (!credentials.secretKey || credentials.secretKey === '') {
      throw new Error(`Payscribe ${environment} Secret Key not configured`);
    }
    
    if (!credentials.publicKey || credentials.publicKey === '') {
      throw new Error(`Payscribe ${environment} Public Key not configured`);
    }
    
    console.log(`✅ Payscribe ${environment} credentials validated`);
  } catch (error) {
    console.error(`❌ Payscribe ${environment} credentials validation failed:`, error);
    throw error;
  }
}
