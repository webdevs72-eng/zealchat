/**
 * Canonical Provider ID Constants
 * 
 * USE THESE EXACT VALUES EVERYWHERE
 */

export enum ProviderId {
  PAYSCRIBE = 'payscribe',
  VTUNG = 'vtung',
  // Future providers can be added here
}

export const PROVIDER_DISPLAY_NAMES: Record<ProviderId, string> = {
  [ProviderId.PAYSCRIBE]: 'Payscribe',
  [ProviderId.VTUNG]: 'VTU.ng',
};

/**
 * Provider feature flags
 */
export interface ProviderFeatures {
  supportsValidation: boolean;
  supportsRequery: boolean;
  requiresToken: boolean;  // JWT token vs API key
}

export const PROVIDER_FEATURES: Record<ProviderId, ProviderFeatures> = {
  [ProviderId.PAYSCRIBE]: {
    supportsValidation: true,
    supportsRequery: true,
    requiresToken: false,  // Uses API key
  },
  [ProviderId.VTUNG]: {
    supportsValidation: true,
    supportsRequery: true,
    requiresToken: true,   // Uses JWT token
  },
};

/**
 * Validation helper
 */
export function isValidProviderId(value: string): value is ProviderId {
  return Object.values(ProviderId).includes(value as ProviderId);
}
