/**
 * Get ZealPoint Balance
 * 
 * Returns user's ZealPoint balance and statistics
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import {
  GetZealPointBalanceRequest,
  GetZealPointBalanceResponse,
} from '../types/zealpoints.types';
import { getUserBalance, initializeUserBalance } from '../helpers/zealpointHelper';

export const getZealPointBalance = functions.https.onCall(
  async (
    data: GetZealPointBalanceRequest,
    context
  ): Promise<GetZealPointBalanceResponse> => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = data.user_id || context.auth.uid;

    try {
      const db = admin.firestore();

      let balance = await getUserBalance(db, userId);

      // Initialize if doesn't exist
      if (!balance) {
        balance = await initializeUserBalance(db, userId);
      }

      return {
        balance: balance.balance,
        total_earned: balance.total_earned,
        total_spent: balance.total_spent,
        total_gifted: balance.total_gifted,
      };
    } catch (error: any) {
      functions.logger.error(
        `❌ Error getting ZealPoint balance for user ${userId}:`,
        error
      );

      throw new functions.https.HttpsError(
        'internal',
        'Failed to get ZealPoint balance'
      );
    }
  }
);
