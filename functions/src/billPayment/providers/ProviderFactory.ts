/**
 * Provider Factory
 * 
 * Factory pattern to create bill payment provider instances
 * Reads admin's selected provider from Firestore and initializes it
 * 
 * Architecture: Singleton pattern for provider instances
 */

import * as admin from 'firebase-admin';
import { IBillPaymentProvider, ApiCredentials } from './IBillPaymentProvider';
import { VTPassProvider } from './VTPassProvider';
import { ClubkonnectProvider } from './ClubkonnectProvider';
import { VTUNgProvider } from './VTUNgProvider';

/**
 * API Configuration from Firestore
 */
interface ApiConfig {
  provider: 'vtpass' | 'clubkonnect' | 'vtung';
  isActive: boolean;
  isEnabled: boolean;
  environment: 'sandbox' | 'production';
  apiKey: string;
  secretKey?: string;
  publicKey?: string;
  sandboxBaseUrl: string;
  productionBaseUrl: string;
}

/**
 * Provider Factory Class
 * Creates and manages provider instances
 */
export class ProviderFactory {
  private static providerCache: Map<string, IBillPaymentProvider> = new Map();
  private static activeProviderType: string | null = null;

  /**
   * Get the active bill payment provider
   * Fetches configuration from Firestore and creates provider instance
   */
  static async getActiveProvider(): Promise<IBillPaymentProvider> {
    try {
      console.log('🏭 ProviderFactory: Fetching active provider configuration...');

      // Fetch active API config from Firestore
      const config = await this.getActiveApiConfig();

      if (!config) {
        throw new Error(
          'No active payment provider configured. Please configure a provider in Admin Dashboard → API Settings'
        );
      }

      console.log(`✅ Active provider: ${config.provider.toUpperCase()} (${config.environment})`);

      // Check if we have this provider cached and config hasn't changed
      const cacheKey = `${config.provider}-${config.environment}`;
      if (
        this.activeProviderType === cacheKey &&
        this.providerCache.has(cacheKey)
      ) {
        console.log('♻️ Returning cached provider instance');
        return this.providerCache.get(cacheKey)!;
      }

      // Create new provider instance
      const provider = this.createProvider(config);

      // Initialize with credentials
      const credentials: ApiCredentials = {
        apiKey: config.apiKey,
        secretKey: config.secretKey,
        publicKey: config.publicKey,
        baseUrl:
          config.environment === 'production'
            ? config.productionBaseUrl
            : config.sandboxBaseUrl,
      };

      provider.initialize(credentials);

      // Cache the provider
      this.providerCache.set(cacheKey, provider);
      this.activeProviderType = cacheKey;

      console.log(`✅ Provider initialized: ${provider.providerName}`);

      return provider;
    } catch (error: any) {
      console.error('❌ ProviderFactory: Error getting active provider:', error);
      throw new Error(`Failed to initialize payment provider: ${error.message}`);
    }
  }

  /**
   * Create provider instance based on type
   */
  private static createProvider(config: ApiConfig): IBillPaymentProvider {
    switch (config.provider) {
      case 'vtpass':
        return new VTPassProvider();

      case 'clubkonnect':
        return new ClubkonnectProvider();

      case 'vtung':
        return new VTUNgProvider();

      default:
        throw new Error(`Unsupported provider type: ${config.provider}`);
    }
  }

  /**
   * Fetch active API configuration from Firestore
   */
  private static async getActiveApiConfig(): Promise<ApiConfig | null> {
    try {
      const db = admin.firestore();

      // Query for active and enabled provider
      const snapshot = await db
        .collection('payment_api_config')
        .where('is_active', '==', true)
        .where('is_enabled', '==', true)
        .limit(1)
        .get();

      if (snapshot.empty) {
        console.error('❌ No active payment API configured in Firestore');
        return null;
      }

      const doc = snapshot.docs[0];
      const data = doc.data();

      // Validate required fields
      if (!data.provider || !data.api_key) {
        console.error('❌ Invalid API configuration: missing required fields');
        return null;
      }

      return {
        provider: data.provider,
        isActive: data.is_active,
        isEnabled: data.is_enabled,
        environment: data.environment || 'sandbox',
        apiKey: data.api_key,
        secretKey: data.secret_key,
        publicKey: data.public_key,
        sandboxBaseUrl: data.sandbox_base_url,
        productionBaseUrl: data.production_base_url,
      };
    } catch (error: any) {
      console.error('❌ Error fetching API config from Firestore:', error);
      throw error;
    }
  }

  /**
   * Get specific provider by type (for testing or manual override)
   */
  static async getProviderByType(
    providerType: 'vtpass' | 'clubkonnect' | 'vtung'
  ): Promise<IBillPaymentProvider> {
    try {
      const db = admin.firestore();

      const doc = await db
        .collection('payment_api_config')
        .doc(providerType)
        .get();

      if (!doc.exists) {
        throw new Error(`Provider configuration not found: ${providerType}`);
      }

      const data = doc.data()!;

      if (!data.is_enabled) {
        throw new Error(`Provider is disabled: ${providerType}`);
      }

      const config: ApiConfig = {
        provider: data.provider,
        isActive: data.is_active,
        isEnabled: data.is_enabled,
        environment: data.environment || 'sandbox',
        apiKey: data.api_key,
        secretKey: data.secret_key,
        publicKey: data.public_key,
        sandboxBaseUrl: data.sandbox_base_url,
        productionBaseUrl: data.production_base_url,
      };

      const provider = this.createProvider(config);

      const credentials: ApiCredentials = {
        apiKey: config.apiKey,
        secretKey: config.secretKey,
        publicKey: config.publicKey,
        baseUrl:
          config.environment === 'production'
            ? config.productionBaseUrl
            : config.sandboxBaseUrl,
      };

      provider.initialize(credentials);

      return provider;
    } catch (error: any) {
      console.error(`❌ Error getting provider ${providerType}:`, error);
      throw error;
    }
  }

  /**
   * Clear provider cache (useful for testing or when config changes)
   */
  static clearCache(): void {
    console.log('🗑️ ProviderFactory: Clearing provider cache');
    this.providerCache.clear();
    this.activeProviderType = null;
  }

  /**
   * Get current active provider type (for logging/debugging)
   */
  static getActiveProviderType(): string | null {
    return this.activeProviderType;
  }

  /**
   * Check if a provider is configured and enabled
   */
  static async isProviderConfigured(
    providerType: 'vtpass' | 'clubkonnect' | 'vtung'
  ): Promise<boolean> {
    try {
      const db = admin.firestore();

      const doc = await db
        .collection('payment_api_config')
        .doc(providerType)
        .get();

      if (!doc.exists) {
        return false;
      }

      const data = doc.data()!;
      return data.is_enabled === true && !!data.api_key;
    } catch (error) {
      console.error(`❌ Error checking provider ${providerType}:`, error);
      return false;
    }
  }
}
