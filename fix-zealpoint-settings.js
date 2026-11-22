// Fix ZealPoint Settings - Add missing allow_redemption field
const admin = require('firebase-admin');

// Initialize Firebase Admin (uses default credentials)
const serviceAccount = require('./flutterpay-b3e07-firebase-adminsdk-wvixe-4ee6ab2f4c.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function fixSettings() {
  console.log('Fixing ZealPoint settings...\n');
  
  try {
    const docRef = db.collection('admin_settings').doc('zealpoints');
    
    // Update the document to add allow_redemption field
    await docRef.update({
      allow_redemption: true,
      last_updated: admin.firestore.Timestamp.now(),
    });
    
    console.log('✅ Successfully added allow_redemption: true');
    
    // Verify the update
    const doc = await docRef.get();
    const data = doc.data();
    
    console.log('\n✅ Updated ZealPoint Settings:');
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    console.log(`system_enabled: ${data.system_enabled}`);
    console.log(`allow_redemption: ${data.allow_redemption}`);
    console.log(`redemption_rate: ${data.redemption_rate}`);
    console.log(`min_redemption_points: ${data.min_redemption_points}`);
    console.log(`max_redemption_percentage: ${data.max_redemption_percentage}`);
    console.log('━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━');
    
    if (data.system_enabled && data.allow_redemption) {
      console.log('\n✅ ZealPoint redemption is now ENABLED!');
      console.log('   You can now use ZealPoints for purchases.');
    }
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
  
  process.exit(0);
}

fixSettings();
