/**
 * Get ZealPoint Transactions
 * 
 * Returns user's ZealPoint transaction history
 */

import * as admin from 'firebase-admin';
import {
  GetZealPointTransactionsRequest,
  GetZealPointTransactionsResponse,
  ZealPointTransaction,
} from '../types/zealpoints.types';
import { CallableContext, HttpsError } from '../types/callable.types';

export const getZealPointTransactions = async (
  data: GetZealPointTransactionsRequest,
  context: CallableContext
): Promise<GetZealPointTransactionsResponse> => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const userId = data.user_id || context.auth.uid;
  const limit = data.limit || 50;
  const { start_after, type } = data;

  try {
    const db = admin.firestore();

    let query = db
      .collection('zealpoint_transactions')
      .where('user_id', '==', userId)
      .orderBy('created_at', 'desc')
      .limit(limit + 1); // Fetch one extra to check if there are more

    // Filter by type if provided
    if (type) {
      query = query.where('type', '==', type);
    }

    // Pagination
    if (start_after) {
      const startDoc = await db
        .collection('zealpoint_transactions')
        .doc(start_after)
        .get();
      if (startDoc.exists) {
        query = query.startAfter(startDoc);
      }
    }

    const snapshot = await query.get();

    const transactions: ZealPointTransaction[] = [];
    snapshot.forEach((doc) => {
      if (transactions.length < limit) {
        transactions.push({ id: doc.id, ...doc.data() } as ZealPointTransaction);
      }
    });

    const hasMore = snapshot.size > limit;

    return {
      transactions,
      has_more: hasMore,
    };
  } catch (error: any) {
    console.error(
      `❌ Error getting ZealPoint transactions for user ${userId}:`,
      error
    );

    throw new HttpsError(
      'internal',
      'Failed to get ZealPoint transactions'
    );
  }
};
