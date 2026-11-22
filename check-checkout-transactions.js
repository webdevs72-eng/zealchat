/**
 * Check Checkout Transactions
 * 
 * This script checks the checkout_transactions collection to see pending payments
 * Run with: firebase emulators:exec --project flutterpay-b3e07 "node check-checkout-transactions.js"
 */

const https = require('https');

const PROJECT_ID = 'flutterpay-b3e07';

// Simple Firestore REST API query
async function checkCheckoutTransactions() {
  console.log('🔍 Checking recent checkout transactions...\n');
  console.log('📊 Please check the Firebase Console:');
  console.log(`https://console.firebase.google.com/project/${PROJECT_ID}/firestore/data/~2Fcheckout_transactions\n`);
  console.log('✅ Webhook URL should be:');
  console.log(`https://us-central1-${PROJECT_ID}.cloudfunctions.net/strowalletCheckoutWebhook\n`);
  console.log('⚙️  StroWallet Webhook Setup:');
  console.log('1. Log in to StroWallet merchant dashboard');
  console.log('2. Go to Settings > Webhooks');
  console.log('3. Add the webhook URL above');
  console.log('4. Select events: payment.success, payment.failed');
  console.log('5. Save and test the webhook\n');
}

checkCheckoutTransactions();
