/**
 * Test FCM Announcement Notification
 * 
 * This script creates a test announcement in Firestore which will trigger
 * the Cloud Function to send FCM to all subscribed users.
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./android/app/google-services.json');

admin.initializeApp({
  credential: admin.credential.cert({
    projectId: serviceAccount.project_info.project_id,
    clientEmail: `firebase-adminsdk-4h9kf@${serviceAccount.project_info.project_id}.iam.gserviceaccount.com`,
    privateKey: "-----BEGIN PRIVATE KEY-----\n...\n-----END PRIVATE KEY-----\n" // Placeholder
  })
});

const db = admin.firestore();

async function sendTestAnnouncement() {
  try {
    console.log('🚀 Creating test FCM topic notification...\n');

    // Create FCM topic notification request
    const notificationRef = await db.collection('fcm_topic_notifications').add({
      topic: 'announcements',
      title: '🔔 Test FCM Notification',
      body: 'This is a test announcement from Cloud Functions. If you see this, FCM is working perfectly!',
      data: {
        type: 'announcement',
        announcement_id: 'test_' + Date.now(),
        priority: 'high',
        target_audience: 'all',
        click_action: 'FLUTTER_NOTIFICATION_CLICK',
      },
      status: 'pending',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });

    console.log('✅ Test notification created with ID:', notificationRef.id);
    console.log('📍 Document path: fcm_topic_notifications/' + notificationRef.id);
    console.log('\n⏳ Waiting for Cloud Function to process...\n');

    // Wait and check status
    setTimeout(async () => {
      const doc = await notificationRef.get();
      const data = doc.data();
      
      console.log('📊 Status:', data.status);
      
      if (data.status === 'sent') {
        console.log('✅ FCM SENT SUCCESSFULLY!');
        console.log('📤 Message ID:', data.message_id);
        console.log('⏰ Sent at:', data.sent_at?.toDate().toLocaleString());
        console.log('\n🎉 Check your device for the notification!');
      } else if (data.status === 'failed') {
        console.log('❌ FCM FAILED');
        console.log('Error:', data.error);
      } else {
        console.log('⚠️ Still processing... Status:', data.status);
        console.log('Check Firebase Console → Functions → Logs');
      }
      
      process.exit(0);
    }, 5000);

  } catch (error) {
    console.error('❌ Error:', error);
    process.exit(1);
  }
}

sendTestAnnouncement();
