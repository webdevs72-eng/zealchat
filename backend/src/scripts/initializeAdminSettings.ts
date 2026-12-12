import * as admin from 'firebase-admin';

// Initialize Firebase Admin
admin.initializeApp({
  projectId: 'flutterpay-b3e07',
});

const db = admin.firestore();

async function initializeAdminSettings() {
  try {
    console.log('Initializing admin settings...');

    // Add StroWallet config
    await db.collection('admin_settings').doc('strowallet_config').set({
      public_key: 'mptp_f831c912be844f2fbd460565449c5b17_2b1526',
      environment: 'sandbox',
      default_bank: 'nomba',
      last_updated: admin.firestore.FieldValue.serverTimestamp(),
      updated_by: 'system_init',
    });
    console.log('✅ StroWallet config added');

    // Add bill payment settings
    await db.collection('admin_settings').doc('bill_payment_settings').set({
      bill_payment_enabled: true,
      maintenance_mode: false,
      minimum_wallet_balance: 100,
      maximum_transaction_amount: 100000,
      default_profit_percentage: 5,
      default_profit_amount: 10,
      profit_mode: 'percentage',
      transactions_per_minute: 5,
      transactions_per_hour: 50,
      max_concurrent_transactions: 3,
      last_updated: admin.firestore.FieldValue.serverTimestamp(),
      updated_by: 'system_init',
    });
    console.log('✅ Bill payment settings added');

    console.log('\n🎉 Admin settings initialized successfully!');
    process.exit(0);
  } catch (error) {
    console.error('❌ Error initializing admin settings:', error);
    process.exit(1);
  }
}

initializeAdminSettings();
