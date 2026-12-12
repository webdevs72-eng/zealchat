/**
 * Admin Alert Helper Functions
 * 
 * Handles sending critical alerts to all admins
 */

import * as admin from 'firebase-admin';

const db = admin.firestore();

export interface InsufficientBalanceAlert {
  api_provider: 'VTU.ng' | 'Payscribe';
  user_id: string;
  user_phone?: string;
  transaction_type: string;
  amount: number;
  error_code: string;
  error_message: string;
  transaction_id?: string;
}

/**
 * Send insufficient balance alert to all admins
 */
export async function sendInsufficientBalanceAlert(
  alert: InsufficientBalanceAlert
): Promise<void> {
  try {
    console.log(`🚨 CRITICAL: ${alert.api_provider} Insufficient Balance Alert`);
    console.log(`   User: ${alert.user_phone || alert.user_id}`);
    console.log(`   Amount: ₦${alert.amount}`);
    console.log(`   Type: ${alert.transaction_type}`);
    console.log(`   Error: ${alert.error_message}`);

    // Get all admin users
    const adminsSnapshot = await db.collection('users')
      .where('role', '==', 'admin')
      .get();

    if (adminsSnapshot.empty) {
      console.warn('⚠️ No admin users found to send alert');
      return;
    }

    const adminIds = adminsSnapshot.docs.map(doc => doc.id);
    console.log(`📬 Sending alert to ${adminIds.length} admin(s)`);

    // Create alert document in Firestore for admin dashboard
    const alertData: any = {
      type: 'api_insufficient_balance',
      severity: 'critical',
      api_provider: alert.api_provider,
      user_id: alert.user_id,
      transaction_type: alert.transaction_type,
      amount: alert.amount,
      error_code: alert.error_code,
      error_message: alert.error_message,
      created_at: admin.firestore.Timestamp.now(),
      resolved: false,
      notified_admins: adminIds,
    };
    
    // Only add optional fields if they exist
    if (alert.user_phone) {
      alertData.user_phone = alert.user_phone;
    }
    if (alert.transaction_id) {
      alertData.transaction_id = alert.transaction_id;
    }
    
    await db.collection('admin_alerts').add(alertData);

    // Send push notifications to all admins
    const notificationPromises = adminsSnapshot.docs.map(async (adminDoc) => {
      const adminData = adminDoc.data();
      const fcmToken = adminData.fcm_token || adminData.fcmToken;

      if (!fcmToken) {
        console.log(`⚠️ Admin ${adminDoc.id} has no FCM token`);
        return;
      }

      try {
        await admin.messaging().send({
          token: fcmToken,
          notification: {
            title: `🚨 ${alert.api_provider} Balance Low!`,
            body: `User ${alert.user_phone || alert.user_id} failed to purchase ₦${alert.amount.toLocaleString()} - ${alert.error_code}`,
          },
          data: {
            type: 'api_insufficient_balance',
            api_provider: alert.api_provider,
            user_id: alert.user_id,
            user_identifier: alert.user_phone || alert.user_id,
            amount: alert.amount.toString(),
            transaction_id: alert.transaction_id || '',
          },
          android: {
            priority: 'high',
            notification: {
              sound: 'default',
              channelId: 'critical_alerts',
              priority: 'max',
              defaultSound: true,
              defaultVibrateTimings: true,
            },
          },
          apns: {
            payload: {
              aps: {
                sound: 'default',
                badge: 1,
                contentAvailable: true,
                interruptionLevel: 'critical',
              },
            },
          },
        });

        console.log(`✅ Alert sent to admin ${adminDoc.id}`);
      } catch (error) {
        console.error(`Failed to send alert to admin ${adminDoc.id}:`, error);
      }
    });

    await Promise.allSettled(notificationPromises);
    console.log('✅ Admin alert process completed');
  } catch (error) {
    console.error('Failed to send admin alerts:', error);
    // Don't throw - alert failure shouldn't fail the transaction
  }
}

/**
 * Check if error indicates insufficient API balance
 */
export function isInsufficientBalanceError(
  apiProvider: 'VTU.ng' | 'Payscribe',
  error: any
): boolean {
  if (!error) return false;

  if (apiProvider === 'VTU.ng') {
    // VTU.ng insufficient balance indicators
    // Check response.data.code first (this is where VTU.ng puts the actual error code)
    const code = error.response?.data?.code || error.data?.code || error.code;
    const message = error.response?.data?.message || error.data?.message || error.message || '';
    
    console.log(`Checking VTU.ng insufficient balance: code=${code}, message=${message}`);
    
    return code === 'insufficient_funds' || 
           code === 'wallet_error' ||
           message.toLowerCase().includes('insufficient') ||
           message.toLowerCase().includes('wallet balance') ||
           message.toLowerCase().includes('wallet balance (ngn');
  } else {
    // Payscribe insufficient balance indicators
    const statusCode = error.response?.status || error.status_code;
    const message = error.message || error.response?.data?.message || '';
    const description = error.description || error.response?.data?.description || '';
    
    console.log(`Checking Payscribe insufficient balance: statusCode=${statusCode}, message=${message}`);
    
    return statusCode === 410 ||
           message.toLowerCase().includes('insufficient') ||
           description.toLowerCase().includes('insufficient') ||
           description.toLowerCase().includes('wallet');
  }
}

/**
 * Extract user phone/email from various sources
 */
export async function extractUserPhone(
  userId: string,
  transactionData?: any
): Promise<string | undefined> {
  try {
    const doc = await db.collection('users').doc(userId).get();
    if (doc.exists) {
      const userData = doc.data();
      // Return phone if available, otherwise email, otherwise from transaction data
      return userData?.phone || userData?.phoneNumber || userData?.email || 
             transactionData?.phone || transactionData?.recipient;
    }
    return transactionData?.phone || transactionData?.recipient;
  } catch (error) {
    return transactionData?.phone || transactionData?.recipient;
  }
}

export default {
  sendInsufficientBalanceAlert,
  isInsufficientBalanceError,
  extractUserPhone,
};
