/**
 * Test Cloud Functions Locally
 * 
 * Usage from functions directory:
 * node test-function.js fetchDataPlans '{"network":"mtn"}'
 * node test-function.js purchaseData '{"phone":"08012345678","planId":"PSPLAN_123","network":"mtn"}'
 */

const admin = require('firebase-admin');
const serviceAccount = require('../flutterpay-b3e07-firebase-adminsdk-h0y2n-b38d9eb12a.json');

// Initialize Firebase Admin
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  databaseURL: 'https://flutterpay-b3e07-default-rtdb.firebaseio.com'
});

// Import all functions
const functions = require('./lib/index');

// Get function name and data from command line
const functionName = process.argv[2];
const dataArg = process.argv[3] || '{}';
const data = JSON.parse(dataArg);

console.log('═══════════════════════════════════════════════════════════');
console.log(`🧪 Testing Cloud Function: ${functionName}`);
console.log('═══════════════════════════════════════════════════════════');
console.log('📥 Input Data:', JSON.stringify(data, null, 2));
console.log('');

// Mock context for testing
const context = {
  auth: {
    uid: 'test-user-123',
    token: {
      email: 'test@example.com',
      email_verified: true
    }
  },
  rawRequest: {},
  instanceIdToken: null,
  app: null,
  eventId: 'test-event-' + Date.now(),
  eventType: 'test',
  timestamp: new Date().toISOString(),
  resource: {}
};

// Test the function
async function testFunction() {
  try {
    // Get the function handler
    const fn = functions[functionName];
    
    if (!fn) {
      console.error(`❌ Function '${functionName}' not found!`);
      console.log('Available functions:', Object.keys(functions));
      process.exit(1);
    }

    console.log('⏳ Calling function...\n');
    
    // Call the function (it's wrapped, so we need to extract the handler)
    let result;
    if (fn._func) {
      // It's a Firebase Functions wrapper
      result = await fn._func(data, context);
    } else if (typeof fn === 'function') {
      result = await fn(data, context);
    } else {
      throw new Error('Unable to extract function handler');
    }
    
    console.log('═══════════════════════════════════════════════════════════');
    console.log('✅ SUCCESS - Function Response:');
    console.log('═══════════════════════════════════════════════════════════');
    console.log(JSON.stringify(result, null, 2));
    console.log('');
    
    process.exit(0);
  } catch (error) {
    console.log('═══════════════════════════════════════════════════════════');
    console.log('❌ ERROR - Function Failed:');
    console.log('═══════════════════════════════════════════════════════════');
    console.error('Error:', error.message);
    console.error('Stack:', error.stack);
    console.log('');
    
    process.exit(1);
  }
}

// Run the test
testFunction();
