/**
 * Validate Customer Cloud Function
 * 
 * Validates customer information for:
 * - Electricity meters (IKEDC, EKEDC, etc.)
 * - Cable TV smartcards (DSTV, GOTV, Startimes)
 * 
 * Uses active provider to perform validation
 */

import * as functions from 'firebase-functions';
import { ProviderFactory } from './providers/ProviderFactory';

interface ValidateCustomerRequest {
  serviceType: 'electricity' | 'cable';
  identifier: string; // Meter number or smartcard number
  provider: string; // Disco name or cable provider name
}

interface ValidateCustomerResponse {
  isValid: boolean;
  customerName?: string;
  customerAddress?: string;
  currentPlan?: string;
  meterType?: string;
  errorMessage?: string;
}

/**
 * Validate Customer - Cloud Function
 */
export const validateCustomer = functions.https.onCall(
  async (
    data: ValidateCustomerRequest,
    context
  ): Promise<ValidateCustomerResponse> => {
    console.log('🔍 validateCustomer called:', {
      serviceType: data.serviceType,
      identifier: data.identifier,
      provider: data.provider,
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

    // ========================================================================
    // STEP 2: VALIDATE INPUT
    // ========================================================================
    if (!data.serviceType || !data.identifier || !data.provider) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Service type, identifier, and provider are required'
      );
    }

    // Validate service type
    if (data.serviceType !== 'electricity' && data.serviceType !== 'cable') {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Service type must be "electricity" or "cable"'
      );
    }

    // Validate identifier length
    if (data.identifier.length < 8) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Invalid meter number or smartcard number'
      );
    }

    try {
      // ========================================================================
      // STEP 3: GET ACTIVE PROVIDER
      // ========================================================================
      console.log('🏭 Getting active payment provider...');
      const provider = await ProviderFactory.getActiveProvider();

      console.log(`✅ Using provider: ${provider.providerName}`);

      // ========================================================================
      // STEP 4: CALL PROVIDER VALIDATION API
      // ========================================================================
      const validationResult = await provider.validateCustomer({
        identifier: data.identifier,
        serviceType: data.provider, // e.g., 'ikeja-electric', 'dstv'
      });

      console.log('📥 Validation result:', validationResult);

      // ========================================================================
      // STEP 5: RETURN RESULT
      // ========================================================================
      if (validationResult.isValid) {
        console.log('✅ Customer validation successful');

        return {
          isValid: true,
          customerName: validationResult.customerName,
          customerAddress: validationResult.customerAddress,
          currentPlan: validationResult.currentPlan,
        };
      } else {
        console.log('❌ Customer validation failed');

        return {
          isValid: false,
          errorMessage:
            validationResult.errorMessage ||
            'Unable to validate customer. Please check the number and try again.',
        };
      }
    } catch (error: any) {
      console.error('❌ Error validating customer:', error);

      throw new functions.https.HttpsError(
        'internal',
        error.message ||
          'Failed to validate customer. Please try again later.'
      );
    }
  }
);
