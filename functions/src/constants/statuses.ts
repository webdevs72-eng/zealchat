/**
 * Canonical Transaction Status Constants
 * 
 * USE THESE EXACT VALUES EVERYWHERE
 */

export enum TransactionStatus {
  INITIATED = 'initiated',    // User submitted, pre-API call
  PENDING = 'pending',        // API called, awaiting confirmation
  SUCCESS = 'success',        // Confirmed successful
  FAILED = 'failed',          // Confirmed failed
}

export const TRANSACTION_STATUS_DISPLAY_NAMES: Record<TransactionStatus, string> = {
  [TransactionStatus.INITIATED]: 'Initiating...',
  [TransactionStatus.PENDING]: 'Pending Confirmation',
  [TransactionStatus.SUCCESS]: 'Successful',
  [TransactionStatus.FAILED]: 'Failed',
};

/**
 * Response Rule Outcomes
 */
export enum RuleOutcome {
  SUCCESS = 'success',
  FAILED = 'failed',
  PENDING = 'pending',
}

/**
 * Environment Types
 */
export enum Environment {
  SANDBOX = 'sandbox',
  LIVE = 'live',
}

export const ENVIRONMENT_DISPLAY_NAMES: Record<Environment, string> = {
  [Environment.SANDBOX]: 'Sandbox (Test)',
  [Environment.LIVE]: 'Live (Production)',
};

/**
 * Validation helpers
 */
export function isValidTransactionStatus(value: string): value is TransactionStatus {
  return Object.values(TransactionStatus).includes(value as TransactionStatus);
}

export function isValidEnvironment(value: string): value is Environment {
  return Object.values(Environment).includes(value as Environment);
}

/**
 * Map legacy status to new status
 */
export function migrateLegacyStatus(legacy: string): TransactionStatus | null {
  const mapping: Record<string, TransactionStatus> = {
    'processing': TransactionStatus.PENDING,
    'completed': TransactionStatus.SUCCESS,
    'successful': TransactionStatus.SUCCESS,
    'failed': TransactionStatus.FAILED,
    'pending': TransactionStatus.PENDING,
    'initiated': TransactionStatus.INITIATED,
  };
  
  return mapping[legacy.toLowerCase()] || null;
}
