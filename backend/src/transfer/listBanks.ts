/**
 * List Nigerian Banks
 * 
 * Returns a list of all Nigerian banks supported for transfers
 */

import * as admin from 'firebase-admin';
import axios from 'axios';
import { getPayscribeConfig } from '../config/payscribe.config';
import { CallableContext, HttpsError } from '../types/callable.types';

interface Bank {
  id: string;
  name: string;
  code: string;
  logo?: string;
}

// Hardcoded list of Nigerian banks (fallback if API doesn't provide one)
const NIGERIAN_BANKS: Bank[] = [
  { id: '1', name: 'Access Bank', code: '044' },
  { id: '2', name: 'Citibank Nigeria', code: '023' },
  { id: '3', name: 'Ecobank Nigeria', code: '050' },
  { id: '4', name: 'Fidelity Bank', code: '070' },
  { id: '5', name: 'First Bank of Nigeria', code: '011' },
  { id: '6', name: 'First City Monument Bank (FCMB)', code: '214' },
  { id: '7', name: 'Guaranty Trust Bank (GTBank)', code: '058' },
  { id: '8', name: 'Heritage Bank', code: '030' },
  { id: '9', name: 'Keystone Bank', code: '082' },
  { id: '10', name: 'Polaris Bank', code: '076' },
  { id: '11', name: 'Providus Bank', code: '101' },
  { id: '12', name: 'Stanbic IBTC Bank', code: '221' },
  { id: '13', name: 'Standard Chartered Bank', code: '068' },
  { id: '14', name: 'Sterling Bank', code: '232' },
  { id: '15', name: 'Union Bank of Nigeria', code: '032' },
  { id: '16', name: 'United Bank for Africa (UBA)', code: '033' },
  { id: '17', name: 'Unity Bank', code: '215' },
  { id: '18', name: 'Wema Bank', code: '035' },
  { id: '19', name: 'Zenith Bank', code: '057' },
  { id: '20', name: 'Kuda Bank', code: '50211' },
  { id: '21', name: 'Opay', code: '999992' },
  { id: '22', name: 'Palmpay', code: '999991' },
  { id: '23', name: 'Moniepoint MFB', code: '50515' },
  { id: '24', name: 'Rubies MFB', code: '125' },
  { id: '25', name: 'VFD Microfinance Bank', code: '566' },
];

/**
 * Get list of Nigerian banks
 * Uses Payscribe API to fetch all available banks for transfers
 * Falls back to hardcoded list if API doesn't support bank listing
 */
export const listBanks = async (
  data: any,
  context: CallableContext
) => {
  try {
    // Check authentication
    if (!context.auth) {
      throw new HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    console.log('📋 [LIST_BANKS] Fetching Nigerian banks...');

    let banks: Bank[] = [];
    let fromAPI = false;

    // Try to fetch banks from Payscribe API
    try {
      const config = await getPayscribeConfig();

      // Use the correct endpoint: /payouts/bank/list
      const response = await axios.get(
        `${config.baseUrl}/payouts/bank/list`,
        {
          headers: {
            'Authorization': `Bearer ${config.publicKey}`,
            'Content-Type': 'application/json',
          },
          params: {
            country: 'NGN', // Optional, defaults to NGN
          },
          timeout: 10000,
        }
      );

      if (response.data && response.data.status) {
        const bankList = response.data.message?.details || [];
        // Convert Payscribe format to our Bank interface
        banks = bankList.map((bank: any, index: number) => ({
          id: (index + 1).toString(),
          name: bank.name,
          code: bank.code,
        }));
        fromAPI = true;
        console.log(`✅ [LIST_BANKS] Retrieved ${banks.length} banks from Payscribe API`);
      }
    } catch (apiError: any) {
      console.log('⚠️ [LIST_BANKS] API fetch failed, using fallback list:', apiError.message);
    }

    // Use hardcoded list if API didn't return banks
    if (banks.length === 0) {
      banks = NIGERIAN_BANKS;
      console.log(`📋 [LIST_BANKS] Using hardcoded list of ${banks.length} banks`);
    }

    // Cache banks in Firestore for faster subsequent loads
    const db = admin.firestore();
    await db.collection('system_cache').doc('nigerian_banks').set({
      banks: banks,
      updated_at: admin.firestore.FieldValue.serverTimestamp(),
      cached_at: new Date().toISOString(),
      source: fromAPI ? 'api' : 'hardcoded',
    });

    return {
      success: true,
      banks: banks,
      count: banks.length,
      source: fromAPI ? 'api' : 'hardcoded',
    };
  } catch (error: any) {
    console.error('❌ [LIST_BANKS] Error:', error);

    // Try to return cached banks if everything fails
    try {
      const db = admin.firestore();
      const cached = await db.collection('system_cache').doc('nigerian_banks').get();
      
      if (cached.exists) {
        const data = cached.data();
        console.log('⚠️ [LIST_BANKS] Returning cached banks');
        
        return {
          success: true,
          banks: data?.banks || NIGERIAN_BANKS,
          count: data?.banks?.length || NIGERIAN_BANKS.length,
          cached: true,
        };
      }
    } catch (cacheError) {
      console.error('❌ [LIST_BANKS] Cache retrieval failed:', cacheError);
    }

    // Last resort: return hardcoded list
    return {
      success: true,
      banks: NIGERIAN_BANKS,
      count: NIGERIAN_BANKS.length,
      source: 'fallback',
    };
  }
};

      let banks: Bank[] = [];
      let fromAPI = false;

      // Try to fetch banks from Payscribe API
      try {
        const config = await getPayscribeConfig();

        // Use the correct endpoint: /payouts/bank/list
        const response = await axios.get(
          `${config.baseUrl}/payouts/bank/list`,
          {
            headers: {
              'Authorization': `Bearer ${config.publicKey}`,
              'Content-Type': 'application/json',
            },
            params: {
              country: 'NGN', // Optional, defaults to NGN
            },
            timeout: 10000,
          }
        );

        if (response.data && response.data.status) {
          const bankList = response.data.message?.details || [];
          // Convert Payscribe format to our Bank interface
          banks = bankList.map((bank: any, index: number) => ({
            id: (index + 1).toString(),
            name: bank.name,
            code: bank.code,
          }));
          fromAPI = true;
          console.log(`✅ [LIST_BANKS] Retrieved ${banks.length} banks from Payscribe API`);
        }
      } catch (apiError: any) {
        console.log('⚠️ [LIST_BANKS] API fetch failed, using fallback list:', apiError.message);
      }

      // Use hardcoded list if API didn't return banks
      if (banks.length === 0) {
        banks = NIGERIAN_BANKS;
        console.log(`📋 [LIST_BANKS] Using hardcoded list of ${banks.length} banks`);
      }

      // Cache banks in Firestore for faster subsequent loads
      const db = admin.firestore();
      await db.collection('system_cache').doc('nigerian_banks').set({
        banks: banks,
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
        cached_at: new Date().toISOString(),
        source: fromAPI ? 'api' : 'hardcoded',
      });

      return {
        success: true,
        banks: banks,
        count: banks.length,
        source: fromAPI ? 'api' : 'hardcoded',
      };
    } catch (error: any) {
      console.error('❌ [LIST_BANKS] Error:', error);

      // Try to return cached banks if everything fails
      try {
        const db = admin.firestore();
        const cached = await db.collection('system_cache').doc('nigerian_banks').get();
        
        if (cached.exists) {
          const data = cached.data();
          console.log('⚠️ [LIST_BANKS] Returning cached banks');
          
          return {
            success: true,
            banks: data?.banks || NIGERIAN_BANKS,
            count: data?.banks?.length || NIGERIAN_BANKS.length,
            cached: true,
          };
        }
      } catch (cacheError) {
        console.error('❌ [LIST_BANKS] Cache retrieval failed:', cacheError);
      }

      // Last resort: return hardcoded list
      return {
        success: true,
        banks: NIGERIAN_BANKS,
        count: NIGERIAN_BANKS.length,
        source: 'fallback',
      };
    }
  }
);
