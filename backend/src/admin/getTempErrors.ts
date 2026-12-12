/**
 * Get Temporary Errors Cloud Function
 * 
 * Callable function for admin dashboard to retrieve logged temp errors
 * Allows filtering by error type, severity, resolution status
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import type { firestore } from 'firebase-admin';
import { getUnresolvedErrorCount } from '../helpers/tempErrorLogger';

const db = admin.firestore();

export interface GetTempErrorsRequest {
  limit?: number;
  error_type?: string;
  severity?: 'low' | 'medium' | 'high' | 'critical';
  only_unresolved?: boolean;
  start_date?: string; // ISO string
  end_date?: string; // ISO string
}

export interface GetTempErrorsResponse {
  success: boolean;
  errors: any[];
  total_unresolved: number;
  count: number;
  error?: string;
}

/**
 * Get temp errors for admin dashboard
 */
export const getTempErrors = functions.https.onCall(
  async (data: GetTempErrorsRequest, context): Promise<GetTempErrorsResponse> => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // Verify admin status
    const adminDoc = await db.collection('admins').doc(context.auth.uid).get();
    if (!adminDoc.exists) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'User must be an admin to access this function'
      );
    }

    try {
      const limit = data.limit || 50;
      const errorType = data.error_type;
      const severity = data.severity;
      const onlyUnresolved = data.only_unresolved !== false;
      const startDate = data.start_date ? new Date(data.start_date) : null;
      const endDate = data.end_date ? new Date(data.end_date) : null;

      console.log(`[GET TEMP ERRORS] Admin: ${context.auth.uid}, limit: ${limit}, type: ${errorType}, severity: ${severity}`);

      // Build query
      let query: firestore.Query = db.collection('tempErrors');

      if (onlyUnresolved) {
        query = query.where('resolved', '==', false);
      }

      if (errorType) {
        query = query.where('error_type', '==', errorType);
      }

      if (severity) {
        query = query.where('severity', '==', severity);
      }

      // Date range filtering
      if (startDate) {
        query = query.where('created_at', '>=', admin.firestore.Timestamp.fromDate(startDate));
      }

      if (endDate) {
        query = query.where('created_at', '<=', admin.firestore.Timestamp.fromDate(endDate));
      }

      query = query.orderBy('created_at', 'desc').limit(limit);

      const snapshot = await query.get();
      const errors = snapshot.docs.map((doc) => ({
        id: doc.id,
        ...doc.data(),
      }));

      // Get unresolved count
      const unresolvedCount = await getUnresolvedErrorCount();

      console.log(`[GET TEMP ERRORS] Found ${errors.length} errors, ${unresolvedCount} unresolved`);

      return {
        success: true,
        errors,
        total_unresolved: unresolvedCount,
        count: errors.length,
      };
    } catch (error: any) {
      console.error('[GET TEMP ERRORS] Error:', error);

      return {
        success: false,
        errors: [],
        total_unresolved: 0,
        count: 0,
        error: error.message || 'Failed to fetch temp errors',
      };
    }
  }
);

/**
 * Resolve a temp error
 */
export const resolveTempError = functions.https.onCall(
  async (data: { error_id: string; notes: string }, context) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    // Verify admin status
    const adminDoc = await db.collection('admins').doc(context.auth.uid).get();
    if (!adminDoc.exists) {
      throw new functions.https.HttpsError(
        'permission-denied',
        'User must be an admin to access this function'
      );
    }

    try {
      const { error_id, notes } = data;

      if (!error_id) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'error_id is required'
        );
      }

      console.log(`[RESOLVE TEMP ERROR] Admin: ${context.auth.uid}, Error: ${error_id}`);

      await db.collection('tempErrors').doc(error_id).update({
        resolved: true,
        resolved_at: admin.firestore.Timestamp.now(),
        resolved_by: context.auth.uid,
        resolution_notes: notes || '',
      });

      return {
        success: true,
        message: 'Error marked as resolved',
      };
    } catch (error: any) {
      console.error('[RESOLVE TEMP ERROR] Error:', error);

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to resolve error'
      );
    }
  }
);

/**
 * Get error statistics for admin dashboard
 */
export const getTempErrorStats = functions.https.onCall(async (data, context) => {
  // Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  // Verify admin status
  const adminDoc = await db.collection('admins').doc(context.auth.uid).get();
  if (!adminDoc.exists) {
    throw new functions.https.HttpsError(
      'permission-denied',
      'User must be an admin to access this function'
    );
  }

  try {
    console.log(`[GET TEMP ERROR STATS] Admin: ${context.auth.uid}`);

    // Get total unresolved count
    const unresolvedSnapshot = await db
      .collection('tempErrors')
      .where('resolved', '==', false)
      .count()
      .get();
    const totalUnresolved = unresolvedSnapshot.data().count;

    // Get count by severity
    const severityStats = {
      critical: 0,
      high: 0,
      medium: 0,
      low: 0,
    };

    for (const severity of Object.keys(severityStats)) {
      const snapshot = await db
        .collection('tempErrors')
        .where('resolved', '==', false)
        .where('severity', '==', severity)
        .count()
        .get();
      severityStats[severity as keyof typeof severityStats] = snapshot.data().count;
    }

    // Get count by error type
    const typeSnapshot = await db
      .collection('tempErrors')
      .where('resolved', '==', false)
      .select()
      .get();

    const typeStats: Record<string, number> = {};
    typeSnapshot.docs.forEach((doc) => {
      const errorType = doc.data().error_type;
      typeStats[errorType] = (typeStats[errorType] || 0) + 1;
    });

    return {
      success: true,
      stats: {
        total_unresolved: totalUnresolved,
        by_severity: severityStats,
        by_type: typeStats,
      },
    };
  } catch (error: any) {
    console.error('[GET TEMP ERROR STATS] Error:', error);

    throw new functions.https.HttpsError(
      'internal',
      error.message || 'Failed to fetch error statistics'
    );
  }
});
