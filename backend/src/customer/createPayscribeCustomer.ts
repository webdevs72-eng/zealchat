/**
 * Create Payscribe Customer (Tier-0)
 * 
 * Callable function to create a basic Payscribe customer account
 * This is called during user onboarding
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { createCustomer } from '../helpers/payscribeClient';

interface CreateCustomerRequest {
  first_name: string;
  last_name: string;
  email: string;
  phone: string;
}

interface CreateCustomerResponse {
  success: boolean;
  customer_id?: string;
  tier: 'tier0';
  error?: string;
}

export const createPayscribeCustomer = functions.https.onCall(
  async (data: CreateCustomerRequest, context): Promise<CreateCustomerResponse> => {
    try {
      // ========================================================================
      // STEP 1: Validate Authentication
      // ========================================================================
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated'
        );
      }

      const userId = context.auth.uid;

      console.log(`👤 Creating Payscribe customer for user: ${userId}`);

      // ========================================================================
      // STEP 2: Validate Input
      // ========================================================================
      if (!data.first_name || !data.last_name || !data.email || !data.phone) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'First name, last name, email, and phone are required'
        );
      }

      // ========================================================================
      // STEP 3: Check if Customer Already Exists
      // ========================================================================
      const db = admin.firestore();
      const userDoc = await db.collection('users').doc(userId).get();

      if (userDoc.exists && userDoc.data()?.payscribe_customer_id) {
        console.log(`✅ Customer already exists: ${userDoc.data()?.payscribe_customer_id}`);
        return {
          success: true,
          customer_id: userDoc.data()!.payscribe_customer_id,
          tier: 'tier0',
        };
      }

      // ========================================================================
      // STEP 4: Create Payscribe Customer
      // ========================================================================
      console.log('🌐 Calling Payscribe Create Customer API...');

      // Detect our outbound IP first
      try {
        const axios = require('axios');
        const ipResponse = await axios.get('https://api.ipify.org?format=json', { timeout: 5000 });
        console.log(`🔍 OUR OUTBOUND IP: ${ipResponse.data.ip}`);
        console.log(`📋 ADD THIS IP TO PAYSCRIBE WHITELIST: ${ipResponse.data.ip}`);
      } catch (ipError: any) {
        console.warn('⚠️  Could not detect IP:', ipError?.message || 'Unknown error');
      }

      const response = await createCustomer(
        data.first_name,
        data.last_name,
        data.email,
        data.phone
      );

      console.log(`✅ Payscribe customer created: ${response.customer_id}`);

      // ========================================================================
      // STEP 5: Save Customer ID to Firestore
      // ========================================================================
      await db.collection('users').doc(userId).set(
        {
          payscribe_customer_id: response.customer_id,
          payscribe_tier: 'tier0',
          has_completed_onboarding: true,
          updated_at: admin.firestore.FieldValue.serverTimestamp(),
        },
        { merge: true }
      );

      console.log(`💾 Saved customer ID to user document`);

      return {
        success: true,
        customer_id: response.customer_id,
        tier: 'tier0',
      };
    } catch (error: any) {
      console.error('❌ Error creating Payscribe customer:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to create customer'
      );
    }
  }
);
