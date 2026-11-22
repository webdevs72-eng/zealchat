/**
 * Test FCM Announcement - Direct Firestore Write
 * 
 * This script directly writes to Firestore to trigger the Cloud Function
 */

const admin = require('firebase-admin');

// Check if already initialized
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

async function sendTestFCM() {
  console.log('\n================================================');
  console.log('   ZealChat - Test FCM Announcement');
  console.log('================================================\n');

  const timestamp = new Date().toISOString().replace(/[:.]/g, '-');
  const testId = `test_fcm_${timestamp}`;

  console.log('📝 Creating test FCM notification request...');
  console.log(`📍 Test ID: ${testId}\n`);

  try {
    // Create the FCM topic notification request
    const notificationData = {
      topic: 'announcements',
      title: '🔔 Test FCM Notification',
      body: `This is a test announcement sent at ${new Date().toLocaleTimeString()}. If you see this, FCM is working perfectly!`,
      data: {
        type: 'announcement',
        announcement_id: testId,
        priority: 'high',
        target_audience: 'all',
        click_action: 'FLUTTER_NOTIFICATION_CLICK',
      },
      status: 'pending',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    };

    console.log('📤 Payload:');
    console.log(JSON.stringify(notificationData, null, 2));
    console.log('');

    // Write to Firestore (this will trigger the Cloud Function)
    const docRef = await db.collection('fcm_topic_notifications').doc(testId).set(notificationData);

    console.log('✅ Test notification request created!');
    console.log(`📍 Document path: fcm_topic_notifications/${testId}\n`);

    console.log('⏳ Waiting for Cloud Function to process...\n');

    // Wait 5 seconds for the Cloud Function to process
    await new Promise(resolve => setTimeout(resolve, 5000));

    // Check the status
    const doc = await db.collection('fcm_topic_notifications').doc(testId).get();
    const data = doc.data();

    console.log('================================================');
    console.log('   RESULT');
    console.log('================================================\n');

    console.log(`📊 Status: ${data.status}`);

    if (data.status === 'sent') {
      console.log('✅ FCM NOTIFICATION SENT SUCCESSFULLY!');
      console.log(`📤 Message ID: ${data.message_id}`);
      if (data.sent_at) {
        console.log(`⏰ Sent at: ${data.sent_at.toDate().toLocaleString()}`);
      }
      console.log('\n🎉 CHECK YOUR DEVICE FOR THE NOTIFICATION!\n');
      console.log('The notification should appear on all devices');
      console.log('subscribed to the "announcements" topic.\n');
    } else if (data.status === 'failed') {
      console.log('❌ FCM NOTIFICATION FAILED');
      console.log(`Error: ${data.error}`);
      console.log('\nTroubleshooting:');
      console.log('  1. Check Cloud Functions logs: firebase functions:log');
      console.log('  2. Verify users are subscribed to topics');
      console.log('  3. Check Firebase Console → Functions\n');
    } else {
      console.log(`⚠️  Status is still: ${data.status}`);
      console.log('\nThis might mean:');
      console.log('  - Cloud Function is still processing');
      console.log('  - Cloud Function failed to trigger');
      console.log('\nCheck Firebase Console → Functions → Logs\n');
    }

    console.log('================================================\n');

    // Also create a system announcement for in-app display
    console.log('📝 Creating matching system announcement...');
    await db.collection('system_announcements').add({
      title: '🔔 Test FCM Notification',
      body: `This is a test announcement sent at ${new Date().toLocaleTimeString()}. If you see this, FCM is working!`,
      priority: 'high',
      target_audience: 'all',
      is_active: true,
      created_by: 'test_script',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      notification_sent: true,
      notification_sent_at: admin.firestore.FieldValue.serverTimestamp(),
      fcm_notification_id: testId,
    });
    console.log('✅ System announcement created\n');

    console.log('To verify:');
    console.log('  1. Check your device for notification');
    console.log('  2. Open app → Admin → Announcements');
    console.log('  3. Firebase Console → Firestore → fcm_topic_notifications');
    console.log('  4. Firebase Console → Functions → Logs\n');

    process.exit(0);

  } catch (error) {
    console.error('\n❌ ERROR:', error.message);
    console.error('\nFull error:', error);
    process.exit(1);
  }
}

// Run the test
sendTestFCM();
