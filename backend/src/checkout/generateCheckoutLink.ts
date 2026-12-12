/**
 * Generate Checkout Link Cloud Function
 * 
 * Callable function that generates a StroWallet checkout payment link
 * for users to fund their wallet
 */

import * as admin from 'firebase-admin';
import axios from 'axios';
import {
  createCheckoutTransaction,
  generateCheckoutReference,
} from '../helpers/checkoutHelpers';
import { logAPIActivity } from '../helpers/apiLogger';
import { CallableContext, HttpsError } from '../types/callable.types';

interface GenerateCheckoutLinkRequest {
  amount: number;
  email?: string;
  phone?: string;
  redirectUrl?: string;
}

interface GenerateCheckoutLinkResponse {
  success: boolean;
  checkoutUrl?: string;
  reference?: string;
  transactionId?: string;
  error?: string;
}

interface StroWalletCheckoutResponse {
  status: boolean | string;
  message?: string;
  data?: {
    payment_url?: string;
    checkout_url?: string;
    reference?: string;
  };
}

export const generateCheckoutLink = async (
  data: GenerateCheckoutLinkRequest,
  context: CallableContext
): Promise<GenerateCheckoutLinkResponse> => {
  const startTime = Date.now();
  
  try {
    // ========================================================================
    // STEP 1: Validate Authentication
    // ========================================================================
    if (!context.auth) {
      throw new HttpsError(
        'unauthenticated',
        'User must be authenticated to generate checkout link'
      );
    }

    const userId = context.auth.uid;
    const userEmail = context.auth.token?.email || data.email;

    console.log(`💳 Generating checkout link for user: ${userId}`);

    // ========================================================================
    // STEP 2: Validate Input
    // ========================================================================
    if (!data.amount || data.amount <= 0) {
      throw new HttpsError(
        'invalid-argument',
        'Amount must be greater than zero'
      );
    }

    if (!userEmail) {
      throw new HttpsError(
        'invalid-argument',
        'Email is required for checkout'
      );
    }

    // Minimum amount check (₦100)
    if (data.amount < 100) {
      throw new HttpsError(
        'invalid-argument',
        'Minimum deposit amount is ₦100'
      );
    }

    // Maximum amount check (₦1,000,000)
    if (data.amount > 1000000) {
      throw new HttpsError(
        'invalid-argument',
        'Maximum deposit amount is ₦1,000,000'
      );
    }

    // ========================================================================
    // STEP 3: Get StroWallet Configuration
    // ========================================================================
    const db = admin.firestore();
    const adminSettingsDoc = await db
      .collection('admin_settings')
      .doc('default')
      .get();

    if (!adminSettingsDoc.exists) {
      throw new HttpsError(
        'failed-precondition',
        'StroWallet configuration not found'
      );
    }

    const adminSettings = adminSettingsDoc.data()!;
    const publicKey = adminSettings.strowallet_public_key;
    const secretKey = adminSettings.strowallet_secret_key;

    if (!publicKey || !secretKey) {
      throw new HttpsError(
        'failed-precondition',
        'StroWallet API keys not configured'
      );
    }

    // ========================================================================
    // STEP 4: Generate Unique Reference
    // ========================================================================
    const reference = generateCheckoutReference();
    
    // Callback URL for webhook
    const callbackUrl = `https://us-central1-${process.env.GCLOUD_PROJECT}.cloudfunctions.net/strowalletCheckoutWebhook`;
    
    // Redirect URLs (success and cancel)
    const successUrl = data.redirectUrl || `https://flutterpay-b3e07.web.app/payment_success.html?reference=${reference}`;
    const cancelUrl = data.redirectUrl || `https://flutterpay-b3e07.web.app/payment_cancelled.html?reference=${reference}`;

    // Build query parameters
    const queryParams = new URLSearchParams({
      public_key: publicKey,
      amount: data.amount.toString(),
      currency: 'NGN',
      description: `ZealChat wallet funding - ${reference}`,
      customer_name: context.auth.token?.name || 'ZealChat User',
      customer_email: userEmail,
      callback_url: callbackUrl,
      success_url: successUrl,
      cancel_url: cancelUrl,
    });

    console.log('🌐 Calling StroWallet Checkout API...');
    console.log(`Amount: ₦${data.amount}, Reference: ${reference}`);
    console.log(`Full URL: https://strowallet.com/pay/?${queryParams.toString()}`);

    // ========================================================================
    // STEP 5: Call StroWallet Checkout API
    // ========================================================================
    // Note: StroWallet expects query parameters in POST request
    const strowalletResponse = await axios.post<StroWalletCheckoutResponse>(
      `https://strowallet.com/pay/?${queryParams.toString()}`,
      null,
      {
        headers: {
          'Content-Type': 'application/json',
        },
        timeout: 30000,
      }
    );

    console.log('✅ StroWallet checkout response:', JSON.stringify(strowalletResponse.data, null, 2));
    console.log('📋 Response status:', strowalletResponse.status);
    console.log('🔗 Checkout URL:', strowalletResponse.data?.data?.checkout_url);

    // ========================================================================
    // STEP 6: Check Response Status
    // ========================================================================
    const responseData = strowalletResponse.data;

    if (responseData.status !== true && responseData.status !== 'true') {
      console.error('❌ StroWallet checkout error:', responseData.message);
      throw new HttpsError(
        'internal',
        responseData.message || 'Failed to generate checkout link'
      );
    }

    const checkoutUrl = responseData.data?.payment_url || responseData.data?.checkout_url;
    const strowalletReference = responseData.data?.reference; // StroWallet's own reference

    if (!checkoutUrl) {
      throw new HttpsError(
        'internal',
        'No checkout URL returned from StroWallet'
      );
    }

    console.log(`✅ StroWallet Reference: ${strowalletReference}`);
    console.log(`✅ Our Reference: ${reference}`);

    // ========================================================================
    // STEP 7: Get Deposit Fee Settings
    // ========================================================================
    const depositFeeDoc = await db
      .collection('admin_settings')
      .doc('default')
      .get();
    
    const depositFeeMode = depositFeeDoc.exists 
      ? depositFeeDoc.data()?.deposit_fee_mode || 'none' 
      : 'none';
    const depositFeeValue = depositFeeDoc.exists
      ? depositFeeDoc.data()?.deposit_fee_value || 0
      : 0;
    
    // Calculate deposit fee
    let depositFee = 0;
    if (depositFeeMode === 'percentage') {
      depositFee = (data.amount * depositFeeValue) / 100;
    } else if (depositFeeMode === 'fixed') {
      depositFee = depositFeeValue;
    }
    
    console.log(`💰 Deposit fee: ₦${depositFee} (${depositFeeMode}: ${depositFeeValue})`);

    // ========================================================================
    // STEP 8: Save Checkout Transaction to Firestore
    // ========================================================================
    const transactionId = await createCheckoutTransaction(
      userId,
      data.amount,
      userEmail,
      reference,
      checkoutUrl,
      {
        phone: data.phone,
        success_url: successUrl,
        cancel_url: cancelUrl,
        strowallet_reference: strowalletReference, // Store StroWallet's reference
        deposit_fee: depositFee,
        deposit_fee_mode: depositFeeMode,
        deposit_fee_value: depositFeeValue,
      }
    );

    console.log(`💾 Saved checkout transaction: ${transactionId}`);
    console.log(`📝 Our Reference: ${reference}`);
    console.log(`📝 StroWallet Reference: ${strowalletReference}`);

    // ========================================================================
    // STEP 8: Log Activity
    // ========================================================================
    const duration = Date.now() - startTime;
    
    await logAPIActivity({
      user_id: userId,
      operation: 'generate_checkout_link',
      category: 'checkout_payment',
      status: 'success',
      metadata: {
        amount: data.amount,
        reference,
        transaction_id: transactionId,
        duration_ms: duration,
        function_name: 'generateCheckoutLink',
      },
    });

    // ========================================================================
    // STEP 9: Return Success
    // ========================================================================
    return {
      success: true,
      checkoutUrl,
      reference,
      transactionId,
    };
  } catch (error: any) {
    console.error('❌ Error generating checkout link:', error);

    const duration = Date.now() - startTime;
    const userId = context.auth?.uid || 'unknown';

    // Log error
    await logAPIActivity({
      user_id: userId,
      operation: 'generate_checkout_link',
      category: 'checkout_payment',
      status: 'failed',
      metadata: {
        amount: data.amount,
        duration_ms: duration,
        function_name: 'generateCheckoutLink',
      },
      error: {
        message: error.message,
        code: error.code,
      },
    });

    // Re-throw HttpsError
    if (error instanceof HttpsError) {
      throw error;
    }

    // Handle axios errors
    if (error.response) {
      console.error('❌ StroWallet API Error:', JSON.stringify({
        status: error.response.status,
        data: error.response.data,
      }, null, 2));
      
      throw new HttpsError(
        'internal',
        `StroWallet error: ${error.response.data?.message || error.message}`
      );
    }

    // Generic error
    throw new HttpsError(
      'internal',
      error.message || 'Failed to generate checkout link'
    );
  }
};

      // ========================================================================
      // STEP 2: Validate Input
      // ========================================================================
      if (!data.amount || data.amount <= 0) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Amount must be greater than zero'
        );
      }

      if (!userEmail) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Email is required for checkout'
        );
      }

      // Minimum amount check (₦100)
      if (data.amount < 100) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Minimum deposit amount is ₦100'
        );
      }

      // Maximum amount check (₦1,000,000)
      if (data.amount > 1000000) {
        throw new functions.https.HttpsError(
          'invalid-argument',
          'Maximum deposit amount is ₦1,000,000'
        );
      }

      // ========================================================================
      // STEP 3: Get StroWallet Configuration
      // ========================================================================
      const db = admin.firestore();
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
      // STEP 4: Generate Unique Reference
      // ========================================================================
      const reference = generateCheckoutReference();
      
      // Callback URL for webhook
      const callbackUrl = `https://us-central1-${process.env.GCLOUD_PROJECT}.cloudfunctions.net/strowalletCheckoutWebhook`;
      
      // Redirect URLs (success and cancel)
      const successUrl = data.redirectUrl || `https://flutterpay-b3e07.web.app/payment_success.html?reference=${reference}`;
      const cancelUrl = data.redirectUrl || `https://flutterpay-b3e07.web.app/payment_cancelled.html?reference=${reference}`;

      // Build query parameters
      const queryParams = new URLSearchParams({
        public_key: publicKey,
        amount: data.amount.toString(),
        currency: 'NGN',
        description: `ZealChat wallet funding - ${reference}`,
        customer_name: context.auth.token.name || 'ZealChat User',
        customer_email: userEmail,
        callback_url: callbackUrl,
        success_url: successUrl,
        cancel_url: cancelUrl,
      });

      console.log('🌐 Calling StroWallet Checkout API...');
      console.log(`Amount: ₦${data.amount}, Reference: ${reference}`);
      console.log(`Full URL: https://strowallet.com/pay/?${queryParams.toString()}`);

      // ========================================================================
      // STEP 5: Call StroWallet Checkout API
      // ========================================================================
      // Note: StroWallet expects query parameters in POST request
      const strowalletResponse = await axios.post<StroWalletCheckoutResponse>(
        `https://strowallet.com/pay/?${queryParams.toString()}`,
        null,
        {
          headers: {
            'Content-Type': 'application/json',
          },
          timeout: 30000,
        }
      );

      console.log('✅ StroWallet checkout response:', JSON.stringify(strowalletResponse.data, null, 2));
      console.log('📋 Response status:', strowalletResponse.status);
      console.log('🔗 Checkout URL:', strowalletResponse.data?.data?.checkout_url);

      // ========================================================================
      // STEP 6: Check Response Status
      // ========================================================================
      const responseData = strowalletResponse.data;

      if (responseData.status !== true && responseData.status !== 'true') {
        console.error('❌ StroWallet checkout error:', responseData.message);
        throw new functions.https.HttpsError(
          'internal',
          responseData.message || 'Failed to generate checkout link'
        );
      }

      const checkoutUrl = responseData.data?.payment_url || responseData.data?.checkout_url;
      const strowalletReference = responseData.data?.reference; // StroWallet's own reference

      if (!checkoutUrl) {
        throw new functions.https.HttpsError(
          'internal',
          'No checkout URL returned from StroWallet'
        );
      }

      console.log(`✅ StroWallet Reference: ${strowalletReference}`);
      console.log(`✅ Our Reference: ${reference}`);

      // ========================================================================
      // STEP 7: Get Deposit Fee Settings
      // ========================================================================
      const depositFeeDoc = await db
        .collection('admin_settings')
        .doc('default')
        .get();
      
      const depositFeeMode = depositFeeDoc.exists 
        ? depositFeeDoc.data()?.deposit_fee_mode || 'none' 
        : 'none';
      const depositFeeValue = depositFeeDoc.exists
        ? depositFeeDoc.data()?.deposit_fee_value || 0
        : 0;
      
      // Calculate deposit fee
      let depositFee = 0;
      if (depositFeeMode === 'percentage') {
        depositFee = (data.amount * depositFeeValue) / 100;
      } else if (depositFeeMode === 'fixed') {
        depositFee = depositFeeValue;
      }
      
      console.log(`💰 Deposit fee: ₦${depositFee} (${depositFeeMode}: ${depositFeeValue})`);

      // ========================================================================
      // STEP 8: Save Checkout Transaction to Firestore
      // ========================================================================
      const transactionId = await createCheckoutTransaction(
        userId,
        data.amount,
        userEmail,
        reference,
        checkoutUrl,
        {
          phone: data.phone,
          success_url: successUrl,
          cancel_url: cancelUrl,
          strowallet_reference: strowalletReference, // Store StroWallet's reference
          deposit_fee: depositFee,
          deposit_fee_mode: depositFeeMode,
          deposit_fee_value: depositFeeValue,
        }
      );

      console.log(`💾 Saved checkout transaction: ${transactionId}`);
      console.log(`📝 Our Reference: ${reference}`);
      console.log(`📝 StroWallet Reference: ${strowalletReference}`);

      // ========================================================================
      // STEP 8: Log Activity
      // ========================================================================
      const duration = Date.now() - startTime;
      
      await logAPIActivity({
        user_id: userId,
        operation: 'generate_checkout_link',
        category: 'checkout_payment',
        status: 'success',
        metadata: {
          amount: data.amount,
          reference,
          transaction_id: transactionId,
          duration_ms: duration,
          function_name: 'generateCheckoutLink',
        },
      });

      // ========================================================================
      // STEP 9: Return Success
      // ========================================================================
      return {
        success: true,
        checkoutUrl,
        reference,
        transactionId,
      };
    } catch (error: any) {
      console.error('❌ Error generating checkout link:', error);

      const duration = Date.now() - startTime;
      const userId = context.auth?.uid || 'unknown';

      // Log error
      await logAPIActivity({
        user_id: userId,
        operation: 'generate_checkout_link',
        category: 'checkout_payment',
        status: 'failed',
        metadata: {
          amount: data.amount,
          duration_ms: duration,
          function_name: 'generateCheckoutLink',
        },
        error: {
          message: error.message,
          code: error.code,
        },
      });

      // Re-throw HttpsError
      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      // Handle axios errors
      if (error.response) {
        console.error('❌ StroWallet API Error:', JSON.stringify({
          status: error.response.status,
          data: error.response.data,
        }, null, 2));
        
        throw new functions.https.HttpsError(
          'internal',
          `StroWallet error: ${error.response.data?.message || error.message}`
        );
      }

      // Generic error
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to generate checkout link'
      );
    }
  }
);
