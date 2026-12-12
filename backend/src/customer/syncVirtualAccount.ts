/**
 * Manually sync virtual account details from Payscribe
 * Use this for users who already have tier 1 but no virtual account saved
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { getCustomerDetails } from '../helpers/payscribeClient';

export const syncVirtualAccount = functions.https.onCall(
  async (data, context) => {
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
      console.log(`🔄 Syncing virtual account for user: ${userId}`);

      // ========================================================================
      // STEP 2: Get User's Payscribe Customer ID
      // ========================================================================
      const db = admin.firestore();
      const userDoc = await db.collection('users').doc(userId).get();

      if (!userDoc.exists || !userDoc.data()?.payscribe_customer_id) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'User does not have a Payscribe customer ID'
        );
      }

      const customerId = userDoc.data()!.payscribe_customer_id;
      const currentTier = userDoc.data()!.payscribe_tier;

      // Check if user is at least tier 1
      if (currentTier !== 'tier1' && currentTier !== 'tier2') {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'User must be tier 1 or higher to have virtual accounts'
        );
      }

      // ========================================================================
      // STEP 3: Fetch Customer Details from Payscribe
      // ========================================================================
      console.log(`📡 Fetching customer details for: ${customerId}`);
      const customerDetails = await getCustomerDetails(customerId);

      console.log(`📦 Customer has ${customerDetails.accounts.length} account(s)`);

      if (customerDetails.accounts.length === 0) {
        throw new functions.https.HttpsError(
          'not-found',
          'No virtual accounts found for this customer. Contact Payscribe support to create one.'
        );
      }

      // ========================================================================
      // STEP 4: Get Active Virtual Account
      // ========================================================================
      const virtualAccount = customerDetails.accounts.find(acc => acc.status === 'active');

      if (!virtualAccount) {
        throw new functions.https.HttpsError(
          'not-found',
          'No active virtual account found. Contact support.'
        );
      }

      console.log(`🏦 Found virtual account: ${virtualAccount.account} (${virtualAccount.bank})`);

      // ========================================================================
      // STEP 5: Save to Firestore
      // ========================================================================
      await db.collection('users').doc(userId).update({
        payscribe_virtual_account: virtualAccount.account,
        payscribe_virtual_account_bank: virtualAccount.bank,
        payscribe_virtual_account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
        payscribe_virtual_account_status: virtualAccount.status,
        payscribe_virtual_account_created_at: admin.firestore.Timestamp.now(),
        updated_at: admin.firestore.Timestamp.now(),
      });

      console.log(`✅ Virtual account synced successfully`);

      // ========================================================================
      // STEP 6: Send Push Notification
      // ========================================================================
      try {
        const fcmToken = userDoc.data()?.fcmToken;
        if (fcmToken) {
          await admin.messaging().send({
            token: fcmToken,
            notification: {
              title: '🎉 Virtual Account Ready!',
              body: `Your account ${virtualAccount.account} is now active`,
            },
            data: {
              type: 'virtual_account_synced',
              account_number: virtualAccount.account,
              bank: virtualAccount.bank,
            },
          });
          console.log('📱 Push notification sent');
        }
      } catch (notifError) {
        console.warn('⚠️ Failed to send notification:', notifError);
      }

      return {
        success: true,
        virtual_account: {
          account_number: virtualAccount.account,
          bank: virtualAccount.bank,
          account_name: `${customerDetails.first_name} ${customerDetails.last_name}`,
          status: virtualAccount.status,
        },
      };

    } catch (error: any) {
      console.error('❌ Error syncing virtual account:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to sync virtual account'
      );
    }
  }
);
