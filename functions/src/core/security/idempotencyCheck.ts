/**
 * Idempotency Check Module
 * 
 * Prevents duplicate transaction submissions using idempotency keys
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';

export interface IdempotencyCheckResult {
  isDuplicate: boolean;
  existingTransactionId: string | null;
  error: string | null;
}

/**
 * Check if idempotency key was already used
 * 
 * @param userId - User ID
 * @param idempotencyKey - Unique key from client
 * @returns Check result
 */
export async function checkIdempotency(
  userId: string,
  idempotencyKey: string
): Promise<IdempotencyCheckResult> {
  try {
    // Query for existing transaction with this idempotency key
    const existingTransactions = await admin
      .firestore()
      .collection(COLLECTIONS.BILL_TRANSACTIONS)
      .where('userId', '==', userId)
      .where('idempotencyKey', '==', idempotencyKey)
      .limit(1)
      .get();
    
    if (!existingTransactions.empty) {
      const existingDoc = existingTransactions.docs[0];
      const existingData = existingDoc.data();
      
      return {
        isDuplicate: true,
        existingTransactionId: existingData.transactionId,
        error: 'Duplicate request detected. Use the existing transaction.',
      };
    }
    
    return {
      isDuplicate: false,
      existingTransactionId: null,
      error: null,
    };
  } catch (error) {
    console.error('Idempotency check error:', error);
    return {
      isDuplicate: false,
      existingTransactionId: null,
      error: 'Failed to check for duplicate request',
    };
  }
}

/**
 * Generate a unique idempotency key (client-side helper reference)
 * 
 * Example implementation for Flutter:
 * ```dart
 * String generateIdempotencyKey() {
 *   final timestamp = DateTime.now().millisecondsSinceEpoch;
 *   final random = Random().nextInt(999999).toString().padLeft(6, '0');
 *   return 'TXN_${timestamp}_${random}';
 * }
 * ```
 * 
 * Example implementation for TypeScript:
 * ```typescript
 * function generateIdempotencyKey(): string {
 *   const timestamp = Date.now();
 *   const random = Math.floor(Math.random() * 999999).toString().padStart(6, '0');
 *   return `TXN_${timestamp}_${random}`;
 * }
 * ```
 */

/**
 * Validate idempotency key format
 * 
 * @param key - Idempotency key to validate
 * @returns true if valid format
 */
export function validateIdempotencyKeyFormat(key: string): boolean {
  // Key should be non-empty and reasonable length
  if (!key || key.length < 10 || key.length > 100) {
    return false;
  }
  
  // Should contain only alphanumeric, underscore, hyphen
  if (!/^[a-zA-Z0-9_-]+$/.test(key)) {
    return false;
  }
  
  return true;
}

/**
 * Check idempotency and validate format
 * 
 * @param userId - User ID
 * @param idempotencyKey - Key to check
 * @returns Combined validation result
 */
export async function validateAndCheckIdempotency(
  userId: string,
  idempotencyKey: string
): Promise<IdempotencyCheckResult> {
  // First validate format
  if (!validateIdempotencyKeyFormat(idempotencyKey)) {
    return {
      isDuplicate: false,
      existingTransactionId: null,
      error: 'Invalid idempotency key format',
    };
  }
  
  // Then check for duplicates
  return checkIdempotency(userId, idempotencyKey);
}

/**
 * Clean up old idempotency records (run as scheduled job)
 * 
 * Removes idempotency keys older than 24 hours to prevent unbounded growth
 * 
 * @param olderThanHours - Delete records older than this (default 24)
 * @returns Number of records processed
 */
export async function cleanupOldIdempotencyRecords(olderThanHours: number = 24): Promise<number> {
  const cutoffTime = admin.firestore.Timestamp.fromMillis(
    Date.now() - (olderThanHours * 60 * 60 * 1000)
  );
  
  try {
    // Note: This is a reference implementation
    // In production, use a scheduled Cloud Function with batched deletes
    
    const oldTransactions = await admin
      .firestore()
      .collection(COLLECTIONS.BILL_TRANSACTIONS)
      .where('createdAt', '<', cutoffTime)
      .limit(500)
      .get();
    
    console.log(`Found ${oldTransactions.size} old idempotency records to clean`);
    
    // In production, you'd batch delete or just rely on TTL if available
    // For now, we just log the count
    
    return oldTransactions.size;
  } catch (error) {
    console.error('Cleanup old idempotency records error:', error);
    return 0;
  }
}
