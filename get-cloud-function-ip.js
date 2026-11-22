// Get the IP address that Cloud Functions use when making outbound requests
// This shows what IP Payscribe sees when your functions call their API

const axios = require('axios');

async function getPublicIP() {
  try {
    console.log('🔍 Fetching public IP address...\n');
    
    // Use multiple IP detection services for reliability
    const services = [
      'https://api.ipify.org?format=json',
      'https://ifconfig.me/ip',
      'https://icanhazip.com',
    ];

    for (const service of services) {
      try {
        const response = await axios.get(service, { timeout: 5000 });
        const ip = typeof response.data === 'string' 
          ? response.data.trim() 
          : response.data.ip;
        
        console.log(`✅ Public IP: ${ip}`);
        console.log(`   (detected by: ${service})\n`);
        
        console.log('📋 Next Steps:');
        console.log('1. Log into your Payscribe dashboard at payscribe.ng');
        console.log('2. Go to Settings > Security or API Settings');
        console.log('3. Add this IP to your whitelist/allowed IPs');
        console.log(`4. Whitelist IP: ${ip}`);
        console.log('\n💡 Note: Google Cloud Functions may use multiple IPs.');
        console.log('   If this IP doesn\'t work, check the Cloud Functions docs or');
        console.log('   contact Payscribe to whitelist the entire Google Cloud IP range for us-central1\n');
        
        return;
      } catch (error) {
        console.log(`⚠️  ${service} failed, trying next...`);
      }
    }
    
    console.error('❌ Could not determine public IP from any service');
    
  } catch (error) {
    console.error('❌ Error:', error.message);
  }
}

getPublicIP();
