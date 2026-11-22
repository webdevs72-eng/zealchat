// Test Payscribe API Key
const axios = require('axios');

const API_KEY = 'pk_live_18e44a776fe65ed358f9c43e080e056c';
const BASE_URL = 'https://api.payscribe.ng/api/v1';

async function testKey() {
  try {
    console.log('🔍 Testing Payscribe API Key...');
    console.log(`Key: ${API_KEY.substring(0, 15)}...`);
    console.log(`Base URL: ${BASE_URL}\n`);

    // Try to create a simple payment link
    const response = await axios.post(
      `${BASE_URL}/links/`,
      {
        title: 'Test Payment',
        description: 'Testing API key authorization',
        currency: 'NGN',
        amount: 100,
      },
      {
        headers: {
          'Authorization': `Bearer ${API_KEY}`,
          'Content-Type': 'application/json',
        },
      }
    );

    console.log('✅ API Key is VALID and AUTHORIZED');
    console.log('Response:', JSON.stringify(response.data, null, 2));
    
    if (response.data.message?.details?.full_url) {
      console.log('\n🔗 Test Payment Link:', response.data.message.details.full_url);
      console.log('\n⚠️  Try opening this link in your browser. If it shows "invoice not found", your Payscribe account may not be fully activated for live transactions.');
    }
  } catch (error) {
    if (error.response) {
      console.error('❌ API Error:');
      console.error('Status:', error.response.status);
      console.error('Data:', JSON.stringify(error.response.data, null, 2));
      
      if (error.response.status === 401) {
        console.error('\n⚠️  Your API key is NOT AUTHORIZED or INVALID');
        console.error('Possible reasons:');
        console.error('1. Account not verified/approved');
        console.error('2. Using live key but account not activated for live mode');
        console.error('3. Key was revoked or regenerated');
        console.error('\n💡 Try using SANDBOX keys for testing first:');
        console.error('   - Sandbox URL: https://sandbox.payscribe.ng/api/v1');
        console.error('   - Get sandbox keys from Payscribe dashboard > Settings');
      }
    } else {
      console.error('❌ Request Error:', error.message);
    }
  }
}

testKey();
