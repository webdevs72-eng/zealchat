/**
 * Canonical Firestore Collection Names
 * 
 * NEVER use string literals for collection names
 * ALWAYS import from this file
 * 
 * This ensures consistent naming across the entire codebase
 */

export const COLLECTIONS = {
  // Bill Payment Collections (NEW)
  BILL_TRANSACTIONS: 'billTransactions',
  PROVIDER_CONFIGS: 'providerConfigs',
  BILL_ROUTING_RULES: 'billRoutingRules',
  RESPONSE_RULES: 'responseRules',
  RESPONSE_REVIEW_QUEUE: 'responseReviewQueue',
  
  // Wallet Collections (EXISTING - keep compatibility)
  WALLETS: 'wallet_balances',
  WALLET_LEDGER: 'walletLedger',
  WALLET_TRANSACTIONS: 'wallet_transactions',
  
  // ZealPoints Collections (EXISTING)
  ZEALPOINTS_BALANCES: 'zealpoint_balances',
  ZEALPOINTS_LEDGER: 'zealPointsLedger',
  ZEALPOINTS_TRANSACTIONS: 'zealpoint_transactions',
  ZEALPOINTS_SETTINGS: 'admin_settings',  // Document: zealpoint_settings
  
  // User & Auth Collections
  USERS: 'users',
  PROFILES: 'profiles',
  
  // Beneficiaries
  BENEFICIARIES: 'beneficiaries',
  SAVED_BENEFICIARIES: 'saved_beneficiaries',
  
  // Admin Collections
  ADMIN_SETTINGS: 'admin_settings',
  UNSUPPORTED_RESPONSES: 'unsupported_api_responses',
  API_LOGS: 'api_logs',
  
  // Legacy Collections (for migration period)
  LEGACY_BILL_TRANSACTIONS: 'bill_payment_transactions',
} as const;

/**
 * Document paths for admin settings
 */
export const ADMIN_SETTINGS_DOCS = {
  BILL_PAYMENT: 'bill_payment_settings',
  ZEALPOINTS: 'zealpoint_settings',
  PROFIT_CONFIG: 'profit_settings',
  VTU_NG: 'vtu_ng',
  PAYSCRIBE: 'payscribe',
  STROWALLET: 'strowallet_config',
} as const;

/**
 * Type-safe collection reference helper
 */
export type CollectionName = typeof COLLECTIONS[keyof typeof COLLECTIONS];
