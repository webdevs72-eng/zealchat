// Copy Payscribe keys from admin_settings/default to admin_settings/main
const admin = require('firebase-admin');

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
  });
}

async function copyKeys() {
  try {
    console.log('\n🔍 Reading keys from admin_settings/default...');
    
    const defaultDoc = await admin.firestore().collection('admin_settings').doc('default').get();
    
    if (!defaultDoc.exists) {
      console.error('❌ admin_settings/default document not found!');
      console.log('\n💡 Please provide your keys manually:');
      console.log('   node set-payscribe-keys.js YOUR_PUBLIC_KEY YOUR_SECRET_KEY');
      process.exit(1);
    }

    const data = defaultDoc.data();
    
    if (!data.payscribe_public_key || !data.payscribe_secret_key) {
      console.error('❌ Payscribe keys not found in default document!');
      console.log('Found fields:', Object.keys(data));
      process.exit(1);
    }

    console.log('✅ Found keys in default document');
    console.log(`   Public Key: ${data.payscribe_public_key.substring(0, 15)}...`);
    console.log(`   Secret Key: ${data.payscribe_secret_key.substring(0, 10)}...`);
    console.log(`   Base URL: ${data.payscribe_base_url || 'Not set'}`);

    console.log('\n📝 Copying to admin_settings/main...');
    
    await admin.firestore().collection('admin_settings').doc('main').set({
      payscribe_public_key: data.payscribe_public_key,
      payscribe_secret_key: data.payscribe_secret_key,
      payscribe_base_url: data.payscribe_base_url || 'https://api.payscribe.ng/api/v1',
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    console.log('✅ Keys copied to admin_settings/main successfully!\n');
    
    // Verify
    const mainDoc = await admin.firestore().collection('admin_settings').doc('main').get();
    if (mainDoc.exists) {
      const mainData = mainDoc.data();
      console.log('✓ Verification (admin_settings/main):');
      console.log(`  Public Key: ${mainData.payscribe_public_key ? '✓ Set' : '✗ Missing'}`);
      console.log(`  Secret Key: ${mainData.payscribe_secret_key ? '✓ Set' : '✗ Missing'}`);
      console.log(`  Base URL: ${mainData.payscribe_base_url || '✗ Missing'}`);
      console.log('\n💡 You can now try onboarding again!');
    }
    
  } catch (error) {
    console.error(`\n❌ Error: ${error.message}`);
    process.exit(1);
  }
}

copyKeys().then(() => process.exit(0));
