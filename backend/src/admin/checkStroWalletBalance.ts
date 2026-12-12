// Admin Cloud Function: Check StroWallet Balance
// Check merchant wallet balance on StroWallet platform

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import axios from 'axios';

export const checkStroWalletBalance = functions.https.onCall(
  async (data, context) => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to check balance.'
      );
    }

    const userId = context.auth.uid;

    try {
      // Check if user is admin
      const adminDoc = await admin
        .firestore()
        .collection('admins')
        .doc(userId)
        .get();

      if (!adminDoc.exists) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'User does not have admin privileges.'
        );
      }

      const adminData = adminDoc.data();
      const permissions = adminData?.permissions || [];

      // Check system health permission
      if (
        !permissions.includes('viewSystemHealth') &&
        adminData?.role !== 'super_admin'
      ) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'Insufficient permissions to check system health.'
        );
      }

      // Get StroWallet configuration
      const configDoc = await admin
        .firestore()
        .collection('admin_settings')
        .doc('strowallet_config')
        .get();

      if (!configDoc.exists) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'StroWallet configuration not found.'
        );
      }

      const config = configDoc.data();
      const publicKey = config?.public_key;

      if (!publicKey) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'StroWallet public key not configured.'
        );
      }

      // Call StroWallet API
      const response = await axios.get(
        'https://strowallet.com/api/wallet/balance/NGN',
        {
          params: {
            public_key: publicKey,
          },
          timeout: 30000,
        }
      );

      if (response.data.status !== 'success') {
        throw new Error(
          response.data.message || 'Failed to fetch balance from StroWallet'
        );
      }

      const balance = parseFloat(response.data.data.balance || '0');

      // Update cached balance in Firestore
      await admin
        .firestore()
        .collection('system_health')
        .doc('strowallet')
        .set(
          {
            balance: balance,
            last_checked: admin.firestore.FieldValue.serverTimestamp(),
            api_online: true,
            last_error: null,
          },
          { merge: true }
        );

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth.token.email || 'unknown',
          action: 'checkSystemHealth',
          details: {
            balance: balance,
            api_status: 'online',
          },
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
          ip_address: context.rawRequest?.ip || null,
        });

      return {
        success: true,
        balance: balance,
        currency: 'NGN',
        last_checked: new Date().toISOString(),
      };
    } catch (error: any) {
      console.error('Error checking StroWallet balance:', error);

      // Update error status
      try {
        await admin
          .firestore()
          .collection('system_health')
          .doc('strowallet')
          .set(
            {
              last_checked: admin.firestore.FieldValue.serverTimestamp(),
              api_online: false,
              last_error: error.message || 'Unknown error',
            },
            { merge: true }
          );
      } catch (updateError) {
        console.error('Error updating health status:', updateError);
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to check StroWallet balance',
        error.message
      );
    }
  }
);
