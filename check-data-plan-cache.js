// Script to check what's in the payscribe_cache for data plans
const admin = require('./functions/node_modules/firebase-admin');

// Initialize Firebase Admin
const serviceAccount = require('./serviceAccountKey.json');
admin.initializeApp({
  credential: admin.credential.cert(serviceAccount),
});

const db = admin.firestore();

async function checkDataPlanCache() {
  try {
    console.log('🔍 Checking payscribe_cache collection for data plans...\n');

    const cacheSnapshot = await db.collection('payscribe_cache')
      .where('network', 'in', ['mtn', 'airtel', 'glo', '9mobile', 'all'])
      .get();

    if (cacheSnapshot.empty) {
      console.log('❌ No cached data plans found');
      return;
    }

    cacheSnapshot.forEach(doc => {
      const data = doc.data();
      console.log(`\n📄 Document: ${doc.id}`);
      console.log(`   Network: ${data.network}`);
      console.log(`   Updated: ${data.updated_at}`);
      console.log(`   Total Plans: ${data.plans?.length || 0}`);

      if (data.plans && data.plans.length > 0) {
        console.log(`\n   📋 First 5 plans:`);
        data.plans.slice(0, 5).forEach((plan, index) => {
          console.log(`      ${index + 1}. ${plan.name}`);
          console.log(`         Code: ${plan.code}`);
          console.log(`         Amount: ₦${plan.amount}`);
          console.log(`         Base Amount: ₦${plan.base_amount}`);
          console.log(`         Category: ${plan.category || 'N/A'}`);
          console.log('');
        });

        // Check for the specific 110MB plan
        const suspiciousPlan = data.plans.find(p => 
          p.name && p.name.includes('110') && p.amount !== 100
        );

        if (suspiciousPlan) {
          console.log(`   ⚠️ FOUND SUSPICIOUS PLAN:`);
          console.log(`      Name: ${suspiciousPlan.name}`);
          console.log(`      Amount: ₦${suspiciousPlan.amount} (should this be 100?)`);
          console.log(`      Code: ${suspiciousPlan.code}`);
        }
      }
    });

    console.log('\n✅ Cache check complete');
    process.exit(0);

  } catch (error) {
    console.error('❌ Error:', error);
    process.exit(1);
  }
}

checkDataPlanCache();
