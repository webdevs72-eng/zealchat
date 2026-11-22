#!/usr/bin/env node

const admin = require('firebase-admin');

// Initialize Firebase Admin SDK
// This uses Application Default Credentials (ADC)
// Make sure you're logged in: gcloud auth login
admin.initializeApp({
  projectId: 'flutterpay-b3e07',
});

const functions = admin.functions('us-central1');

async function testCableValidation() {
  console.log('\n========================================');
  console.log('Testing Cable TV Validation Function');
  console.log('========================================\n');

  try {
    console.log('📞 Calling validateCableSmartcard with:');
    console.log('  - Smartcard: 01831462780');
    console.log('  - Service: gotv');
    console.log('  - Plan ID: GOtv-Monthly-Compact-1');
    console.log('  - Month: 1\n');

    const result = await functions.httpsCallable('validateCableSmartcard')({
      account: '01831462780',
      service: 'gotv',
      plan_id: 'GOtv-Monthly-Compact-1',
      month: 1,
    });

    console.log('✅ Validation Successful!\n');
    console.log('Response:', JSON.stringify(result.data, null, 2));
  } catch (error) {
    console.error('❌ Validation Failed!\n');
    console.error('Error Code:', error.code);
    console.error('Error Message:', error.message);
    if (error.details) {
      console.error('Details:', JSON.stringify(error.details, null, 2));
    }
  }

  process.exit(0);
}

testCableValidation();
