/**
 * Get API Logs Cloud Function
 * 
 * Allows admins to view StroWallet API activity logs
 * for debugging and monitoring purposes
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface GetAPILogsRequest {
  // Filters
  user_id?: string;
  category?: 'virtual_account' | 'bill_payment' | 'webhook' | 'balance_check' | 'transaction' | 'admin';
  status?: 'initiated' | 'success' | 'failed' | 'error';
  operation?: string;
  
  // Date range
  start_date?: string; // ISO date string
  end_date?: string; // ISO date string
  
  // Pagination
  limit?: number;
  offset?: number;
}

export const getAPILogs = functions.https.onCall(
  async (data: GetAPILogsRequest, context) => {
    try {
      // ========================================================================
      // STEP 1: Validate Authentication & Admin
      // ========================================================================
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }

      const userId = context.auth.uid;

      // Check if user is admin
      const db = admin.firestore();
      const adminDoc = await db.collection('admins').doc(userId).get();

      if (!adminDoc.exists) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Only admins can view API logs'
        );
      }

      console.log(`📊 Admin ${userId} requesting API logs`);

      // ========================================================================
      // STEP 2: Build Query
      // ========================================================================
      let query: admin.firestore.Query = db.collection('strowallet_api_logs');

      // Filter by user_id
      if (data.user_id) {
        query = query.where('user_id', '==', data.user_id);
      }

      // Filter by category
      if (data.category) {
        query = query.where('category', '==', data.category);
      }

      // Filter by status
      if (data.status) {
        query = query.where('status', '==', data.status);
      }

      // Filter by operation
      if (data.operation) {
        query = query.where('operation', '==', data.operation);
      }

      // Date range filter
      if (data.start_date) {
        const startDate = new Date(data.start_date);
        query = query.where('timestamp', '>=', admin.firestore.Timestamp.fromDate(startDate));
      }

      if (data.end_date) {
        const endDate = new Date(data.end_date);
        query = query.where('timestamp', '<=', admin.firestore.Timestamp.fromDate(endDate));
      }

      // Order by timestamp (descending - newest first)
      query = query.orderBy('timestamp', 'desc');

      // Pagination
      const limit = data.limit || 50;
      const offset = data.offset || 0;

      if (offset > 0) {
        query = query.offset(offset);
      }

      query = query.limit(limit);

      // ========================================================================
      // STEP 3: Execute Query
      // ========================================================================
      const snapshot = await query.get();

      const logs = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
        timestamp: doc.data().timestamp?.toDate().toISOString(),
      }));

      console.log(`✅ Retrieved ${logs.length} log entries`);

      // ========================================================================
      // STEP 4: Get Statistics
      // ========================================================================
      const stats = await getLogStatistics(data);

      // ========================================================================
      // STEP 5: Return Results
      // ========================================================================
      return {
        success: true,
        logs,
        stats,
        pagination: {
          limit,
          offset,
          count: logs.length,
          hasMore: logs.length === limit,
        },
      };
    } catch (error: any) {
      console.error('❌ Error fetching API logs:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to fetch API logs'
      );
    }
  }
);

/**
 * Get log statistics
 */
async function getLogStatistics(filters: GetAPILogsRequest) {
  const db = admin.firestore();
  
  try {
    // Build base query with same filters
    let query: admin.firestore.Query = db.collection('strowallet_api_logs');

    if (filters.user_id) {
      query = query.where('user_id', '==', filters.user_id);
    }

    if (filters.category) {
      query = query.where('category', '==', filters.category);
    }

    if (filters.start_date) {
      const startDate = new Date(filters.start_date);
      query = query.where('timestamp', '>=', admin.firestore.Timestamp.fromDate(startDate));
    }

    if (filters.end_date) {
      const endDate = new Date(filters.end_date);
      query = query.where('timestamp', '<=', admin.firestore.Timestamp.fromDate(endDate));
    }

    const snapshot = await query.get();
    
    const stats = {
      total: snapshot.size,
      by_status: {
        success: 0,
        failed: 0,
        error: 0,
        initiated: 0,
      },
      by_category: {} as Record<string, number>,
      avg_duration_ms: 0,
    };

    let totalDuration = 0;
    let countWithDuration = 0;

    snapshot.docs.forEach(doc => {
      const data = doc.data();
      
      // Count by status
      if (data.status) {
        stats.by_status[data.status as keyof typeof stats.by_status] = 
          (stats.by_status[data.status as keyof typeof stats.by_status] || 0) + 1;
      }

      // Count by category
      if (data.category) {
        stats.by_category[data.category] = (stats.by_category[data.category] || 0) + 1;
      }

      // Calculate average duration
      if (data.metadata?.duration_ms) {
        totalDuration += data.metadata.duration_ms;
        countWithDuration++;
      }
    });

    if (countWithDuration > 0) {
      stats.avg_duration_ms = Math.round(totalDuration / countWithDuration);
    }

    return stats;
  } catch (error) {
    console.error('Error calculating stats:', error);
    return {
      total: 0,
      by_status: { success: 0, failed: 0, error: 0, initiated: 0 },
      by_category: {},
      avg_duration_ms: 0,
    };
  }
}

/**
 * Get recent errors for quick debugging
 */
export const getRecentErrors = functions.https.onCall(
  async (data: { limit?: number }, context) => {
    try {
      // Validate admin
      if (!context.auth) {
        throw new functions.https.HttpsError('unauthenticated', 'Authentication required');
      }

      const db = admin.firestore();
      const adminDoc = await db.collection('admins').doc(context.auth.uid).get();

      if (!adminDoc.exists) {
        throw new functions.https.HttpsError('permission-denied', 'Admin access required');
      }

      const limit = data.limit || 50;

      const snapshot = await db
        .collection('strowallet_api_logs')
        .where('status', 'in', ['failed', 'error'])
        .orderBy('timestamp', 'desc')
        .limit(limit)
        .get();

      const errors = snapshot.docs.map(doc => ({
        id: doc.id,
        ...doc.data(),
        timestamp: doc.data().timestamp?.toDate().toISOString(),
      }));

      return {
        success: true,
        errors,
        count: errors.length,
      };
    } catch (error: any) {
      console.error('Error fetching recent errors:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError('internal', error.message);
    }
  }
);
