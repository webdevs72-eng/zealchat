/**
 * Temporary Error Logger Helper
 * 
 * Logs errors to Firestore tempErrors collection for admin review
 * Can be toggled on/off from admin settings without redeployment
 * Used to hide raw errors from users while capturing them for debugging
 */

import * as admin from 'firebase-admin';
import type { firestore } from 'firebase-admin';

const db = admin.firestore();

export interface TempErrorLog {
  error_id: string;
  timestamp: admin.firestore.Timestamp;
  user_id?: string;
  error_message: string; // The actual error (hidden from user)
  user_message: string; // User-friendly message shown to user
  error_type: string; // e.g., 'network', 'validation', 'api', 'payment', 'auth'
  context: {
    function_name: string; // Which cloud function threw the error
    operation: string; // What operation was being performed
    request_data?: Record<string, any>; // Sanitized request data (NO sensitive data)
    environment?: string; // 'production' or 'staging'
  };
  stack_trace?: string; // Optional stack trace for debugging
  severity: 'low' | 'medium' | 'high' | 'critical'; // How serious is the error
  resolved: boolean; // Admin can mark as resolved
  resolution_notes?: string; // Admin notes on resolution
  created_at: admin.firestore.Timestamp;
  resolved_at?: admin.firestore.Timestamp;
  resolved_by?: string; // Admin UID who resolved it
}

/**
 * Log an error to tempErrors collection
 * 
 * @param error - The error object or message
 * @param userMessage - User-friendly message to display
 * @param context - Context about where/how the error occurred
 * @returns Promise with error_id if successful
 */
export async function logTempError(
  error: Error | string,
  userMessage: string,
  context: {
    function_name: string;
    operation: string;
    request_data?: Record<string, any>;
    user_id?: string;
    environment?: string;
  }
): Promise<string | null> {
  try {
    // Check if temp error logging is enabled
    const settingsDoc = await db.collection('admin_settings').doc('temp_error_logging').get();
    const isEnabled = settingsDoc.exists ? settingsDoc.data()?.enabled === true : false;

    if (!isEnabled) {
      console.log('[TEMP ERROR LOGGER] Logging disabled, skipping error log');
      return null;
    }

    const errorId = `err_${Date.now()}_${Math.random().toString(36).substring(2, 9)}`;
    const errorMessage = error instanceof Error ? error.message : String(error);
    const stackTrace = error instanceof Error ? error.stack : undefined;

    // Determine severity based on error message
    const severity = determineSeverity(errorMessage);

    const errorLog: TempErrorLog = {
      error_id: errorId,
      timestamp: admin.firestore.Timestamp.now(),
      user_id: context.user_id,
      error_message: errorMessage,
      user_message: userMessage,
      error_type: determineErrorType(errorMessage),
      context: {
        function_name: context.function_name,
        operation: context.operation,
        request_data: sanitizeRequestData(context.request_data),
        environment: context.environment || 'production',
      },
      stack_trace: stackTrace,
      severity,
      resolved: false,
      created_at: admin.firestore.Timestamp.now(),
    };

    // Write to tempErrors collection
    await db.collection('tempErrors').doc(errorId).set(errorLog);

    console.log(`[TEMP ERROR LOGGER] Error logged: ${errorId} - ${userMessage}`);
    return errorId;
  } catch (loggingError) {
    // If logging itself fails, just log to console to avoid infinite loops
    console.error('[TEMP ERROR LOGGER] Failed to log error:', loggingError);
    return null;
  }
}

/**
 * Determine error type from error message
 */
function determineErrorType(errorMessage: string): string {
  const msg = errorMessage.toLowerCase();

  if (msg.includes('network') || msg.includes('timeout') || msg.includes('econnrefused')) {
    return 'network';
  } else if (msg.includes('unauthorized') || msg.includes('unauthenticated') || msg.includes('forbidden')) {
    return 'auth';
  } else if (msg.includes('invalid') || msg.includes('validation') || msg.includes('required')) {
    return 'validation';
  } else if (msg.includes('payment') || msg.includes('transaction') || msg.includes('wallet')) {
    return 'payment';
  } else if (msg.includes('not found') || msg.includes('notfound')) {
    return 'not_found';
  } else if (msg.includes('rate limit') || msg.includes('quota')) {
    return 'rate_limit';
  } else if (msg.includes('payscribe') || msg.includes('api')) {
    return 'api';
  } else if (msg.includes('database') || msg.includes('firestore') || msg.includes('storage')) {
    return 'database';
  }

  return 'unknown';
}

/**
 * Determine severity level from error message
 */
function determineSeverity(errorMessage: string): 'low' | 'medium' | 'high' | 'critical' {
  const msg = errorMessage.toLowerCase();

  if (msg.includes('critical') || msg.includes('fatal') || msg.includes('crashed')) {
    return 'critical';
  } else if (msg.includes('payment failed') || msg.includes('transaction failed') || msg.includes('insufficient balance')) {
    return 'high';
  } else if (msg.includes('timeout') || msg.includes('retry') || msg.includes('temporary')) {
    return 'medium';
  }

  return 'low';
}

/**
 * Sanitize request data to remove sensitive information
 */
function sanitizeRequestData(data?: Record<string, any>): Record<string, any> | undefined {
  if (!data) return undefined;

  const sanitized = { ...data };
  const sensitiveKeys = [
    'pin',
    'password',
    'token',
    'secret',
    'key',
    'api_key',
    'auth',
    'bearer',
    'card',
    'cvv',
    'account_number',
    'bank_code',
  ];

  sensitiveKeys.forEach((key) => {
    Object.keys(sanitized).forEach((k) => {
      if (k.toLowerCase().includes(key.toLowerCase())) {
        sanitized[k] = '[REDACTED]';
      }
    });
  });

  return sanitized;
}

/**
 * Mark an error as resolved by admin
 */
export async function resolveTempError(
  errorId: string,
  adminUid: string,
  notes: string
): Promise<boolean> {
  try {
    await db.collection('tempErrors').doc(errorId).update({
      resolved: true,
      resolved_at: admin.firestore.Timestamp.now(),
      resolved_by: adminUid,
      resolution_notes: notes,
    });

    console.log(`[TEMP ERROR LOGGER] Error marked as resolved: ${errorId}`);
    return true;
  } catch (error) {
    console.error('[TEMP ERROR LOGGER] Failed to resolve error:', error);
    return false;
  }
}

/**
 * Get unresolved error count
 */
export async function getUnresolvedErrorCount(): Promise<number> {
  try {
    const snapshot = await db
      .collection('tempErrors')
      .where('resolved', '==', false)
      .count()
      .get();

    return snapshot.data().count;
  } catch (error) {
    console.error('[TEMP ERROR LOGGER] Failed to get error count:', error);
    return 0;
  }
}

/**
 * Get errors for admin dashboard
 */
export async function getTempErrorsForAdmin(
  limit: number = 50,
  onlyUnresolved: boolean = true,
  errorType?: string
): Promise<TempErrorLog[]> {
  try {
    let query: firestore.Query = db.collection('tempErrors');

    if (onlyUnresolved) {
      query = query.where('resolved', '==', false);
    }

    if (errorType) {
      query = query.where('error_type', '==', errorType);
    }

    query = query.orderBy('created_at', 'desc').limit(limit);

    const snapshot = await query.get();
    return snapshot.docs.map((doc) => doc.data() as TempErrorLog);
  } catch (error) {
    console.error('[TEMP ERROR LOGGER] Failed to get errors:', error);
    return [];
  }
}

/**
 * Delete resolved errors older than specified days
 */
export async function cleanupOldResolvedErrors(daysOld: number = 30): Promise<number> {
  try {
    const cutoffDate = new Date();
    cutoffDate.setDate(cutoffDate.getDate() - daysOld);

    const snapshot = await db
      .collection('tempErrors')
      .where('resolved', '==', true)
      .where('resolved_at', '<', admin.firestore.Timestamp.fromDate(cutoffDate))
      .limit(100)
      .get();

    let deleted = 0;
    const batch = db.batch();

    snapshot.docs.forEach((doc) => {
      batch.delete(doc.ref);
      deleted++;
    });

    await batch.commit();

    console.log(`[TEMP ERROR LOGGER] Cleaned up ${deleted} old resolved errors`);
    return deleted;
  } catch (error) {
    console.error('[TEMP ERROR LOGGER] Failed to cleanup old errors:', error);
    return 0;
  }
}
