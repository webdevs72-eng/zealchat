/**
 * Provider Integration Type Definitions
 * 
 * Defines the contract between orchestrator and provider modules
 */

import { Timestamp } from 'firebase-admin/firestore';
import { BillType } from '../constants/billTypes';
import { Environment } from '../constants/statuses';
import { ProviderId } from '../constants/providers';

/**
 * Provider Action Types
 */
export type ProviderAction = 'validate' | 'purchase' | 'requery';

/**
 * Normalized request sent to provider Cloud Functions
 * 
 * This is the standard contract all provider functions must accept
 */
export interface ProviderBillRequest {
  transactionId: string;
  billType: BillType;
  environment: Environment;
  action: ProviderAction;
  
  // Common fields
  recipient: string;             // Phone, meter, smartcard, etc.
  amount: number;
  variationCode?: string | null;
  
  // Bill-specific fields (use metadata for extras)
  metadata: Record<string, any>;
}

/**
 * Response status (before rule evaluation)
 */
export type ProviderResponseStatus = 'success' | 'failed' | 'pending' | 'unknown';

/**
 * Normalized response from provider Cloud Functions
 * 
 * This is the standard contract all provider functions must return
 */
export interface ProviderBillResponse {
  success: boolean;
  status: ProviderResponseStatus;
  
  // Provider data
  providerReference: string | null;
  providerMessage: string | null;
  
  // Complete raw response for rule matching
  rawResponse: Record<string, any> | string | null;
  
  // Extracted fields (for quick access without parsing)
  extractedFields: {
    statusCode?: string | number;
    message?: string;
    transactionId?: string;
    token?: string;              // Electricity token
    customerName?: string;       // Validation result
    [key: string]: any;
  };
  
  // HTTP metadata
  httpStatus: number;
  responseTime: number;          // milliseconds
  
  // Error details
  error?: string;
}

/**
 * Provider configuration stored in Firestore
 */
export interface ProviderConfig {
  providerId: ProviderId;
  displayName: string;
  supportedBillTypes: BillType[];
  activeEnvironment: Environment;
  enabled: boolean;
  
  // Environment-specific settings
  sandbox: ProviderEnvironmentConfig;
  live: ProviderEnvironmentConfig;
  
  // Metadata
  createdAt: Timestamp;
  updatedAt: Timestamp;
  lastUsedAt?: Timestamp;
}

export interface ProviderEnvironmentConfig {
  baseUrl: string;
  credentialsPath: string;       // Firebase Secret Manager path
}

/**
 * Bill routing rule: billType → providerId
 */
export interface BillRoutingRule {
  billType: BillType;
  primaryProviderId: ProviderId;
  fallbackProviderId: ProviderId | null;
  enabled: boolean;
  
  createdAt: Timestamp;
  updatedAt: Timestamp;
}

/**
 * Result from provider routing
 */
export interface ProviderRoutingResult {
  providerId: ProviderId;
  environment: Environment;
  response: ProviderBillResponse;
}
