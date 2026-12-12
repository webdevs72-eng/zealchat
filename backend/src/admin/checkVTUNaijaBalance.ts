/**
 * Check VTU Naija Wallet Balance
 * 
 * Cloud Function to check the VTU.ng API wallet balance
 * Returns current balance and updates system_health collection
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import axios from 'axios';
import { getVTUToken } from '../helpers/vtuNgClient';

const VTU_BASE_URL = 'https://vtu.ng/wp-json';

interface VTUBalanceResponse {
  balance: number;
  currency: string;
  username?: string;
}

/**
 * Check VTU Naija wallet balance
 */
export const checkVTUNaijaBalance = functions.https.onCall(
  async (data, context) => {
    // Check authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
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
          'User does not have admin privileges'
        );
      }

      console.log('📊 Checking VTU Naija balance...');

      // Get VTU token
      const token = await getVTUToken();

      // Call VTU.ng balance endpoint
      // Note: VTU.ng uses /api/v2/balance endpoint
      const response = await axios.get<VTUBalanceResponse>(
        `${VTU_BASE_URL}/api/v2/balance`,
        {
          headers: {
            'Authorization': `Bearer ${token}`,
            'Content-Type': 'application/json',
          },
        }
      );

      if (!response.data) {
        throw new Error('Invalid response from VTU.ng balance endpoint');
      }

      const balance = parseFloat(String(response.data.balance || (response.data as any).data?.balance || '0'));
      const currency = response.data.currency || 'NGN';

      console.log(`✅ VTU Naija Balance: ${currency} ${balance}`);

      // Update system_health collection
      await admin
        .firestore()
        .collection('system_health')
        .doc('vtu_naija')
        .set(
          {
            balance,
            currency,
            last_checked: admin.firestore.Timestamp.now(),
            last_checked_by: userId,
            status: balance < 5000 ? 'low' : 'healthy',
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
          action: 'check_vtu_balance',
          details: {
            balance,
            currency,
            status: balance < 5000 ? 'low' : 'healthy',
          },
          timestamp: admin.firestore.Timestamp.now(),
        });

      return {
        success: true,
        balance,
        currency,
        status: balance < 5000 ? 'low' : 'healthy',
        threshold: 5000,
      };
    } catch (error: any) {
      console.error('Error checking VTU Naija balance:', error);

      // Log error
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth?.token?.email || 'unknown',
          action: 'check_vtu_balance_error',
          details: {
            error: error.message,
            stack: error.stack,
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to check VTU Naija balance',
        error.message
      );
    }
  }
);

export default checkVTUNaijaBalance;
