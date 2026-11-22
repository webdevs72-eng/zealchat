// Fix admin settings by adding bill_payment_enabled field
const admin = require('firebase-admin');

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp();
}

const db = admin.firestore();

async function fixAdminSettings() {
  try {
    console.log('📝 Updating admin settings...');
    
    const settingsRef = db.collection('admin_settings').doc('default');
    
    await settingsRef.update({
      bill_payment_enabled: true,
      maintenance_mode: false,
    });
    
    console.log('✅ Admin settings updated successfully!');
    console.log('   - bill_payment_enabled: true');
    console.log('   - maintenance_mode: false');
    
    // Verify
    const doc = await settingsRef.get();
    const data = doc.data();
    console.log('\n📊 Current settings:');
    console.log(`   - bill_payment_enabled: ${data.bill_payment_enabled}`);
    console.log(`   - maintenance_mode: ${data.maintenance_mode}`);
    console.log(`   - strowallet_public_key: ${data.strowallet_public_key ? 'Set' : 'Not set'}`);
    console.log(`   - strowallet_secret_key: ${data.strowallet_secret_key ? 'Set' : 'Not set'}`);
    
    process.exit(0);
  } catch (error) {
    console.error('❌ Error:', error);
    process.exit(1);
  }
}

fixAdminSettings();
