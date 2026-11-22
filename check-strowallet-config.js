/**
 * Check and display StroWallet configuration
 */

const admin = require('firebase-admin');
const serviceAccount = require('./flutterpay-b3e07-firebase-adminsdk-sqhbw-29e2c0c2a3.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com'
});

const db = admin.firestore();

async function checkStroWalletConfig() {
  try {
    console.log('🔍 Checking StroWallet configuration...\n');
    
    const configDoc = await db.collection('admin_settings').doc('strowallet_config').get();
    
    if (!configDoc.exists) {
      console.log('❌ StroWallet configuration NOT FOUND!');
      console.log('\nExpected location: admin_settings/strowallet_config');
      console.log('\nRequired fields:');
      console.log('  - public_key: string');
      console.log('  - environment: "sandbox" | "production"');
      console.log('  - base_url: string (optional)');
      console.log('\nPlease create this document in Firestore.');
      return;
    }
    
    const config = configDoc.data();
    console.log('✅ StroWallet configuration found!\n');
    console.log('Configuration:');
    console.log('  Environment:', config.environment || 'NOT SET');
    console.log('  Public Key:', config.public_key ? `${config.public_key.substring(0, 20)}...` : 'NOT SET');
    console.log('  Base URL:', config.base_url || 'Using default');
    console.log('  Enabled:', config.enabled !== false ? 'Yes' : 'No');
    
    if (!config.public_key) {
      console.log('\n⚠️  WARNING: public_key is missing!');
    }
    
    if (!config.environment) {
      console.log('\n⚠️  WARNING: environment is missing!');
    }
    
    console.log('\n✅ Configuration check complete.');
    
  } catch (error) {
    console.error('❌ Error checking configuration:', error);
  } finally {
    process.exit(0);
  }
}

checkStroWalletConfig();
