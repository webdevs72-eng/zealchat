/**
 * Merchant Application Notifications
 * 
 * Firestore triggers that send push notifications:
 * 1. When a user submits a merchant application (approval_status: pending)
 * 2. When an admin approves/rejects a merchant application
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import { notifyAdmins } from '../helpers/adminNotificationHelper';

// Initialize Firebase Admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

/**
 * Trigger when a merchant document is created/updated with approval_status: pending
 * Sends notifications to admins with merchant_application_notifications enabled
 * Covers both new applications and re-applications (rejected -> pending)
 */
export const onMerchantApplicationSubmitted = functions.firestore
  .document('merchants/{merchantId}')
  .onWrite(async (change: any, context: any) => {
    try {
      const merchantId = context.params.merchantId;
      const beforeData = change.before.data();
      const afterData = change.after.data();

      // Only trigger if status is now pending
      if (afterData?.approval_status !== 'pending') {
        console.log(`ℹ️ Merchant ${merchantId} status is ${afterData?.approval_status}, skipping notification`);
        return null;
      }

      // Skip if it was already pending before (no status change to pending)
      if (beforeData?.approval_status === 'pending') {
        console.log(`ℹ️ Merchant ${merchantId} was already pending, skipping notification`);
        return null;
      }

      console.log(`🏪 [MERCHANT-APP] New merchant application submitted: ${merchantId}`);

      const businessName = afterData.business_name || afterData.store_name || 'Unknown Business';
      const userId = afterData.user_id;
      const userEmail = afterData.business_email || afterData.email || 'No email';
      const userPhone = afterData.business_phone || afterData.phone || 'No phone';
      const categoryId = afterData.category_id;
      const submittedAt = afterData.submitted_at || afterData.created_at || admin.firestore.Timestamp.now();

      // Notify admins with merchant application notifications enabled
      await notifyAdmins(
        'merchant_application',
        '🏪 New Merchant Application',
        `${businessName} has applied to become a merchant`,
        {
          merchant_id: merchantId,
          business_name: businessName,
          user_id: userId || '',
          user_email: userEmail,
          user_phone: userPhone,
          category_id: categoryId || '',
          submitted_at: submittedAt.toDate().toISOString(),
          click_action: 'ADMIN_MERCHANTS',
        }
      );

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: 'merchant_application_submitted',
          details: {
            merchant_id: merchantId,
            business_name: businessName,
            user_id: userId,
            notifications_sent: true,
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      return null;
    } catch (error: any) {
      console.error('❌ Error sending merchant application notifications:', error);

      // Log error
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: 'merchant_application_notification_error',
          details: {
            error: error.message,
            stack: error.stack,
            merchant_id: context.params.merchantId,
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      // Don't throw - let the merchant application succeed even if notifications fail
      return null;
    }
  });

/**
 * Trigger when a merchant document is updated with approval_status change
 * Sends FCM to the user when approved/rejected
 */
export const onMerchantApplicationReviewed = functions.firestore
  .document('merchants/{merchantId}')
  .onUpdate(async (snapshot: any, context: any) => {
    try {
      const merchantId = context.params.merchantId;
      const beforeData = snapshot.before.data();
      const afterData = snapshot.after.data();

      const beforeStatus = beforeData?.approval_status;
      const afterStatus = afterData?.approval_status;

      // Only trigger if status changed to approved or rejected
      if (beforeStatus === afterStatus || 
          (afterStatus !== 'approved' && afterStatus !== 'rejected')) {
        return null;
      }

      console.log(`🏪 [MERCHANT-APP] Merchant ${merchantId} status changed: ${beforeStatus} -> ${afterStatus}`);

      const businessName = afterData.business_name || afterData.store_name || 'Unknown Business';
      const userId = afterData.user_id;
      const rejectionReason = afterData.rejection_reason;

      if (!userId) {
        console.log(`⚠️ No user_id found for merchant ${merchantId}`);
        return null;
      }

      // Prepare notification content based on status
      let title: string;
      let body: string;
      let notificationType: string;

      if (afterStatus === 'approved') {
        title = '✅ Merchant Application Approved!';
        body = `Congratulations! Your application for "${businessName}" has been approved. You can now access the Merchant Dashboard.`;
        notificationType = 'merchant_approved';
      } else {
        title = '❌ Merchant Application Rejected';
        body = `Your application for "${businessName}" was not approved. ${rejectionReason ? `Reason: ${rejectionReason}` : 'Please check the application status screen for details.'}`;
        notificationType = 'merchant_rejected';
      }

      // Get user's FCM token
      const userDoc = await admin.firestore().collection('users').doc(userId).get();
      if (!userDoc.exists) {
        console.log(`⚠️ User document not found for user: ${userId}`);
        return null;
      }

      const userData = userDoc.data()!;
      const fcmToken = userData.fcm_token || userData.fcmToken;

      // Create in-app notification
      const notificationRef = admin.firestore().collection('notifications').doc();
      const notification = {
        id: notificationRef.id,
        user_id: userId,
        type: notificationType,
        title,
        body,
        data: {
          merchant_id: merchantId,
          business_name: businessName,
          status: afterStatus,
          rejection_reason: rejectionReason || '',
          click_action: 'MERCHANT_APPLICATION_STATUS',
        },
        read: false,
        created_at: admin.firestore.Timestamp.now(),
      };

      await notificationRef.set(notification);

      // Send FCM push notification if token exists
      if (fcmToken) {
        try {
          const fcmMessage = {
            token: fcmToken,
            notification: {
              title,
              body,
            },
            data: {
              type: notificationType,
              merchant_id: merchantId,
              business_name: businessName,
              status: afterStatus,
              rejection_reason: rejectionReason || '',
              click_action: 'MERCHANT_APPLICATION_STATUS',
            },
            android: {
              priority: 'high' as const,
              notification: {
                sound: 'default',
                channelId: 'merchant_notifications',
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
          };

          await admin.messaging().send(fcmMessage);
          console.log(`✅ Merchant application ${afterStatus} notification sent to user: ${userId}`);
        } catch (fcmError: any) {
          console.error(`❌ Failed to send FCM to user ${userId}:`, fcmError.message);
        }
      } else {
        console.log(`⚠️ No FCM token for user: ${userId}`);
      }

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: `merchant_application_${afterStatus}`,
          details: {
            merchant_id: merchantId,
            business_name: businessName,
            user_id: userId,
            rejection_reason: rejectionReason || '',
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      return null;
    } catch (error: any) {
      console.error('❌ Error sending merchant application review notification:', error);

      // Log error
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: 'merchant_application_review_notification_error',
          details: {
            error: error.message,
            stack: error.stack,
            merchant_id: context.params.merchantId,
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      return null;
    }
  });

export default { onMerchantApplicationSubmitted, onMerchantApplicationReviewed };
