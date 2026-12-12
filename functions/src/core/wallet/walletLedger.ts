/**
 * Wallet Ledger Module
 * 
 * Maintains immutable audit trail of all wallet operations
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';

export type WalletAction = 
  | 'credit' 
  | 'debit' 
  | 'transfer_in' 
  | 'transfer_out'
  | 'refund'
  | 'fee'
  | 'reversal';

export interface WalletLedgerEntry {
  userId: string;
  transactionId: string;
  action: WalletAction;
  amount: number;              // Positive for credit, negative for debit
  balanceBefore: number;
  balanceAfter: number;
  description: string;
  metadata?: Record<string, any>;
  createdAt?: admin.firestore.Timestamp;
}

/**
 * Log a wallet transaction to the ledger
 * 
 * This creates an immutable audit trail
 * 
 * @param entry - Ledger entry details
 * @returns Ledger document ID
 */
export async function logWalletTransaction(entry: WalletLedgerEntry): Promise<string> {
  try {
    const ledgerEntry = {
      ...entry,
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    };
    
    const docRef = await admin
      .firestore()
      .collection(COLLECTIONS.WALLET_LEDGER)
      .add(ledgerEntry);
    
    console.log(`Wallet ledger logged: ${docRef.id}`, {
      userId: entry.userId,
      action: entry.action,
      amount: entry.amount,
    });
    
    return docRef.id;
  } catch (error) {
    console.error('Log wallet transaction error:', error);
    // Don't throw - ledger failure shouldn't block transaction
    return '';
  }
}

/**
 * Get wallet transaction history
 * 
 * @param userId - User ID
 * @param limit - Number of records to fetch
 * @returns List of ledger entries
 */
export async function getWalletHistory(
  userId: string,
  limit: number = 50
): Promise<WalletLedgerEntry[]> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.WALLET_LEDGER)
      .where('userId', '==', userId)
      .orderBy('createdAt', 'desc')
      .limit(limit)
      .get();
    
    return snapshot.docs.map(doc => doc.data() as WalletLedgerEntry);
  } catch (error) {
    console.error('Get wallet history error:', error);
    return [];
  }
}

/**
 * Get ledger entries for a specific transaction
 * 
 * @param transactionId - Transaction ID
 * @returns List of ledger entries
 */
export async function getLedgerByTransactionId(transactionId: string): Promise<WalletLedgerEntry[]> {
  try {
    const snapshot = await admin
      .firestore()
      .collection(COLLECTIONS.WALLET_LEDGER)
      .where('transactionId', '==', transactionId)
      .orderBy('createdAt', 'asc')
      .get();
    
    return snapshot.docs.map(doc => doc.data() as WalletLedgerEntry);
  } catch (error) {
    console.error('Get ledger by transaction ID error:', error);
    return [];
  }
}

/**
 * Verify wallet balance against ledger
 * 
 * Recalculates balance from ledger entries to detect discrepancies
 * 
 * @param userId - User ID
 * @returns Verification result
 */
export async function verifyWalletBalance(userId: string): Promise<{
  match: boolean;
  currentBalance: number;
  calculatedBalance: number;
  discrepancy: number;
}> {
  try {
    // Get current balance from wallet
    const walletDoc = await admin
      .firestore()
      .collection(COLLECTIONS.WALLETS)
      .doc(userId)
      .get();
    
    const currentBalance = walletDoc.exists ? (walletDoc.data()!.balance || 0) : 0;
    
    // Get all ledger entries
    const ledgerSnapshot = await admin
      .firestore()
      .collection(COLLECTIONS.WALLET_LEDGER)
      .where('userId', '==', userId)
      .orderBy('createdAt', 'asc')
      .get();
    
    // Calculate balance from ledger
    let calculatedBalance = 0;
    
    for (const doc of ledgerSnapshot.docs) {
      const entry = doc.data() as WalletLedgerEntry;
      calculatedBalance += entry.amount;
    }
    
    const discrepancy = currentBalance - calculatedBalance;
    const match = Math.abs(discrepancy) < 0.01; // Allow 1 kobo tolerance for floating point
    
    if (!match) {
      console.warn(`Wallet balance mismatch for user ${userId}:`, {
        currentBalance,
        calculatedBalance,
        discrepancy,
      });
    }
    
    return {
      match,
      currentBalance,
      calculatedBalance,
      discrepancy,
    };
  } catch (error) {
    console.error('Verify wallet balance error:', error);
    return {
      match: false,
      currentBalance: 0,
      calculatedBalance: 0,
      discrepancy: 0,
    };
  }
}
