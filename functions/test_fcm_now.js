#!/usr/bin/env node
/**
 * Direct FCM Permission Test
 * 
 * This script creates a Firestore document to trigger the Cloud Function
 * and checks if FCM permission is working.
 */

const admin = require('firebase-admin');
const path = require('path');

// Initialize Firebase Admin with Application Default Credentials
// This uses the same authentication as the deployed Cloud Functions
console.log('🔧 Initializing Firebase Admin SDK...\n');

try {
  admin.initializeApp({
    projectId: 'flutterpay-b3e07'
  });
  console.log('✅ Firebase initialized\n');
} catch (error) {
  console.error('❌ Failed to initialize Firebase:', error.message);
  console.log('\n💡 Try running: firebase login\n');
  process.exit(1);
}

const db = admin.firestore();

async function testFCM() {
  console.log('╔════════════════════════════════════════════════════════╗');
  console.log('║         FCM PERMISSION TEST                            ║');
  console.log('╚════════════════════════════════════════════════════════╝\n');
  
  console.log('📋 Project: flutterpay-b3e07');
  console.log('📋 Test: Creating fcm_topic_notifications document');
  console.log('📋 Expected: Cloud Function sends FCM message\n');
  
  try {
    // Step 1: Create test document
    console.log('📝 Step 1: Creating test document in Firestore...');
    
    const testData = {
      topic: 'announcements',
      title: '🧪 FCM Permission Test',
      body: `Test sent at ${new Date().toLocaleTimeString()}. If you receive this notification, IAM permission is working correctly!`,
      data: {
        type: 'test',
        test_id: Date.now().toString(),
        source: 'node_test_script'
      },
      status: 'pending',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    };

    const docRef = await db.collection('fcm_topic_notifications').add(testData);
    console.log(`✅ Document created successfully!`);
    console.log(`   Document ID: ${docRef.id}\n`);
    
    // Step 2: Wait for Cloud Function to process
    console.log('⏳ Step 2: Waiting for Cloud Function to process...');
    console.log('   (This usually takes 2-5 seconds)\n');
    
    await new Promise(resolve => setTimeout(resolve, 7000));
    
    // Step 3: Check document status
    console.log('🔍 Step 3: Checking result...\n');
    
    const doc = await docRef.get();
    const result = doc.data();
    
    console.log('════════════════════════════════════════════════════════');
    console.log('                    RESULT                              ');
    console.log('════════════════════════════════════════════════════════\n');
    
    console.log(`Status: ${result.status}`);
    
    if (result.status === 'sent') {
      console.log(`Message ID: ${result.message_id}`);
      console.log(`Sent at: ${result.sent_at ? result.sent_at.toDate().toLocaleString() : 'N/A'}\n`);
      
      console.log('╔════════════════════════════════════════════════════════╗');
      console.log('║                   ✅ SUCCESS!                          ║');
      console.log('╚════════════════════════════════════════════════════════╝\n');
      
      console.log('🎉 FCM Permission is working correctly!');
      console.log('🔔 Check your device for the notification!\n');
      
      console.log('What this means:');
      console.log('  ✅ Cloud Function triggered successfully');
      console.log('  ✅ Service account has FCM permission');
      console.log('  ✅ FCM message sent to topic');
      console.log('  ✅ IAM role was correctly granted\n');
      
      console.log('Your FCM system is now fully operational! 🚀\n');
      
    } else if (result.status === 'failed') {
      console.log(`Error: ${result.error}\n`);
      
      console.log('╔════════════════════════════════════════════════════════╗');
      console.log('║                   ❌ FAILED                            ║');
      console.log('╚════════════════════════════════════════════════════════╝\n');
      
      console.log('❌ FCM Permission is NOT working yet.\n');
      
      if (result.error && result.error.includes('permission')) {
        console.log('🔍 Diagnosis: IAM Permission Issue\n');
        console.log('Possible causes:');
        console.log('  1. IAM changes not yet propagated (wait 2-3 more minutes)');
        console.log('  2. Wrong service account was granted the role');
        console.log('  3. Wrong role was added\n');
        
        console.log('✅ What to check:');
        console.log('  Service Account: flutterpay-b3e07@appspot.gserviceaccount.com');
        console.log('  Required Role: Firebase Cloud Messaging API Admin');
        console.log('  Console: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07\n');
        
        console.log('💡 Action: Wait 3 minutes and run this test again.\n');
      } else {
        console.log('🔍 Unexpected error. Check Cloud Functions logs:\n');
        console.log('  firebase functions:log --only sendFCMTopicNotification\n');
      }
      
    } else {
      console.log('╔════════════════════════════════════════════════════════╗');
      console.log('║                   ⏳ PENDING                           ║');
      console.log('╚════════════════════════════════════════════════════════╝\n');
      
      console.log('⚠️  Status still pending. Cloud Function may not have triggered.\n');
      
      console.log('Possible causes:');
      console.log('  1. Cloud Function deployment issue');
      console.log('  2. Firestore trigger not working');
      console.log('  3. Processing taking longer than expected\n');
      
      console.log('💡 Action:');
      console.log('  1. Check Firebase Console → Functions');
      console.log('  2. Check Firestore document manually');
      console.log('  3. Check Cloud Functions logs\n');
    }
    
    console.log('════════════════════════════════════════════════════════\n');
    
  } catch (error) {
    console.error('\n❌ Test failed with error:');
    console.error(error.message);
    console.error('\nFull error:', error);
    
    if (error.code === 'permission-denied' || error.code === 7) {
      console.log('\n🔍 This appears to be a Firestore permission issue.');
      console.log('Make sure you are logged in with Firebase CLI:');
      console.log('  firebase login\n');
    }
  }
  
  process.exit(0);
}

// Run the test
testFCM().catch(error => {
  console.error('Unhandled error:', error);
  process.exit(1);
});
