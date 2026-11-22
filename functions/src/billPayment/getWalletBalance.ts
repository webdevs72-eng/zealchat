/**
 * Get Wallet Balance Cloud Function
 * 
 * Callable function that returns the user's current wallet balance
 */

import * as functions from 'firebase-functions';
import { getWalletBalance as getBalance } from '../helpers/databaseHelpers';
import { GetWalletBalanceCallableResponse } from '../types/stroWallet.types';

// ============================================================================
// GET WALLET BALANCE
// ============================================================================

/**
 * Get wallet balance for authenticated user
 * 
 * @param data - Empty object (no parameters required)
 * @param context - Firebase auth context
 * @returns Wallet balance or error
 */
export const getWalletBalance = functions.https.onCall(
  async (
    data: any,
    context: functions.https.CallableContext
  ): Promise<GetWalletBalanceCallableResponse> => {
    try {
      // ========================================================================
      // STEP 1: Authentication Check
      // ========================================================================
      if (!context.auth) {
        console.error('Unauthenticated request to getWalletBalance');
        return {
          success: false,
          error: 'Authentication required',
        };
      }

      const userId = context.auth.uid;

      // ========================================================================
      // STEP 2: Get Wallet Balance
      // ========================================================================
      const balance = await getBalance(userId);

      console.log(`Wallet balance retrieved: userId=${userId}, balance=₦${balance}`);

      // ========================================================================
      // STEP 3: Return Success Response
      // ========================================================================
      return {
        success: true,
        balance,
        currency: 'NGN',
      };

    } catch (error: any) {
      console.error('Error in getWalletBalance:', error);

      return {
        success: false,
        error: error.message || 'Failed to retrieve wallet balance',
      };
    }
  }
);

// ============================================================================
// EXPORTS
// ============================================================================

export default getWalletBalance;
