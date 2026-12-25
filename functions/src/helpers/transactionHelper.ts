/**
 * Transaction Helper Functions
 * 
 * Helper functions for bill payment transactions:
 * - Create transaction
 * - Update transaction
 * - Calculate charges and profit
 * - Record ledger entries
 */

import * as admin from 'firebase-admin';

export interface TransactionData {
  userId: string;
  billType: 'airtime' | 'data' | 'cable' | 'electricity' | 'betting';
  amount: number;
  phone?: string;
  network?: string;
  planId?: string;
  smartcard?: string;
  cableProvider?: string;
  packageId?: string;
  meterNumber?: string;
  disco?: string;
  meterType?: 'prepaid' | 'postpaid';
  customerId?: string;
  bettingProvider?: string;
  zealPointsUsed?: number;
  zealPointDiscount?: number;
}

export interface ChargeCalculation {
  billAmount: number;
  serviceCharge: number;
  discount: number;
  totalCharge: number;
  profit: number;
}

/**
 * Create a new bill payment transaction
 */
export async function createTransaction(
  data: TransactionData
): Promise<string> {
  const db = admin.firestore();

  const transactionRef = db.collection('bill_payment_transactions').doc();

  await transactionRef.set({
    user_id: data.userId,
    bill_type: data.billType,
    amount: data.amount,
    status: 'pending',
    created_at: admin.firestore.FieldValue.serverTimestamp(),
    metadata: {
      phone: data.phone,
      network: data.network,
      planId: data.planId,
      smartcard: data.smartcard,
      cableProvider: data.cableProvider,
      packageId: data.packageId,
      meterNumber: data.meterNumber,
      disco: data.disco,
      meterType: data.meterType,
      customerId: data.customerId,
      bettingProvider: data.bettingProvider,
      zealPointsUsed: data.zealPointsUsed || 0,
      zealPointDiscount: data.zealPointDiscount || 0,
    },
  });

  console.log(`📝 Transaction created: ${transactionRef.id}`);

  return transactionRef.id;
}

/**
 * Update transaction status and details
 */
export async function updateTransaction(
  transactionId: string,
  updates: {
    status?: 'completed' | 'pending' | 'failed' | 'processing';
    providerRef?: string;
    token?: string;
    units?: string;
    message?: string;
    errorMessage?: string;
    providerData?: any;
  }
): Promise<void> {
  const db = admin.firestore();

  const updateData: any = {};

  if (updates.status) {
    updateData.status = updates.status;
  }

  if (updates.providerRef) {
    updateData.provider_ref = updates.providerRef;
  }

  if (updates.token) {
    updateData.token = updates.token;
  }

  if (updates.units) {
    updateData.units = updates.units;
  }

  if (updates.message) {
    updateData.message = updates.message;
  }

  if (updates.errorMessage) {
    updateData.error_message = updates.errorMessage;
  }

  if (updates.providerData) {
    updateData.provider_data = updates.providerData;
  }

  if (updates.status === 'completed') {
    updateData.completed_at = admin.firestore.FieldValue.serverTimestamp();
  }

  updateData.updated_at = admin.firestore.FieldValue.serverTimestamp();

  await db
    .collection('bill_payment_transactions')
    .doc(transactionId)
    .update(updateData);

  console.log(`✅ Transaction updated: ${transactionId}`);
}

/**
 * Calculate charges and profit for a transaction
 */
export async function calculateCharges(
  billType: string,
  amount: number,
  zealPointDiscount: number = 0
): Promise<ChargeCalculation> {
  const db = admin.firestore();

  // Fetch profit settings
  const settingsDoc = await db
    .collection('settings')
    .doc('bill_payment_profit')
    .get();

  let serviceChargePercent = 0;
  let profitPercent = 0;

  if (settingsDoc.exists) {
    const settings = settingsDoc.data()!;
    const billSettings = settings[billType];

    if (billSettings) {
      serviceChargePercent = billSettings.service_charge_percent || 0;
      profitPercent = billSettings.profit_percent || 0;
    }
  }

  const billAmount = amount;
  const serviceCharge = (billAmount * serviceChargePercent) / 100;
  const totalCharge = billAmount + serviceCharge - zealPointDiscount;
  const profit = (billAmount * profitPercent) / 100;

  return {
    billAmount,
    serviceCharge,
    discount: zealPointDiscount,
    totalCharge,
    profit,
  };
}

/**
 * Record a ledger entry for accounting
 */
export async function recordLedgerEntry(
  transactionId: string,
  billType: string,
  amount: number,
  profit: number,
  userId: string
): Promise<void> {
  const db = admin.firestore();

  await db.collection('bill_payment_ledger').add({
    transaction_id: transactionId,
    bill_type: billType,
    amount: amount,
    profit: profit,
    user_id: userId,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });

  console.log(`📊 Ledger entry recorded for transaction: ${transactionId}`);
}

/**
 * Get transaction by ID
 */
export async function getTransaction(
  transactionId: string
): Promise<admin.firestore.DocumentData | null> {
  const db = admin.firestore();

  const doc = await db
    .collection('bill_payment_transactions')
    .doc(transactionId)
    .get();

  if (!doc.exists) {
    return null;
  }

  return {
    id: doc.id,
    ...doc.data(),
  };
}

/**
 * Get user's transaction history
 */
export async function getUserTransactions(
  userId: string,
  limit: number = 50
): Promise<admin.firestore.DocumentData[]> {
  const db = admin.firestore();

  const snapshot = await db
    .collection('bill_payment_transactions')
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
 * Check if user has pending transactions
 */
export async function hasPendingTransactions(userId: string): Promise<boolean> {
  const db = admin.firestore();

  const snapshot = await db
    .collection('bill_payment_transactions')
    .where('user_id', '==', userId)
    .where('status', 'in', ['pending', 'processing'])
    .limit(1)
    .get();

  return !snapshot.empty;
}

/**
 * Generate transaction reference
 */
export function generateTransactionRef(): string {
  const timestamp = Date.now().toString(36);
  const random = Math.random().toString(36).substring(2, 8);
  return `ZC${timestamp}${random}`.toUpperCase();
}
