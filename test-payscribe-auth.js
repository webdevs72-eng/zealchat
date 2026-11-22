// Test Payscribe API authentication
const axios = require('axios');
const admin = require('firebase-admin');

// Initialize Firebase Admin
if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.applicationDefault(),
  });
}

async function testPayscribeAuth() {
  try {
    console.log('\n🔍 Fetching Payscribe config from Firestore...\n');
    
    const configDoc = await admin.firestore()
      .collection('admin_settings')
      .doc('main')
      .get();

    if (!configDoc.exists) {
      console.error('❌ admin_settings/main document not found!');
      process.exit(1);
    }

    const data = configDoc.data();
    const secretKey = data.payscribe_secret_key;
    const publicKey = data.payscribe_public_key;
    const baseUrl = data.payscribe_base_url;

    console.log('📋 Configuration:');
    console.log(`   Secret Key: ${secretKey.substring(0, 15)}...`);
    console.log(`   Public Key: ${publicKey.substring(0, 15)}...`);
    console.log(`   Base URL: ${baseUrl}\n`);

    // Determine environment
    const isLive = secretKey.startsWith('ps_live_');
    const isTest = secretKey.startsWith('ps_test_');
    const expectedBaseUrl = isLive ? 'https://api.payscribe.ng/api/v1' : 'https://sandbox.payscribe.ng/api/v1';

    console.log('🔍 Environment Check:');
    console.log(`   Key Type: ${isLive ? '🟢 LIVE' : isTest ? '🟡 TEST' : '❌ UNKNOWN'}`);
    console.log(`   Expected Base URL: ${expectedBaseUrl}`);
    console.log(`   Actual Base URL: ${baseUrl}`);
    console.log(`   Match: ${baseUrl === expectedBaseUrl ? '✅' : '⚠️  MISMATCH!'}\n`);

    if (baseUrl !== expectedBaseUrl) {
      console.warn('⚠️  WARNING: Base URL does not match key type!');
      console.warn(`   Your keys are ${isLive ? 'LIVE' : 'TEST'} but base URL is: ${baseUrl}\n`);
    }

    // Test API call - Get transaction report (simple endpoint)
    console.log('🧪 Testing API authentication...\n');
    console.log('📡 Making test request to /requery/ (this should fail gracefully)...\n');

    try {
      const response = await axios.get(`${baseUrl}/requery/`, {
        params: { trans_id: 'test-transaction-id' },
        headers: {
          'Authorization': `Bearer ${secretKey}`,
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        timeout: 10000,
      });

      console.log('✅ API Response:', response.status);
      console.log('📥 Response Data:', JSON.stringify(response.data, null, 2));

    } catch (error) {
      if (error.response) {
        console.log(`📡 API Response Status: ${error.response.status}`);
        console.log('📥 Response Data:', JSON.stringify(error.response.data, null, 2));

        if (error.response.status === 401) {
          console.error('\n❌ AUTHENTICATION FAILED (401)');
          console.error('   Possible causes:');
          console.error('   1. Invalid or expired API keys');
          console.error('   2. Keys are from wrong environment (test vs live)');
          console.error('   3. Keys not activated in Payscribe dashboard');
          console.error('\n💡 Solutions:');
          console.error('   • Check your Payscribe dashboard for correct keys');
          console.error('   • Ensure KYC is completed for live keys');
          console.error('   • Try using test/sandbox keys first');
        } else if (error.response.status === 404 || error.response.status === 408) {
          console.log('\n✅ AUTHENTICATION SUCCESSFUL! (Transaction not found is expected)');
          console.log('   API keys are valid and working.');
        } else {
          console.log(`\n⚠️  Unexpected status code: ${error.response.status}`);
        }
      } else if (error.code === 'ECONNREFUSED' || error.code === 'ENOTFOUND') {
        console.error('\n❌ CONNECTION ERROR');
        console.error(`   Cannot reach: ${baseUrl}`);
        console.error('   Check your internet connection and base URL');
      } else {
        console.error('\n❌ Request Error:', error.message);
      }
    }

  } catch (error) {
    console.error('\n❌ Error:', error.message);
    process.exit(1);
  }
}

testPayscribeAuth().then(() => process.exit(0));
