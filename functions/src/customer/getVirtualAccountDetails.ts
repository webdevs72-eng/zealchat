/**
 * Get Virtual Account Details
 * 
 * Callable function to fetch customer's virtual account information
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { getCustomerDetails } from '../helpers/payscribeClient';

interface GetVirtualAccountResponse {
  success: boolean;
  has_virtual_account: boolean;
  virtual_account?: {
    account_number: string;
    bank: string;
    account_name: string;
    currency: string;
    status: string;
  };
  tier: string;
  error?: string;
}

export const getVirtualAccountDetails = functions.https.onCall(
  async (data: any, context): Promise<GetVirtualAccountResponse> => {
    try {
      // ========================================================================
      // STEP 1: Validate Authentication
      // ========================================================================
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }

      const userId = context.auth.uid;

      console.log(`🔍 Fetching virtual account for user: ${userId}`);

      // ========================================================================
      // STEP 2: Get User Document
      // ========================================================================
      const db = admin.firestore();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists) {
        throw new functions.https.HttpsError(
          'not-found',
          'User not found'
        );
      }

      const userData = userDoc.data()!;
      const customerId = userData.payscribe_customer_id;
      const tier = userData.payscribe_tier || 'tier0';

      if (!customerId) {
        return {
          success: true,
          has_virtual_account: false,
          tier: 'tier0',
        };
      }

      // ========================================================================
      // STEP 3: Check if Already Cached
      // ========================================================================
      if (userData.payscribe_virtual_account) {
        console.log(`✅ Virtual account cached: ${userData.payscribe_virtual_account}`);
        return {
          success: true,
          has_virtual_account: true,
          virtual_account: {
            account_number: userData.payscribe_virtual_account,
            bank: userData.payscribe_virtual_account_bank || '9psp',
            account_name: userData.payscribe_virtual_account_name || 
              `${userData.firstName} ${userData.lastName}`,
            currency: 'NGN',
            status: 'active',
          },
          tier,
        };
      }

      // ========================================================================
      // STEP 4: Fetch from Payscribe API
      // ========================================================================
      console.log('🌐 Fetching customer details from Payscribe...');

      const customerDetails = await getCustomerDetails(customerId);

      // Find active virtual account
      const virtualAccount = customerDetails.accounts.find(acc => acc.status === 'active');

      if (!virtualAccount) {
        console.log(`⚠️ No virtual account found for tier: ${tier}`);
        return {
          success: true,
          has_virtual_account: false,
          tier,
        };
      }

      console.log(`✅ Virtual account found: ${virtualAccount.account}`);

      // ========================================================================
      // STEP 5: Cache in Firestore
      // ========================================================================
      await db.collection('users').doc(userId).update({
        payscribe_virtual_account: virtualAccount.account,
        payscribe_virtual_account_bank: virtualAccount.bank,
        payscribe_virtual_account_name: 
          `${customerDetails.first_name} ${customerDetails.last_name}`,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log(`💾 Cached virtual account in Firestore`);

      return {
        success: true,
        has_virtual_account: true,
        virtual_account: {
          account_number: virtualAccount.account,
          bank: virtualAccount.bank,
          account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
          currency: virtualAccount.currency,
          status: virtualAccount.status,
        },
        tier,
      };
    } catch (error: any) {
      console.error('❌ Error fetching virtual account:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to fetch virtual account'
      );
    }
  }
);
