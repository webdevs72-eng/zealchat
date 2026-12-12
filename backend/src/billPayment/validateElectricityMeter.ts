/**
 * Validate Electricity Meter Cloud Function
 * 
 * Callable function to validate electricity meter and get customer details
 */

import * as functions from 'firebase-functions';
import { validateElectricityMeter as validateElectricityMeterPayscribe } from '../helpers/payscribeClient';

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Validate electricity meter
 */
export const validateElectricityMeter = functions.https.onCall(
  async (data, context) => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to validate meter'
      );
    }

    const { meter_number, meter_type, service, amount } = data;

    // Validate input
    if (!meter_number || !meter_type || !service || !amount) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'meter_number, meter_type, service, and amount are required'
      );
    }

    try {
      console.log(`🔍 Validating meter: ${meter_number} (${meter_type}) - ${service}`);
      
      // Call Payscribe validation API
      const validationResult = await validateElectricityMeterPayscribe(
        meter_number,
        meter_type,
        service,
        amount
      );

      console.log(`✅ Validation successful:`, validationResult);

      return {
        success: true,
        details: validationResult,
      };
    } catch (error: any) {
      console.error('❌ Meter validation error:', error);
      
      throw new functions.https.HttpsError(
        'internal',
        error.message || 'Failed to validate meter'
      );
    }
  }
);
