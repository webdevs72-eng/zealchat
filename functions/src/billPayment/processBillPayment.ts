/**
 * Unified Bill Payment Cloud Function
 * 
 * Single cloud function that handles all bill payment types:
 * - Airtime
 * - Data
 * - Cable TV
 * - Electricity
 * - Betting
 * 
 * Uses provider factory to dynamically select API provider
 * Architecture: Unified purchase flow with provider abstraction
 */

import * as functions from 'firebase-functions';
import * as admin from 'firebase-admin';
import { ProviderFactory } from './providers/ProviderFactory';
import {
  AirtimeRequest,
  DataRequest,
  CableRequest,
  ElectricityRequest,
  BettingRequest,
} from './providers/IBillPaymentProvider';

// Request type definitions
interface ProcessBillPaymentRequest {
  billType: 'airtime' | 'data' | 'cable' | 'electricity' | 'betting';
  phone?: string;
  network?: string;
  amount: number;
  pin: string;
  
  // Data-specific
  planId?: string;
  
  // Cable-specific
  smartcard?: string;
  cableProvider?: string;
  packageId?: string;
  
  // Electricity-specific
  meterNumber?: string;
  disco?: string;
  meterType?: 'prepaid' | 'postpaid';
  
  // Betting-specific
  customerId?: string;
  bettingProvider?: string;
  
  // ZealPoints
  zealPointsToUse?: number;
}

interface ProcessBillPaymentResponse {
  success: boolean;
  transactionId: string;
  transactionRef?: string;
  providerRef?: string;
  status: 'completed' | 'pending' | 'failed' | 'processing';
  message: string;
  token?: string; // For electricity
  units?: string; // For electricity
  pointsEarned?: number;
  errorMessage?: string;
}

/**
 * Process Bill Payment - Unified Cloud Function
 */
export const processBillPayment = functions.https.onCall(
  async (
    data: ProcessBillPaymentRequest,
    context
  ): Promise<ProcessBillPaymentResponse> => {
    console.log('🎯 processBillPayment called:', {
      billType: data.billType,
      amount: data.amount,
      userId: context.auth?.uid,
    });

    // ========================================================================
    // STEP 1: AUTHENTICATION
    // ========================================================================
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated'
      );
    }

    const userId = context.auth.uid;
    const db = admin.firestore();

    // ========================================================================
    // STEP 2: VALIDATE INPUT
    // ========================================================================
    if (!data.billType || !data.amount || !data.pin) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Bill type, amount, and PIN are required'
      );
    }

    // Validate amount range
    if (data.amount < 50 || data.amount > 500000) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Amount must be between ₦50 and ₦500,000'
      );
    }

    // ========================================================================
    // STEP 3: VERIFY PIN
    // ========================================================================
    // TODO: Implement PIN verification
    console.log('🔐 PIN verification (placeholder)');

    // ========================================================================
    // STEP 4: CHECK WALLET BALANCE
    // ========================================================================
    // TODO: Implement wallet balance check
    console.log('💰 Wallet balance check (placeholder)');

    // ========================================================================
    // STEP 5: CREATE TRANSACTION RECORD
    // ========================================================================
    const transactionRef = db.collection('bill_payment_transactions').doc();
    const transactionId = transactionRef.id;

    await transactionRef.set({
      user_id: userId,
      bill_type: data.billType,
      amount: data.amount,
      status: 'pending',
      created_at: admin.firestore.FieldValue.serverTimestamp(),
      metadata: {
        phone: data.phone,
        network: data.network,
        planId: data.planId,
        smartcard: data.smartcard,
        cableProvider: data.cableProvider,
        packageId: data.packageId,
        meterNumber: data.meterNumber,
        disco: data.disco,
        meterType: data.meterType,
        customerId: data.customerId,
        bettingProvider: data.bettingProvider,
      },
    });

    console.log(`📝 Transaction created: ${transactionId}`);

    try {
      // ========================================================================
      // STEP 6: GET ACTIVE PROVIDER
      // ========================================================================
      console.log('🏭 Getting active payment provider...');
      const provider = await ProviderFactory.getActiveProvider();

      console.log(`✅ Using provider: ${provider.providerName}`);

      // ========================================================================
      // STEP 7: DEBIT WALLET
      // ========================================================================
      // TODO: Implement wallet debit
      console.log('💸 Wallet debited (placeholder)');

      // ========================================================================
      // STEP 8: CALL PROVIDER API
      // ========================================================================
      let providerResponse;

      switch (data.billType) {
        case 'airtime':
          if (!data.phone || !data.network) {
            throw new Error('Phone and network are required for airtime');
          }
          providerResponse = await provider.purchaseAirtime({
            requestId: transactionId,
            phone: data.phone,
            network: data.network,
            amount: data.amount,
          });
          break;

        case 'data':
          if (!data.phone || !data.network || !data.planId) {
            throw new Error('Phone, network, and plan ID are required for data');
          }
          providerResponse = await provider.purchaseData({
            requestId: transactionId,
            phone: data.phone,
            network: data.network,
            planId: data.planId,
            amount: data.amount,
          });
          break;

        case 'cable':
          if (!data.smartcard || !data.cableProvider || !data.packageId) {
            throw new Error(
              'Smartcard, provider, and package ID are required for cable TV'
            );
          }
          providerResponse = await provider.purchaseCableTV({
            requestId: transactionId,
            smartcard: data.smartcard,
            provider: data.cableProvider,
            packageId: data.packageId,
            amount: data.amount,
          });
          break;

        case 'electricity':
          if (!data.meterNumber || !data.disco || !data.meterType) {
            throw new Error(
              'Meter number, disco, and meter type are required for electricity'
            );
          }
          providerResponse = await provider.purchaseElectricity({
            requestId: transactionId,
            meterNumber: data.meterNumber,
            disco: data.disco,
            meterType: data.meterType,
            amount: data.amount,
          });
          break;

        case 'betting':
          if (!data.customerId || !data.bettingProvider) {
            throw new Error(
              'Customer ID and provider are required for betting'
            );
          }
          providerResponse = await provider.fundBettingWallet({
            requestId: transactionId,
            customerId: data.customerId,
            provider: data.bettingProvider,
            amount: data.amount,
          });
          break;

        default:
          throw new Error(`Unsupported bill type: ${data.billType}`);
      }

      console.log('📥 Provider response:', providerResponse);

      // ========================================================================
      // STEP 9: UPDATE TRANSACTION STATUS
      // ========================================================================
      await transactionRef.update({
        status: providerResponse.status,
        provider_ref: providerResponse.providerRef,
        completed_at:
          providerResponse.status === 'completed'
            ? admin.firestore.FieldValue.serverTimestamp()
            : null,
        token: providerResponse.token || null,
        units: providerResponse.units || null,
        message: providerResponse.message,
        error_message: providerResponse.errorMessage || null,
        provider_data: providerResponse.data || null,
      });

      // ========================================================================
      // STEP 10: HANDLE SUCCESS/FAILURE
      // ========================================================================
      if (providerResponse.success && providerResponse.status === 'completed') {
        console.log('✅ Transaction successful');

        // TODO: Award ZealPoints
        // TODO: Send notification

        return {
          success: true,
          transactionId: transactionId,
          transactionRef: providerResponse.transactionRef,
          providerRef: providerResponse.providerRef,
          status: 'completed',
          message: providerResponse.message || 'Transaction successful',
          token: providerResponse.token,
          units: providerResponse.units,
        };
      } else if (providerResponse.status === 'pending') {
        console.log('⏳ Transaction pending');

        return {
          success: false,
          transactionId: transactionId,
          transactionRef: providerResponse.transactionRef,
          providerRef: providerResponse.providerRef,
          status: 'pending',
          message:
            providerResponse.message ||
            'Transaction is being processed. Please check back later.',
        };
      } else {
        console.log('❌ Transaction failed');

        // TODO: Refund wallet

        throw new functions.https.HttpsError(
          'internal',
          providerResponse.errorMessage || 'Transaction failed'
        );
      }
    } catch (error: any) {
      console.error('❌ Error processing bill payment:', error);

      // Update transaction as failed
      await transactionRef.update({
        status: 'failed',
        error_message: error.message,
        completed_at: admin.firestore.FieldValue.serverTimestamp(),
      });

      // TODO: Refund wallet

      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Transaction failed. Please try again.'
      );
    }
  }
);
