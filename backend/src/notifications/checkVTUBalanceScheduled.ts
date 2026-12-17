/**
 * Scheduled VTU Naija Balance Checker
 * 
 * Runs every hour to check VTU.ng balance
 * Sends push notifications to admins if balance is below ₦5,000
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import axios from 'axios';
import { getVTUToken } from '../helpers/vtuNgClient';

const VTU_BASE_URL = 'https://vtu.ng/wp-json';
const LOW_BALANCE_THRESHOLD = 5000;

/**
 * Business logic for checking VTU balance
 * Extracted for use in both scheduled functions and HTTP endpoints
 */
export async function checkVTUBalanceLogic(): Promise<void> {
  try {
    console.log('⏰ [SCHEDULED] Checking VTU Naija balance...');

    // Get VTU token
    const token = await getVTUToken();

    // Call VTU.ng balance endpoint
    const response = await axios.get(
      `${VTU_BASE_URL}/api/v2/balance`,
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );

    const balance = parseFloat(response.data.balance || response.data.data?.balance || '0');
    const currency = response.data.currency || 'NGN';

    console.log(`✅ VTU Naija Balance: ${currency} ${balance.toLocaleString()}`);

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
          last_checked_by: 'system',
          status: balance < LOW_BALANCE_THRESHOLD ? 'low' : 'healthy',
        },
        { merge: true }
      );

    // If balance is low, send notifications to admins
    if (balance < LOW_BALANCE_THRESHOLD) {
      console.warn(`⚠️ VTU Balance is low: ${currency} ${balance.toLocaleString()}`);
      await sendLowBalanceNotifications(balance, currency);
    } else {
      console.log('✅ VTU Balance is healthy');
    }
  } catch (error: any) {
    console.error('❌ Error checking VTU balance:', error);

    // Log error
    await admin
      .firestore()
      .collection('admin_activity_logs')
      .add({
        admin_id: 'system',
        admin_email: 'system@zealchat.app',
        action: 'scheduled_vtu_balance_check_error',
        details: {
          error: error.message,
          stack: error.stack,
        },
        timestamp: admin.firestore.Timestamp.now(),
      })
      .catch(() => {
        // Silently fail if logging fails
      });

    throw error; // Re-throw for HTTP endpoint error handling
  }
}

/**
 * Scheduled function that runs every hour
 * Checks VTU balance and alerts admins if low
 */
export const checkVTUBalanceScheduled = functions.pubsub
  .schedule('every 1 hours')
  // .timeZone('Africa/Lagos') // Removed for Express compatibility
  .onRun(async (context: any) => {
    try {
      await checkVTUBalanceLogic();
      return null;
    } catch (error) {
      // Don't throw error - let the function succeed so it runs again
      return null;
    }
  });

/**
 * Send low balance notifications to admins
 */
async function sendLowBalanceNotifications(balance: number, currency: string) {
  try {
    // Get all admins
    const adminsSnapshot = await admin
      .firestore()
      .collection('admins')
      .get();

    if (adminsSnapshot.empty) {
      console.log('No admins found to notify');
      return;
    }

    const notificationPromises: Promise<any>[] = [];

    // Send notification to each admin with VTU balance alerts enabled
    for (const adminDoc of adminsSnapshot.docs) {
      const adminId = adminDoc.id;
      const adminData = adminDoc.data();
      const notificationPrefs = adminData?.notification_preferences as Record<string, any> | undefined;

      // Check if this admin has VTU balance notifications enabled
      const vtuBalanceEnabled = notificationPrefs?.vtu_balance_notifications_enabled !== false; // Default to true

      if (vtuBalanceEnabled) {
        console.log(`📤 Sending VTU balance alert to admin: ${adminId}`);

        // Create in-app notification
        const notificationRef = admin
          .firestore()
          .collection('notifications')
          .doc();

        const notification = {
          id: notificationRef.id,
          user_id: adminId,
          type: 'vtu_low_balance',
          title: '⚠️ VTU Balance Low',
          body: `VTU.ng wallet balance is ${currency} ${balance.toLocaleString()}. Please top up to avoid service disruption.`,
          data: {
            balance: balance.toString(),
            currency,
            threshold: LOW_BALANCE_THRESHOLD.toString(),
          },
          read: false,
          created_at: admin.firestore.Timestamp.now(),
        };

        notificationPromises.push(notificationRef.set(notification));

        // Send FCM push notification
        const fcmMessage = {
          notification: {
            title: '⚠️ VTU Balance Low',
            body: `VTU.ng wallet balance is ${currency} ${balance.toLocaleString()}`,
          },
          data: {
            type: 'vtu_low_balance',
            balance: balance.toString(),
            currency,
            threshold: LOW_BALANCE_THRESHOLD.toString(),
            click_action: 'ADMIN_DASHBOARD',
          },
          topic: `admin_${adminId}`,
        };

        notificationPromises.push(
          admin.messaging().send(fcmMessage).catch((error) => {
            console.error(`Failed to send FCM to admin ${adminId}:`, error);
          })
        );
      }
    }

    if (notificationPromises.length > 0) {
      await Promise.all(notificationPromises);
      console.log(`✅ ${notificationPromises.length / 2} VTU balance notification(s) sent`);
    } else {
      console.log('⏭️ No admins have VTU balance notifications enabled');
    }
  } catch (error) {
    console.error('Error sending VTU balance notifications:', error);
  }
}

export default checkVTUBalanceScheduled;
