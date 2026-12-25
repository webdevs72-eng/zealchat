/**
 * Notification Helper Functions
 * 
 * Helper functions for sending notifications:
 * - Push notifications (FCM)
 * - Email receipts
 * - SMS notifications
 * - Admin alerts
 */

import * as admin from 'firebase-admin';

/**
 * Send push notification to user
 */
export async function sendPushNotification(
  userId: string,
  title: string,
  body: string,
  data?: { [key: string]: string }
): Promise<boolean> {
  try {
    const db = admin.firestore();

    // Get user's FCM tokens
    const userDoc = await db.collection('users').doc(userId).get();

    if (!userDoc.exists) {
      console.error(`User ${userId} not found`);
      return false;
    }

    const fcmToken = userDoc.data()?.fcm_token;

    if (!fcmToken) {
      console.log(`User ${userId} has no FCM token`);
      return false;
    }

    // Send notification
    const message = {
      notification: {
        title,
        body,
      },
      data: data || {},
      token: fcmToken,
    };

    await admin.messaging().send(message);

    console.log(`✅ Push notification sent to user ${userId}`);
    return true;
  } catch (error) {
    console.error('❌ Error sending push notification:', error);
    return false;
  }
}

/**
 * Send transaction success notification
 */
export async function sendTransactionSuccessNotification(
  userId: string,
  billType: string,
  amount: number,
  transactionId: string
): Promise<void> {
  const title = 'Transaction Successful';
  const body = `Your ${billType} purchase of ₦${amount} was successful`;

  await sendPushNotification(userId, title, body, {
    type: 'transaction_success',
    transaction_id: transactionId,
    bill_type: billType,
    amount: amount.toString(),
  });
}

/**
 * Send transaction failed notification
 */
export async function sendTransactionFailedNotification(
  userId: string,
  billType: string,
  amount: number,
  reason: string
): Promise<void> {
  const title = 'Transaction Failed';
  const body = `Your ${billType} purchase of ₦${amount} failed. ${reason}`;

  await sendPushNotification(userId, title, body, {
    type: 'transaction_failed',
    bill_type: billType,
    amount: amount.toString(),
  });
}

/**
 * Send transaction pending notification
 */
export async function sendTransactionPendingNotification(
  userId: string,
  billType: string,
  transactionId: string
): Promise<void> {
  const title = 'Transaction Processing';
  const body = `Your ${billType} transaction is being processed. We'll notify you once completed.`;

  await sendPushNotification(userId, title, body, {
    type: 'transaction_pending',
    transaction_id: transactionId,
    bill_type: billType,
  });
}

/**
 * Send refund notification
 */
export async function sendRefundNotification(
  userId: string,
  amount: number,
  reason: string
): Promise<void> {
  const title = 'Wallet Refunded';
  const body = `₦${amount} has been refunded to your wallet. ${reason}`;

  await sendPushNotification(userId, title, body, {
    type: 'refund',
    amount: amount.toString(),
  });
}

/**
 * Send low balance alert
 */
export async function sendLowBalanceAlert(
  userId: string,
  balance: number
): Promise<void> {
  const title = 'Low Wallet Balance';
  const body = `Your wallet balance is ₦${balance}. Please fund your wallet to continue transactions.`;

  await sendPushNotification(userId, title, body, {
    type: 'low_balance',
    balance: balance.toString(),
  });
}

/**
 * Send admin alert
 */
export async function sendAdminAlert(
  subject: string,
  message: string,
  data?: any
): Promise<void> {
  try {
    const db = admin.firestore();

    // Get all admin users
    const adminsSnapshot = await db
      .collection('users')
      .where('role', '==', 'admin')
      .get();

    if (adminsSnapshot.empty) {
      console.log('No admin users found');
      return;
    }

    // Send notification to each admin
    const promises = adminsSnapshot.docs.map((doc) =>
      sendPushNotification(doc.id, subject, message, {
        type: 'admin_alert',
        ...data,
      })
    );

    await Promise.all(promises);

    console.log(`✅ Admin alert sent to ${adminsSnapshot.size} admins`);
  } catch (error) {
    console.error('❌ Error sending admin alert:', error);
  }
}

/**
 * Send provider failure alert to admin
 */
export async function sendProviderFailureAlert(
  provider: string,
  error: string
): Promise<void> {
  await sendAdminAlert(
    'Payment Provider Failure',
    `The ${provider} provider is experiencing issues: ${error}`,
    {
      provider,
      error,
      timestamp: new Date().toISOString(),
    }
  );
}

/**
 * Send high failure rate alert to admin
 */
export async function sendHighFailureRateAlert(
  billType: string,
  failureRate: number
): Promise<void> {
  await sendAdminAlert(
    'High Transaction Failure Rate',
    `${billType} transactions have a ${failureRate}% failure rate in the last hour`,
    {
      bill_type: billType,
      failure_rate: failureRate.toString(),
    }
  );
}

/**
 * Save notification to database for history
 */
export async function saveNotification(
  userId: string,
  title: string,
  body: string,
  type: string,
  data?: any
): Promise<void> {
  const db = admin.firestore();

  await db.collection('notifications').add({
    user_id: userId,
    title,
    body,
    type,
    data: data || {},
    read: false,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
  });
}

/**
 * Send email receipt (placeholder - implement with email service)
 */
export async function sendEmailReceipt(
  userId: string,
  transactionId: string
): Promise<boolean> {
  // TODO: Implement email sending
  console.log(
    `📧 Email receipt placeholder for user ${userId}, transaction ${transactionId}`
  );
  return true;
}

/**
 * Send SMS notification (placeholder - implement with SMS service)
 */
export async function sendSMSNotification(
  phone: string,
  message: string
): Promise<boolean> {
  // TODO: Implement SMS sending
  console.log(`📱 SMS placeholder to ${phone}: ${message}`);
  return true;
}

/**
 * Batch send notifications
 */
export async function batchSendNotifications(
  notifications: Array<{
    userId: string;
    title: string;
    body: string;
    data?: { [key: string]: string };
  }>
): Promise<{ success: number; failed: number }> {
  let success = 0;
  let failed = 0;

  for (const notification of notifications) {
    const sent = await sendPushNotification(
      notification.userId,
      notification.title,
      notification.body,
      notification.data
    );

    if (sent) {
      success++;
    } else {
      failed++;
    }
  }

  return { success, failed };
}
