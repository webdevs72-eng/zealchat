/**
 * Send User Registration Notifications
 * 
 * Firestore trigger that sends push notifications to admins
 * when a new user registers on the platform
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

/**
 * Trigger when a new user document is created in 'users' collection
 * Sends notifications to admins with user_registration_notifications enabled
 */
export const onUserRegistration = functions.firestore
  .document('users/{userId}')
  .onCreate(async (snapshot: any, context: any) => {
    try {
      const userId = context.params.userId;
      const userData = snapshot.data();

      console.log(`👤 [USER-REGISTRATION] New user registered: ${userId}`);
      console.log(`📧 User email: ${userData.email}`);
      console.log(`📱 User phone: ${userData.phone_number || 'N/A'}`);

      // Extract user details
      const userName = userData.full_name || userData.display_name || 'New User';
      const userEmail = userData.email || 'No email';
      const userPhone = userData.phone_number || 'No phone';
      const registeredAt = userData.created_at || admin.firestore.Timestamp.now();

      // Get all admins
      const adminsSnapshot = await admin
        .firestore()
        .collection('admins')
        .get();

      if (adminsSnapshot.empty) {
        console.log('ℹ️ No admins found to notify');
        return null;
      }

      console.log(`📊 Found ${adminsSnapshot.size} admin(s)`);

      const notificationPromises: Promise<any>[] = [];

      // Send notification to each admin with user registration notifications enabled
      for (const adminDoc of adminsSnapshot.docs) {
        const adminId = adminDoc.id;
        const adminData = adminDoc.data();
        const notificationPrefs = adminData?.notification_preferences as Record<string, any> | undefined;

        // Check if this admin has user registration notifications enabled
        // Default to true if not set
        const userRegistrationEnabled = notificationPrefs?.user_registration_notifications_enabled !== false;

        if (userRegistrationEnabled) {
          console.log(`📤 Sending registration notification to admin: ${adminId}`);

          // Create in-app notification
          const notificationRef = admin
            .firestore()
            .collection('notifications')
            .doc();

          const notification = {
            id: notificationRef.id,
            user_id: adminId,
            type: 'user_registration',
            title: '👤 New User Registered',
            body: `${userName} just joined ZealChat`,
            data: {
              new_user_id: userId,
              user_name: userName,
              user_email: userEmail,
              user_phone: userPhone,
              registered_at: registeredAt.toDate().toISOString(),
            },
            read: false,
            created_at: admin.firestore.Timestamp.now(),
          };

          notificationPromises.push(notificationRef.set(notification));

          // Send FCM push notification
          const fcmMessage = {
            notification: {
              title: '👤 New User Registered',
              body: `${userName} just joined ZealChat`,
            },
            data: {
              type: 'user_registration',
              new_user_id: userId,
              user_name: userName,
              user_email: userEmail,
              click_action: 'ADMIN_USERS',
            },
            topic: `admin_${adminId}`,
          };

          notificationPromises.push(
            admin.messaging().send(fcmMessage).catch((error) => {
              console.error(`❌ Failed to send FCM to admin ${adminId}:`, error.message);
            })
          );
        } else {
          console.log(`⏭️ Admin ${adminId} has user registration notifications disabled`);
        }
      }

      if (notificationPromises.length > 0) {
        await Promise.all(notificationPromises);
        console.log(`✅ ${notificationPromises.length / 2} user registration notification(s) sent`);
      } else {
        console.log('⏭️ No admins have user registration notifications enabled');
      }

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: 'user_registered',
          details: {
            user_id: userId,
            user_name: userName,
            user_email: userEmail,
            user_phone: userPhone,
            notifications_sent: notificationPromises.length / 2,
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      return null;
    } catch (error: any) {
      console.error('❌ Error sending user registration notifications:', error);

      // Log error
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: 'user_registration_notification_error',
          details: {
            error: error.message,
            stack: error.stack,
            user_id: context.params.userId,
          },
          timestamp: admin.firestore.Timestamp.now(),
        })
        .catch(() => {
          // Silently fail if logging fails
        });

      // Don't throw - let the user registration succeed even if notifications fail
      return null;
    }
  });

export default onUserRegistration;

