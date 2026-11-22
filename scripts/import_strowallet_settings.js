const admin = require('firebase-admin');
const fs = require('fs');

// Initialize Firebase Admin
admin.initializeApp();

const db = admin.firestore();

async function importSettings() {
  try {
    console.log('Reading settings from strowallet_admin_settings.json...');
    
    const data = JSON.parse(fs.readFileSync('strowallet_admin_settings.json', 'utf8'));
    
    // Convert timestamp format
    const processTimestamp = (obj) => {
      if (obj.last_updated && obj.last_updated._seconds) {
        obj.last_updated = admin.firestore.Timestamp.fromMillis(obj.last_updated._seconds * 1000);
      }
      return obj;
    };
    
    const strowalletConfig = processTimestamp(data.admin_settings.strowallet_config);
    const billPaymentSettings = processTimestamp(data.admin_settings.bill_payment_settings);
    
    console.log('\nImporting strowallet_config...');
    await db.collection('admin_settings').doc('strowallet_config').set(strowalletConfig);
    console.log('✅ strowallet_config imported');
    
    console.log('\nImporting bill_payment_settings...');
    await db.collection('admin_settings').doc('bill_payment_settings').set(billPaymentSettings);
    console.log('✅ bill_payment_settings imported');
    
    console.log('\n🎉 Admin settings initialized successfully!');
    console.log('\nNext steps:');
    console.log('1. Deploy Cloud Functions');
    console.log('2. Test virtual account creation');
    console.log('3. Configure webhook URL in StroWallet dashboard');
    
    process.exit(0);
  } catch (error) {
    console.error('❌ Error:', error.message);
    process.exit(1);
  }
}

importSettings();
