// Check ZealPoint Settings in Firestore
const admin = require('firebase-admin');

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

async function checkSettings() {
  console.log('Checking ZealPoint settings...\n');
  
  try {
    const doc = await db.collection('admin_settings').doc('zealpoints').get();
    
    if (!doc.exists) {
      console.log('❌ ZealPoint settings document does not exist!');
      return;
    }
    
    const data = doc.data();
    console.log('✅ ZealPoint Settings:');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log(`system_enabled: ${data.system_enabled}`);
    console.log(`allow_redemption: ${data.allow_redemption}`);
    console.log(`redemption_rate: ${data.redemption_rate}`);
    console.log(`min_redemption_points: ${data.min_redemption_points}`);
    console.log(`max_redemption_percentage: ${data.max_redemption_percentage}`);
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    
    // Check what the error is about
    if (data.system_enabled && data.allow_redemption) {
      console.log('\n✅ ZealPoint redemption is ENABLED');
      console.log('   The error should not occur!');
    } else if (!data.system_enabled) {
      console.log('\n❌ system_enabled is FALSE');
      console.log('   This is why redemption is failing!');
    } else if (!data.allow_redemption) {
      console.log('\n❌ allow_redemption is FALSE');
      console.log('   This is why redemption is failing!');
    }
    
    console.log('\nFull document:');
    console.log(JSON.stringify(data, null, 2));
    
  } catch (error) {
    console.error('❌ Error:', error);
  }
  
  process.exit(0);
}

checkSettings();
