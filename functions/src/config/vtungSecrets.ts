/**
 * VTU.ng Credentials Loader
 * 
 * Loads VTU.ng API credentials from Firebase Secret Manager
 * based on environment (sandbox vs live)
 */

import { Environment } from '../constants/statuses';
import {
  VTUNG_SANDBOX_USERNAME,
  VTUNG_SANDBOX_PASSWORD,
  VTUNG_LIVE_USERNAME,
  VTUNG_LIVE_PASSWORD,
} from './secretsManager';

export interface VTUngCredentials {
  username: string;
  password: string;
  baseUrl: string;
  environment: Environment;
}

/**
 * Get VTU.ng credentials for specified environment
 * 
 * @param environment - 'sandbox' or 'live'
 * @returns VTU.ng credentials with base URL
 */
export function getVTUngCredentials(environment: Environment): VTUngCredentials {
  if (environment === Environment.SANDBOX) {
    return {
      username: VTUNG_SANDBOX_USERNAME.value(),
      password: VTUNG_SANDBOX_PASSWORD.value(),
      baseUrl: 'https://sandbox.vtu.ng/wp-json',
      environment: Environment.SANDBOX,
    };
  } else {
    return {
      username: VTUNG_LIVE_USERNAME.value(),
      password: VTUNG_LIVE_PASSWORD.value(),
      baseUrl: 'https://vtu.ng/wp-json',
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
export function validateVTUngSecrets(environment: Environment): void {
  try {
    const credentials = getVTUngCredentials(environment);
    
    if (!credentials.username || credentials.username === '') {
      throw new Error(`VTU.ng ${environment} username not configured`);
    }
    
    if (!credentials.password || credentials.password === '') {
      throw new Error(`VTU.ng ${environment} password not configured`);
    }
    
    console.log(`✅ VTU.ng ${environment} credentials validated`);
  } catch (error) {
    console.error(`❌ VTU.ng ${environment} credentials validation failed:`, error);
    throw error;
  }
}
