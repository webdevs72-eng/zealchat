/**
 * StroWallet Configuration Module
 * 
 * Fetches and caches StroWallet configuration from Firestore
 * Credentials are stored dynamically in admin_settings collection
 */

import * as admin from 'firebase-admin';
import {
  StroWalletConfig,
  BillPaymentSettings,
  Environment,
  VirtualAccountBank,
} from '../types/stroWallet.types';

// ============================================================================
// CACHE CONFIGURATION
// ============================================================================

const CACHE_DURATION_MS = 5 * 60 * 1000; // 5 minutes

interface CacheEntry<T> {
  data: T;
  timestamp: number;
}

let stroWalletConfigCache: CacheEntry<StroWalletConfig> | null = null;
let billPaymentSettingsCache: CacheEntry<BillPaymentSettings> | null = null;

// ============================================================================
// CONFIGURATION GETTERS
// ============================================================================

/**
 * Get StroWallet API configuration from Firestore with caching
 * @returns StroWallet configuration
 */
export async function getStroWalletConfig(): Promise<StroWalletConfig> {
  const now = Date.now();

  // Return cached config if still valid
  if (stroWalletConfigCache && (now - stroWalletConfigCache.timestamp) < CACHE_DURATION_MS) {
    console.log('Using cached StroWallet config');
    return stroWalletConfigCache.data;
  }

  console.log('Fetching StroWallet config from Firestore...');

  try {
    const db = admin.firestore();
    // Read from admin_settings/default (not strowallet_config)
    const configDoc = await db.collection('admin_settings').doc('default').get();

    if (!configDoc.exists) {
      throw new Error(
        'Admin settings not found in Firestore. ' +
        'Please ensure admin_settings/default document exists'
      );
    }

    const configData = configDoc.data();

    // Map the fields from the actual document structure
    const stroWalletConfig: StroWalletConfig = {
      public_key: configData?.strowallet_public_key || '',
      environment: Environment.PRODUCTION, // Default to production
      default_bank: VirtualAccountBank.NOMBA_MFB,
      last_updated: configData?.updated_at || admin.firestore.Timestamp.now(),
      updated_by: 'system',
    };

    // Validate required fields
    if (!stroWalletConfig.public_key) {
      throw new Error('StroWallet public_key is missing in configuration');
    }

    // Cache the configuration
    stroWalletConfigCache = {
      data: stroWalletConfig,
      timestamp: now,
    };

    console.log(`StroWallet config loaded: environment=${stroWalletConfig.environment}`);

    return stroWalletConfig;
  } catch (error) {
    console.error('Error fetching StroWallet config:', error);
    throw error;
  }
}

/**
 * Get bill payment settings from Firestore with caching
 * @returns Bill payment settings
 */
export async function getBillPaymentSettings(): Promise<BillPaymentSettings> {
  const now = Date.now();

  // Return cached settings if still valid
  if (billPaymentSettingsCache && (now - billPaymentSettingsCache.timestamp) < CACHE_DURATION_MS) {
    console.log('Using cached bill payment settings');
    return billPaymentSettingsCache.data;
  }

  console.log('Fetching bill payment settings from Firestore...');

  try {
    const db = admin.firestore();
    const settingsDoc = await db.collection('admin_settings').doc('bill_payment_settings').get();

    if (!settingsDoc.exists) {
      throw new Error(
        'Bill payment settings not found in Firestore. ' +
        'Please run the initialization script to set up admin_settings/bill_payment_settings'
      );
    }

    const settingsData = settingsDoc.data() as BillPaymentSettings;

    // Validate required fields
    if (typeof settingsData.bill_payment_enabled !== 'boolean') {
      throw new Error('bill_payment_enabled is missing in settings');
    }

    // Cache the settings
    billPaymentSettingsCache = {
      data: settingsData,
      timestamp: now,
    };

    console.log(
      `Bill payment settings loaded: enabled=${settingsData.bill_payment_enabled}, ` +
      `maintenance=${settingsData.maintenance_mode}`
    );

    return settingsData;
  } catch (error) {
    console.error('Error fetching bill payment settings:', error);
    throw error;
  }
}

/**
 * Get combined configuration (StroWallet + Bill Payment Settings)
 * @returns Combined configuration
 */
export async function getCombinedConfig(): Promise<{
  stroWallet: StroWalletConfig;
  billPayment: BillPaymentSettings;
}> {
  const [stroWallet, billPayment] = await Promise.all([
    getStroWalletConfig(),
    getBillPaymentSettings(),
  ]);

  return { stroWallet, billPayment };
}

// ============================================================================
// CONFIGURATION VALIDATORS
// ============================================================================

/**
 * Check if bill payment system is enabled and not in maintenance mode
 * @returns True if system is operational
 */
export async function isBillPaymentEnabled(): Promise<boolean> {
  try {
    const settings = await getBillPaymentSettings();
    return settings.bill_payment_enabled && !settings.maintenance_mode;
  } catch (error) {
    console.error('Error checking if bill payment is enabled:', error);
    return false;
  }
}

/**
 * Check if StroWallet is in sandbox mode
 * @returns True if sandbox mode
 */
export async function isSandboxMode(): Promise<boolean> {
  try {
    const config = await getStroWalletConfig();
    return config.environment === Environment.SANDBOX;
  } catch (error) {
    console.error('Error checking sandbox mode:', error);
    return false;
  }
}

/**
 * Validate transaction amount against configured limits
 * @param amount Transaction amount
 * @returns Validation result
 */
export async function validateTransactionAmount(amount: number): Promise<{
  valid: boolean;
  error?: string;
}> {
  try {
    const settings = await getBillPaymentSettings();

    if (amount < settings.minimum_wallet_balance) {
      return {
        valid: false,
        error: `Amount must be at least ₦${settings.minimum_wallet_balance}`,
      };
    }

    if (amount > settings.maximum_transaction_amount) {
      return {
        valid: false,
        error: `Amount cannot exceed ₦${settings.maximum_transaction_amount}`,
      };
    }

    return { valid: true };
  } catch (error) {
    console.error('Error validating transaction amount:', error);
    return {
      valid: false,
      error: 'Failed to validate amount. Please try again.',
    };
  }
}

// ============================================================================
// CACHE MANAGEMENT
// ============================================================================

/**
 * Clear configuration cache (force reload on next request)
 */
export function clearConfigCache(): void {
  console.log('Clearing configuration cache...');
  stroWalletConfigCache = null;
  billPaymentSettingsCache = null;
}

/**
 * Manually refresh configuration cache
 */
export async function refreshConfigCache(): Promise<void> {
  console.log('Refreshing configuration cache...');
  clearConfigCache();
  await Promise.all([
    getStroWalletConfig(),
    getBillPaymentSettings(),
  ]);
  console.log('Configuration cache refreshed');
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Get StroWallet public key
 * @returns Public key
 */
export async function getPublicKey(): Promise<string> {
  const config = await getStroWalletConfig();
  return config.public_key;
}

/**
 * Get default virtual account bank
 * @returns Default bank
 */
export async function getDefaultBank(): Promise<VirtualAccountBank> {
  const config = await getStroWalletConfig();
  return config.default_bank || VirtualAccountBank.NOMBA_MFB;
}

/**
 * Get webhook secret (if configured)
 * @returns Webhook secret or undefined
 */
export async function getWebhookSecret(): Promise<string | undefined> {
  const config = await getStroWalletConfig();
  return config.webhook_secret;
}

/**
 * Get rate limit settings
 * @returns Rate limit configuration
 */
export async function getRateLimits(): Promise<{
  perMinute: number;
  perHour: number;
  maxConcurrent: number;
}> {
  const settings = await getBillPaymentSettings();
  return {
    perMinute: settings.transactions_per_minute,
    perHour: settings.transactions_per_hour,
    maxConcurrent: settings.max_concurrent_transactions,
  };
}

/**
 * Get profit configuration
 * @returns Profit settings
 */
export async function getProfitConfig(): Promise<{
  mode: string;
  percentage: number;
  fixedAmount: number;
}> {
  const settings = await getBillPaymentSettings();
  return {
    mode: settings.profit_mode,
    percentage: settings.default_profit_percentage || 0,
    fixedAmount: settings.default_profit_amount || 0,
  };
}

// ============================================================================
// CONFIGURATION UPDATE HELPERS (Admin only)
// ============================================================================

/**
 * Update StroWallet configuration (admin only)
 * Note: This function should only be called from admin Cloud Functions
 * @param updates Configuration updates
 * @param adminEmail Email of admin making the update
 */
export async function updateStroWalletConfig(
  updates: Partial<StroWalletConfig>,
  adminEmail: string
): Promise<void> {
  try {
    const db = admin.firestore();
    
    // Map to the actual field names in admin_settings/default
    const updateData: any = {
      updated_at: admin.firestore.Timestamp.now(),
    };

    if (updates.public_key) {
      updateData.strowallet_public_key = updates.public_key;
    }

    // Update admin_settings/default (not strowallet_config)
    await db.collection('admin_settings').doc('default').update(updateData);

    // Clear cache to force reload
    clearConfigCache();

    console.log(`StroWallet config updated by ${adminEmail}`);
  } catch (error) {
    console.error('Error updating StroWallet config:', error);
    throw error;
  }
}

/**
 * Update bill payment settings (admin only)
 * Note: This function should only be called from admin Cloud Functions
 * @param updates Settings updates
 * @param adminEmail Email of admin making the update
 */
export async function updateBillPaymentSettings(
  updates: Partial<BillPaymentSettings>,
  adminEmail: string
): Promise<void> {
  try {
    const db = admin.firestore();
    
    const updateData = {
      ...updates,
      last_updated: admin.firestore.FieldValue.serverTimestamp(),
      updated_by: adminEmail,
    };

    await db.collection('admin_settings').doc('bill_payment_settings').update(updateData);

    // Clear cache to force reload
    clearConfigCache();

    console.log(`Bill payment settings updated by ${adminEmail}`);
  } catch (error) {
    console.error('Error updating bill payment settings:', error);
    throw error;
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  getStroWalletConfig,
  getBillPaymentSettings,
  getCombinedConfig,
  isBillPaymentEnabled,
  isSandboxMode,
  validateTransactionAmount,
  clearConfigCache,
  refreshConfigCache,
  getPublicKey,
  getDefaultBank,
  getWebhookSecret,
  getRateLimits,
  getProfitConfig,
  updateStroWalletConfig,
  updateBillPaymentSettings,
};
