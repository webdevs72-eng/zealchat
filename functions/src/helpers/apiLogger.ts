/**
 * API Logger Helper
 * 
 * Centralized logging system for all StroWallet API activities
 * Logs to Firestore for easy debugging and monitoring
 */

import * as admin from 'firebase-admin';
import type { firestore } from 'firebase-admin';

interface APILogEntry {
  timestamp: firestore.Timestamp;
  user_id?: string;
  operation: string;
  category: 'virtual_account' | 'bill_payment' | 'webhook' | 'balance_check' | 'transaction' | 'admin' | 'checkout_payment' | 'transfer';
  status: 'initiated' | 'success' | 'failed' | 'error';
  
  // Request details
  request?: {
    endpoint?: string;
    method?: string;
    params?: any;
    headers?: any;
  };
  
  // Response details
  response?: {
    status_code?: number;
    data?: any;
    error?: string;
  };
  
  // Additional context
  metadata?: {
    duration_ms?: number;
    ip_address?: string;
    user_agent?: string;
    function_name?: string;
    [key: string]: any;
  };
  
  // Error tracking
  error?: {
    message: string;
    code?: string;
    stack?: string;
  };
}

/**
 * Log API activity to Firestore
 */
export async function logAPIActivity(entry: Omit<APILogEntry, 'timestamp'>): Promise<void> {
  try {
    const db = admin.firestore();
    
    const logEntry: APILogEntry = {
      ...entry,
      timestamp: admin.firestore.Timestamp.now(),
    };
    
    // Save to Firestore
    await db.collection('strowallet_api_logs').add(logEntry);
    
    // Also log to console for real-time monitoring
    const emoji = getStatusEmoji(entry.status);
    const prefix = `${emoji} [${entry.category.toUpperCase()}]`;
    
    console.log(`${prefix} ${entry.operation}`, {
      user_id: entry.user_id,
      status: entry.status,
      duration: entry.metadata?.duration_ms,
    });
    
    if (entry.error) {
      console.error(`${prefix} Error:`, entry.error.message);
    }
  } catch (error) {
    // Don't let logging errors break the main flow
    console.error('Failed to log API activity:', error);
  }
}

/**
 * Log virtual account creation
 */
export async function logVirtualAccountCreation(
  userId: string,
  status: 'initiated' | 'success' | 'failed',
  details: {
    fullName?: string;
    email?: string;
    phone?: string;
    accountNumber?: string;
    bankName?: string;
    error?: string;
    duration_ms?: number;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: userId,
    operation: 'create_virtual_account',
    category: 'virtual_account',
    status,
    metadata: {
      full_name: details.fullName,
      email: details.email,
      phone: details.phone,
      account_number: details.accountNumber,
      bank_name: details.bankName,
      duration_ms: details.duration_ms,
      function_name: 'createVirtualAccount',
    },
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Log bill payment transaction
 */
export async function logBillPayment(
  userId: string,
  billType: string,
  status: 'initiated' | 'success' | 'failed',
  details: {
    amount?: number;
    provider?: string;
    recipient?: string;
    reference?: string;
    error?: string;
    duration_ms?: number;
    strowallet_response?: any;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: userId,
    operation: `purchase_${billType}`,
    category: 'bill_payment',
    status,
    metadata: {
      bill_type: billType,
      amount: details.amount,
      provider: details.provider,
      recipient: details.recipient,
      reference: details.reference,
      duration_ms: details.duration_ms,
      function_name: `purchase${billType.charAt(0).toUpperCase() + billType.slice(1)}`,
    },
    response: details.strowallet_response ? {
      data: details.strowallet_response,
    } : undefined,
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Log webhook event
 */
export async function logWebhookEvent(
  status: 'initiated' | 'success' | 'failed',
  details: {
    sessionId?: string;
    accountNumber?: string;
    amount?: number;
    userId?: string;
    sourceBankName?: string;
    error?: string;
    duration_ms?: number;
    payload?: any;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: details.userId,
    operation: 'webhook_deposit',
    category: 'webhook',
    status,
    metadata: {
      session_id: details.sessionId,
      account_number: details.accountNumber,
      amount: details.amount,
      source_bank: details.sourceBankName,
      duration_ms: details.duration_ms,
      function_name: 'stroWalletWebhook',
    },
    request: details.payload ? {
      params: details.payload,
    } : undefined,
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Log balance check
 */
export async function logBalanceCheck(
  userId: string,
  status: 'success' | 'failed',
  details: {
    balance?: number;
    accountNumber?: string;
    error?: string;
    duration_ms?: number;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: userId,
    operation: 'check_balance',
    category: 'balance_check',
    status,
    metadata: {
      balance: details.balance,
      account_number: details.accountNumber,
      duration_ms: details.duration_ms,
      function_name: 'getWalletBalance',
    },
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Log wallet transaction
 */
export async function logWalletTransaction(
  userId: string,
  transactionType: 'credit' | 'debit',
  status: 'success' | 'failed',
  details: {
    amount?: number;
    balanceBefore?: number;
    balanceAfter?: number;
    reference?: string;
    purpose?: string;
    error?: string;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: userId,
    operation: `wallet_${transactionType}`,
    category: 'transaction',
    status,
    metadata: {
      transaction_type: transactionType,
      amount: details.amount,
      balance_before: details.balanceBefore,
      balance_after: details.balanceAfter,
      reference: details.reference,
      purpose: details.purpose,
    },
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Log admin action
 */
export async function logAdminAction(
  adminUserId: string,
  action: string,
  status: 'success' | 'failed',
  details?: {
    target_user_id?: string;
    changes?: any;
    error?: string;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: adminUserId,
    operation: action,
    category: 'admin',
    status,
    metadata: {
      target_user_id: details?.target_user_id,
      changes: details?.changes,
    },
    error: details?.error ? { message: details.error } : undefined,
  });
}

/**
 * Get emoji based on status
 */
function getStatusEmoji(status: string): string {
  switch (status) {
    case 'initiated':
      return '🔵';
    case 'success':
      return '✅';
    case 'failed':
      return '❌';
    case 'error':
      return '🚨';
    default:
      return '📝';
  }
}

/**
 * Query logs for a specific user
 */
export async function getUserLogs(
  userId: string,
  options?: {
    limit?: number;
    category?: string;
    startDate?: Date;
    endDate?: Date;
  }
): Promise<APILogEntry[]> {
  const db = admin.firestore();
  let query = db
    .collection('strowallet_api_logs')
    .where('user_id', '==', userId)
    .orderBy('timestamp', 'desc');
  
  if (options?.category) {
    query = query.where('category', '==', options.category);
  }
  
  if (options?.startDate) {
    query = query.where('timestamp', '>=', admin.firestore.Timestamp.fromDate(options.startDate));
  }
  
  if (options?.endDate) {
    query = query.where('timestamp', '<=', admin.firestore.Timestamp.fromDate(options.endDate));
  }
  
  if (options?.limit) {
    query = query.limit(options.limit);
  }
  
  const snapshot = await query.get();
  return snapshot.docs.map(doc => doc.data() as APILogEntry);
}

/**
 * Query logs by category
 */
export async function getLogsByCategory(
  category: string,
  options?: {
    limit?: number;
    status?: string;
  }
): Promise<APILogEntry[]> {
  const db = admin.firestore();
  let query = db
    .collection('strowallet_api_logs')
    .where('category', '==', category)
    .orderBy('timestamp', 'desc');
  
  if (options?.status) {
    query = query.where('status', '==', options.status);
  }
  
  if (options?.limit) {
    query = query.limit(options.limit);
  }
  
  const snapshot = await query.get();
  return snapshot.docs.map(doc => doc.data() as APILogEntry);
}

/**
 * Log checkout payment generation
 */
export async function logCheckoutGeneration(
  userId: string,
  status: 'initiated' | 'success' | 'failed',
  details: {
    amount?: number;
    reference?: string;
    checkoutUrl?: string;
    error?: string;
    duration_ms?: number;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: userId,
    operation: 'generate_checkout_link',
    category: 'checkout_payment',
    status,
    metadata: {
      amount: details.amount,
      reference: details.reference,
      checkout_url: details.checkoutUrl,
      duration_ms: details.duration_ms,
      function_name: 'generateCheckoutLink',
    },
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Log checkout webhook event
 */
export async function logCheckoutWebhook(
  status: 'initiated' | 'success' | 'failed',
  details: {
    reference?: string;
    amount?: number;
    userId?: string;
    paymentMethod?: string;
    error?: string;
    duration_ms?: number;
  }
): Promise<void> {
  await logAPIActivity({
    user_id: details.userId,
    operation: 'checkout_webhook',
    category: 'checkout_payment',
    status,
    metadata: {
      reference: details.reference,
      amount: details.amount,
      payment_method: details.paymentMethod,
      duration_ms: details.duration_ms,
      function_name: 'strowalletCheckoutWebhook',
    },
    error: details.error ? { message: details.error } : undefined,
  });
}

/**
 * Get recent errors
 */
export async function getRecentErrors(limit: number = 50): Promise<APILogEntry[]> {
  const db = admin.firestore();
  const snapshot = await db
    .collection('strowallet_api_logs')
    .where('status', 'in', ['failed', 'error'])
    .orderBy('timestamp', 'desc')
    .limit(limit)
    .get();
  
  return snapshot.docs.map(doc => doc.data() as APILogEntry);
}
