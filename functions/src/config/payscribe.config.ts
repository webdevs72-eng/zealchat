/**
 * Payscribe API Configuration
 * Handles API keys and base URL for Payscribe payment gateway
 */

import * as admin from 'firebase-admin';

export interface PayscribeConfig {
  secretKey: string;
  publicKey: string;
  baseUrl: string;
  webhookIP: string;
}

/**
 * Fetches Payscribe configuration from Firestore admin_settings
 */
export async function getPayscribeConfig(): Promise<PayscribeConfig> {
  try {
    console.log('🔍 Fetching Payscribe config from Firestore...');
    const configDoc = await admin
      .firestore()
      .collection('admin_settings')
      .doc('main') // Changed from 'default' to 'main' to match Flutter app
      .get();

    console.log(`📄 Config document exists: ${configDoc.exists}`);

    if (!configDoc.exists) {
      throw new Error('Admin settings not found');
    }

    const data = configDoc.data();
    console.log('📦 Raw config data keys:', Object.keys(data || {}));

    if (!data) {
      throw new Error('Admin settings data is empty');
    }

    // Check if Payscribe is configured
    if (!data.payscribe_public_key) {
      console.error('❌ Missing Payscribe public key:', {
        hasPublicKey: !!data.payscribe_public_key,
        publicKeyLength: data.payscribe_public_key?.length,
      });
      throw new Error('Payscribe API key not configured in admin settings');
    }

    const config = {
      secretKey: data.payscribe_secret_key || data.payscribe_public_key, // Use secret key for write operations, fallback to public
      publicKey: data.payscribe_public_key,
      baseUrl: data.payscribe_base_url || 'https://sandbox.payscribe.ng/api/v1', // Use sandbox for testing
      webhookIP: '162.254.34.78', // Official Payscribe webhook server IP
    };

    console.log('✅ Payscribe config loaded:', {
      hasPublicKey: !!config.publicKey,
      publicKeyPrefix: config.publicKey?.substring(0, 7) + '...',
      baseUrl: config.baseUrl,
    });

    return config;
  } catch (error) {
    console.error('❌ Error fetching Payscribe config:', error);
    throw error;
  }
}

/**
 * Validates if Payscribe is properly configured
 */
export async function isPayscribeConfigured(): Promise<boolean> {
  try {
    const config = await getPayscribeConfig();
    return !!(config.secretKey && config.publicKey);
  } catch (error) {
    return false;
  }
}

/**
 * Check if system should use Payscribe (feature flag)
 */
export async function shouldUsePayscribe(): Promise<boolean> {
  try {
    const configDoc = await admin
      .firestore()
      .collection('admin_settings')
      .doc('main') // Changed from 'default' to 'main' to match Flutter app
      .get();

    if (!configDoc.exists) {
      return false;
    }

    const data = configDoc.data();
    return data?.use_payscribe === true;
  } catch (error) {
    console.error('Error checking Payscribe feature flag:', error);
    return false;
  }
}
