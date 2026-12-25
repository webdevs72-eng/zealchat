/**
 * API Configuration Helper
 * 
 * Helper functions to fetch and manage payment API configurations
 * Used by cloud functions to get active provider settings
 */

import * as admin from 'firebase-admin';

export interface PaymentApiConfig {
  provider: 'vtpass' | 'clubkonnect' | 'vtung';
  isEnabled: boolean;
  isActive: boolean;
  environment: 'sandbox' | 'production';
  apiKey: string;
  secretKey?: string;
  publicKey?: string;
  sandboxBaseUrl: string;
  productionBaseUrl: string;
}

/**
 * Get the active payment API configuration from Firestore
 */
export async function getActiveApiConfig(): Promise<PaymentApiConfig | null> {
  try {
    const db = admin.firestore();

    console.log('🔍 Fetching active API configuration from Firestore...');

    const snapshot = await db
      .collection('payment_api_config')
      .where('is_active', '==', true)
      .where('is_enabled', '==', true)
      .limit(1)
      .get();

    if (snapshot.empty) {
      console.error('❌ No active payment API configured');
      return null;
    }

    const doc = snapshot.docs[0];
    const data = doc.data();

    console.log(`✅ Active API: ${data.provider.toUpperCase()} (${data.environment})`);

    return {
      provider: data.provider,
      isEnabled: data.is_enabled,
      isActive: data.is_active,
      environment: data.environment || 'sandbox',
      apiKey: data.api_key,
      secretKey: data.secret_key,
      publicKey: data.public_key,
      sandboxBaseUrl: data.sandbox_base_url,
      productionBaseUrl: data.production_base_url,
    };
  } catch (error) {
    console.error('❌ Error fetching API config:', error);
    return null;
  }
}

/**
 * Get the base URL for the active API
 */
export async function getActiveApiBaseUrl(): Promise<string | null> {
  const config = await getActiveApiConfig();
  if (!config) return null;

  return config.environment === 'production'
    ? config.productionBaseUrl
    : config.sandboxBaseUrl;
}

/**
 * Get API credentials for the active provider
 */
export async function getApiCredentials(): Promise<{
  apiKey: string;
  secretKey?: string;
  publicKey?: string;
  baseUrl: string;
} | null> {
  const config = await getActiveApiConfig();
  if (!config) return null;

  const baseUrl =
    config.environment === 'production'
      ? config.productionBaseUrl
      : config.sandboxBaseUrl;

  return {
    apiKey: config.apiKey,
    secretKey: config.secretKey,
    publicKey: config.publicKey,
    baseUrl,
  };
}

/**
 * Get specific provider configuration by name
 */
export async function getProviderConfig(
  providerName: 'vtpass' | 'clubkonnect' | 'vtung'
): Promise<PaymentApiConfig | null> {
  try {
    const db = admin.firestore();

    const doc = await db
      .collection('payment_api_config')
      .doc(providerName)
      .get();

    if (!doc.exists) {
      console.error(`❌ Provider ${providerName} not configured`);
      return null;
    }

    const data = doc.data()!;

    return {
      provider: data.provider,
      isEnabled: data.is_enabled,
      isActive: data.is_active,
      environment: data.environment || 'sandbox',
      apiKey: data.api_key,
      secretKey: data.secret_key,
      publicKey: data.public_key,
      sandboxBaseUrl: data.sandbox_base_url,
      productionBaseUrl: data.production_base_url,
    };
  } catch (error) {
    console.error(`❌ Error fetching ${providerName} config:`, error);
    return null;
  }
}

/**
 * Check if any payment provider is configured and active
 */
export async function hasActiveProvider(): Promise<boolean> {
  const config = await getActiveApiConfig();
  return config !== null;
}

/**
 * Get list of all configured providers
 */
export async function getAllProviders(): Promise<PaymentApiConfig[]> {
  try {
    const db = admin.firestore();

    const snapshot = await db.collection('payment_api_config').get();

    if (snapshot.empty) {
      return [];
    }

    return snapshot.docs
      .map((doc) => {
        const data = doc.data();
        return {
          provider: data.provider,
          isEnabled: data.is_enabled,
          isActive: data.is_active,
          environment: data.environment || 'sandbox',
          apiKey: data.api_key,
          secretKey: data.secret_key,
          publicKey: data.public_key,
          sandboxBaseUrl: data.sandbox_base_url,
          productionBaseUrl: data.production_base_url,
        };
      })
      .filter((config) => config.isEnabled);
  } catch (error) {
    console.error('❌ Error fetching all providers:', error);
    return [];
  }
}

/**
 * Update active provider
 * Sets one provider as active and others as inactive
 */
export async function setActiveProvider(
  providerName: 'vtpass' | 'clubkonnect' | 'vtung'
): Promise<boolean> {
  try {
    const db = admin.firestore();

    // Start a batch write
    const batch = db.batch();

    // Get all providers
    const snapshot = await db.collection('payment_api_config').get();

    // Set all to inactive
    snapshot.docs.forEach((doc) => {
      batch.update(doc.ref, { is_active: false });
    });

    // Set selected provider to active
    const providerRef = db.collection('payment_api_config').doc(providerName);
    batch.update(providerRef, { is_active: true });

    // Commit the batch
    await batch.commit();

    console.log(`✅ Set active provider to: ${providerName}`);
    return true;
  } catch (error) {
    console.error(`❌ Error setting active provider to ${providerName}:`, error);
    return false;
  }
}

/**
 * Validate API configuration
 */
export function validateApiConfig(config: PaymentApiConfig): {
  isValid: boolean;
  errors: string[];
} {
  const errors: string[] = [];

  if (!config.provider) {
    errors.push('Provider name is required');
  }

  if (!config.apiKey) {
    errors.push('API key is required');
  }

  if (!config.sandboxBaseUrl) {
    errors.push('Sandbox base URL is required');
  }

  if (!config.productionBaseUrl) {
    errors.push('Production base URL is required');
  }

  // Provider-specific validation
  if (config.provider === 'vtpass') {
    if (!config.publicKey) {
      errors.push('Public key is required for VTPass');
    }
  }

  if (config.provider === 'clubkonnect' || config.provider === 'vtung') {
    if (!config.secretKey) {
      errors.push(`Secret key is required for ${config.provider}`);
    }
  }

  return {
    isValid: errors.length === 0,
    errors,
  };
}

/**
 * Log API configuration (without sensitive data)
 */
export function logApiConfig(config: PaymentApiConfig): void {
  console.log('📋 API Configuration:', {
    provider: config.provider,
    isActive: config.isActive,
    isEnabled: config.isEnabled,
    environment: config.environment,
    apiKey: config.apiKey ? `${config.apiKey.substring(0, 8)}...` : 'NOT SET',
    hasSecretKey: !!config.secretKey,
    hasPublicKey: !!config.publicKey,
    sandboxBaseUrl: config.sandboxBaseUrl,
    productionBaseUrl: config.productionBaseUrl,
  });
}
