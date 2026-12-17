/**
 * VTU.ng Provider Implementation
 * 
 * Handles all bill payment types for VTU.ng API
 */

import axios, { AxiosError } from 'axios';
import { BillType } from '../../constants/billTypes';
import { Environment } from '../../constants/statuses';
import { ProviderBillRequest, ProviderBillResponse } from '../../types/provider.types';
import { getVTUngCredentials } from '../../config/vtungSecrets';

/**
 * VTU.ng JWT Token cache
 */
let cachedToken: string | null = null;
let tokenExpiry: number = 0;

/**
 * Get VTU.ng authentication token
 * 
 * @param environment - Environment
 * @returns JWT token
 */
async function getAuthToken(environment: Environment): Promise<string> {
  // Check if cached token is still valid
  if (cachedToken && Date.now() < tokenExpiry) {
    return cachedToken;
  }
  
  const credentials = getVTUngCredentials(environment);
  
  try {
    const response = await axios.post(
      `${credentials.baseUrl}/api/merchant/token`,
      {
        username: credentials.username,
        password: credentials.password,
      },
      {
        headers: {
          'Content-Type': 'application/json',
        },
        timeout: 30000,
      }
    );
    
    if (response.data && response.data.token) {
      cachedToken = response.data.token;
      // VTU.ng tokens typically expire in 1 hour, cache for 55 minutes
      tokenExpiry = Date.now() + (55 * 60 * 1000);
      
      if (!cachedToken) {
        throw new Error('Failed to obtain VTU.ng token');
      }
      return cachedToken;
    }
    
    throw new Error('Failed to obtain VTU.ng token');
  } catch (error: any) {
    console.error('VTU.ng auth error:', error);
    throw new Error(`VTU.ng authentication failed: ${error.message}`);
  }
}

/**
 * Process VTU.ng bill payment request
 * 
 * @param request - Normalized bill request
 * @returns Normalized bill response
 */
export async function processVTUngBillPayment(
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  const startTime = Date.now();
  
  try {
    console.log('VTU.ng request:', {
      transactionId: request.transactionId,
      billType: request.billType,
      action: request.action,
      amount: request.amount,
    });
    
    // Get auth token
    const token = await getAuthToken(request.environment);
    const credentials = getVTUngCredentials(request.environment);
    
    // Build endpoint and payload based on bill type
    const { endpoint, payload } = buildVTUngRequest(request, token);
    
    // Make API call
    const response = await axios.post(
      `${credentials.baseUrl}${endpoint}`,
      payload,
      {
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`,
        },
        timeout: 60000, // 60 second timeout
      }
    );
    
    const responseTime = Date.now() - startTime;
    
    console.log('VTU.ng response:', {
      status: response.status,
      code: response.data?.code,
      description: response.data?.response_description,
    });
    
    // Parse response
    return parseVTUngResponse(response.data, response.status, responseTime);
  } catch (error) {
    const responseTime = Date.now() - startTime;
    
    if (axios.isAxiosError(error)) {
      return handleVTUngError(error, responseTime);
    }
    
    console.error('VTU.ng unexpected error:', error);
    
    return {
      success: false,
      status: 'failed',
      providerReference: null,
      providerMessage: (error as Error).message,
      rawResponse: null,
      extractedFields: {},
      httpStatus: 500,
      responseTime,
      error: (error as Error).message,
    };
  }
}

/**
 * Build VTU.ng API request
 */
function buildVTUngRequest(
  request: ProviderBillRequest,
  token: string
): { endpoint: string; payload: any } {
  const basePayload = {
    request_id: request.transactionId,
    service_type: mapBillTypeToServiceType(request.billType),
  };
  
  switch (request.billType) {
    case BillType.AIRTIME:
      return {
        endpoint: '/api/airtime/purchase',
        payload: {
          ...basePayload,
          phone_number: request.recipient,
          amount: request.amount,
        },
      };
    
    case BillType.DATA:
      return {
        endpoint: '/api/data/purchase',
        payload: {
          ...basePayload,
          phone_number: request.recipient,
          variation_code: request.variationCode,
          amount: request.amount,
        },
      };
    
    case BillType.POWER:
      return {
        endpoint: '/api/electricity/purchase',
        payload: {
          ...basePayload,
          meter_number: request.recipient,
          disco: request.metadata?.disco || 'IKEDC', // Distribution company
          meter_type: request.metadata?.meterType || 'prepaid',
          amount: request.amount,
        },
      };
    
    case BillType.TV:
      return {
        endpoint: '/api/tv/purchase',
        payload: {
          ...basePayload,
          smartcard_number: request.recipient,
          service_id: request.variationCode, // Bouquet code
          amount: request.amount,
        },
      };
    
    case BillType.RECHARGE_PIN:
      return {
        endpoint: '/api/recharge/purchase',
        payload: {
          ...basePayload,
          quantity: request.metadata?.quantity || 1,
          amount: request.amount,
        },
      };
    
    default:
      throw new Error(`Unsupported bill type: ${request.billType}`);
  }
}

/**
 * Parse VTU.ng API response
 */
function parseVTUngResponse(
  data: any,
  httpStatus: number,
  responseTime: number
): ProviderBillResponse {
  // Extract common fields
  const code = data?.code || data?.status_code || '';
  const description = data?.response_description || data?.message || '';
  const transactionId = data?.data?.transaction_id || data?.transaction_id || null;
  
  // Determine success based on HTTP status and response code
  const isSuccess = httpStatus === 200 && (code === '000' || code === 'success');
  const status = isSuccess ? 'success' : (code === 'pending' || code === 'processing') ? 'pending' : 'failed';
  
  return {
    success: isSuccess,
    status: status as any,
    providerReference: transactionId,
    providerMessage: description,
    rawResponse: data,
    extractedFields: {
      statusCode: code,
      message: description,
      transactionId: transactionId,
      token: data?.data?.token || null, // Electricity token
      customerName: data?.data?.customer_name || null,
    },
    httpStatus,
    responseTime,
    error: isSuccess ? undefined : description,
  };
}

/**
 * Handle VTU.ng API errors
 */
function handleVTUngError(
  error: AxiosError,
  responseTime: number
): ProviderBillResponse {
  const httpStatus = error.response?.status || 500;
  const data = error.response?.data as any;
  
  console.error('VTU.ng API error:', {
    status: httpStatus,
    data: data,
    message: error.message,
  });
  
  return {
    success: false,
    status: 'failed',
    providerReference: null,
    providerMessage: data?.message || data?.response_description || error.message,
    rawResponse: data || null,
    extractedFields: {
      statusCode: data?.code || httpStatus,
      message: data?.message || error.message,
    },
    httpStatus,
    responseTime,
    error: data?.message || error.message,
  };
}

/**
 * Map bill type to VTU.ng service type
 */
function mapBillTypeToServiceType(billType: BillType): string {
  switch (billType) {
    case BillType.AIRTIME:
      return 'airtime';
    case BillType.DATA:
      return 'data';
    case BillType.POWER:
      return 'electricity';
    case BillType.TV:
      return 'tv';
    case BillType.RECHARGE_PIN:
      return 'recharge_card';
    default:
      return billType;
  }
}

/**
 * Validate VTU.ng customer (pre-purchase validation)
 * 
 * @param request - Validation request
 * @returns Validation response
 */
export async function validateVTUngCustomer(
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  const startTime = Date.now();
  
  try {
    const token = await getAuthToken(request.environment);
    const credentials = getVTUngCredentials(request.environment);
    
    let endpoint = '';
    let payload: any = {};
    
    // Only certain bill types support validation
    switch (request.billType) {
      case BillType.POWER:
        endpoint = '/api/electricity/validate';
        payload = {
          meter_number: request.recipient,
          disco: request.metadata?.disco || 'IKEDC',
          meter_type: request.metadata?.meterType || 'prepaid',
        };
        break;
      
      case BillType.TV:
        endpoint = '/api/tv/validate';
        payload = {
          smartcard_number: request.recipient,
          service_id: request.variationCode,
        };
        break;
      
      default:
        // No validation endpoint for this bill type
        return {
          success: true,
          status: 'success',
          providerReference: null,
          providerMessage: 'Validation not required for this bill type',
          rawResponse: null,
          extractedFields: {},
          httpStatus: 200,
          responseTime: Date.now() - startTime,
        };
    }
    
    const response = await axios.post(
      `${credentials.baseUrl}${endpoint}`,
      payload,
      {
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`,
        },
        timeout: 30000,
      }
    );
    
    const responseTime = Date.now() - startTime;
    
    return parseVTUngResponse(response.data, response.status, responseTime);
  } catch (error) {
    const responseTime = Date.now() - startTime;
    
    if (axios.isAxiosError(error)) {
      return handleVTUngError(error, responseTime);
    }
    
    return {
      success: false,
      status: 'failed',
      providerReference: null,
      providerMessage: (error as Error).message,
      rawResponse: null,
      extractedFields: {},
      httpStatus: 500,
      responseTime,
      error: (error as Error).message,
    };
  }
}

/**
 * Requery VTU.ng transaction status
 * 
 * @param request - Requery request
 * @returns Transaction status
 */
export async function requeryVTUngTransaction(
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  const startTime = Date.now();
  
  try {
    const token = await getAuthToken(request.environment);
    const credentials = getVTUngCredentials(request.environment);
    
    const response = await axios.post(
      `${credentials.baseUrl}/api/transaction/status`,
      {
        request_id: request.transactionId,
      },
      {
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${token}`,
        },
        timeout: 30000,
      }
    );
    
    const responseTime = Date.now() - startTime;
    
    return parseVTUngResponse(response.data, response.status, responseTime);
  } catch (error) {
    const responseTime = Date.now() - startTime;
    
    if (axios.isAxiosError(error)) {
      return handleVTUngError(error, responseTime);
    }
    
    return {
      success: false,
      status: 'unknown',
      providerReference: null,
      providerMessage: (error as Error).message,
      rawResponse: null,
      extractedFields: {},
      httpStatus: 500,
      responseTime,
      error: (error as Error).message,
    };
  }
}
