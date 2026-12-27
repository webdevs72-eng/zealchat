/**
 * Wallet Realtime Manager - Self-Hosted on Railway
 * 
 * Replaces Firebase RTDB wallet updates with Firestore-based system
 * Provides real-time wallet balance updates and transaction notifications
 * 
 * Features:
 * - Real-time balance updates
 * - Deposit notifications
 * - Transaction status tracking
 * - Bill payment processing updates
 */

import * as admin from 'firebase-admin';

const db = admin.firestore();

// In-memory cache for quick access
interface WalletBalanceCache {
  userId: string;
  balance: number;
  lastUpdated: number;
}

interface TransactionStatusCache {
  transactionId: string;
  status: string;
  progress: number;
  message?: string;
  lastUpdated: number;
}

const balanceCache = new Map<string, WalletBalanceCache>();
const transactionStatusCache = new Map<string, TransactionStatusCache>();

/**
 * Update wallet balance for real-time sync
 * Replaces: updateRTDBWalletBalance()
 */
export async function updateWalletBalance(
  userId: string,
  balance: number
): Promise<void> {
  const now = Date.now();
  
  // Update cache
  balanceCache.set(userId, {
    userId,
    balance,
    lastUpdated: now,
  });
  
  // Update Firestore (for real-time listeners)
  await db.collection('wallet_realtime_updates').doc(userId).set({
    balance,
    last_updated: admin.firestore.Timestamp.fromMillis(now),
    type: 'balance_update',
  });
  
  console.log(`💰 Wallet balance updated: ${userId} -> ₦${balance.toFixed(2)}`);
}

/**
 * Get wallet balance (cached)
 */
export async function getWalletBalance(userId: string): Promise<number> {
  // Check cache first
  const cached = balanceCache.get(userId);
  if (cached && Date.now() - cached.lastUpdated < 10000) { // 10 second cache
    return cached.balance;
  }
  
  // Fallback to main wallet_balances collection
  const walletDoc = await db.collection('wallet_balances').doc(userId).get();
  
  if (!walletDoc.exists) {
    return 0;
  }
  
  const balance = walletDoc.data()?.balance || 0;
  
  // Update cache
  balanceCache.set(userId, {
    userId,
    balance,
    lastUpdated: Date.now(),
  });
  
  return balance;
}

/**
 * Create deposit notification
 * Replaces: createRTDBDepositNotification()
 */
export async function createDepositNotification(
  userId: string,
  sessionId: string,
  amount: number,
  accountNumber: string,
  sourceAccount: string,
  sourceBank: string
): Promise<void> {
  const now = Date.now();
  
  // Create notification in Firestore
  await db.collection('deposit_notifications').add({
    user_id: userId,
    session_id: sessionId,
    amount,
    account_number: accountNumber,
    source_account: sourceAccount,
    source_bank: sourceBank,
    status: 'completed',
    timestamp: admin.firestore.Timestamp.fromMillis(now),
    read: false,
  });
  
  console.log(`🔔 Deposit notification created: ${userId} - ₦${amount.toFixed(2)}`);
}

/**
 * Update transaction status
 * Replaces: updateRTDBTransactionStatus()
 */
export async function updateTransactionStatus(
  transactionId: string,
  status: string,
  progressPercentage?: number,
  message?: string
): Promise<void> {
  const now = Date.now();
  
  // Update cache
  transactionStatusCache.set(transactionId, {
    transactionId,
    status,
    progress: progressPercentage || 0,
    message,
    lastUpdated: now,
  });
  
  // Update Firestore
  await db.collection('transaction_status_updates').doc(transactionId).set({
    status,
    progress_percentage: progressPercentage || 0,
    message: message || '',
    last_updated: admin.firestore.Timestamp.fromMillis(now),
  });
  
  console.log(`📊 Transaction status updated: ${transactionId} -> ${status} (${progressPercentage}%)`);
}

/**
 * Get transaction status
 */
export async function getTransactionStatus(
  transactionId: string
): Promise<TransactionStatusCache | null> {
  // Check cache first
  const cached = transactionStatusCache.get(transactionId);
  if (cached && Date.now() - cached.lastUpdated < 5000) { // 5 second cache
    return cached;
  }
  
  // Fallback to Firestore
  const doc = await db.collection('transaction_status_updates').doc(transactionId).get();
  
  if (!doc.exists) {
    return null;
  }
  
  const data = doc.data()!;
  const statusData: TransactionStatusCache = {
    transactionId,
    status: data.status,
    progress: data.progress_percentage || 0,
    message: data.message,
    lastUpdated: data.last_updated?.toMillis() || Date.now(),
  };
  
  // Update cache
  transactionStatusCache.set(transactionId, statusData);
  
  return statusData;
}

/**
 * Update bill payment processing step
 * Replaces: updateRTDBProcessingStep()
 */
export async function updateProcessingStep(
  transactionId: string,
  step: 'validating' | 'debiting' | 'processing' | 'completing' | 'refunding',
  message: string
): Promise<void> {
  const now = Date.now();
  
  // Update Firestore
  await db.collection('bill_payment_processing').doc(transactionId).set({
    step,
    message,
    timestamp: admin.firestore.Timestamp.fromMillis(now),
    transaction_id: transactionId,
  });
  
  console.log(`⚙️ Processing step: ${transactionId} -> ${step}: ${message}`);
}

/**
 * Clear processing data after completion
 * Replaces: clearRTDBProcessingData()
 */
export async function clearProcessingData(transactionId: string): Promise<void> {
  try {
    // Delete from Firestore
    await db.collection('bill_payment_processing').doc(transactionId).delete();
    
    // Clear from cache
    transactionStatusCache.delete(transactionId);
    
    console.log(`🧹 Cleared processing data: ${transactionId}`);
  } catch (error) {
    console.error(`Error clearing processing data for ${transactionId}:`, error);
  }
}

/**
 * Get user's deposit notifications (last 10)
 */
export async function getDepositNotifications(
  userId: string,
  limit: number = 10
): Promise<any[]> {
  const snapshot = await db.collection('deposit_notifications')
    .where('user_id', '==', userId)
    .orderBy('timestamp', 'desc')
    .limit(limit)
    .get();
  
  return snapshot.docs.map(doc => ({
    id: doc.id,
    ...doc.data(),
  }));
}

/**
 * Mark deposit notification as read
 */
export async function markDepositNotificationRead(
  notificationId: string
): Promise<void> {
  await db.collection('deposit_notifications').doc(notificationId).update({
    read: true,
    read_at: admin.firestore.FieldValue.serverTimestamp(),
  });
}

/**
 * Cleanup old transaction status updates (older than 24 hours)
 */
export async function cleanupOldStatusUpdates(): Promise<number> {
  const oneDayAgo = admin.firestore.Timestamp.fromMillis(Date.now() - 24 * 60 * 60 * 1000);
  
  const snapshot = await db.collection('transaction_status_updates')
    .where('last_updated', '<', oneDayAgo)
    .limit(100)
    .get();
  
  if (snapshot.empty) {
    return 0;
  }
  
  const batch = db.batch();
  snapshot.docs.forEach(doc => {
    batch.delete(doc.ref);
  });
  
  await batch.commit();
  
  console.log(`🧹 Cleaned up ${snapshot.size} old transaction status updates`);
  
  return snapshot.size;
}

/**
 * Cleanup old processing data (older than 1 hour)
 */
export async function cleanupOldProcessingData(): Promise<number> {
  const oneHourAgo = admin.firestore.Timestamp.fromMillis(Date.now() - 60 * 60 * 1000);
  
  const snapshot = await db.collection('bill_payment_processing')
    .where('timestamp', '<', oneHourAgo)
    .limit(100)
    .get();
  
  if (snapshot.empty) {
    return 0;
  }
  
  const batch = db.batch();
  snapshot.docs.forEach(doc => {
    batch.delete(doc.ref);
  });
  
  await batch.commit();
  
  console.log(`🧹 Cleaned up ${snapshot.size} old processing data entries`);
  
  return snapshot.size;
}

// Run cleanup every hour
setInterval(async () => {
  try {
    const statusCleaned = await cleanupOldStatusUpdates();
    const processingCleaned = await cleanupOldProcessingData();
    
    if (statusCleaned > 0 || processingCleaned > 0) {
      console.log(`🧹 Hourly cleanup: ${statusCleaned} status + ${processingCleaned} processing`);
    }
  } catch (error) {
    console.error('Error in cleanup:', error);
  }
}, 3600000); // Every hour

export default {
  updateWalletBalance,
  getWalletBalance,
  createDepositNotification,
  updateTransactionStatus,
  getTransactionStatus,
  updateProcessingStep,
  clearProcessingData,
  getDepositNotifications,
  markDepositNotificationRead,
  cleanupOldStatusUpdates,
  cleanupOldProcessingData,
};
