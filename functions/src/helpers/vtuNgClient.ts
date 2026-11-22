/**
 * VTU.ng API Client
 * 
 * Handles all VTU.ng API interactions including:
 * - Token generation and caching
 * - Customer verification (betting, electricity, cable TV)
 * - Betting account funding
 * - Electricity purchase
 * - Cable TV subscription
 * - Recharge card printing
 */

import axios, { AxiosError } from 'axios';
import * as admin from 'firebase-admin';

const VTU_BASE_URL = 'https://vtu.ng/wp-json';

interface VTUConfig {
  username: string;
  password: string;
  token?: string;
  token_expiry?: admin.firestore.Timestamp;
}

/**
 * Get VTU.ng credentials from Firestore
 */
async function getVTUConfig(): Promise<VTUConfig> {
  const configDoc = await admin.firestore()
    .collection('admin_settings')
    .doc('vtu_ng')
    .get();

  if (!configDoc.exists) {
    throw new Error('VTU.ng credentials not configured in admin_settings/vtu_ng');
  }

  const data = configDoc.data() as VTUConfig;
  
  if (!data.username || !data.password) {
    throw new Error('VTU.ng username or password not configured');
  }

  return data;
}

/**
 * Generate or retrieve cached VTU.ng JWT token
 */
export async function getVTUToken(): Promise<string> {
  try {
    const config = await getVTUConfig();
    
    // Check if we have a valid cached token (tokens expire after 7 days)
    if (config.token && config.token_expiry) {
      const now = admin.firestore.Timestamp.now();
      const expiryDate = config.token_expiry.toDate();
      const nowDate = now.toDate();
      
      // Refresh token if less than 1 day remaining
      const oneDayInMs = 24 * 60 * 60 * 1000;
      if (expiryDate.getTime() - nowDate.getTime() > oneDayInMs) {
        console.log('✅ Using cached VTU.ng token (expires:', expiryDate.toISOString(), ')');
        return config.token;
      }
    }

    // Generate new token
    console.log('🔄 Generating new VTU.ng token...');
    const response = await axios.post(
      `${VTU_BASE_URL}/jwt-auth/v1/token`,
      {
        username: config.username,
        password: config.password,
      },
      {
        headers: {
          'Content-Type': 'application/json',
        },
      }
    );

    if (!response.data || !response.data.token) {
      throw new Error('Invalid response from VTU.ng token endpoint');
    }

    const token = response.data.token;
    
    // Cache token for 6 days (refresh before 7-day expiry)
    const expiryDate = new Date();
    expiryDate.setDate(expiryDate.getDate() + 6);
    
    await admin.firestore()
      .collection('admin_settings')
      .doc('vtu_ng')
      .update({
        token,
        token_expiry: admin.firestore.Timestamp.fromDate(expiryDate),
        last_token_refresh: admin.firestore.Timestamp.now(),
      });

    console.log('✅ New VTU.ng token generated (expires:', expiryDate.toISOString(), ')');
    
    return token;
  } catch (error: any) {
    console.error('❌ Error getting VTU.ng token:', error.response?.data || error.message);
    throw error;
  }
}

/**
 * Verify customer details (betting, electricity, cable TV)
 */
export async function verifyCustomer(
  customerId: string,
  serviceId: string,
  variationId?: string // Required for electricity only
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    const payload: any = {
      customer_id: customerId,
      service_id: serviceId,
    };
    
    if (variationId) {
      payload.variation_id = variationId;
    }
    
    console.log(`📞 VTU.ng verify-customer: ${serviceId}:${customerId}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/verify-customer`,
      payload,
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng verify-customer response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'verify-customer');
    throw error;
  }
}

/**
 * Fund betting account
 */
export async function fundBettingAccount(
  requestId: string,
  customerId: string,
  serviceId: string,
  amount: number
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng betting fund: ${serviceId}:${customerId} - ₦${amount}`);
    console.log(`Request ID: ${requestId}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/betting`,
      {
        request_id: requestId,
        customer_id: customerId,
        service_id: serviceId,
        amount,
      },
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng betting response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'betting');
    throw error;
  }
}

/**
 * Purchase airtime
 */
export async function purchaseAirtime(
  requestId: string,
  phone: string,
  serviceId: string,
  amount: number
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng airtime purchase: ${serviceId}:${phone} - ₦${amount}`);
    console.log(`Request ID: ${requestId}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/airtime`,
      {
        request_id: requestId,
        phone,
        service_id: serviceId,
        amount,
      },
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng airtime response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'airtime');
    throw error;
  }
}

/**
 * Get data variations (plans)
 */
export async function getDataVariations(serviceId?: string): Promise<any> {
  try {
    const token = await getVTUToken();
    
    const url = serviceId 
      ? `${VTU_BASE_URL}/api/v2/variations/data?service_id=${serviceId}`
      : `${VTU_BASE_URL}/api/v2/variations/data`;
    
    console.log(`📞 VTU.ng get data variations: ${serviceId || 'all'}`);
    
    const response = await axios.get(url, {
      headers: {
        'Authorization': `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
    });
    
    console.log('✅ VTU.ng data variations response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'data-variations');
    throw error;
  }
}

/**
 * Purchase data
 */
export async function purchaseData(
  requestId: string,
  phone: string,
  serviceId: string,
  variationId: string
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng data purchase: ${serviceId}:${phone} - variation:${variationId}`);
    console.log(`Request ID: ${requestId}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/data`,
      {
        request_id: requestId,
        phone,
        service_id: serviceId,
        variation_id: variationId,
      },
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng data response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'data');
    throw error;
  }
}

/**
 * Purchase electricity
 */
export async function purchaseElectricity(
  requestId: string,
  customerId: string,
  serviceId: string,
  variationId: string,
  amount: number
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng electricity purchase: ${serviceId}:${customerId} - ₦${amount}`);
    console.log(`Request ID: ${requestId}, Variation: ${variationId}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/electricity`,
      {
        request_id: requestId,
        customer_id: customerId,
        service_id: serviceId,
        variation_id: variationId,
        amount,
      },
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng electricity response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'electricity');
    throw error;
  }
}

/**
 * Get Cable TV variations (bouquets)
 * Public endpoint - no authentication required
 * @param serviceId Optional filter: 'dstv', 'gotv', 'startimes', 'showmax'
 */
export async function getCableTVVariations(serviceId?: string): Promise<any> {
  try {
    let url = `${VTU_BASE_URL}/api/v2/variations/tv`;
    
    if (serviceId) {
      url += `?service_id=${serviceId}`;
      console.log(`📞 VTU.ng get cable TV variations: ${serviceId}`);
    } else {
      console.log(`📞 VTU.ng get all cable TV variations`);
    }
    
    const response = await axios.get(url, {
      headers: {
        'Content-Type': 'application/json',
      },
    });
    
    console.log('✅ VTU.ng cable TV variations response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'cable-tv-variations');
    throw error;
  }
}

/**
 * Purchase Cable TV subscription
 * @param requestId Unique identifier (max 50 chars)
 * @param customerId Smartcard or IUC number
 * @param serviceId Provider: 'dstv', 'gotv', 'startimes', 'showmax'
 * @param variationId Package/bouquet variation ID (from getCableTVVariations)
 * @param subscriptionType Optional: 'change' (default) or 'renew' (DStv/GOtv only)
 * @param amount Optional: Required for 'renew' subscription type (use renewal_amount from verifyCustomer)
 */
export async function purchaseCableTV(
  requestId: string,
  customerId: string,
  serviceId: string,
  variationId: string,
  subscriptionType?: 'change' | 'renew',
  amount?: number
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng cable TV purchase: ${serviceId}:${customerId}`);
    console.log(`Request ID: ${requestId}, Variation: ${variationId}`);
    if (subscriptionType) {
      console.log(`Subscription Type: ${subscriptionType}`);
    }
    if (amount) {
      console.log(`Amount: ₦${amount}`);
    }
    
    const payload: any = {
      request_id: requestId,
      customer_id: customerId,
      service_id: serviceId,
      variation_id: variationId,
    };
    
    // Add optional parameters
    if (subscriptionType) {
      payload.subscription_type = subscriptionType;
    }
    
    if (amount !== undefined) {
      payload.amount = amount;
    }
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/tv`,
      payload,
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng cable TV response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'cable-tv');
    throw error;
  }
}

/**
 * Purchase ePINs (Recharge Card Printing)
 * @param requestId Unique identifier (max 50 chars)
 * @param serviceId Network provider: 'mtn', 'airtel', 'glo', '9mobile'
 * @param value PIN denomination: 100, 200, or 500
 * @param quantity Number of PINs (min 1, max 40)
 */
export async function purchaseEPINs(
  requestId: string,
  serviceId: string,
  value: number,
  quantity: number
): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng ePINs purchase: ${serviceId}`);
    console.log(`Request ID: ${requestId}, Value: ₦${value}, Quantity: ${quantity}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/epins`,
      {
        request_id: requestId,
        service_id: serviceId,
        value,
        quantity,
      },
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng ePINs response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'epins');
    throw error;
  }
}

/**
 * Requery order status
 */
export async function requeryOrder(requestId: string): Promise<any> {
  try {
    const token = await getVTUToken();
    
    console.log(`📞 VTU.ng requery: ${requestId}`);
    
    const response = await axios.post(
      `${VTU_BASE_URL}/api/v2/requery`,
      {
        request_id: requestId,
      },
      {
        headers: {
          'Authorization': `Bearer ${token}`,
          'Content-Type': 'application/json',
        },
      }
    );
    
    console.log('✅ VTU.ng requery response:', JSON.stringify(response.data));
    
    return response.data;
  } catch (error) {
    handleVTUError(error, 'requery');
    throw error;
  }
}

/**
 * Handle VTU.ng API errors
 */
function handleVTUError(error: any, endpoint: string): void {
  if (axios.isAxiosError(error)) {
    const axiosError = error as AxiosError;
    console.error(`❌ VTU.ng ${endpoint} error:`, {
      status: axiosError.response?.status,
      data: axiosError.response?.data,
      message: axiosError.message,
    });
  } else {
    console.error(`❌ VTU.ng ${endpoint} error:`, error.message);
  }
}

/**
 * Check if VTU.ng response is recognized success
 */
export function isRecognizedSuccess(response: any): boolean {
  if (!response || !response.code) {
    return false;
  }
  
  // Based on VTU.ng documentation
  const successCodes = ['success'];
  const successMessages = [
    'ORDER COMPLETED',
    'Customer Details Retrieved',
  ];
  
  const successStatuses = [
    'completed-api',
  ];
  
  const hasSuccessCode = successCodes.includes(response.code);
  const hasSuccessMessage = response.message && successMessages.some(msg => response.message.includes(msg));
  const hasSuccessStatus = response.data?.status && successStatuses.includes(response.data.status);
  
  return hasSuccessCode && (hasSuccessMessage || hasSuccessStatus);
}

/**
 * Check if VTU.ng response is recognized failure/refund
 */
export function isRecognizedFailure(response: any): boolean {
  if (!response || !response.code) {
    return false;
  }
  
  // Based on VTU.ng documentation
  const failureCodes = [
    'insufficient_funds',
    'missing_fields',
    'invalid_field',
    'invalid_service',
    'invalid_service_id',
    'invalid_variation_id',
    'invalid_request_id',
    'below_minimum_amount',
    'above_maximum_amount',
    'below_customer_arrears',
    'invalid_product',
    'product_unavailable',
    'order_failed',
    'request_id_error',
    'failure',
    'rest_forbidden',
    'rest_no_route',
    'no_product',
    'order_not_found',
    'duplicate_request',
    'duplicate_request_id',
    'duplicate_order',
    'rate_limit_exceeded',
    'wallet_busy',
    'wallet_error',
    'jwt_auth_failed',
    'jwt_auth_invalid_token',
  ];
  
  const failureMessages = [
    'ORDER REFUNDED',
    'ORDER FAILED',
    'ORDER CANCELLED',
  ];
  
  const failureStatuses = [
    'refunded',
    'failed',
    'cancelled',
  ];
  
  const hasFailureCode = failureCodes.includes(response.code);
  const hasFailureMessage = response.message && failureMessages.some(msg => response.message.includes(msg));
  const hasFailureStatus = response.data?.status && failureStatuses.includes(response.data.status);
  
  return hasFailureCode || hasFailureMessage || hasFailureStatus;
}

/**
 * Check if VTU.ng response is processing/pending
 */
export function isProcessingStatus(response: any): boolean {
  if (!response || !response.code) {
    return false;
  }
  
  const processingMessages = [
    'ORDER PROCESSING',
    'ORDER QUEUED',
    'ORDER INITIATED',
    'ORDER PENDING',
    'ORDER ON-HOLD',
  ];
  
  const processingStatuses = [
    'processing-api',
    'queued-api',
    'initiated-api',
    'pending',
    'on-hold',
  ];
  
  const hasProcessingMessage = response.message && processingMessages.some(msg => response.message.includes(msg));
  const hasProcessingStatus = response.data?.status && processingStatuses.includes(response.data.status);
  
  return hasProcessingMessage || hasProcessingStatus;
}

/**
 * Extract order ID from VTU.ng response
 */
export function extractOrderId(response: any): string | null {
  return response?.data?.order_id?.toString() || null;
}

/**
 * Extract status from VTU.ng response
 */
export function extractStatus(response: any): string | null {
  return response?.data?.status || response?.code || null;
}

/**
 * Extract error message from VTU.ng response
 */
export function extractErrorMessage(response: any): string {
  return response?.message || response?.data?.message || 'Unknown error occurred';
}

export default {
  getVTUToken,
  verifyCustomer,
  fundBettingAccount,
  purchaseAirtime,
  getDataVariations,
  purchaseData,
  purchaseElectricity,
  getCableTVVariations,
  purchaseCableTV,
  purchaseEPINs,
  requeryOrder,
  isRecognizedSuccess,
  isRecognizedFailure,
  isProcessingStatus,
  extractOrderId,
  extractStatus,
  extractErrorMessage,
};
