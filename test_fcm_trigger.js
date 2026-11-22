// Quick test script to trigger FCM via Firestore
// This simulates what the app does

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./functions/serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function testFCMNotification() {
  console.log('🧪 Testing FCM notification system...');
  console.log('');
  
  try {
    // Create a test notification request in Firestore
    // This will trigger the Cloud Function
    const testData = {
      topic: 'announcements',
      title: '🧪 Test Notification',
      body: `Test sent at ${new Date().toLocaleTimeString()}. If you see this, FCM is working!`,
      data: {
        type: 'test',
        timestamp: Date.now().toString(),
      },
      status: 'pending',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    };

    console.log('📝 Creating test document in fcm_topic_notifications...');
    const docRef = await db.collection('fcm_topic_notifications').add(testData);
    
    console.log('✅ Document created:', docRef.id);
    console.log('');
    console.log('⏳ Waiting for Cloud Function to process...');
    console.log('   This usually takes 2-5 seconds');
    console.log('');
    
    // Wait for Cloud Function to process
    await new Promise(resolve => setTimeout(resolve, 8000));
    
    // Check the document status
    const doc = await docRef.get();
    const data = doc.data();
    
    console.log('📊 Result:');
    console.log('   Status:', data.status);
    
    if (data.status === 'sent') {
      console.log('   Message ID:', data.message_id);
      console.log('   Sent at:', data.sent_at);
      console.log('');
      console.log('✅ SUCCESS! FCM notification sent!');
      console.log('🔔 Check your device for the notification!');
    } else if (data.status === 'failed') {
      console.log('   Error:', data.error);
      console.log('');
      console.log('❌ FAILED! FCM notification was not sent.');
      console.log('');
      console.log('Common issues:');
      console.log('1. IAM permission not yet propagated (wait 2-3 more minutes)');
      console.log('2. Wrong service account granted permission');
      console.log('3. FCM API not enabled');
    } else {
      console.log('   Status still pending...');
      console.log('');
      console.log('⚠️  Cloud Function may not have triggered yet.');
      console.log('   Wait a bit longer and check Firebase Console.');
    }
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
  
  process.exit(0);
}

testFCMNotification();
