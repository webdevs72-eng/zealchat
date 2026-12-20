/**
 * Database Helpers
 * 
 * Helper functions for Firestore and Realtime Database operations
 * Used for wallet management, transactions, and real-time updates
 */

import * as admin from 'firebase-admin';
import type { firestore } from 'firebase-admin';

import {
  Wallet,
  WalletTransaction,
  WalletTransactionType,
  TransactionStatus,
  VirtualAccount,
  BillPaymentTransaction,
  CreditWalletRequest,
  CreditWalletResponse,
  DebitWalletRequest,
  DebitWalletResponse,
  RTDBWalletBalance,
  RTDBDepositNotification,
  RTDBTransactionStatus,
  RTDBBillPaymentProcessing,
} from '../types/stroWallet.types';

// ============================================================================
// FIRESTORE HELPERS
// ============================================================================

const db = admin.firestore();

// Lazy load RTDB to avoid startup errors if DATABASE_URL is missing
function getRTDB() {
  return admin.database();
}

/**
 * Generate unique transaction ID
 */
export function generateTransactionId(prefix: string = 'txn'): string {
  const timestamp = Date.now();
  const random = Math.random().toString(36).substring(2, 9);
  return `${prefix}_${timestamp}_${random}`;
}

/**
 * Generate unique reference
 */
export function generateReference(prefix: string = 'ref'): string {
  const timestamp = Date.now();
  const random = Math.random().toString(36).substring(2, 15);
  return `${prefix}_${timestamp}_${random}`;
}

// ============================================================================
// WALLET OPERATIONS
// ============================================================================

/**
 * Get or create user wallet
 */
export async function getOrCreateWallet(userId: string): Promise<Wallet> {
  const walletRef = db.collection('wallet_balances').doc(userId);
  const walletDoc = await walletRef.get();

  if (walletDoc.exists) {
    return walletDoc.data() as Wallet;
  }

  // Create new wallet
  const newWallet: Wallet = {
    user_id: userId,
    balance: 0,
    currency: 'NGN',
    created_at: admin.firestore.Timestamp.now(),
    updated_at: admin.firestore.Timestamp.now(),
    total_deposits: 0,
    total_debits: 0,
    total_refunds: 0,
  };

  await walletRef.set(newWallet);

  console.log(`Created new wallet for user: ${userId}`);

  return newWallet;
}

/**
 * Get wallet balance
 */
export async function getWalletBalance(userId: string): Promise<number> {
  const wallet = await getOrCreateWallet(userId);
  return wallet.balance;
}

/**
 * Credit user wallet (deposits, refunds)
 */
export async function creditWallet(
  request: CreditWalletRequest
): Promise<CreditWalletResponse> {
  const { user_id, amount, reference, description, source, metadata } = request;

  if (amount <= 0) {
    return {
      success: false,
      error: 'Amount must be greater than zero',
    };
  }

  try {
    const transactionId = generateTransactionId('credit');
    
    // Use Firestore transaction for atomic operation
    const result = await db.runTransaction(async (transaction) => {
      const walletRef = db.collection('wallet_balances').doc(user_id);
      const walletDoc = await transaction.get(walletRef);

      let currentBalance = 0;
      if (walletDoc.exists) {
        currentBalance = (walletDoc.data() as Wallet).balance;
      }

      const newBalance = currentBalance + amount;

      // Update wallet
      const walletUpdate: Partial<Wallet> = {
        balance: newBalance,
        updated_at: admin.firestore.Timestamp.now(),
        last_transaction_id: transactionId,
      };

      if (source === 'virtual_account') {
        walletUpdate.total_deposits = admin.firestore.FieldValue.increment(amount) as any;
      } else if (source === 'admin_credit') {
        // Admin credit - no specific counter
      }

      if (!walletDoc.exists) {
        // Create new wallet
        const newWallet: Wallet = {
          user_id,
          balance: newBalance,
          currency: 'NGN',
          created_at: admin.firestore.Timestamp.now(),
          updated_at: admin.firestore.Timestamp.now(),
          last_transaction_id: transactionId,
          total_deposits: source === 'virtual_account' ? amount : 0,
          total_debits: 0,
          total_refunds: 0,
        };
        transaction.set(walletRef, newWallet);
      } else {
        transaction.update(walletRef, walletUpdate);
      }

      // Create transaction record
      const walletTransaction: WalletTransaction = {
        id: transactionId,
        user_id,
        type: WalletTransactionType.CREDIT,
        amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference,
        description,
        source,
        metadata: metadata || {},
        status: TransactionStatus.COMPLETED,
        created_at: admin.firestore.Timestamp.now(),
        completed_at: admin.firestore.Timestamp.now(),
      };

      const txnRef = db.collection('wallet_transactions').doc(transactionId);
      transaction.set(txnRef, walletTransaction);

      return { transactionId, newBalance };
    });

    // Update RTDB for real-time balance
    await updateRTDBWalletBalance(user_id, result.newBalance);

    console.log(`Credited wallet: userId=${user_id}, amount=${amount}, newBalance=${result.newBalance}`);

    return {
      success: true,
      transaction_id: result.transactionId,
      new_balance: result.newBalance,
    };
  } catch (error) {
    console.error('Error crediting wallet:', error);
    return {
      success: false,
      error: 'Failed to credit wallet',
    };
  }
}

/**
 * Debit user wallet (bill payments)
 */
export async function debitWallet(
  request: DebitWalletRequest
): Promise<DebitWalletResponse> {
  const { user_id, amount, reference, description, metadata } = request;

  if (amount <= 0) {
    return {
      success: false,
      error: 'Amount must be greater than zero',
    };
  }

  try {
    const transactionId = generateTransactionId('debit');
    
    // Use Firestore transaction for atomic operation
    const result = await db.runTransaction(async (transaction) => {
      const walletRef = db.collection('wallet_balances').doc(user_id);
      const walletDoc = await transaction.get(walletRef);

      if (!walletDoc.exists) {
        throw new Error('Wallet not found');
      }

      const wallet = walletDoc.data() as Wallet;
      const currentBalance = wallet.balance;

      if (currentBalance < amount) {
        throw new Error('Insufficient balance');
      }

      const newBalance = currentBalance - amount;

      // Update wallet
      transaction.update(walletRef, {
        balance: newBalance,
        updated_at: admin.firestore.Timestamp.now(),
        last_transaction_id: transactionId,
        total_debits: admin.firestore.FieldValue.increment(amount),
      });

      // Create transaction record
      const walletTransaction: WalletTransaction = {
        id: transactionId,
        user_id,
        type: WalletTransactionType.DEBIT,
        amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference,
        description,
        source: 'bill_payment',
        metadata: metadata || {},
        status: TransactionStatus.COMPLETED,
        created_at: admin.firestore.Timestamp.now(),
        completed_at: admin.firestore.Timestamp.now(),
      };

      const txnRef = db.collection('wallet_transactions').doc(transactionId);
      transaction.set(txnRef, walletTransaction);

      return { transactionId, newBalance };
    });

    // Update RTDB for real-time balance
    await updateRTDBWalletBalance(user_id, result.newBalance);

    console.log(`Debited wallet: userId=${user_id}, amount=${amount}, newBalance=${result.newBalance}`);

    return {
      success: true,
      transaction_id: result.transactionId,
      new_balance: result.newBalance,
    };
  } catch (error: any) {
    console.error('Error debiting wallet:', error);
    return {
      success: false,
      error: error.message || 'Failed to debit wallet',
    };
  }
}

/**
 * Refund wallet (failed transactions)
 */
export async function refundWallet(
  userId: string,
  amount: number,
  originalTransactionId: string,
  reason: string
): Promise<CreditWalletResponse> {
  return await creditWallet({
    user_id: userId,
    amount,
    reference: `refund_${originalTransactionId}`,
    description: `Refund: ${reason}`,
    source: 'refund',
    metadata: {
      original_transaction_id: originalTransactionId,
      reason,
    },
  });
}

// ============================================================================
// VIRTUAL ACCOUNT OPERATIONS
// ============================================================================

/**
 * Save virtual account to Firestore
 */
export async function saveVirtualAccount(
  userId: string,
  accountNumber: string,
  accountName: string,
  bankName: string,
  email: string,
  phone: string,
  bankCode?: string
): Promise<string> {
  const accountId = generateTransactionId('vacct');

  const virtualAccount: VirtualAccount = {
    id: accountId,
    user_id: userId,
    account_number: accountNumber,
    account_name: accountName,
    bank_name: bankName,
    bank_code: bankCode,
    email,
    phone,
    status: 'active',
    created_at: admin.firestore.Timestamp.now(),
    updated_at: admin.firestore.Timestamp.now(),
    total_deposits: 0,
    deposit_count: 0,
  };

  await db.collection('virtual_accounts').doc(accountId).set(virtualAccount);

  console.log(`Saved virtual account: ${accountNumber} for user ${userId}`);

  return accountId;
}

/**
 * Get user's virtual account
 */
export async function getUserVirtualAccount(userId: string): Promise<VirtualAccount | null> {
  const snapshot = await db.collection('virtual_accounts')
    .where('user_id', '==', userId)
    .where('status', '==', 'active')
    .limit(1)
    .get();

  if (snapshot.empty) {
    return null;
  }

  return snapshot.docs[0].data() as VirtualAccount;
}

/**
 * Get virtual account by account number
 */
export async function getVirtualAccountByNumber(accountNumber: string): Promise<VirtualAccount | null> {
  const snapshot = await db.collection('virtual_accounts')
    .where('account_number', '==', accountNumber)
    .limit(1)
    .get();

  if (snapshot.empty) {
    return null;
  }

  return snapshot.docs[0].data() as VirtualAccount;
}

/**
 * Update virtual account deposit stats
 */
export async function updateVirtualAccountStats(
  accountNumber: string,
  depositAmount: number
): Promise<void> {
  const snapshot = await db.collection('virtual_accounts')
    .where('account_number', '==', accountNumber)
    .limit(1)
    .get();

  if (snapshot.empty) {
    console.warn(`Virtual account not found: ${accountNumber}`);
    return;
  }

  const accountRef = snapshot.docs[0].ref;

  await accountRef.update({
    total_deposits: admin.firestore.FieldValue.increment(depositAmount),
    deposit_count: admin.firestore.FieldValue.increment(1),
    last_deposit_at: admin.firestore.Timestamp.now(),
    updated_at: admin.firestore.Timestamp.now(),
  });
}

// ============================================================================
// BILL PAYMENT TRANSACTION OPERATIONS
// ============================================================================

/**
 * Create bill payment transaction record
 */
export async function createBillPaymentTransaction(
  transaction: Omit<BillPaymentTransaction, 'id' | 'created_at' | 'updated_at'>
): Promise<string> {
  const transactionId = generateTransactionId('bill');

  const billTransaction: BillPaymentTransaction = {
    ...transaction,
    id: transactionId,
    created_at: admin.firestore.Timestamp.now(),
    updated_at: admin.firestore.Timestamp.now(),
  };

  await db.collection('bill_payment_transactions').doc(transactionId).set(billTransaction);

  console.log(`Created bill payment transaction: ${transactionId}`);

  return transactionId;
}

/**
 * Update bill payment transaction status
 */
export async function updateBillPaymentTransaction(
  transactionId: string,
  updates: Partial<BillPaymentTransaction>
): Promise<void> {
  const updateData = {
    ...updates,
    updated_at: admin.firestore.Timestamp.now(),
  };

  if (updates.status === TransactionStatus.COMPLETED || updates.status === TransactionStatus.FAILED) {
    updateData.completed_at = admin.firestore.Timestamp.now();
  }

  await db.collection('bill_payment_transactions').doc(transactionId).update(updateData);

  // Also update RTDB for real-time status
  await updateRTDBTransactionStatus(transactionId, updates.status || TransactionStatus.PROCESSING);

  console.log(`Updated bill payment transaction: ${transactionId}, status=${updates.status}`);
}

/**
 * Get bill payment transaction
 */
export async function getBillPaymentTransaction(transactionId: string): Promise<BillPaymentTransaction | null> {
  const doc = await db.collection('bill_payment_transactions').doc(transactionId).get();

  if (!doc.exists) {
    return null;
  }

  return doc.data() as BillPaymentTransaction;
}

// ============================================================================
// DUPLICATE TRANSACTION CHECK
// ============================================================================

/**
 * Check if webhook sessionId has already been processed
 */
export async function isWebhookProcessed(sessionId: string): Promise<boolean> {
  const snapshot = await db.collection('wallet_transactions')
    .where('metadata.session_id', '==', sessionId)
    .limit(1)
    .get();

  return !snapshot.empty;
}

// ============================================================================
// REALTIME DATABASE OPERATIONS
// ============================================================================

/**
 * Update wallet balance in RTDB for real-time updates
 */
export async function updateRTDBWalletBalance(userId: string, balance: number): Promise<void> {
  const balanceData: RTDBWalletBalance = {
    balance,
    last_updated: Date.now(),
  };

  await getRTDB().ref(`wallet_balance_updates/${userId}`).set(balanceData);
}

/**
 * Create deposit notification in RTDB
 */
export async function createRTDBDepositNotification(
  userId: string,
  sessionId: string,
  amount: number,
  accountNumber: string,
  sourceAccount: string,
  sourceBank: string
): Promise<void> {
  const notification: RTDBDepositNotification = {
    amount,
    account_number: accountNumber,
    source_account: sourceAccount,
    source_bank: sourceBank,
    timestamp: Date.now(),
    status: 'completed',
  };

  await getRTDB().ref(`deposit_notifications/${userId}/${sessionId}`).set(notification);
}

/**
 * Update transaction status in RTDB
 */
export async function updateRTDBTransactionStatus(
  transactionId: string,
  status: TransactionStatus,
  progressPercentage?: number,
  message?: string
): Promise<void> {
  const statusData: RTDBTransactionStatus = {
    status,
    last_updated: Date.now(),
    progress_percentage: progressPercentage,
    message,
  };

  await getRTDB().ref(`bill_transaction_status/${transactionId}`).set(statusData);
}

/**
 * Update bill payment processing step in RTDB
 */
export async function updateRTDBProcessingStep(
  transactionId: string,
  step: 'validating' | 'debiting' | 'processing' | 'completing' | 'refunding',
  message: string
): Promise<void> {
  const processingData: RTDBBillPaymentProcessing = {
    step,
    message,
    timestamp: Date.now(),
  };

  await getRTDB().ref(`bill_payment_processing/${transactionId}/progress`).set(processingData);
}

/**
 * Clear RTDB processing data after completion
 */
export async function clearRTDBProcessingData(transactionId: string): Promise<void> {
  await getRTDB().ref(`bill_payment_processing/${transactionId}`).remove();
}

// ============================================================================
// QUERY HELPERS
// ============================================================================

/**
 * Get user's wallet transactions (paginated)
 */
export async function getUserWalletTransactions(
  userId: string,
  limit: number = 20,
  startAfter?: firestore.DocumentSnapshot
): Promise<WalletTransaction[]> {
  let query = db.collection('wallet_transactions')
    .where('user_id', '==', userId)
    .orderBy('created_at', 'desc')
    .limit(limit);

  if (startAfter) {
    query = query.startAfter(startAfter);
  }

  const snapshot = await query.get();

  return snapshot.docs.map(doc => doc.data() as WalletTransaction);
}

/**
 * Get user's bill payment transactions (paginated)
 */
export async function getUserBillPaymentTransactions(
  userId: string,
  limit: number = 20,
  startAfter?: firestore.DocumentSnapshot
): Promise<BillPaymentTransaction[]> {
  let query = db.collection('bill_payment_transactions')
    .where('user_id', '==', userId)
    .orderBy('created_at', 'desc')
    .limit(limit);

  if (startAfter) {
    query = query.startAfter(startAfter);
  }

  const snapshot = await query.get();

  return snapshot.docs.map(doc => doc.data() as BillPaymentTransaction);
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  // Wallet Operations
  getOrCreateWallet,
  getWalletBalance,
  creditWallet,
  debitWallet,
  refundWallet,
  
  // Virtual Account Operations
  saveVirtualAccount,
  getUserVirtualAccount,
  getVirtualAccountByNumber,
  updateVirtualAccountStats,
  
  // Bill Payment Operations
  createBillPaymentTransaction,
  updateBillPaymentTransaction,
  getBillPaymentTransaction,
  
  // Duplicate Check
  isWebhookProcessed,
  
  // RTDB Operations
  updateRTDBWalletBalance,
  createRTDBDepositNotification,
  updateRTDBTransactionStatus,
  updateRTDBProcessingStep,
  clearRTDBProcessingData,
  
  // Query Helpers
  getUserWalletTransactions,
  getUserBillPaymentTransactions,
  
  // Utility
  generateTransactionId,
  generateReference,
};
