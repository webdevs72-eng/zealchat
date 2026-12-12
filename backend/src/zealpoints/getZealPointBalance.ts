/**
 * Get ZealPoint Balance
 * 
 * Returns user's ZealPoint balance and statistics
 */

import * as admin from 'firebase-admin';
import {
  GetZealPointBalanceRequest,
  GetZealPointBalanceResponse,
} from '../types/zealpoints.types';
import { getUserBalance, initializeUserBalance } from '../helpers/zealpointHelper';
import { CallableContext, HttpsError } from '../types/callable.types';

export const getZealPointBalance = async (
  data: GetZealPointBalanceRequest,
  context: CallableContext
): Promise<GetZealPointBalanceResponse> => {
  // Check authentication
  if (!context.auth) {
    throw new HttpsError(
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
    console.error(
      `❌ Error getting ZealPoint balance for user ${userId}:`,
      error
    );

    throw new HttpsError(
      'internal',
      'Failed to get ZealPoint balance'
    );
  }
};
