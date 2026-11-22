/**
 * Send Announcement Cloud Function
 * 
 * Sends push notifications and creates announcement records
 * Supports: all users, admins, merchants, regular users
 * Features: text/image, scheduling, pinned on shops tab
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';

interface SendAnnouncementData {
  title: string;
  message: string;
  imageUrl?: string;
  recipients: 'all_users' | 'admins' | 'merchants' | 'regular_users';
  isPinned?: boolean;
  scheduleTime?: string; // ISO 8601 timestamp
  repeatInterval?: 'once' | 'daily' | 'weekly' | 'monthly';
}

export const sendAnnouncement = functions.https.onCall(
  async (data: SendAnnouncementData, context) => {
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

      const {
        title,
        message,
        imageUrl,
        recipients,
        isPinned = false,
        scheduleTime,
        repeatInterval = 'once',
      } = data;

      // Validate required fields
      if (!title || !message) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Title and message are required'
        );
      }

      if (!['all_users', 'admins', 'merchants', 'regular_users'].includes(recipients)) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Invalid recipients value'
        );
      }

      console.log(`📢 Creating announcement for: ${recipients}`);

      // Create announcement document
      const announcementRef = await admin
        .firestore()
        .collection('announcements')
        .add({
          title,
          message,
          image_url: imageUrl || null,
          recipients,
          is_pinned: isPinned,
          schedule_time: scheduleTime ? admin.firestore.Timestamp.fromDate(new Date(scheduleTime)) : null,
          repeat_interval: repeatInterval,
          status: scheduleTime ? 'scheduled' : 'sent',
          sent_at: scheduleTime ? null : admin.firestore.Timestamp.now(),
          created_by: userId,
          created_by_email: context.auth.token.email || 'unknown',
          created_at: admin.firestore.Timestamp.now(),
          read_by: [],
          dismissed_by: [],
        });

      // If scheduled, don't send immediately
      if (scheduleTime) {
        console.log(`⏰ Announcement scheduled for: ${scheduleTime}`);
        
        // Log activity
        await admin
          .firestore()
          .collection('admin_activity_logs')
          .add({
            admin_id: userId,
            admin_email: context.auth.token.email || 'unknown',
            action: 'schedule_announcement',
            details: {
              announcement_id: announcementRef.id,
              title,
              recipients,
              schedule_time: scheduleTime,
              repeat_interval: repeatInterval,
            },
            timestamp: admin.firestore.Timestamp.now(),
          });

        return {
          success: true,
          announcement_id: announcementRef.id,
          status: 'scheduled',
          schedule_time: scheduleTime,
        };
      }

      // Send notification immediately via FCM topics
      const topicName = recipients; // Topics: all_users, admins, merchants, regular_users

      const payload: admin.messaging.Message = {
        topic: topicName,
        notification: {
          title,
          body: message,
        },
        data: {
          type: 'announcement',
          announcement_id: announcementRef.id,
          is_pinned: isPinned.toString(),
          recipients,
          ...(imageUrl && { image_url: imageUrl }),
        },
        android: {
          priority: 'high',
          notification: {
            channelId: 'announcements',
            priority: 'high',
            defaultSound: true,
            defaultVibrateTimings: true,
            ...(imageUrl && { imageUrl }), // For Android: use imageUrl field
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
              ...(imageUrl && { 'mutable-content': 1 }), // Required for iOS images
            },
          },
          ...(imageUrl && {
            fcmOptions: {
              imageUrl, // For iOS: use fcmOptions.imageUrl (note: different casing than Android)
            },
          }),
        },
        ...(imageUrl && {
          webpush: {
            headers: {
              image: imageUrl, // For Web: use headers.image
            },
          },
        }),
      };

      console.log(`📤 Sending notification to topic: ${topicName}`);
      const messagingResponse = await admin.messaging().send(payload);
      console.log(`✅ Notification sent: ${messagingResponse}`);

      // Update announcement status
      await announcementRef.update({
        fcm_message_id: messagingResponse,
        sent_at: admin.firestore.Timestamp.now(),
      });

      // Log activity
      await admin
        .firestore()
        .collection('admin_activity_logs')
        .add({
          admin_id: userId,
          admin_email: context.auth.token.email || 'unknown',
          action: 'send_announcement',
          details: {
            announcement_id: announcementRef.id,
            title,
            recipients,
            is_pinned: isPinned,
            fcm_message_id: messagingResponse,
          },
          timestamp: admin.firestore.Timestamp.now(),
        });

      return {
        success: true,
        announcement_id: announcementRef.id,
        status: 'sent',
        fcm_message_id: messagingResponse,
        recipients_topic: topicName,
      };
    } catch (error: any) {
      console.error('Error sending announcement:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to send announcement',
        error.message
      );
    }
  }
);

export default sendAnnouncement;
