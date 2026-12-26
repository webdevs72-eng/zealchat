/**
 * Payscribe Provider Implementation
 * 
 * Handles all bill payment types for Payscribe API
 */

import axios, { AxiosError } from 'axios';
import * as crypto from 'crypto';
import { BillType } from '../../constants/billTypes';
import { Environment } from '../../constants/statuses';
import { ProviderBillRequest, ProviderBillResponse } from '../../types/provider.types';
import { getPayscribeCredentials } from '../../config/payscribeSecrets';

/**
 * Generate Payscribe request signature
 * 
 * @param payload - Request payload
 * @param secretKey - Secret key
 * @returns HMAC SHA256 signature
 */
function generateSignature(payload: any, secretKey: string): string {
  const sortedKeys = Object.keys(payload).sort();
  const dataString = sortedKeys.map(key => `${key}=${payload[key]}`).join('&');
  
  return crypto
    .createHmac('sha256', secretKey)
    .update(dataString)
    .digest('hex');
}

/**
 * Process Payscribe bill payment request
 * 
 * @param request - Normalized bill request
 * @returns Normalized bill response
 */
export async function processPayscribeBillPayment(
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  const startTime = Date.now();
  
  try {
    console.log('Payscribe request:', {
      transactionId: request.transactionId,
      billType: request.billType,
      action: request.action,
      amount: request.amount,
    });
    
    const credentials = getPayscribeCredentials(request.environment);
    
    // Build endpoint and payload based on bill type
    const { endpoint, payload } = buildPayscribeRequest(request, credentials);
    
    // Generate signature
    const signature = generateSignature(payload, credentials.secretKey);
    
    const fullUrl = `${credentials.baseUrl}${endpoint}`;
    
    // Mask API key (show first 8 chars only)
    const maskedApiKey = credentials.apiKey.length > 8 
      ? `${credentials.apiKey.substring(0, 8)}...` 
      : '***';
    
    console.log('📤 PAYSCRIBE REQUEST DETAILS:', {
      fullUrl: fullUrl,
      environment: credentials.environment,
      apiKey: maskedApiKey,
      payload: payload,
      signature: signature.substring(0, 16) + '...',
    });
    
    // Make API call
    const response = await axios.post(
      fullUrl,
      payload,
      {
        headers: {
          'Content-Type': 'application/json',
          'api-key': credentials.apiKey,
          'signature': signature,
        },
        timeout: 60000,
      }
    );
    
    const responseTime = Date.now() - startTime;
    
    console.log('📥 PAYSCRIBE RESPONSE:', {
      httpStatus: response.status,
      statusCode: response.data?.statusCode,
      message: response.data?.message,
      fullData: response.data,
      responseTime: `${responseTime}ms`,
    });
    
    // Parse response
    return parsePayscribeResponse(response.data, response.status, responseTime);
  } catch (error) {
    const responseTime = Date.now() - startTime;
    
    if (axios.isAxiosError(error)) {
      return handlePayscribeError(error, responseTime);
    }
    
    console.error('Payscribe unexpected error:', error);
    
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
 * Build Payscribe API request
 */
function buildPayscribeRequest(
  request: ProviderBillRequest,
  credentials: ReturnType<typeof getPayscribeCredentials>
): { endpoint: string; payload: any } {
  const basePayload = {
    request_id: request.transactionId,
  };
  
  switch (request.billType) {
    case BillType.AIRTIME:
      return {
        endpoint: '/airtime/purchase',
        payload: {
          ...basePayload,
          phone: request.recipient,
          network: request.metadata?.network || 'MTN',
          amount: request.amount,
        },
      };
    
    case BillType.DATA:
      return {
        endpoint: '/data/purchase',
        payload: {
          ...basePayload,
          phone: request.recipient,
          network: request.metadata?.network || 'MTN',
          plan_id: request.variationCode,
          amount: request.amount,
        },
      };
    
    case BillType.POWER:
      return {
        endpoint: '/electricity/purchase',
        payload: {
          ...basePayload,
          meter_number: request.recipient,
          disco_code: request.metadata?.disco || 'IKEDC',
          meter_type: request.metadata?.meterType || 'prepaid',
          amount: request.amount,
        },
      };
    
    case BillType.TV:
      return {
        endpoint: '/tv/purchase',
        payload: {
          ...basePayload,
          smartcard_number: request.recipient,
          service_code: request.variationCode,
          amount: request.amount,
        },
      };
    
    default:
      throw new Error(`Unsupported bill type for Payscribe: ${request.billType}`);
  }
}

/**
 * Parse Payscribe API response
 */
function parsePayscribeResponse(
  data: any,
  httpStatus: number,
  responseTime: number
): ProviderBillResponse {
  // Extract common fields
  const statusCode = data?.statusCode || data?.status || '';
  const message = data?.message || data?.description || '';
  const reference = data?.reference || data?.transaction_reference || null;
  
  // Payscribe success codes: 200, '200', 'success'
  const isSuccess = httpStatus === 200 && (
    statusCode === 200 || 
    statusCode === '200' || 
    statusCode === 'success' ||
    data?.status === 'success'
  );
  
  const isPending = statusCode === 'pending' || statusCode === 'processing';
  const status = isSuccess ? 'success' : isPending ? 'pending' : 'failed';
  
  return {
    success: isSuccess,
    status: status as any,
    providerReference: reference,
    providerMessage: message,
    rawResponse: data,
    extractedFields: {
      statusCode: statusCode,
      message: message,
      transactionId: reference,
      token: data?.token || null,
      customerName: data?.customer_name || data?.customerName || null,
    },
    httpStatus,
    responseTime,
    error: isSuccess ? undefined : message,
  };
}

/**
 * Handle Payscribe API errors
 */
function handlePayscribeError(
  error: AxiosError,
  responseTime: number
): ProviderBillResponse {
  const httpStatus = error.response?.status || 500;
  const data = error.response?.data as any;
  
  console.error('❌ PAYSCRIBE API ERROR:', {
    httpStatus: httpStatus,
    errorMessage: error.message,
    responseData: data,
    requestUrl: error.config?.url,
    requestMethod: error.config?.method,
    requestPayload: error.config?.data,
  });
  
  return {
    success: false,
    status: 'failed',
    providerReference: null,
    providerMessage: data?.message || data?.description || error.message,
    rawResponse: data || null,
    extractedFields: {
      statusCode: data?.statusCode || httpStatus,
      message: data?.message || error.message,
    },
    httpStatus,
    responseTime,
    error: data?.message || error.message,
  };
}

/**
 * Validate Payscribe customer (pre-purchase validation)
 * 
 * @param request - Validation request
 * @returns Validation response
 */
export async function validatePayscribeCustomer(
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  const startTime = Date.now();
  
  try {
    const credentials = getPayscribeCredentials(request.environment);
    
    let endpoint = '';
    let payload: any = {};
    
    // Only certain bill types support validation
    switch (request.billType) {
      case BillType.POWER:
        endpoint = '/api/v1/electricity/validate';
        payload = {
          ...payload,
          meter_number: request.recipient,
          disco_code: request.metadata?.disco || 'IKEDC',
          meter_type: request.metadata?.meterType || 'prepaid',
        };
        break;
      
      case BillType.TV:
        endpoint = '/api/v1/tv/validate';
        payload = {
          ...payload,
          smartcard_number: request.recipient,
          service_code: request.variationCode,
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
    
    const signature = generateSignature(payload, credentials.secretKey);
    
    const response = await axios.post(
      `${credentials.baseUrl}${endpoint}`,
      payload,
      {
        headers: {
          'Content-Type': 'application/json',
          'api-key': credentials.apiKey,
          'signature': signature,
        },
        timeout: 30000,
      }
    );
    
    const responseTime = Date.now() - startTime;
    
    return parsePayscribeResponse(response.data, response.status, responseTime);
  } catch (error) {
    const responseTime = Date.now() - startTime;
    
    if (axios.isAxiosError(error)) {
      return handlePayscribeError(error, responseTime);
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
 * Requery Payscribe transaction status
 * 
 * @param request - Requery request
 * @returns Transaction status
 */
export async function requeryPayscribeTransaction(
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  const startTime = Date.now();
  
  try {
    const credentials = getPayscribeCredentials(request.environment);
    
    const payload = {
      request_id: request.transactionId,
    };
    
    const signature = generateSignature(payload, credentials.secretKey);
    
    const response = await axios.post(
      `${credentials.baseUrl}/api/v1/transaction/status`,
      payload,
      {
        headers: {
          'Content-Type': 'application/json',
          'api-key': credentials.apiKey,
          'signature': signature,
        },
        timeout: 30000,
      }
    );
    
    const responseTime = Date.now() - startTime;
    
    return parsePayscribeResponse(response.data, response.status, responseTime);
  } catch (error) {
    const responseTime = Date.now() - startTime;
    
    if (axios.isAxiosError(error)) {
      return handlePayscribeError(error, responseTime);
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
