/**
 * Resolve Bank Account Number
 * 
 * Validates and returns account holder name for a given account number and bank
 * Uses Payscribe account lookup endpoint
 */

import * as admin from 'firebase-admin';
import axios from 'axios';
import { getPayscribeConfig } from '../config/payscribe.config';
import { logAPIActivity } from '../helpers/apiLogger';
import { CallableContext, HttpsError } from '../types/callable.types';

interface ResolveAccountRequest {
  accountNumber: string;
  bankCode: string;
}

/**
 * Resolve account number to get account name
 * This validates the account exists and returns the account holder name
 * Endpoint: POST /payouts/account/lookup
 */
export const resolveAccountNumber = async (
  data: ResolveAccountRequest,
  context: CallableContext
) => {
  const startTime = Date.now();

  try {
    // Check authentication
    if (!context.auth) {
      throw new HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const { accountNumber, bankCode } = data;

    // Validate inputs
    if (!accountNumber || !bankCode) {
      throw new HttpsError(
        'invalid-argument',
        'Account number and bank code are required'
      );
    }

    // Validate account number format (10 digits for Nigerian banks)
    if (!/^\d{10}$/.test(accountNumber)) {
      throw new HttpsError(
        'invalid-argument',
        'Account number must be 10 digits'
      );
    }

    console.log('🔍 [RESOLVE_ACCOUNT] Resolving account...');
    console.log(`   Account: ${accountNumber}`);
    console.log(`   Bank: ${bankCode}`);
    console.log(`   User: ${context.auth.uid}`);

    // Check cache first (1 hour TTL)
    const db = admin.firestore();
    const cacheKey = `${bankCode}_${accountNumber}`;
    const cacheRef = db.collection('account_lookup_cache').doc(cacheKey);
    
    try {
      const cachedDoc = await cacheRef.get();
      if (cachedDoc.exists) {
        const cachedData = cachedDoc.data();
        const cacheAge = Date.now() - cachedData!.cached_at;
        const oneHour = 60 * 60 * 1000;
        
        if (cacheAge < oneHour) {
          console.log('✅ [RESOLVE_ACCOUNT] Using cached result');
          return {
            success: true,
            accountName: cachedData!.account_name,
            accountNumber: accountNumber,
            bankCode: bankCode,
            verified: true,
            cached: true,
          };
        }
      }
    } catch (cacheError) {
      console.log('⚠️ [RESOLVE_ACCOUNT] Cache check failed, proceeding with API call');
    }

    // Get Payscribe configuration
    const config = await getPayscribeConfig();

    const requestData = {
      account: accountNumber,
      bank: bankCode,
    };

    console.log('📤 [RESOLVE_ACCOUNT] Sending request to Payscribe:');
    console.log(`   URL: ${config.baseUrl}/payouts/account/lookup`);
    console.log(`   Data:`, JSON.stringify(requestData));

    // Resolve account via Payscribe API - CORRECT ENDPOINT
    // Uses public key (Bearer token)
    const response = await axios.post(
      `${config.baseUrl}/payouts/account/lookup`,
      requestData,
      {
        headers: {
          'Authorization': `Bearer ${config.publicKey}`,
          'Content-Type': 'application/json',
        },
        timeout: 30000,
      }
    );

    console.log('📥 [RESOLVE_ACCOUNT] API Response:', JSON.stringify(response.data, null, 2));

    if (!response.data || !response.data.status) {
      console.error('❌ [RESOLVE_ACCOUNT] Resolution failed:', response.data);
      
      const errorMessage = response.data?.description || 
                         response.data?.message || 
                         'Could not resolve account number';

      throw new HttpsError(
        'not-found',
        errorMessage
      );
    }

    const accountName = response.data.message?.details?.account_name;

    if (!accountName) {
      throw new HttpsError(
        'not-found',
        'Account not found or invalid'
      );
    }

    const duration = Date.now() - startTime;

    console.log(`✅ [RESOLVE_ACCOUNT] Account resolved: ${accountName}`);
    console.log(`   Duration: ${duration}ms`);

    // Cache the result for 1 hour
    try {
      await cacheRef.set({
        account_name: accountName,
        account_number: accountNumber,
        bank_code: bankCode,
        cached_at: Date.now(),
      });
      console.log('💾 [RESOLVE_ACCOUNT] Result cached');
    } catch (cacheError) {
      console.log('⚠️ [RESOLVE_ACCOUNT] Failed to cache result:', cacheError);
    }

    // Log API activity
    await logAPIActivity({
      user_id: context.auth.uid,
      operation: 'resolve_account',
      category: 'transfer',
      status: 'success',
      metadata: {
        bank_code: bankCode,
        account_number_masked: accountNumber.replace(/\d(?=\d{4})/g, '*'),
        account_name: accountName,
        duration_ms: duration,
      },
    });

    return {
      success: true,
      accountName: accountName,
      accountNumber: accountNumber,
      bankCode: bankCode,
      verified: true,
    };
  } catch (error: any) {
    const duration = Date.now() - startTime;
    
    console.error('❌ [RESOLVE_ACCOUNT] Error:', error.message);
    
    // Log the full error response for debugging
    if (error.response) {
      console.error('📥 [RESOLVE_ACCOUNT] Error Response:', {
        status: error.response.status,
        data: error.response.data,
      });
    }

    // Log failed attempt
    if (context.auth) {
      await logAPIActivity({
        user_id: context.auth.uid,
        operation: 'resolve_account',
        category: 'transfer',
        status: 'failed',
        error: {
          message: error.message,
        },
        metadata: {
          duration_ms: duration,
          error_response: error.response?.data,
        },
      });
    }

    if (error instanceof HttpsError) {
      throw error;
    }

    throw new HttpsError(
      'internal',
      error.message || 'Failed to resolve account number'
    );
  }
};

      // Validate inputs
      if (!accountNumber || !bankCode) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Account number and bank code are required'
        );
      }

      // Validate account number format (10 digits for Nigerian banks)
      if (!/^\d{10}$/.test(accountNumber)) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Account number must be 10 digits'
        );
      }

      console.log('🔍 [RESOLVE_ACCOUNT] Resolving account...');
      console.log(`   Account: ${accountNumber}`);
      console.log(`   Bank: ${bankCode}`);
      console.log(`   User: ${context.auth.uid}`);

      // Check cache first (1 hour TTL)
      const db = admin.firestore();
      const cacheKey = `${bankCode}_${accountNumber}`;
      const cacheRef = db.collection('account_lookup_cache').doc(cacheKey);
      
      try {
        const cachedDoc = await cacheRef.get();
        if (cachedDoc.exists) {
          const cachedData = cachedDoc.data();
          const cacheAge = Date.now() - cachedData!.cached_at;
          const oneHour = 60 * 60 * 1000;
          
          if (cacheAge < oneHour) {
            console.log('✅ [RESOLVE_ACCOUNT] Using cached result');
            return {
              success: true,
              accountName: cachedData!.account_name,
              accountNumber: accountNumber,
              bankCode: bankCode,
              verified: true,
              cached: true,
            };
          }
        }
      } catch (cacheError) {
        console.log('⚠️ [RESOLVE_ACCOUNT] Cache check failed, proceeding with API call');
      }

      // Get Payscribe configuration
      const config = await getPayscribeConfig();

      const requestData = {
        account: accountNumber,
        bank: bankCode,
      };

      console.log('📤 [RESOLVE_ACCOUNT] Sending request to Payscribe:');
      console.log(`   URL: ${config.baseUrl}/payouts/account/lookup`);
      console.log(`   Data:`, JSON.stringify(requestData));

      // Resolve account via Payscribe API - CORRECT ENDPOINT
      // Uses public key (Bearer token)
      const response = await axios.post(
        `${config.baseUrl}/payouts/account/lookup`,
        requestData,
        {
          headers: {
            'Authorization': `Bearer ${config.publicKey}`,
            'Content-Type': 'application/json',
          },
          timeout: 30000,
        }
      );

      console.log('📥 [RESOLVE_ACCOUNT] API Response:', JSON.stringify(response.data, null, 2));

      if (!response.data || !response.data.status) {
        console.error('❌ [RESOLVE_ACCOUNT] Resolution failed:', response.data);
        
        const errorMessage = response.data?.description || 
                           response.data?.message || 
                           'Could not resolve account number';

        throw new functions.https.HttpsError(
          'not-found',
          errorMessage
        );
      }

      const accountName = response.data.message?.details?.account_name;

      if (!accountName) {
        throw new functions.https.HttpsError(
          'not-found',
          'Account not found or invalid'
        );
      }

      const duration = Date.now() - startTime;

      console.log(`✅ [RESOLVE_ACCOUNT] Account resolved: ${accountName}`);
      console.log(`   Duration: ${duration}ms`);

      // Cache the result for 1 hour
      try {
        await cacheRef.set({
          account_name: accountName,
          account_number: accountNumber,
          bank_code: bankCode,
          cached_at: Date.now(),
        });
        console.log('💾 [RESOLVE_ACCOUNT] Result cached');
      } catch (cacheError) {
        console.log('⚠️ [RESOLVE_ACCOUNT] Failed to cache result:', cacheError);
      }

      // Log API activity
      await logAPIActivity({
        user_id: context.auth.uid,
        operation: 'resolve_account',
        category: 'transfer',
        status: 'success',
        metadata: {
          bank_code: bankCode,
          account_number_masked: accountNumber.replace(/\d(?=\d{4})/g, '*'),
          account_name: accountName,
          duration_ms: duration,
        },
      });

      return {
        success: true,
        accountName: accountName,
        accountNumber: accountNumber,
        bankCode: bankCode,
        verified: true,
      };
    } catch (error: any) {
      const duration = Date.now() - startTime;
      
      console.error('❌ [RESOLVE_ACCOUNT] Error:', error.message);
      
      // Log the full error response for debugging
      if (error.response) {
        console.error('📥 [RESOLVE_ACCOUNT] Error Response:', {
          status: error.response.status,
          data: error.response.data,
        });
      }

      // Log failed attempt
      if (context.auth) {
        await logAPIActivity({
          user_id: context.auth.uid,
          operation: 'resolve_account',
          category: 'transfer',
          status: 'failed',
          error: {
            message: error.message,
          },
          metadata: {
            duration_ms: duration,
            error_response: error.response?.data,
          },
        });
      }

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to resolve account number'
      );
    }
  }
);
