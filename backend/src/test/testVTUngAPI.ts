/**
 * Test VTU.ng API Endpoints
 * 
 * This function tests VTU.ng API endpoints for betting, electricity, and recharge cards
 */

import * as functions from '../firebase-functions-mock';
import axios from 'axios';
import * as admin from 'firebase-admin';

const VTU_BASE_URL = 'https://vtu.ng/wp-json';

interface VTUConfig {
  username: string;
  password: string;
  token?: string;
  token_expiry?: admin.firestore.Timestamp;
}

/**
 * Get VTU.ng credentials from Firestore
 */
async function getVTUConfig(): Promise<VTUConfig> {
  const configDoc = await admin.firestore()
    .collection('admin_settings')
    .doc('vtu_ng')
    .get();

  if (!configDoc.exists) {
    throw new Error('VTU.ng credentials not configured in admin_settings/vtu_ng');
  }

  const data = configDoc.data() as VTUConfig;
  
  if (!data.username || !data.password) {
    throw new Error('VTU.ng username or password not configured');
  }

  return data;
}

/**
 * Generate or retrieve cached VTU.ng JWT token
 */
async function getVTUToken(): Promise<string> {
  try {
    const config = await getVTUConfig();
    
    // Check if we have a valid cached token (tokens expire after 7 days)
    if (config.token && config.token_expiry) {
      const now = admin.firestore.Timestamp.now();
      const expiryDate = config.token_expiry.toDate();
      const nowDate = now.toDate();
      
      // Refresh token if less than 1 day remaining
      const oneDayInMs = 24 * 60 * 60 * 1000;
      if (expiryDate.getTime() - nowDate.getTime() > oneDayInMs) {
        console.log('✅ Using cached VTU.ng token (expires:', expiryDate.toISOString(), ')');
        return config.token;
      }
    }

    // Generate new token
    console.log('🔄 Generating new VTU.ng token...');
    const response = await axios.post(
      `${VTU_BASE_URL}/jwt-auth/v1/token`,
      {
        username: config.username,
        password: config.password,
      },
      {
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    if (!response.data || !response.data.token) {
      throw new Error('Invalid response from VTU.ng token endpoint');
    }

    const token = response.data.token;
    
    // Cache token for 6 days (refresh before 7-day expiry)
    const expiryDate = new Date();
    expiryDate.setDate(expiryDate.getDate() + 6);
    
    await admin.firestore()
      .collection('admin_settings')
      .doc('vtu_ng')
      .update({
        token,
        token_expiry: admin.firestore.Timestamp.fromDate(expiryDate),
        last_token_refresh: admin.firestore.Timestamp.now(),
      });

    console.log('✅ New VTU.ng token generated (expires:', expiryDate.toISOString(), ')');
    console.log('📧 User:', response.data.user_email);
    
    return token;
  } catch (error: any) {
    console.error('❌ Error getting VTU.ng token:', error.response?.data || error.message);
    throw error;
  }
}

/**
 * Test VTU.ng API endpoints
 */
export const testVTUngAPI = functions.https.onCall(async (data: any, context: any) => {
  // Verify authentication
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { test_type } = data;
  const results: any = {};

  try {
    // Get token
    const token = await getVTUToken();
    results.token_info = {
      has_token: !!token,
      token_length: token?.length,
    };

    // Test 1: Verify Betting Customer
    if (!test_type || test_type === 'verify') {
      const testCustomerId = data.customer_id || '422984'; // Your example
      const testServiceId = data.service_id || 'Bet9ja';
      
      console.log(`🧪 Testing: POST /api/v2/verify-customer (${testServiceId}:${testCustomerId})`);
      try {
        const verifyResponse = await axios.post(
          `${VTU_BASE_URL}/api/v2/verify-customer`,
          {
            customer_id: testCustomerId,
            service_id: testServiceId,
          },
          {
            headers: {
              'Authorization': `Bearer ${token}`,
              'Content-Type': 'application/json',
            },
          }
        );
        
        results.verify = {
          success: true,
          status: verifyResponse.status,
          data: verifyResponse.data,
        };
        console.log('✅ Verify Response:', JSON.stringify(verifyResponse.data, null, 2));
      } catch (error: any) {
        results.verify = {
          success: false,
          error: error.message,
          status: error.response?.status,
          data: error.response?.data,
        };
        console.error('❌ Verify Error:', error.response?.data || error.message);
      }
    }

    // Test 2: Fund Betting Account
    if (!test_type || test_type === 'fund') {
      const testCustomerId = data.customer_id || '422984';
      const testServiceId = data.service_id || 'Bet9ja';
      const testAmount = data.amount || 100; // Minimum amount
      const testRequestId = `TEST_${Date.now()}`;
      
      console.log('🧪 Testing: POST /api/v2/betting');
      console.log('Request payload:', {
        request_id: testRequestId,
        customer_id: testCustomerId,
        service_id: testServiceId,
        amount: testAmount,
      });
      
      try {
        const fundResponse = await axios.post(
          `${VTU_BASE_URL}/api/v2/betting`,
          {
            request_id: testRequestId,
            customer_id: testCustomerId,
            service_id: testServiceId,
            amount: testAmount,
          },
          {
            headers: {
              'Authorization': `Bearer ${token}`,
              'Content-Type': 'application/json',
            },
          }
        );
        
        results.fund = {
          success: true,
          status: fundResponse.status,
          data: fundResponse.data,
          request_id: testRequestId,
        };
        console.log('✅ Fund Response:', JSON.stringify(fundResponse.data, null, 2));
      } catch (error: any) {
        results.fund = {
          success: false,
          error: error.message,
          status: error.response?.status,
          data: error.response?.data,
          request_id: testRequestId,
        };
        console.error('❌ Fund Error:', error.response?.data || error.message);
      }
    }

    // Test 3: Requery Order
    if (!test_type || test_type === 'requery') {
      const testRequestId = data.request_id || results.fund?.request_id;
      
      if (!testRequestId) {
        results.requery = {
          success: false,
          error: 'No request_id provided. Run fund test first or provide request_id.',
        };
      } else {
        console.log(`🧪 Testing: POST /api/v2/requery (${testRequestId})`);
        try {
          const requeryResponse = await axios.post(
            `${VTU_BASE_URL}/api/v2/requery`,
            {
              request_id: testRequestId,
            },
            {
              headers: {
                'Authorization': `Bearer ${token}`,
                'Content-Type': 'application/json',
              },
            }
          );
          
          results.requery = {
            success: true,
            status: requeryResponse.status,
            data: requeryResponse.data,
          };
          console.log('✅ Requery Response:', JSON.stringify(requeryResponse.data, null, 2));
        } catch (error: any) {
          results.requery = {
            success: false,
            error: error.message,
            status: error.response?.status,
            data: error.response?.data,
          };
          console.error('❌ Requery Error:', error.response?.data || error.message);
        }
      }
    }

    return {
      success: true,
      results,
      summary: {
        token_obtained: !!token,
        verify_success: results.verify?.success ?? null,
        fund_success: results.fund?.success ?? null,
        requery_success: results.requery?.success ?? null,
      },
    };
  } catch (error: any) {
    console.error('Test error:', error);
    throw new functions.https.HttpsError(
      'internal',
      'Test failed',
      error.message
    );
  }
});

export default {
  testVTUngAPI,
};

