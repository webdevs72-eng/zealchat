/**
 * ZealPoints Ledger Module
 * 
 * Maintains immutable audit trail of all ZealPoints operations
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';

export type ZealPointsAction = 
  | 'earn' 
  | 'redeem' 
  | 'refund'
  | 'admin_adjustment'
  | 'expiry';

export interface ZealPointsLedgerEntry {
  userId: string;
  transactionId: string;
  action: ZealPointsAction;
  points: number;              // Positive for earn, negative for redeem
  balanceBefore: number;
  balanceAfter: number;
  description: string;
  metadata?: Record<string, any>;
  createdAt?: admin.firestore.Timestamp;
}

/**
 * Log a ZealPoints transaction to the ledger
 * 
 * @param entry - Ledger entry details
 * @returns Ledger document ID
 */
export async function logZealPointsTransaction(entry: ZealPointsLedgerEntry): Promise<string> {
  try {
    const ledgerEntry = {
      ...entry,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    
    const docRef = await admin
      .firestore()
      .collection(COLLECTIONS.ZEALPOINTS_LEDGER)
      .add(ledgerEntry);
    
    console.log(`ZealPoints ledger logged: ${docRef.id}`, {
      userId: entry.userId,
      action: entry.action,
      points: entry.points,
    });
    
    return docRef.id;
  } catch (error) {
    console.error('Log ZealPoints transaction error:', error);
    // Don't throw - ledger failure shouldn't block transaction
    return '';
  }
}

/**
 * Get ZealPoints transaction history
 * 
 * @param userId - User ID
 * @param limit - Number of records to fetch
 * @returns List of ledger entries
 */
export async function getZealPointsHistory(
  userId: string,
  limit: number = 50
): Promise<ZealPointsLedgerEntry[]> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.ZEALPOINTS_LEDGER)
      .where('userId', '==', userId)
      .orderBy('createdAt', 'desc')
      .limit(limit)
      .get();
    
    return snapshot.docs.map(doc => doc.data() as ZealPointsLedgerEntry);
  } catch (error) {
    console.error('Get ZealPoints history error:', error);
    return [];
  }
}

/**
 * Get ledger entries for a specific transaction
 * 
 * @param transactionId - Transaction ID
 * @returns List of ledger entries
 */
export async function getLedgerByTransactionId(transactionId: string): Promise<ZealPointsLedgerEntry[]> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.ZEALPOINTS_LEDGER)
      .where('transactionId', '==', transactionId)
      .orderBy('createdAt', 'asc')
      .get();
    
    return snapshot.docs.map(doc => doc.data() as ZealPointsLedgerEntry);
  } catch (error) {
    console.error('Get ledger by transaction ID error:', error);
    return [];
  }
}

/**
 * Calculate total points earned by user (all time)
 * 
 * @param userId - User ID
 * @returns Total points earned
 */
export async function getTotalPointsEarned(userId: string): Promise<number> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.ZEALPOINTS_LEDGER)
      .where('userId', '==', userId)
      .where('action', 'in', ['earn', 'refund'])
      .get();
    
    let total = 0;
    
    snapshot.docs.forEach(doc => {
      const entry = doc.data() as ZealPointsLedgerEntry;
      total += entry.points;
    });
    
    return total;
  } catch (error) {
    console.error('Get total points earned error:', error);
    return 0;
  }
}

/**
 * Calculate total points redeemed by user (all time)
 * 
 * @param userId - User ID
 * @returns Total points redeemed (positive number)
 */
export async function getTotalPointsRedeemed(userId: string): Promise<number> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.ZEALPOINTS_LEDGER)
      .where('userId', '==', userId)
      .where('action', '==', 'redeem')
      .get();
    
    let total = 0;
    
    snapshot.docs.forEach(doc => {
      const entry = doc.data() as ZealPointsLedgerEntry;
      total += Math.abs(entry.points); // Convert negative to positive
    });
    
    return total;
  } catch (error) {
    console.error('Get total points redeemed error:', error);
    return 0;
  }
}
