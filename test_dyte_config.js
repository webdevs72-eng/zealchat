// Quick test to verify Dyte config in Firestore
const admin = require('firebase-admin');

// Initialize with your service account
admin.initializeApp({
  credential: admin.credential.applicationDefault(),
  databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com'
});

const db = admin.firestore();

async function testDyteConfig() {
  try {
    console.log('Reading app_settings/dyte...');
    const doc = await db.collection('app_settings').doc('dyte').get();
    
    if (!doc.exists) {
      console.log('❌ Document does NOT exist!');
      return;
    }
    
    const data = doc.data();
    console.log('✅ Document exists!');
    console.log('Data:', JSON.stringify(data, null, 2));
    
    if (data.org_id && data.api_key) {
      console.log('✅ Both org_id and api_key are present!');
      console.log('org_id length:', data.org_id.length);
      console.log('api_key length:', data.api_key.length);
    } else {
      console.log('❌ Missing fields:');
      if (!data.org_id) console.log('  - org_id is missing');
      if (!data.api_key) console.log('  - api_key is missing');
    }
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
  
  process.exit(0);
}

testDyteConfig();
