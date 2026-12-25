/**
 * Wallet Helper Functions
 * 
 * Helper functions for wallet operations:
 * - Get balance
 * - Check sufficient funds
 * - Debit wallet
 * - Credit wallet (refunds)
 * - Record wallet transactions
 */

import * as admin from 'firebase-admin';

/**
 * Get user's wallet balance
 */
export async function getWalletBalance(userId: string): Promise<number> {
  const db = admin.firestore();

  const walletDoc = await db.collection('wallet_balances').doc(userId).get();

  if (!walletDoc.exists) {
    // Initialize wallet if it doesn't exist
    await db.collection('wallet_balances').doc(userId).set({
      balance: 0,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    return 0;
  }

  return walletDoc.data()?.balance || 0;
}

/**
 * Check if user has sufficient funds
 */
export async function hasSufficientBalance(
  userId: string,
  amount: number
): Promise<boolean> {
  const balance = await getWalletBalance(userId);
  return balance >= amount;
}

/**
 * Debit user's wallet
 */
export async function debitWallet(
  userId: string,
  amount: number,
  transactionId: string,
  description: string
): Promise<{ success: boolean; newBalance: number }> {
  const db = admin.firestore();

  try {
    const result = await db.runTransaction(async (transaction) => {
      const walletRef = db.collection('wallet_balances').doc(userId);
      const walletDoc = await transaction.get(walletRef);

      if (!walletDoc.exists) {
        throw new Error('Wallet not found');
      }

      const currentBalance = walletDoc.data()?.balance || 0;

      if (currentBalance < amount) {
        throw new Error('Insufficient balance');
      }

      const newBalance = currentBalance - amount;

      // Update wallet balance
      transaction.update(walletRef, {
        balance: newBalance,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      // Record wallet transaction
      const walletTxnRef = db.collection('wallet_transactions').doc();
      transaction.set(walletTxnRef, {
        user_id: userId,
        type: 'debit',
        amount: amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference: transactionId,
        description: description,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      return newBalance;
    });

    console.log(`💸 Wallet debited: User ${userId}, Amount: ₦${amount}`);

    return {
      success: true,
      newBalance: result,
    };
  } catch (error: any) {
    console.error('❌ Error debiting wallet:', error);
    throw new Error(error.message || 'Failed to debit wallet');
  }
}

/**
 * Credit user's wallet (refunds)
 */
export async function creditWallet(
  userId: string,
  amount: number,
  transactionId: string,
  description: string
): Promise<{ success: boolean; newBalance: number }> {
  const db = admin.firestore();

  try {
    const result = await db.runTransaction(async (transaction) => {
      const walletRef = db.collection('wallet_balances').doc(userId);
      const walletDoc = await transaction.get(walletRef);

      let currentBalance = 0;

      if (walletDoc.exists) {
        currentBalance = walletDoc.data()?.balance || 0;
      }

      const newBalance = currentBalance + amount;

      // Update or create wallet balance
      if (walletDoc.exists) {
        transaction.update(walletRef, {
          balance: newBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      } else {
        transaction.set(walletRef, {
          balance: newBalance,
          created_at: admin.firestore.FieldValue.serverTimestamp(),
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        });
      }

      // Record wallet transaction
      const walletTxnRef = db.collection('wallet_transactions').doc();
      transaction.set(walletTxnRef, {
        user_id: userId,
        type: 'credit',
        amount: amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference: transactionId,
        description: description,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      return newBalance;
    });

    console.log(`💰 Wallet credited: User ${userId}, Amount: ₦${amount}`);

    return {
      success: true,
      newBalance: result,
    };
  } catch (error: any) {
    console.error('❌ Error crediting wallet:', error);
    throw new Error(error.message || 'Failed to credit wallet');
  }
}

/**
 * Refund a failed transaction
 */
export async function refundTransaction(
  userId: string,
  amount: number,
  transactionId: string
): Promise<boolean> {
  try {
    await creditWallet(
      userId,
      amount,
      transactionId,
      `Refund for failed transaction ${transactionId}`
    );

    console.log(`♻️ Transaction refunded: ${transactionId}`);
    return true;
  } catch (error) {
    console.error('❌ Error refunding transaction:', error);
    return false;
  }
}

/**
 * Get wallet transaction history
 */
export async function getWalletTransactions(
  userId: string,
  limit: number = 50
): Promise<admin.firestore.DocumentData[]> {
  const db = admin.firestore();

  const snapshot = await db
    .collection('wallet_transactions')
    .where('user_id', '==', userId)
    .orderBy('created_at', 'desc')
    .limit(limit)
    .get();

  return snapshot.docs.map((doc) => ({
    id: doc.id,
    ...doc.data(),
  }));
}

/**
 * Calculate total spent by user on bill payments
 */
export async function getTotalSpent(userId: string): Promise<number> {
  const db = admin.firestore();

  const snapshot = await db
    .collection('wallet_transactions')
    .where('user_id', '==', userId)
    .where('type', '==', 'debit')
    .get();

  let total = 0;
  snapshot.docs.forEach((doc) => {
    total += doc.data().amount || 0;
  });

  return total;
}

/**
 * Get wallet balance with formatted display
 */
export async function getFormattedBalance(
  userId: string
): Promise<{ balance: number; formatted: string }> {
  const balance = await getWalletBalance(userId);

  return {
    balance,
    formatted: `₦${balance.toLocaleString('en-NG', {
      minimumFractionDigits: 2,
      maximumFractionDigits: 2,
    })}`,
  };
}

/**
 * Lock wallet for concurrent transactions
 * Prevents race conditions during debit/credit operations
 */
export async function lockWallet(userId: string): Promise<boolean> {
  const db = admin.firestore();

  try {
    const lockRef = db.collection('wallet_locks').doc(userId);

    await db.runTransaction(async (transaction) => {
      const lockDoc = await transaction.get(lockRef);

      if (lockDoc.exists) {
        const lockData = lockDoc.data()!;
        const lockAge = Date.now() - lockData.locked_at.toMillis();

        // If lock is older than 30 seconds, force unlock
        if (lockAge < 30000) {
          throw new Error('Wallet is locked by another operation');
        }
      }

      transaction.set(lockRef, {
        locked_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    });

    return true;
  } catch (error) {
    console.error('❌ Error locking wallet:', error);
    return false;
  }
}

/**
 * Unlock wallet after transaction
 */
export async function unlockWallet(userId: string): Promise<void> {
  const db = admin.firestore();

  try {
    await db.collection('wallet_locks').doc(userId).delete();
  } catch (error) {
    console.error('❌ Error unlocking wallet:', error);
  }
}
