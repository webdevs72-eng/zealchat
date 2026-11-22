/**
 * Checkout Transaction Helpers
 * 
 * Helper functions for managing checkout payment transactions
 */

import * as admin from 'firebase-admin';

export interface CheckoutTransaction {
  id: string;
  user_id: string;
  amount: number;
  status: 'pending' | 'success' | 'failed' | 'expired';
  reference: string;
  strowallet_reference?: string; // StroWallet's own reference (STWCHK...)
  checkout_url?: string;
  payment_method?: string;
  
  // Deposit fee information (stored at transaction time)
  deposit_fee?: number; // Actual fee amount charged (admin's fee)
  deposit_fee_mode?: string; // 'percentage', 'fixed', or 'none'
  deposit_fee_value?: number; // The value at transaction time (e.g., 1.5 for 1.5%)
  
  // Fee breakdown (calculated at completion)
  strowallet_fee?: number; // StroWallet's platform fee
  admin_deposit_fee?: number; // Admin's deposit fee (same as deposit_fee)
  gross_amount?: number; // Amount after StroWallet fee
  net_amount?: number; // Amount credited to user (after all fees)
  
  // User details
  email: string;
  phone?: string;
  
  // Metadata
  metadata?: {
    [key: string]: any;
  };
  
  // Timestamps
  created_at: admin.firestore.Timestamp;
  completed_at?: admin.firestore.Timestamp;
  expires_at?: admin.firestore.Timestamp;
}

/**
 * Create a pending checkout transaction
 */
export async function createCheckoutTransaction(
  userId: string,
  amount: number,
  email: string,
  reference: string,
  checkoutUrl: string,
  metadata?: { [key: string]: any }
): Promise<string> {
  const db = admin.firestore();
  const transactionRef = db.collection('checkout_transactions').doc();
  
  // Extract strowallet_reference from metadata if present
  const strowalletReference = metadata?.strowallet_reference;
  
  // Extract deposit fee information from metadata
  const depositFee = metadata?.deposit_fee || 0;
  const depositFeeMode = metadata?.deposit_fee_mode || 'none';
  const depositFeeValue = metadata?.deposit_fee_value || 0;
  
  // Remove internal metadata (we'll store at top level)
  const cleanMetadata = { ...metadata };
  delete cleanMetadata.strowallet_reference;
  delete cleanMetadata.deposit_fee;
  delete cleanMetadata.deposit_fee_mode;
  delete cleanMetadata.deposit_fee_value;
  
  const transaction: CheckoutTransaction = {
    id: transactionRef.id,
    user_id: userId,
    amount,
    status: 'pending',
    reference,
    ...(strowalletReference && { strowallet_reference: strowalletReference }), // Only include if defined
    checkout_url: checkoutUrl,
    email,
    deposit_fee: depositFee, // Store fee charged
    deposit_fee_mode: depositFeeMode, // Store mode at transaction time
    deposit_fee_value: depositFeeValue, // Store value at transaction time
    metadata: cleanMetadata,
    created_at: admin.firestore.Timestamp.now(),
    expires_at: admin.firestore.Timestamp.fromMillis(
      Date.now() + 30 * 60 * 1000 // 30 minutes expiry
    ),
  };
  
  await transactionRef.set(transaction);
  
  console.log(`✅ Created checkout transaction: ${transactionRef.id}`);
  if (strowalletReference) {
    console.log(`📝 StroWallet reference: ${strowalletReference}`);
  }
  if (depositFee > 0) {
    console.log(`💰 Deposit fee: ₦${depositFee} (${depositFeeMode}: ${depositFeeValue})`);
  }
  
  return transactionRef.id;
}

/**
 * Get checkout transaction by reference
 */
export async function getCheckoutTransactionByReference(
  reference: string
): Promise<CheckoutTransaction | null> {
  const db = admin.firestore();
  
  const snapshot = await db
    .collection('checkout_transactions')
    .where('reference', '==', reference)
    .limit(1)
    .get();
  
  if (snapshot.empty) {
    return null;
  }
  
  return snapshot.docs[0].data() as CheckoutTransaction;
}

/**
 * Update checkout transaction status
 */
export async function updateCheckoutTransactionStatus(
  reference: string,
  status: 'success' | 'failed' | 'expired',
  paymentMethod?: string,
  feeData?: {
    strowallet_fee?: number;
    admin_deposit_fee?: number;
    gross_amount?: number;
    net_amount?: number;
  }
): Promise<void> {
  const db = admin.firestore();
  
  // Try to find by reference field first
  let snapshot = await db
    .collection('checkout_transactions')
    .where('reference', '==', reference)
    .limit(1)
    .get();
  
  // If not found, try strowallet_reference field
  if (snapshot.empty) {
    snapshot = await db
      .collection('checkout_transactions')
      .where('strowallet_reference', '==', reference)
      .limit(1)
      .get();
  }
  
  if (snapshot.empty) {
    throw new Error(`Checkout transaction not found: ${reference}`);
  }
  
  const updates: Partial<CheckoutTransaction> & Record<string, any> = {
    status,
    completed_at: admin.firestore.Timestamp.now(),
  };
  
  if (paymentMethod) {
    updates.payment_method = paymentMethod;
  }
  
  // Add fee data if provided
  if (feeData) {
    if (feeData.strowallet_fee !== undefined) {
      updates.strowallet_fee = feeData.strowallet_fee;
    }
    if (feeData.admin_deposit_fee !== undefined) {
      updates.admin_deposit_fee = feeData.admin_deposit_fee;
    }
    if (feeData.gross_amount !== undefined) {
      updates.gross_amount = feeData.gross_amount;
    }
    if (feeData.net_amount !== undefined) {
      updates.net_amount = feeData.net_amount;
    }
  }
  
  await snapshot.docs[0].ref.update(updates);
  
  console.log(`✅ Updated checkout transaction ${reference} to ${status}`);
}

/**
 * Check if checkout transaction already processed
 */
export async function isCheckoutTransactionProcessed(
  reference: string
): Promise<boolean> {
  const db = admin.firestore();
  
  // Try to find by reference field first
  let snapshot = await db
    .collection('checkout_transactions')
    .where('reference', '==', reference)
    .limit(1)
    .get();
  
  // If not found, try strowallet_reference field
  if (snapshot.empty) {
    snapshot = await db
      .collection('checkout_transactions')
      .where('strowallet_reference', '==', reference)
      .limit(1)
      .get();
  }
  
  if (snapshot.empty) {
    return false;
  }
  
  const transaction = snapshot.docs[0].data() as CheckoutTransaction;
  return transaction.status === 'success';
}

/**
 * Credit wallet from successful checkout
 */
export async function creditWalletFromCheckout(
  userId: string,
  amount: number,
  reference: string,
  paymentMethod: string,
  metadata?: { [key: string]: any }
): Promise<{ success: boolean; new_balance: number; transaction_id: string }> {
  const db = admin.firestore();
  
  try {
    let newBalance = 0;
    let transactionId = '';
    
    await db.runTransaction(async (transaction) => {
      // Get current balance
      const balanceRef = db.collection('wallet_balances').doc(userId);
      const balanceDoc = await transaction.get(balanceRef);
      
      const currentBalance = balanceDoc.exists
        ? (balanceDoc.data()?.balance || 0)
        : 0;
      
      newBalance = currentBalance + amount;
      
      // Update balance
      transaction.set(
        balanceRef,
        {
          balance: newBalance,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );
      
      // Record transaction
      const transactionRef = db.collection('wallet_transactions').doc();
      transactionId = transactionRef.id;
      
      transaction.set(transactionRef, {
        id: transactionId,
        user_id: userId,
        type: 'credit',
        amount,
        balance_before: currentBalance,
        balance_after: newBalance,
        reference,
        source: 'checkout_payment',
        status: 'completed',
        description: `Wallet funded via ${paymentMethod} checkout`,
        metadata: {
          payment_method: paymentMethod,
          checkout_reference: reference,
          ...metadata,
        },
        created_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    });
    
    console.log(`💰 Credited ₦${amount} to user ${userId}. New balance: ₦${newBalance}`);
    
    return {
      success: true,
      new_balance: newBalance,
      transaction_id: transactionId,
    };
  } catch (error) {
    console.error('❌ Error crediting wallet:', error);
    return {
      success: false,
      new_balance: 0,
      transaction_id: '',
    };
  }
}

/**
 * Get user's checkout transactions
 */
export async function getUserCheckoutTransactions(
  userId: string,
  limit: number = 50
): Promise<CheckoutTransaction[]> {
  const db = admin.firestore();
  
  const snapshot = await db
    .collection('checkout_transactions')
    .where('user_id', '==', userId)
    .orderBy('created_at', 'desc')
    .limit(limit)
    .get();
  
  return snapshot.docs.map(doc => doc.data() as CheckoutTransaction);
}

/**
 * Generate unique checkout reference
 */
export function generateCheckoutReference(): string {
  const timestamp = Date.now();
  const random = Math.random().toString(36).substring(2, 8).toUpperCase();
  return `CHK_${timestamp}_${random}`;
}
