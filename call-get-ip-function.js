// Call the getCloudFunctionIP function to detect outbound IP
const { initializeApp } = require('firebase/app');
const { getFunctions, httpsCallable } = require('firebase/functions');

// Initialize Firebase (client SDK)
const firebaseConfig = {
  projectId: 'flutterpay-b3e07',
};

const app = initializeApp(firebaseConfig);
const functions = getFunctions(app);

async function getIP() {
  try {
    console.log('🔍 Calling getCloudFunctionIP...\n');
    
    // Call the Cloud Function
    const getCloudFunctionIP = httpsCallable(functions, 'getCloudFunctionIP');
    const result = await getCloudFunctionIP();
    
    console.log('✅ Result:', JSON.stringify(result.data, null, 2));
    
    if (result.data.success) {
      console.log('\n📋 IP ADDRESSES TO WHITELIST:');
      result.data.ips.forEach((ip, i) => {
        console.log(`   ${i + 1}. ${ip}`);
      });
      
      console.log('\n📝 Instructions:');
      result.data.instructions.forEach((instruction) => {
        console.log(`   ${instruction}`);
      });
    }
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
}

getIP().then(() => process.exit(0));
