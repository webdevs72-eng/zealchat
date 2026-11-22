/**
 * Direct Payscribe API Test Script
 * Tests payment link creation with actual API key
 */

const axios = require('axios');

// Your actual Payscribe credentials
const API_KEY = 'pk_live_ef81fec69c7bb9837db6ec7bc67c51e1';
const BASE_URL = 'https://api.payscribe.ng/api/v1';

async function testPaymentLinkCreation() {
  console.log('═══════════════════════════════════════════════════════');
  console.log('🧪 PAYSCRIBE PAYMENT LINK API TEST');
  console.log('═══════════════════════════════════════════════════════\n');
  
  console.log('📋 Configuration:');
  console.log(`   API Key: ${API_KEY.substring(0, 15)}...`);
  console.log(`   Base URL: ${BASE_URL}\n`);

  // Test 1: Create payment link with /links/ (current approach)
  console.log('TEST 1: Creating payment link with POST /links/');
  console.log('─────────────────────────────────────────────────────\n');
  
  try {
    const response1 = await axios.post(
      `${BASE_URL}/links/`,
      {
        title: 'Test Wallet Deposit',
        description: 'Testing ZealChat payment integration',
        currency: 'NGN',
        amount: 100,
        success_message: 'Thank you for your payment!',
        redirect: 'https://flutterpay-b3e07.web.app/payment_success.html',
      },
      {
        headers: {
          'Authorization': `Bearer ${API_KEY}`,
          'Content-Type': 'application/json',
        },
      }
    );

    console.log('✅ API Call Successful!');
    console.log('Status:', response1.status);
    console.log('Response:', JSON.stringify(response1.data, null, 2));
    
    if (response1.data.message?.details?.full_url) {
      const paymentUrl = response1.data.message.details.full_url;
      console.log('\n🔗 Payment URL Generated:', paymentUrl);
      console.log('\n⚠️  ACTION REQUIRED:');
      console.log('   1. Copy the URL above');
      console.log('   2. Open it in your browser');
      console.log('   3. Check if it loads the payment page or shows "invoice not found"');
      console.log('   4. Report back what you see\n');
    }
  } catch (error) {
    console.error('❌ TEST 1 FAILED');
    if (error.response) {
      console.error('Status:', error.response.status);
      console.error('Response:', JSON.stringify(error.response.data, null, 2));
    } else {
      console.error('Error:', error.message);
    }
  }

  console.log('\n─────────────────────────────────────────────────────\n');

  // Test 2: Create payment link with /links (no trailing slash)
  console.log('TEST 2: Creating payment link with POST /links (no trailing slash)');
  console.log('─────────────────────────────────────────────────────\n');
  
  try {
    const response2 = await axios.post(
      `${BASE_URL}/links`,
      {
        title: 'Test Wallet Deposit 2',
        description: 'Testing ZealChat payment integration - no trailing slash',
        currency: 'NGN',
        amount: 100,
        success_message: 'Thank you for your payment!',
        redirect: 'https://flutterpay-b3e07.web.app/payment_success.html',
      },
      {
        headers: {
          'Authorization': `Bearer ${API_KEY}`,
          'Content-Type': 'application/json',
        },
      }
    );

    console.log('✅ API Call Successful!');
    console.log('Status:', response2.status);
    console.log('Response:', JSON.stringify(response2.data, null, 2));
    
    if (response2.data.message?.details?.full_url) {
      const paymentUrl = response2.data.message.details.full_url;
      console.log('\n🔗 Payment URL Generated:', paymentUrl);
      console.log('\n⚠️  ACTION REQUIRED:');
      console.log('   1. Copy the URL above');
      console.log('   2. Open it in your browser');
      console.log('   3. Check if it loads the payment page or shows "invoice not found"');
      console.log('   4. Report back what you see\n');
    }
  } catch (error) {
    console.error('❌ TEST 2 FAILED');
    if (error.response) {
      console.error('Status:', error.response.status);
      console.error('Response:', JSON.stringify(error.response.data, null, 2));
    } else {
      console.error('Error:', error.message);
    }
  }

  console.log('\n─────────────────────────────────────────────────────\n');

  // Test 3: Try to list existing payment links
  console.log('TEST 3: Listing existing payment links with GET /links');
  console.log('─────────────────────────────────────────────────────\n');
  
  try {
    const response3 = await axios.get(
      `${BASE_URL}/links`,
      {
        headers: {
          'Authorization': `Bearer ${API_KEY}`,
          'Content-Type': 'application/json',
        },
      }
    );

    console.log('✅ API Call Successful!');
    console.log('Status:', response3.status);
    console.log('Response:', JSON.stringify(response3.data, null, 2));
  } catch (error) {
    console.error('❌ TEST 3 FAILED (This might be expected if endpoint doesn\'t exist)');
    if (error.response) {
      console.error('Status:', error.response.status);
      console.error('Response:', JSON.stringify(error.response.data, null, 2));
    } else {
      console.error('Error:', error.message);
    }
  }

  console.log('\n═══════════════════════════════════════════════════════');
  console.log('🏁 TEST COMPLETE');
  console.log('═══════════════════════════════════════════════════════\n');
  
  console.log('📝 NEXT STEPS:');
  console.log('1. Check if any payment URLs above load in your browser');
  console.log('2. If they show "invoice not found", contact Payscribe support');
  console.log('3. Ask them: "What is the correct endpoint for creating payment collection pages?"');
  console.log('4. Share the response with me so we can fix the integration\n');
}

// Run the test
testPaymentLinkCreation().catch(console.error);
