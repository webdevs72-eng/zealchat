/**
 * Process Scheduled Announcements
 * 
 * Runs every minute to check for pending scheduled announcements
 * Sends notifications when schedule_time is reached
 * Handles repeat intervals: once, daily, weekly, monthly
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';

export const processScheduledAnnouncements = functions.pubsub
  .schedule('every 1 minutes')
  .onRun(async (context) => {
    const now = admin.firestore.Timestamp.now();

    try {
      console.log('⏰ Checking for scheduled announcements...');

      // Query scheduled announcements that are due
      const scheduledSnapshot = await admin
        .firestore()
        .collection('announcements')
        .where('status', '==', 'scheduled')
        .where('schedule_time', '<=', now)
        .get();

      if (scheduledSnapshot.empty) {
        console.log('📭 No scheduled announcements due');
        return null;
      }

      console.log(`📬 Found ${scheduledSnapshot.size} announcements to send`);

      const sendPromises = scheduledSnapshot.docs.map(async (doc) => {
        const announcement = doc.data();
        const announcementId = doc.id;

        try {
          const {
            title,
            message,
            image_url,
            recipients,
            is_pinned,
            repeat_interval,
            schedule_time,
          } = announcement;

          console.log(`📤 Sending announcement: ${title} to ${recipients}`);

          // Send notification via FCM topic
          const payload: admin.messaging.Message = {
            topic: recipients,
            notification: {
              title,
              body: message,
            },
            data: {
              type: 'announcement',
              announcement_id: announcementId,
              is_pinned: is_pinned?.toString() || 'false',
              recipients,
              ...(image_url && { image_url }),
            },
            android: {
              priority: 'high',
              notification: {
                channelId: 'announcements',
                priority: 'high',
                defaultSound: true,
                defaultVibrateTimings: true,
                ...(image_url && { imageUrl: image_url }), // For Android: use imageUrl field
              },
            },
            apns: {
              payload: {
                aps: {
                  sound: 'default',
                  badge: 1,
                  ...(image_url && { 'mutable-content': 1 }), // Required for iOS images
                },
              },
              ...(image_url && {
                fcmOptions: {
                  imageUrl: image_url, // For iOS: use fcmOptions.imageUrl
                },
              }),
            },
            ...(image_url && {
              webpush: {
                headers: {
                  image: image_url, // For Web: use headers.image
                },
              },
            }),
          };

          const messagingResponse = await admin.messaging().send(payload);
          console.log(`✅ Sent: ${messagingResponse}`);

          // Calculate next schedule time if repeating
          let nextScheduleTime = null;
          if (repeat_interval !== 'once') {
            const currentTime = schedule_time.toDate();
            
            if (repeat_interval === 'daily') {
              currentTime.setDate(currentTime.getDate() + 1);
              nextScheduleTime = admin.firestore.Timestamp.fromDate(currentTime);
            } else if (repeat_interval === 'weekly') {
              currentTime.setDate(currentTime.getDate() + 7);
              nextScheduleTime = admin.firestore.Timestamp.fromDate(currentTime);
            } else if (repeat_interval === 'monthly') {
              currentTime.setMonth(currentTime.getMonth() + 1);
              nextScheduleTime = admin.firestore.Timestamp.fromDate(currentTime);
            }
          }

          // Update announcement status
          if (nextScheduleTime) {
            // Keep scheduled, update to next time
            await doc.ref.update({
              schedule_time: nextScheduleTime,
              last_sent_at: admin.firestore.Timestamp.now(),
              fcm_message_id: messagingResponse,
              send_count: admin.firestore.FieldValue.increment(1),
            });
            console.log(`🔄 Rescheduled for: ${nextScheduleTime.toDate()}`);
          } else {
            // Mark as sent (one-time announcement)
            await doc.ref.update({
              status: 'sent',
              sent_at: admin.firestore.Timestamp.now(),
              fcm_message_id: messagingResponse,
            });
            console.log('✅ Marked as sent (one-time)');
          }

          return { success: true, announcementId };
        } catch (error: any) {
          console.error(`❌ Error sending announcement ${announcementId}:`, error);
          
          // Update with error status
          await doc.ref.update({
            status: 'failed',
            error_message: error.message,
            failed_at: admin.firestore.Timestamp.now(),
          });

          return { success: false, announcementId, error: error.message };
        }
      });

      const results = await Promise.all(sendPromises);
      const successCount = results.filter((r) => r.success).length;
      const failedCount = results.filter((r) => !r.success).length;

      console.log(`✅ Sent: ${successCount}, ❌ Failed: ${failedCount}`);

      return { success: true, sent: successCount, failed: failedCount };
    } catch (error: any) {
      console.error('Error processing scheduled announcements:', error);
      return { success: false, error: error.message };
    }
  });

export default processScheduledAnnouncements;
