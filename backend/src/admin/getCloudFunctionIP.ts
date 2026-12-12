/**
 * Get Cloud Function Outbound IP Address
 * 
 * This function makes an external request to determine what IP address
 * Payscribe sees when Cloud Functions make API calls
 */

import { CallableContext, HttpsError } from '../types/callable.types';
import axios from 'axios';

export const getCloudFunctionIP = async (data: any, context: CallableContext) => {
  try {
    // Check admin auth
    if (!context.auth) {
      throw new HttpsError('unauthenticated', 'Must be authenticated');
    }

    console.log('🔍 Detecting Cloud Function outbound IP...');

    // Try multiple IP detection services
    const services = [
      'https://api.ipify.org?format=json',
      'https://ifconfig.me/ip',
      'https://icanhazip.com',
    ];

    const results: string[] = [];

    for (const service of services) {
      try {
        const response = await axios.get(service, { 
          timeout: 5000,
          headers: { 'User-Agent': 'ZealChat-CloudFunction' },
        });
        
        const ip = typeof response.data === 'string' 
          ? response.data.trim() 
          : response.data.ip;
        
        console.log(`✅ Detected IP from ${service}: ${ip}`);
        results.push(ip);
      } catch (error) {
        console.warn(`⚠️  Failed to get IP from ${service}`);
      }
    }

    if (results.length === 0) {
      throw new Error('Could not detect IP from any service');
    }

    // Return the most common IP (in case of inconsistencies)
    const uniqueIPs = [...new Set(results)];
    
    console.log(`📊 Detected IPs: ${uniqueIPs.join(', ')}`);

    return {
      success: true,
      ips: uniqueIPs,
      primary_ip: uniqueIPs[0],
      message: 'Add these IPs to your Payscribe IP whitelist',
      instructions: [
        '1. Log into your Payscribe dashboard at payscribe.ng',
        '2. Go to Settings > Security or API Settings',
        '3. Add the detected IP(s) to your whitelist',
        '4. Save changes and retry your API calls',
      ],
    };
  } catch (error: any) {
    console.error('❌ Error detecting IP:', error);
    
    return {
      success: false,
      error: error.message,
      fallback: 'Contact Payscribe support to whitelist Google Cloud us-central1 region IPs',
    };
  }
};
