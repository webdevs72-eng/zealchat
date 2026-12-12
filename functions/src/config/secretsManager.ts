/**
 * Firebase Secret Manager Configuration
 * 
 * All API credentials are stored securely in Firebase Secret Manager
 * 
 * Setup Instructions:
 * 1. Run: firebase functions:secrets:set PAYSCRIBE_SANDBOX_API_KEY
 * 2. Enter the secret value when prompted
 * 3. Repeat for all secrets below
 * 
 * To view secrets: firebase functions:secrets:access SECRET_NAME
 * To delete: firebase functions:secrets:destroy SECRET_NAME
 */

import { defineSecret } from 'firebase-functions/params';

// ============================================================================
// PAYSCRIBE CREDENTIALS
// ============================================================================

// Sandbox Environment
export const PAYSCRIBE_SANDBOX_API_KEY = defineSecret('PAYSCRIBE_SANDBOX_API_KEY');
export const PAYSCRIBE_SANDBOX_SECRET_KEY = defineSecret('PAYSCRIBE_SANDBOX_SECRET_KEY');
export const PAYSCRIBE_SANDBOX_PUBLIC_KEY = defineSecret('PAYSCRIBE_SANDBOX_PUBLIC_KEY');

// Live Environment
export const PAYSCRIBE_LIVE_API_KEY = defineSecret('PAYSCRIBE_LIVE_API_KEY');
export const PAYSCRIBE_LIVE_SECRET_KEY = defineSecret('PAYSCRIBE_LIVE_SECRET_KEY');
export const PAYSCRIBE_LIVE_PUBLIC_KEY = defineSecret('PAYSCRIBE_LIVE_PUBLIC_KEY');

// ============================================================================
// VTU.NG CREDENTIALS
// ============================================================================

// Sandbox Environment
export const VTUNG_SANDBOX_USERNAME = defineSecret('VTUNG_SANDBOX_USERNAME');
export const VTUNG_SANDBOX_PASSWORD = defineSecret('VTUNG_SANDBOX_PASSWORD');

// Live Environment
export const VTUNG_LIVE_USERNAME = defineSecret('VTUNG_LIVE_USERNAME');
export const VTUNG_LIVE_PASSWORD = defineSecret('VTUNG_LIVE_PASSWORD');

/**
 * List of all secrets (for validation)
 */
export const ALL_SECRETS = [
  PAYSCRIBE_SANDBOX_API_KEY,
  PAYSCRIBE_SANDBOX_SECRET_KEY,
  PAYSCRIBE_SANDBOX_PUBLIC_KEY,
  PAYSCRIBE_LIVE_API_KEY,
  PAYSCRIBE_LIVE_SECRET_KEY,
  PAYSCRIBE_LIVE_PUBLIC_KEY,
  VTUNG_SANDBOX_USERNAME,
  VTUNG_SANDBOX_PASSWORD,
  VTUNG_LIVE_USERNAME,
  VTUNG_LIVE_PASSWORD,
] as const;
