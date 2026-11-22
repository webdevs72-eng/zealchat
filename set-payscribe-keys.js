// Set Payscribe API keys in Firestore
// Usage: node set-payscribe-keys.js YOUR_PUBLIC_KEY YOUR_SECRET_KEY

const admin = require('firebase-admin');

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
  });
}

async function setPayscribeKeys() {
  const publicKey = process.argv[2];
  const secretKey = process.argv[3];
  const baseUrl = process.argv[4] || 'https://api.payscribe.ng/api/v1';

  if (!publicKey || !secretKey) {
    console.error('❌ Usage: node set-payscribe-keys.js YOUR_PUBLIC_KEY YOUR_SECRET_KEY [BASE_URL]');
    console.error('\nExample:');
    console.error('  node set-payscribe-keys.js pk_live_abc123 sk_live_xyz789');
    console.error('  node set-payscribe-keys.js pk_test_abc123 sk_test_xyz789 https://sandbox.payscribe.ng/api/v1');
    process.exit(1);
  }

  try {
    console.log('\n🔧 Setting Payscribe API keys...\n');
    console.log(`📍 Document: admin_settings/main`);
    console.log(`🔑 Public Key: ${publicKey.substring(0, 15)}...`);
    console.log(`🔐 Secret Key: ${secretKey.substring(0, 10)}...`);
    console.log(`🌐 Base URL: ${baseUrl}\n`);

    await admin.firestore().collection('admin_settings').doc('main').set({
      payscribe_public_key: publicKey,
      payscribe_secret_key: secretKey,
      payscribe_base_url: baseUrl,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
    }, { merge: true });

    console.log('✅ Payscribe API keys set successfully!\n');
    console.log('💡 You can now complete onboarding in the app.\n');
    
    // Verify
    const doc = await admin.firestore().collection('admin_settings').doc('main').get();
    if (doc.exists) {
      const data = doc.data();
      console.log('✓ Verification:');
      console.log(`  Public Key: ${data.payscribe_public_key ? '✓ Set' : '✗ Missing'}`);
      console.log(`  Secret Key: ${data.payscribe_secret_key ? '✓ Set' : '✗ Missing'}`);
      console.log(`  Base URL: ${data.payscribe_base_url || '✗ Missing'}`);
    }
    
  } catch (error) {
    console.error(`\n❌ Error: ${error.message}`);
    process.exit(1);
  }
}

setPayscribeKeys().then(() => process.exit(0));
