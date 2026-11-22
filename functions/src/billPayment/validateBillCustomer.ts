/**
 * Validate Bill Customer Cloud Function
 * 
 * Callable function to validate customer IDs before bill payment
 * (smartcard numbers, meter numbers, phone numbers)
 */

import * as functions from 'firebase-functions';
import {
  ValidateBillCustomerCallableRequest,
  ValidateBillCustomerCallableResponse,
  BillCategory,
  MeterType,
} from '../types/stroWallet.types';
import {
  verifySmartCard,
  verifyMeter,
  validatePhoneNumber,
  validateSmartcardNumber,
  validateMeterNumber,
  mapCableTVProviderToEnum,
} from '../helpers/stroWalletClient';

// ============================================================================
// CALLABLE FUNCTION
// ============================================================================

/**
 * Validate customer ID for bill payment
 */
export const validateBillCustomer = functions.https.onCall(
  async (data: ValidateBillCustomerCallableRequest, context): Promise<ValidateBillCustomerCallableResponse> => {
    // Verify authentication
    if (!context.auth) {
      throw new functions.https.HttpsError(
        'unauthenticated',
        'User must be authenticated to validate customer'
      );
    }

    const { category, provider, customer_id, meter_type } = data;

    // Validate input
    if (!category || !provider || !customer_id) {
      throw new functions.https.HttpsError(
        'invalid-argument',
        'Category, provider, and customer_id are required'
      );
    }

    console.log(`Validating customer: category=${category}, provider=${provider}, id=${customer_id}`);

    try {
      switch (category) {
        case BillCategory.AIRTIME:
        case BillCategory.DATA:
          return await validatePhoneCustomer(customer_id);

        case BillCategory.CABLE_TV:
          return await validateCableTVCustomer(provider, customer_id);

        case BillCategory.ELECTRICITY:
          if (!meter_type) {
            throw new functions.https.HttpsError(
              'invalid-argument',
              'Meter type is required for electricity validation'
            );
          }
          return await validateElectricityCustomer(provider, customer_id, meter_type);

        case BillCategory.BETTING:
        case 'betting': // Support lowercase
          return await validateBettingCustomer(provider, customer_id);

        default:
          throw new functions.https.HttpsError(
            'invalid-argument',
            `Unsupported category: ${category}`
          );
      }
    } catch (error: any) {
      console.error('Error validating customer:', error);

      if (error instanceof functions.https.HttpsError) {
        throw error;
      }

      throw new functions.https.HttpsError(
        'internal',
        'Failed to validate customer',
        error.message
      );
    }
  }
);

// ============================================================================
// VALIDATION FUNCTIONS
// ============================================================================

/**
 * Validate phone number for airtime/data
 */
async function validatePhoneCustomer(
  phone: string
): Promise<ValidateBillCustomerCallableResponse> {
  const validation = validatePhoneNumber(phone);

  if (!validation.isValid) {
    return {
      success: false,
      is_valid: false,
      error: validation.error,
    };
  }

  return {
    success: true,
    is_valid: true,
    customer_details: {
      phone: validation.formatted,
    },
  };
}

/**
 * Validate smartcard number for cable TV
 */
async function validateCableTVCustomer(
  provider: string,
  smartcardNumber: string
): Promise<ValidateBillCustomerCallableResponse> {
  // Basic validation first
  const basicValidation = validateSmartcardNumber(smartcardNumber);
  if (!basicValidation.isValid) {
    return {
      success: false,
      is_valid: false,
      error: basicValidation.error,
    };
  }

  // Map provider to enum
  const providerEnum = mapCableTVProviderToEnum(provider);
  if (!providerEnum) {
    return {
      success: false,
      is_valid: false,
      error: `Invalid cable TV provider: ${provider}`,
    };
  }

  try {
    // Verify with StroWallet API
    const response = await verifySmartCard(providerEnum, smartcardNumber);

    if (response.status === 'success' && response.customer_name) {
      return {
        success: true,
        is_valid: true,
        customer_name: response.customer_name,
        customer_details: {
          smartcard_number: response.customer_number || smartcardNumber,
          provider: providerEnum,
        },
      };
    }

    return {
      success: false,
      is_valid: false,
      error: response.error || 'Failed to verify smartcard',
    };
  } catch (error: any) {
    console.error('StroWallet smartcard verification error:', error);
    return {
      success: false,
      is_valid: false,
      error: error.message || 'Failed to verify smartcard with provider',
    };
  }
}

/**
 * Validate meter number for electricity
 */
async function validateElectricityCustomer(
  provider: string,
  meterNumber: string,
  meterType: MeterType
): Promise<ValidateBillCustomerCallableResponse> {
  // Basic validation first
  const basicValidation = validateMeterNumber(meterNumber);
  if (!basicValidation.isValid) {
    return {
      success: false,
      is_valid: false,
      error: basicValidation.error,
    };
  }

  // Validate meter type
  if (meterType !== MeterType.PREPAID && meterType !== MeterType.POSTPAID) {
    return {
      success: false,
      is_valid: false,
      error: 'Invalid meter type. Must be prepaid or postpaid',
    };
  }

  try {
    // Verify with StroWallet API
    const response = await verifyMeter(provider, meterNumber, meterType);

    if (response.status === 'success' && response.customer_name) {
      return {
        success: true,
        is_valid: true,
        customer_name: response.customer_name,
        customer_details: {
          meter_number: response.meter_number || meterNumber,
          customer_address: response.customer_address,
          meter_type: meterType,
          provider,
        },
      };
    }

    return {
      success: false,
      is_valid: false,
      error: response.error || 'Failed to verify meter',
    };
  } catch (error: any) {
    console.error('StroWallet meter verification error:', error);
    return {
      success: false,
      is_valid: false,
      error: error.message || 'Failed to verify meter with provider',
    };
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  validateBillCustomer,
};


/**
 * Validate betting customer (VTU.ng)
 */
async function validateBettingCustomer(
  provider: string,
  customerId: string
): Promise<ValidateBillCustomerCallableResponse> {
  try {
    // Import VTU.ng client
    const { verifyCustomer } = await import('../helpers/vtuNgClient');
    
    console.log(`Verifying betting customer: ${provider}:${customerId}`);
    
    const response = await verifyCustomer(customerId, provider);
    
    if (response.code === 'success' && response.data) {
      return {
        success: true,
        is_valid: true,
        customer_details: {
          customer_id: response.data.customer_id,
          customer_name: response.data.customer_name || response.data.customer_username,
          customer_username: response.data.customer_username,
          customer_email: response.data.customer_email_address,
          customer_phone: response.data.customer_phone_number,
          minimum_amount: response.data.minimum_amount,
          maximum_amount: response.data.maximum_amount,
          provider,
        },
      };
    }
    
    return {
      success: false,
      is_valid: false,
      error: response.message || 'Failed to verify betting customer',
    };
  } catch (error: any) {
    console.error('VTU.ng betting customer verification error:', error);
    return {
      success: false,
      is_valid: false,
      error: error.message || 'Failed to verify betting customer with provider',
    };
  }
}
