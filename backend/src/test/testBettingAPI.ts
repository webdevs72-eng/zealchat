/**
 * Test Betting API Endpoints
 * 
 * This function tests all Payscribe betting endpoints to understand exact responses
 */

import * as functions from '../firebase-functions-mock';
import axios from 'axios';
import { getPayscribeConfig } from '../config/payscribe.config';

/**
 * Test all betting endpoints
 */
export const testBettingAPI = functions.https.onCall(async (data: any, context: any) => {
  // Verify authentication (admin only for testing)
  if (!context.auth) {
    throw new functions.https.HttpsError(
      'unauthenticated',
      'User must be authenticated'
    );
  }

  const { test_type } = data;
  const results: any = {};

  try {
    // Get Payscribe config
    const payscribeConfig = await getPayscribeConfig();
    const PAYSCRIBE_API_KEY = payscribeConfig.secretKey;
    const PAYSCRIBE_BASE_URL = payscribeConfig.baseUrl;

    console.log(`Using Payscribe base URL: ${PAYSCRIBE_BASE_URL}`);

    // Test 1: Fetch betting providers
    if (!test_type || test_type === 'list') {
      console.log('🧪 Testing: GET /betting/list');
      try {
        const listResponse = await axios.get(`${PAYSCRIBE_BASE_URL}/betting/list`, {
          headers: {
            'Authorization': `Bearer ${PAYSCRIBE_API_KEY}`,
            'Content-Type': 'application/json',
          },
        });
        
        results.list = {
          success: true,
          status: listResponse.status,
          data: listResponse.data,
        };
        console.log('✅ List Response:', JSON.stringify(listResponse.data, null, 2));
      } catch (error: any) {
        results.list = {
          success: false,
          error: error.message,
          status: error.response?.status,
          data: error.response?.data,
        };
        console.error('❌ List Error:', error.response?.data || error.message);
      }
    }

    // Test 2: Validate betting account
    if (!test_type || test_type === 'lookup') {
      const testBetId = data.bet_id || 'bet9ja'; // Default test
      const testCustomerId = data.customer_id || '422984'; // From your example
      
      console.log(`🧪 Testing: GET /betting/lookup?bet_id=${testBetId}&customer_id=${testCustomerId}`);
      try {
        const lookupResponse = await axios.get(
          `${PAYSCRIBE_BASE_URL}/betting/lookup`,
          {
            params: {
              bet_id: testBetId,
              customer_id: testCustomerId,
            },
            headers: {
              'Authorization': `Bearer ${PAYSCRIBE_API_KEY}`,
              'Content-Type': 'application/json',
            },
          }
        );
        
        results.lookup = {
          success: true,
          status: lookupResponse.status,
          data: lookupResponse.data,
        };
        console.log('✅ Lookup Response:', JSON.stringify(lookupResponse.data, null, 2));
      } catch (error: any) {
        results.lookup = {
          success: false,
          error: error.message,
          status: error.response?.status,
          data: error.response?.data,
        };
        console.error('❌ Lookup Error:', error.response?.data || error.message);
      }
    }

    // Test 3: Fund betting wallet
    if (!test_type || test_type === 'vend') {
      const testBetId = data.bet_id || 'bet9ja';
      const testCustomerId = data.customer_id || '422984';
      const testCustomerName = data.customer_name || 'Test User';
      const testAmount = data.amount || 100; // Minimum amount
      const testRef = `TEST_${Date.now()}`;
      
      console.log('🧪 Testing: POST /betting/vend');
      console.log('Request payload:', {
        bet_id: testBetId,
        customer_id: testCustomerId,
        customer_name: testCustomerName,
        amount: testAmount,
        ref: testRef,
      });
      
      try {
        const vendResponse = await axios.post(
          `${PAYSCRIBE_BASE_URL}/betting/vend`,
          {
            bet_id: testBetId,
            customer_id: testCustomerId,
            customer_name: testCustomerName,
            amount: testAmount,
            ref: testRef,
          },
          {
            headers: {
              'Authorization': `Bearer ${PAYSCRIBE_API_KEY}`,
              'Content-Type': 'application/json',
            },
          }
        );
        
        results.vend = {
          success: true,
          status: vendResponse.status,
          data: vendResponse.data,
        };
        console.log('✅ Vend Response:', JSON.stringify(vendResponse.data, null, 2));
      } catch (error: any) {
        results.vend = {
          success: false,
          error: error.message,
          status: error.response?.status,
          data: error.response?.data,
        };
        console.error('❌ Vend Error:', error.response?.data || error.message);
      }
    }

    return {
      success: true,
      results,
      summary: {
        list_success: results.list?.success ?? null,
        lookup_success: results.lookup?.success ?? null,
        vend_success: results.vend?.success ?? null,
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
  testBettingAPI,
};

