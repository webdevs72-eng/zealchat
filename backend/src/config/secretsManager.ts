/**
 * Firebase Secret Manager Configuration
 * 
 * NOTE: Migrated to Express - secrets now loaded from environment variables
 * See .env file for configuration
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

// import { defineSecret } from 'firebase-functions/params'; // Removed for Express compatibility

// Mock secret objects for Express compatibility
const createSecret = (name: string) => ({
  value: () => process.env[name] || '',
  name,
});

// ============================================================================
// PAYSCRIBE CREDENTIALS
// ============================================================================

// Sandbox Environment
export const PAYSCRIBE_SANDBOX_API_KEY = createSecret('PAYSCRIBE_SANDBOX_API_KEY');
export const PAYSCRIBE_SANDBOX_SECRET_KEY = createSecret('PAYSCRIBE_SANDBOX_SECRET_KEY');
export const PAYSCRIBE_SANDBOX_PUBLIC_KEY = createSecret('PAYSCRIBE_SANDBOX_PUBLIC_KEY');
export const PAYSCRIBE_SANDBOX_SIGNING_SECRET = createSecret('PAYSCRIBE_SANDBOX_SIGNING_SECRET');

// Live Environment
export const PAYSCRIBE_LIVE_API_KEY = createSecret('PAYSCRIBE_LIVE_API_KEY');
export const PAYSCRIBE_LIVE_SECRET_KEY = createSecret('PAYSCRIBE_LIVE_SECRET_KEY');
export const PAYSCRIBE_LIVE_PUBLIC_KEY = createSecret('PAYSCRIBE_LIVE_PUBLIC_KEY');
export const PAYSCRIBE_LIVE_SIGNING_SECRET = createSecret('PAYSCRIBE_LIVE_SIGNING_SECRET');

// ============================================================================
// VTU.NG CREDENTIALS
// ============================================================================

// Sandbox Environment
export const VTUNG_SANDBOX_USERNAME = createSecret('VTUNG_SANDBOX_USERNAME');
export const VTUNG_SANDBOX_PASSWORD = createSecret('VTUNG_SANDBOX_PASSWORD');

// Live Environment
export const VTUNG_LIVE_USERNAME = createSecret('VTUNG_LIVE_USERNAME');
export const VTUNG_LIVE_PASSWORD = createSecret('VTUNG_LIVE_PASSWORD');

/**
 * List of all secrets (for validation)
 */
export const ALL_SECRETS = [
  PAYSCRIBE_SANDBOX_API_KEY,
  PAYSCRIBE_SANDBOX_SECRET_KEY,
  PAYSCRIBE_SANDBOX_PUBLIC_KEY,
  PAYSCRIBE_SANDBOX_SIGNING_SECRET,
  PAYSCRIBE_LIVE_API_KEY,
  PAYSCRIBE_LIVE_SECRET_KEY,
  PAYSCRIBE_LIVE_PUBLIC_KEY,
  PAYSCRIBE_LIVE_SIGNING_SECRET,
  VTUNG_SANDBOX_USERNAME,
  VTUNG_SANDBOX_PASSWORD,
  VTUNG_LIVE_USERNAME,
  VTUNG_LIVE_PASSWORD,
] as const;
