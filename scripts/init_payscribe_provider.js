/**
 * Initialize Payscribe as Active Provider
 * 
 * This script sets up Firestore with:
 * 1. Provider configs (Payscribe as active, VTU.ng as backup)
 * 2. Bill routing rules (all bill types route to Payscribe)
 * 
 * Run with: node scripts/init_payscribe_provider.js
 */

const admin = require('firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('../backend/service-account-key.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
  projectId: 'flutterpay-b3e07'
});

const db = admin.firestore();

async function initializePayscribeProvider() {
  console.log('🚀 Initializing Payscribe as active provider...\n');

  try {
    // 1. Create Payscribe provider config
    console.log('📝 Creating Payscribe provider config...');
    await db.collection('providerConfigs').doc('payscribe').set({
      isEnabled: true,
      enabled: true,
      isActive: true,
      active: true,
      activeEnvironment: 'production',
      environment: 'production',
      apiKey: '', // Admin will fill this via UI
      secretKey: '',
      publicKey: '',
      sandboxBaseUrl: 'https://sandbox.payscribe.ng/api',
      productionBaseUrl: 'https://api.payscribe.ng',
      productionUrl: 'https://api.payscribe.ng',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('   ✅ Payscribe config created\n');

    // 2. Create VTU.ng provider config (disabled as backup)
    console.log('📝 Creating VTU.ng provider config (disabled)...');
    await db.collection('providerConfigs').doc('vtung').set({
      isEnabled: false,
      enabled: false,
      isActive: false,
      active: false,
      activeEnvironment: 'sandbox',
      environment: 'sandbox',
      apiKey: '',
      secretKey: '',
      publicKey: '',
      sandboxBaseUrl: 'https://sandbox.vtu.ng/api',
      productionBaseUrl: 'https://vtu.ng/api',
      productionUrl: 'https://vtu.ng/api',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      createdAt: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log('   ✅ VTU.ng config created (as backup)\n');

    // 3. Create routing rules for all bill types
    const billTypes = ['AIRTIME', 'DATA', 'CABLE', 'ELECTRICITY', 'BETTING'];
    
    console.log('📝 Creating bill routing rules...');
    for (const billType of billTypes) {
      await db.collection('billRoutingRules').doc(billType).set({
        primaryProviderId: 'payscribe',
        fallbackProviderId: 'vtung',
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      });
      console.log(`   ✅ ${billType} -> Payscribe`);
    }

    console.log('\n✨ Payscribe provider initialized successfully!');
    console.log('\n📋 Summary:');
    console.log('   • Payscribe: ACTIVE (production)');
    console.log('   • VTU.ng: Disabled (backup)');
    console.log('   • All bill types route to Payscribe');
    console.log('\n⚠️  Next step: Add Payscribe API credentials in Admin API Settings screen');

  } catch (error) {
    console.error('❌ Error initializing provider:', error);
    process.exit(1);
  }

  process.exit(0);
}

initializePayscribeProvider();
