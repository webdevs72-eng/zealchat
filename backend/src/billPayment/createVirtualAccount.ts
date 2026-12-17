/**
 * Create Virtual Account Cloud Function
 * 
 * This proxies the virtual account creation request to StroWallet
 * to avoid CORS issues on web and handle authentication properly
 */

import * as functions from '../firebase-functions-mock';
import * as admin from 'firebase-admin';
import axios from 'axios';
import { logVirtualAccountCreation } from '../helpers/apiLogger';

interface CreateVirtualAccountRequest {
  userId: string;
  fullName: string;
  email: string;
  phone: string;
}

interface StroWalletVirtualAccountResponse {
  status: boolean | string;
  message?: string;
  data?: {
    account_number: string;
    account_name: string;
    bank_name: string;
    bank_code: string;
    customer_id?: string;
  };
}

export const createVirtualAccount = functions.https.onCall(
  async (data: CreateVirtualAccountRequest, context) => {
    const startTime = Date.now();
    
    try {
      // ========================================================================
      // STEP 1: Validate Authentication
      // ========================================================================
      if (!context.auth) {
        throw new functions.https.HttpsError(
          'unauthenticated',
          'User must be authenticated to create virtual account'
        );
      }

      const userId = context.auth.uid;

      // Log initiation
      await logVirtualAccountCreation(userId, 'initiated', {
        fullName: data.fullName,
        email: data.email,
        phone: data.phone,
      });

      // Verify userId matches request
      if (data.userId !== userId) {
        throw new functions.https.HttpsError(
          'permission-denied',
          'User ID mismatch'
        );
      }

      console.log(`📱 Creating virtual account for user: ${userId}`);

      // ========================================================================
      // STEP 2: Validate Input
      // ========================================================================
      if (!data.fullName || !data.email || !data.phone) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Missing required fields: fullName, email, phone'
        );
      }

      // ========================================================================
      // STEP 3: Check if User Already Has Virtual Account
      // ========================================================================
      const db = admin.firestore();
      const existingAccount = await db
        .collection('virtual_accounts')
        .doc(userId)
        .get();

      if (existingAccount.exists) {
        console.log(`⚠️ User already has virtual account: ${userId}`);
        return {
          success: false,
          error: 'Virtual account already exists for this user',
          existingAccount: existingAccount.data(),
        };
      }

      // ========================================================================
      // STEP 4: Get StroWallet Configuration
      // ========================================================================
      const adminSettingsDoc = await db
        .collection('admin_settings')
        .doc('default')
        .get();

      if (!adminSettingsDoc.exists) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'StroWallet configuration not found'
        );
      }

      const adminSettings = adminSettingsDoc.data()!;
      const publicKey = adminSettings.strowallet_public_key;
      const secretKey = adminSettings.strowallet_secret_key;

      if (!publicKey || !secretKey) {
        throw new functions.https.HttpsError(
          'failed-precondition',
          'StroWallet API keys not configured'
        );
      }

      // ========================================================================
      // STEP 5: Call StroWallet API to Create Virtual Account
      // ========================================================================
      const webhookUrl = `https://us-central1-${process.env.GCLOUD_PROJECT}.cloudfunctions.net/stroWalletWebhook`;

      console.log('🌐 Calling StroWallet API...');
      console.log('Webhook URL:', webhookUrl);

      const strowalletResponse = await axios.post<StroWalletVirtualAccountResponse>(
        'https://strowallet.com/api/virtual-bank/new-customer',
        {
          public_key: publicKey,  // Add public key to body
          email: data.email,
          account_name: data.fullName,
          phone: data.phone,
          webhook_url: webhookUrl,
          mode: 'test', // Use 'test' for sandbox, 'live' for production
        },
        {
          headers: {
            'Content-Type': 'application/json',
            'Authorization': `Bearer ${secretKey}`,
          },
          timeout: 30000, // 30 seconds timeout
        }
      );

      console.log('✅ StroWallet response:', strowalletResponse.data);

      // ========================================================================
      // STEP 6: Check Response Status
      // ========================================================================
      const responseData = strowalletResponse.data;

      if (responseData.status !== true && responseData.status !== 'true') {
        console.error('❌ StroWallet API error:', JSON.stringify(responseData, null, 2));
        throw new functions.https.HttpsError(
          'internal',
          responseData.message || 'Failed to create virtual account'
        );
      }

      const accountData = responseData.data;

      if (!accountData) {
        throw new functions.https.HttpsError(
          'internal',
          'No account data returned from StroWallet'
        );
      }

      // ========================================================================
      // STEP 7: Save Virtual Account to Firestore
      // ========================================================================
      const virtualAccountDoc = {
        user_id: userId,
        accountNumber: accountData.account_number,
        accountName: accountData.account_name,
        bankName: accountData.bank_name,
        bankCode: accountData.bank_code,
        customerId: accountData.customer_id || '',
        status: 'active',
        isKYCVerified: false,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      };

      await db.collection('virtual_accounts').doc(userId).set(virtualAccountDoc);

      console.log('💾 Virtual account saved to Firestore');

      // ========================================================================
      // STEP 8: Initialize Wallet Balance
      // ========================================================================
      await db.collection('wallet_balances').doc(userId).set({
        balance: 0.0,
        created_at: admin.firestore.FieldValue.serverTimestamp(),
        updated_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      console.log('💰 Wallet balance initialized');

      // ========================================================================
      // STEP 9: Log Activity
      // ========================================================================
      await db.collection('admin_activity_logs').add({
        admin_id: 'system',
        admin_email: 'system@zealchat.app',
        action: 'virtual_account_created',
        details: {
          user_id: userId,
          account_number: accountData.account_number,
          bank_name: accountData.bank_name,
        },
        timestamp: admin.firestore.FieldValue.serverTimestamp(),
      });

      // ========================================================================
      // STEP 10: Return Success
      // ========================================================================
      const duration = Date.now() - startTime;
      
      // Log success
      await logVirtualAccountCreation(userId, 'success', {
        fullName: data.fullName,
        email: data.email,
        phone: data.phone,
        accountNumber: accountData.account_number,
        bankName: accountData.bank_name,
        duration_ms: duration,
      });
      
      return {
        success: true,
        message: 'Virtual account created successfully',
        data: {
          accountNumber: accountData.account_number,
          accountName: accountData.account_name,
          bankName: accountData.bank_name,
          bankCode: accountData.bank_code,
        },
      };
    } catch (error: any) {
      console.error('❌ Error creating virtual account:', error);

      const duration = Date.now() - startTime;
      const userId = context.auth?.uid || 'unknown';
      
      // Log failure
      await logVirtualAccountCreation(userId, 'failed', {
        fullName: data.fullName,
        email: data.email,
        phone: data.phone,
        error: error.message || 'Unknown error',
        duration_ms: duration,
      });

      // Log error
      try {
        await admin.firestore().collection('admin_activity_logs').add({
          admin_id: 'system',
          admin_email: 'system@zealchat.app',
          action: 'virtual_account_creation_failed',
          details: {
            user_id: context.auth?.uid || 'unknown',
            error: error.message,
            stack: error.stack,
          },
          timestamp: admin.firestore.FieldValue.serverTimestamp(),
        });
      } catch (logError) {
        console.error('Failed to log error:', logError);
      }

      // Handle axios errors
      if (error.response) {
        console.error('❌ StroWallet API Error Response:', JSON.stringify({
          status: error.response.status,
          data: error.response.data,
          headers: error.response.headers,
        }, null, 2));
        
        throw new functions.https.HttpsError(
          'internal',
          `StroWallet API error: ${error.response.data?.message || error.message}`
        );
      }

      // Re-throw HttpsError
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      // Generic error
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to create virtual account'
      );
    }
  }
);

