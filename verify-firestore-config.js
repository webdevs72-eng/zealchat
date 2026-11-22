const admin = require('firebase-admin');

// Initialize without service account for simplicity
admin.initializeApp();

const db = admin.firestore();

async function verifyConfig() {
  try {
    console.log('Checking admin_settings collection...\n');
    
    // List all documents in admin_settings
    const snapshot = await db.collection('admin_settings').get();
    
    console.log(`Found ${snapshot.size} documents in admin_settings:`);
    snapshot.forEach(doc => {
      console.log(`  - ${doc.id}`);
    });
    
    console.log('\nChecking strowallet_config specifically...');
    const configDoc = await db.collection('admin_settings').doc('strowallet_config').get();
    
    if (configDoc.exists) {
      console.log('✅ strowallet_config EXISTS');
      const data = configDoc.data();
      console.log('Fields:', Object.keys(data || {}));
    } else {
      console.log('❌ strowallet_config NOT FOUND');
    }
    
  } catch (error) {
    console.error('Error:', error.message);
  } finally {
    process.exit(0);
  }
}

verifyConfig();
