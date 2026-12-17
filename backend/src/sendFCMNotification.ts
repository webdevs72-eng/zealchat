import * as functions from './firebase-functions-mock';
import * as admin from 'firebase-admin';

// Initialize Firebase Admin if not already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

/**
 * Cloud Function to send FCM notifications
 * Triggered when a new document is created in the fcm_notifications collection
 * 
 * Includes retry logic: If FCM token is missing, retries up to 2 more times (3 total attempts)
 * with delays to allow time for token registration.
 */
export const sendFCMNotification = functions
  .firestore
  .document('fcm_notifications/{notificationId}')
  .onCreate(async (snapshot: any, context: any) => {
    const data = snapshot.data();
    
    try {
      const {
        user_id,
        fcm_token: initialToken,
        title,
        body,
        type,
        data: payload = {},
      } = data;

      // Retry configuration
      const MAX_ATTEMPTS = 3;
      const RETRY_DELAYS = [0, 2000, 5000]; // ms delays between attempts
      let fcm_token = initialToken;
      let attempt = 0;

      // Retry loop for missing FCM token
      while (attempt < MAX_ATTEMPTS) {
        attempt++;

        // If no token and we have user_id, try to fetch from user document
        if (!fcm_token && user_id) {
          console.log(`Attempt ${attempt}/${MAX_ATTEMPTS}: No FCM token in notification, fetching from user/profile document...`);
          
          try {
            // Try users collection first
            const userDoc = await admin.firestore()
              .collection('users')
              .doc(user_id)
              .get();

            if (userDoc.exists) {
              const userData = userDoc.data();
              fcm_token = userData?.fcm_token || userData?.fcmToken;
              
              if (fcm_token) {
                console.log(`✅ Found FCM token in users collection on attempt ${attempt}`);
              }
            }

            // If not found in users, no need to check profiles (using users only now)
            if (!fcm_token) {
              console.log(`⚠️ Attempt ${attempt}/${MAX_ATTEMPTS}: No FCM token found in users collection`);
            }

            // Update notification document with token if found
            if (fcm_token) {
              await snapshot.ref.update({ fcm_token: fcm_token });
              break; // Exit retry loop
            }
          } catch (fetchError) {
            console.error(`❌ Error fetching user document on attempt ${attempt}:`, fetchError);
          }

          // If still no token and more attempts remain, wait before retrying
          if (!fcm_token && attempt < MAX_ATTEMPTS) {
            const delay = RETRY_DELAYS[attempt];
            console.log(`⏱️ Waiting ${delay}ms before retry ${attempt + 1}...`);
            await new Promise(resolve => setTimeout(resolve, delay));
          }
        } else if (fcm_token) {
          // Token exists, no need to retry
          break;
        } else if (!user_id) {
          // No user_id provided, can't fetch token
          console.error('❌ No FCM token or user_id provided');
          break;
        }
      }

      // Final check after all attempts
      if (!fcm_token) {
        console.error(`❌ No FCM token after ${MAX_ATTEMPTS} attempts`);
        await snapshot.ref.update({ 
          status: 'failed', 
          error: `No FCM token after ${MAX_ATTEMPTS} attempts`,
          attempts: attempt,
        });
        return;
      }

      console.log(`📨 Sending FCM notification to token: ${fcm_token.substring(0, 20)}...`);
      console.log(`Type: ${type}, Title: ${title}`);

      // Construct FCM message
      // IMPORTANT: For incoming_call type, send DATA-ONLY message (no notification field)
      // This ensures the Flutter background handler runs even when app is killed
      const message: admin.messaging.Message = {
        token: fcm_token,
        ...(type !== 'incoming_call' && {
          notification: {
            title: title || 'ZealChat',
            body: body || '',
          },
        }),
        data: {
          ...payload,
          // Include title and body in data for background handler
          title: title || 'ZealChat',
          body: body || '',
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'high',
          ...(type !== 'incoming_call' && {
            notification: {
              channelId: type === 'message' ? 'messages' : 'system',
              priority: 'high',
              sound: 'default',
            },
          }),
        },
        apns: {
          headers: {
            'apns-priority': '10',
          },
          payload: {
            aps: {
              ...(type !== 'incoming_call' && {
                alert: {
                  title: title || 'ZealChat',
                  body: body || '',
                },
              }),
              sound: 'default',
              badge: 1,
              ...(type === 'incoming_call' && {
                'content-available': 1,
              }),
            },
          },
        },
      };

      // Send FCM message
      const response = await admin.messaging().send(message);
      console.log(`✅ Successfully sent FCM: ${response}`);

      // Update status
      await snapshot.ref.update({ 
        status: 'sent', 
        sent_at: admin.firestore.FieldValue.serverTimestamp(),
        message_id: response,
      });

    } catch (error: any) {
      console.error('❌ Error sending FCM:', error);
      await snapshot.ref.update({ 
        status: 'failed', 
        error: error.message || String(error),
        failed_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });

/**
 * Cloud Function to send FCM notifications to topics
 * Triggered when a new document is created in the fcm_topic_notifications collection
 */
export const sendFCMTopicNotification = functions
  .firestore
  .document('fcm_topic_notifications/{notificationId}')
  .onCreate(async (snapshot: any, context: any) => {
    const data = snapshot.data();
    
    try {
      const {
        topic,
        title,
        body,
        data: payload = {},
      } = data;

      if (!topic) {
        console.error('❌ No topic provided');
        await snapshot.ref.update({ status: 'failed', error: 'No topic' });
        return;
      }

      console.log(`📨 Sending FCM notification to topic: ${topic}`);
      console.log(`Title: ${title}`);

      // Construct topic message
      const message: admin.messaging.Message = {
        topic: topic,
        notification: {
          title: title || 'ZealChat',
          body: body || '',
        },
        data: {
          ...payload,
          click_action: 'FLUTTER_NOTIFICATION_CLICK',
        },
        android: {
          priority: 'high',
        },
        apns: {
          headers: {
            'apns-priority': '10',
          },
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      // Send to topic
      const response = await admin.messaging().send(message);
      console.log(`✅ Successfully sent topic FCM: ${response}`);

      // Update status
      await snapshot.ref.update({ 
        status: 'sent', 
        sent_at: admin.firestore.FieldValue.serverTimestamp(),
        message_id: response,
      });

    } catch (error: any) {
      console.error('❌ Error sending topic FCM:', error);
      await snapshot.ref.update({ 
        status: 'failed', 
        error: error.message || String(error),
        failed_at: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  });

/**
 * Optional: Cleanup function to remove old notification requests
 * Runs daily to keep the fcm_notifications collection size manageable
 */
export const cleanupOldNotifications = functions
  .pubsub
  .schedule('every 24 hours')
  // .timeZone('UTC') // Removed for Express compatibility
  .onRun(async (context: any) => {
    console.log('🧹 Starting cleanup of old FCM notifications...');
    
    const oneWeekAgo = admin.firestore.Timestamp.fromDate(
      new Date(Date.now() - 7 * 24 * 60 * 60 * 1000)
    );

    // Cleanup fcm_notifications
    const notificationSnapshot = await admin.firestore()
      .collection('fcm_notifications')
      .where('created_at', '<', oneWeekAgo)
      .get();

    const batch1 = admin.firestore().batch();
    notificationSnapshot.docs.forEach(doc => batch1.delete(doc.ref));
    await batch1.commit();

    console.log(`🗑️ Deleted ${notificationSnapshot.size} old notification requests`);

    // Cleanup fcm_topic_notifications
    const topicSnapshot = await admin.firestore()
      .collection('fcm_topic_notifications')
      .where('created_at', '<', oneWeekAgo)
      .get();

    const batch2 = admin.firestore().batch();
    topicSnapshot.docs.forEach(doc => batch2.delete(doc.ref));
    await batch2.commit();

    console.log(`🗑️ Deleted ${topicSnapshot.size} old topic notification requests`);
    console.log('✅ Cleanup complete!');
  });
