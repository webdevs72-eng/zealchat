/**
 * Wallet Service Module
 * 
 * Handles wallet balance operations (debit, credit, check balance)
 */

import * as admin from 'firebase-admin';
import { COLLECTIONS } from '../../constants/collections';
import { logWalletTransaction } from './walletLedger';

export interface WalletBalance {
  userId: string;
  balance: number;
  frozen: boolean;
  currency: string;
  lastUpdated: admin.firestore.Timestamp;
}

export interface WalletOperationResult {
  success: boolean;
  newBalance: number | null;
  error: string | null;
  ledgerId?: string;
}

/**
 * Get user's wallet balance
 * 
 * @param userId - User ID
 * @returns Current balance or null if not found
 */
export async function getWalletBalance(userId: string): Promise<number | null> {
  try {
    const walletDoc = await admin
      .firestore()
      .collection(COLLECTIONS.WALLETS)
      .doc(userId)
      .get();
    
    if (!walletDoc.exists) {
      return null;
    }
    
    const walletData = walletDoc.data()!;
    return walletData.balance || 0;
  } catch (error) {
    console.error('Get wallet balance error:', error);
    return null;
  }
}

/**
 * Check if user has sufficient balance
 * 
 * @param userId - User ID
 * @param amount - Amount to check
 * @returns true if sufficient
 */
export async function hasSufficientBalance(userId: string, amount: number): Promise<boolean> {
  const balance = await getWalletBalance(userId);
  
  if (balance === null) {
    return false;
  }
  
  return balance >= amount;
}

/**
 * Debit (subtract) amount from wallet
 * 
 * Uses Firestore transaction for atomic operation
 * 
 * @param userId - User ID
 * @param amount - Amount to debit
 * @param transactionId - Associated transaction ID
 * @param description - Ledger description
 * @returns Operation result
 */
export async function debitWallet(
  userId: string,
  amount: number,
  transactionId: string,
  description: string
): Promise<WalletOperationResult> {
  const db = admin.firestore();
  const walletRef = db.collection(COLLECTIONS.WALLETS).doc(userId);
  
  try {
    const result = await db.runTransaction(async (transaction) => {
      const walletDoc = await transaction.get(walletRef);
      
      if (!walletDoc.exists) {
        throw new Error('Wallet not found');
      }
      
      const walletData = walletDoc.data()!;
      const currentBalance = walletData.balance || 0;
      
      // Check frozen status
      if (walletData.frozen === true) {
        throw new Error('Wallet is frozen');
      }
      
      // Check sufficient balance
      if (currentBalance < amount) {
        throw new Error(`Insufficient balance. Available: ₦${currentBalance.toFixed(2)}, Required: ₦${amount.toFixed(2)}`);
      }
      
      const newBalance = currentBalance - amount;
      
      // Update wallet balance
      transaction.update(walletRef, {
        balance: newBalance,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      return newBalance;
    });
    
    // Log to ledger (outside transaction for performance)
    const ledgerId = await logWalletTransaction({
      userId,
      transactionId,
      action: 'debit',
      amount: -amount, // Negative for debit
      balanceBefore: (await getWalletBalance(userId))! + amount,
      balanceAfter: result,
      description,
    });
    
    return {
      success: true,
      newBalance: result,
      error: null,
      ledgerId,
    };
  } catch (error: any) {
    console.error('Debit wallet error:', error);
    return {
      success: false,
      newBalance: null,
      error: error.message || 'Failed to debit wallet',
    };
  }
}

/**
 * Credit (add) amount to wallet
 * 
 * Uses Firestore transaction for atomic operation
 * 
 * @param userId - User ID
 * @param amount - Amount to credit
 * @param transactionId - Associated transaction ID
 * @param description - Ledger description
 * @returns Operation result
 */
export async function creditWallet(
  userId: string,
  amount: number,
  transactionId: string,
  description: string
): Promise<WalletOperationResult> {
  const db = admin.firestore();
  const walletRef = db.collection(COLLECTIONS.WALLETS).doc(userId);
  
  try {
    const result = await db.runTransaction(async (transaction) => {
      const walletDoc = await transaction.get(walletRef);
      
      if (!walletDoc.exists) {
        // Auto-create wallet if it doesn't exist
        const initialBalance = amount;
        transaction.set(walletRef, {
          userId,
          balance: initialBalance,
          frozen: false,
          currency: 'NGN',
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
        });
        return initialBalance;
      }
      
      const walletData = walletDoc.data()!;
      const currentBalance = walletData.balance || 0;
      const newBalance = currentBalance + amount;
      
      // Update wallet balance
      transaction.update(walletRef, {
        balance: newBalance,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      return newBalance;
    });
    
    // Log to ledger (outside transaction for performance)
    const ledgerId = await logWalletTransaction({
      userId,
      transactionId,
      action: 'credit',
      amount: amount, // Positive for credit
      balanceBefore: result - amount,
      balanceAfter: result,
      description,
    });
    
    return {
      success: true,
      newBalance: result,
      error: null,
      ledgerId,
    };
  } catch (error: any) {
    console.error('Credit wallet error:', error);
    return {
      success: false,
      newBalance: null,
      error: error.message || 'Failed to credit wallet',
    };
  }
}

/**
 * Refund a transaction (credit wallet)
 * 
 * Special case of credit with refund-specific logging
 * 
 * @param userId - User ID
 * @param amount - Amount to refund
 * @param originalTransactionId - Original failed transaction ID
 * @returns Operation result
 */
export async function refundWallet(
  userId: string,
  amount: number,
  originalTransactionId: string
): Promise<WalletOperationResult> {
  return creditWallet(
    userId,
    amount,
    `REFUND_${originalTransactionId}`,
    `Refund for failed transaction ${originalTransactionId}`
  );
}

/**
 * Transfer between wallets (atomic)
 * 
 * @param fromUserId - Source user ID
 * @param toUserId - Destination user ID
 * @param amount - Amount to transfer
 * @param transactionId - Associated transaction ID
 * @param description - Transfer description
 * @returns Operation result
 */
export async function transferBetweenWallets(
  fromUserId: string,
  toUserId: string,
  amount: number,
  transactionId: string,
  description: string
): Promise<WalletOperationResult> {
  const db = admin.firestore();
  
  try {
    await db.runTransaction(async (transaction) => {
      const fromWalletRef = db.collection(COLLECTIONS.WALLETS).doc(fromUserId);
      const toWalletRef = db.collection(COLLECTIONS.WALLETS).doc(toUserId);
      
      const fromDoc = await transaction.get(fromWalletRef);
      const toDoc = await transaction.get(toWalletRef);
      
      if (!fromDoc.exists) {
        throw new Error('Source wallet not found');
      }
      
      if (!toDoc.exists) {
        throw new Error('Destination wallet not found');
      }
      
      const fromData = fromDoc.data()!;
      const toData = toDoc.data()!;
      
      if (fromData.frozen === true) {
        throw new Error('Source wallet is frozen');
      }
      
      if (fromData.balance < amount) {
        throw new Error('Insufficient balance');
      }
      
      // Debit from source
      transaction.update(fromWalletRef, {
        balance: fromData.balance - amount,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      });
      
      // Credit to destination
      transaction.update(toWalletRef, {
        balance: toData.balance + amount,
        lastUpdated: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
    
    // Log both sides
    await Promise.all([
      logWalletTransaction({
        userId: fromUserId,
        transactionId,
        action: 'transfer_out',
        amount: -amount,
        balanceBefore: (await getWalletBalance(fromUserId))! + amount,
        balanceAfter: (await getWalletBalance(fromUserId))!,
        description: `${description} (to ${toUserId})`,
      }),
      logWalletTransaction({
        userId: toUserId,
        transactionId,
        action: 'transfer_in',
        amount: amount,
        balanceBefore: (await getWalletBalance(toUserId))! - amount,
        balanceAfter: (await getWalletBalance(toUserId))!,
        description: `${description} (from ${fromUserId})`,
      }),
    ]);
    
    return {
      success: true,
      newBalance: await getWalletBalance(fromUserId),
      error: null,
    };
  } catch (error: any) {
    console.error('Transfer between wallets error:', error);
    return {
      success: false,
      newBalance: null,
      error: error.message || 'Transfer failed',
    };
  }
}
