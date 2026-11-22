/**
 * Admin Notification Helper
 * 
 * Functions to send notifications to admin users
 */

import * as admin from 'firebase-admin';

export interface AdminNotificationPreferences {
  tier_upgrade_notifications_enabled?: boolean;
  deposit_notifications_enabled?: boolean;
  wallet_deposit_notifications_enabled?: boolean; // Virtual account deposits
  wallet_transfer_notifications_enabled?: boolean; // Bank transfers/withdrawals
  failed_deposit_notifications_enabled?: boolean;
  bill_payment_notifications_enabled?: boolean;
  new_orders_notifications_enabled?: boolean;
  withdrawals_notifications_enabled?: boolean;
  system_alerts_notifications_enabled?: boolean;
  merchant_application_notifications_enabled?: boolean; // Merchant application alerts
}

// Notification types that map to preferences by appending '_notifications_enabled'
export type NotificationType = 
  | 'tier_upgrade'
  | 'deposit'
  | 'wallet_deposit'
  | 'wallet_transfer'
  | 'failed_deposit'
  | 'bill_payment'
  | 'new_orders'
  | 'withdrawals'
  | 'system_alerts'
  | 'merchant_application';

/**
 * Send notification to all admins with specific preference enabled
 */
export async function notifyAdmins(
  notificationType: NotificationType,
  title: string,
  body: string,
  data?: Record<string, string>
): Promise<void> {
  try {
    const db = admin.firestore();
    
    console.log(`📢 Sending ${notificationType} notification to admins...`);

    // Get all admin users
    const adminsSnapshot = await db.collection('admins').get();

    if (adminsSnapshot.empty) {
      console.log('⚠️ No admin users found');
      return;
    }

    const notificationPromises: Promise<void>[] = [];

    for (const adminDoc of adminsSnapshot.docs) {
      const adminUserId = adminDoc.id;

      // Get admin's user document (where notification preferences are stored)
      const userDoc = await db.collection('users').doc(adminUserId).get();
      
      if (!userDoc.exists) {
        console.log(`⚠️ User document not found for admin: ${adminUserId}`);
        continue;
      }

      const userData = userDoc.data()!;

      // Check notification preferences from users collection
      const preferences: AdminNotificationPreferences = 
        userData.notification_preferences || {};

      // Map notificationType to preference key
      const preferenceKey = `${notificationType}_notifications_enabled`;
      
      // Default to true if preference not set
      const shouldNotify = preferences[preferenceKey as keyof AdminNotificationPreferences] !== false;

      if (!shouldNotify) {
        console.log(`⏭️ Skipping admin ${adminUserId} (${notificationType} preference disabled)`);
        continue;
      }

      // Get FCM token
      const fcmToken = userData.fcm_token || userData.fcmToken;

      if (!fcmToken) {
        console.log(`⚠️ No FCM token for admin: ${adminUserId}`);
        continue;
      }

      // Send notification
      const notificationPromise = admin.messaging().send({
        token: fcmToken,
        notification: {
          title,
          body,
        },
        data: {
          type: notificationType,
          admin_notification: 'true',
          ...data,
        },
        android: {
          priority: 'high',
          notification: {
            sound: 'default',
            channelId: 'admin_notifications',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      }).then(() => {
        console.log(`✅ Notification sent to admin: ${adminUserId}`);
      }).catch((error) => {
        console.error(`❌ Failed to send to admin ${adminUserId}:`, error);
        // Don't throw - continue sending to other admins
      });

      notificationPromises.push(notificationPromise);
    }

    await Promise.all(notificationPromises);
    
    console.log(`✅ Sent notifications to ${notificationPromises.length} admins`);
  } catch (error) {
    console.error('❌ Error sending admin notifications:', error);
    // Don't throw - notification failure shouldn't break the main flow
  }
}

/**
 * Update admin notification preferences
 */
export async function updateAdminNotificationPreferences(
  adminId: string,
  preferences: Partial<AdminNotificationPreferences>
): Promise<void> {
  const db = admin.firestore();
  
  await db.collection('admins').doc(adminId).update({
    notification_preferences: preferences,
    updated_at: admin.firestore.FieldValue.serverTimestamp(),
  });
  
  console.log(`✅ Updated notification preferences for admin: ${adminId}`);
}
