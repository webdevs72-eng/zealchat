/**
 * Validate Cable Smartcard Cloud Function
 * 
 * Callable function to validate cable TV smartcard/IUC number and get customer details
 */

import * as functions from 'firebase-functions';
import { validateCableSmartcard as validateCableSmartcardPayscribe } from '../helpers/payscribeClient';
import { logTempError } from '../helpers/tempErrorLogger';

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Validate cable TV smartcard/IUC number
 */
export const validateCableSmartcard = functions.https.onCall(
  async (data, context) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to validate smartcard'
      );
    }

    const { account, service, plan_id, month } = data;

    // Validate input
    if (!account || !service || !plan_id) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'account, service, and plan_id are required'
      );
    }

    // Validate service type - REMOVED dstvshomax
    const validServices = ['dstv', 'gotv', 'startimes'];
    if (!validServices.includes(service.toLowerCase())) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        `Invalid service. Must be one of: ${validServices.join(', ')}`
      );
    }

    try {
      console.log(`🔍 Validating smartcard: ${account} (${service})`);
      
      // Call Payscribe validation API
      const validationResult = await validateCableSmartcardPayscribe(
        account,
        service.toLowerCase(),
        plan_id,
        month || 1
      );

      console.log(`✅ Validation successful:`, validationResult);

      return {
        success: true,
        details: validationResult,
      };
    } catch (error: any) {
      console.error('❌ Smartcard validation error:', error);
      
      // Log the actual error for admin debugging
      await logTempError(
        error,
        'Cable TV smartcard verification failed. Please check the smartcard number and try again.',
        {
          function_name: 'validateCableSmartcard',
          operation: 'validate_cable_smartcard',
          request_data: {
            account: account,
            service: service,
            plan_id: plan_id,
            month: month,
          },
          user_id: context.auth?.uid,
          environment: 'production',
        }
      );
      
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to validate smartcard'
      );
    }
  }
);
