const admin = require('firebase-admin');

// Initialize Firebase Admin SDK with default credentials
admin.initializeApp({
  projectId: 'flutterpay-b3e07',
});

const db = admin.firestore();

async function clearCableCache() {
  try {
    console.log('🗑️ Clearing cable TV plan cache...\n');

    // Services to clear cache for
    const services = ['dstv', 'gotv', 'startimes'];
    
    for (const service of services) {
      const cacheKey = `cable_plans_${service}`;
      console.log(`🔍 Deleting cache: ${cacheKey}`);
      
      await db.collection('payscribe_cache').doc(cacheKey).delete();
      console.log(`✅ Deleted: ${cacheKey}\n`);
    }

    console.log('✅ Cable TV cache cleared successfully!');
    console.log('📡 Next fetch will retrieve fresh bouquets from Payscribe');
    process.exit(0);
  } catch (error) {
    console.error('❌ Error clearing cache:', error);
    process.exit(1);
  }
}

clearCableCache();
