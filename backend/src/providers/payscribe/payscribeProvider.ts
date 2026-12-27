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
 * Generate request signing headers for Payscribe API
 * (Required for servers without fixed IP - see IP Whitelisting & Request Signing docs)
 * 
 * @param method - HTTP method (uppercase)
 * @param path - Full path with query params (e.g. /api/v1/airtime)
 * @param body - Request body string (or empty string for no body)
 * @param signingSecret - Signing secret from Payscribe dashboard (pss_live_... or pss_test_...)
 * @returns Headers object with X-Payscribe-Timestamp, X-Payscribe-Nonce, X-Payscribe-Signature
 */
function generatePayscribeSigningHeaders(
  method: string,
  path: string,
  body: string,
  signingSecret: string
): {
  'X-Payscribe-Timestamp': string;
  'X-Payscribe-Nonce': string;
  'X-Payscribe-Signature': string;
} {
  // 1. Current unix timestamp (seconds)
  const timestamp = Math.floor(Date.now() / 1000).toString();
  
  // 2. Random nonce (16-64 chars of A-Z a-z 0-9 - _ .)
  const nonce = crypto.randomBytes(32).toString('hex'); // 64 hex chars
  
  // 3. SHA-256 hash of request body (lowercase hex)
  const bodyHash = crypto.createHash('sha256').update(body).digest('hex');
  
  // 4. Build the string to sign (5 lines joined with \n, no trailing newline)
  const stringToSign = [
    timestamp,
    nonce,
    method.toUpperCase(),
    path,
    bodyHash,
  ].join('\n');
  
  // 5. Generate HMAC-SHA256 signature (lowercase hex)
  const signature = crypto
    .createHmac('sha256', signingSecret)
    .update(stringToSign)
    .digest('hex');
  
  return {
    'X-Payscribe-Timestamp': timestamp,
    'X-Payscribe-Nonce': nonce,
    'X-Payscribe-Signature': signature,
  };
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
    
    const fullUrl = `${credentials.baseUrl}${endpoint}`;
    const bodyString = JSON.stringify(payload);
    
    // Generate signing headers (required for Railway/servers without fixed IP)
    const signingHeaders = generatePayscribeSigningHeaders(
      'POST',
      endpoint,
      bodyString,
      credentials.signingSecret
    );
    
    // Mask API key (show first 8 chars only)
    const maskedApiKey = credentials.apiKey.length > 8 
      ? `${credentials.apiKey.substring(0, 8)}...` 
      : '***';
    
    console.log('📤 PAYSCRIBE REQUEST DETAILS:', {
      fullUrl: fullUrl,
      environment: credentials.environment,
      apiKey: maskedApiKey,
      payload: payload,
      signingHeaders: {
        timestamp: signingHeaders['X-Payscribe-Timestamp'],
        nonce: signingHeaders['X-Payscribe-Nonce'].substring(0, 16) + '...',
        signature: signingHeaders['X-Payscribe-Signature'].substring(0, 16) + '...',
      },
    });
    
    // Make API call with Bearer token + request signing headers
    const response = await axios.post(
      fullUrl,
      bodyString,
      {
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${credentials.apiKey}`,
          ...signingHeaders,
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
        endpoint: '/airtime',
        payload: {
          ref: request.transactionId,
          recipient: request.recipient,
          network: request.metadata?.network || 'mtn',
          amount: request.amount,
        },
      };
    
    case BillType.DATA:
      return {
        endpoint: '/data/vend',
        payload: {
          ref: request.transactionId,
          recipient: request.recipient,
          network: request.metadata?.network || 'mtn',
          plan: request.variationCode,
        },
      };
    
    case BillType.POWER:
      return {
        endpoint: '/electricity/vend',
        payload: {
          ref: request.transactionId,
          meter_number: request.recipient,
          meter_type: request.metadata?.meterType || 'prepaid',
          amount: request.amount,
          service: request.metadata?.disco || 'ikedc',
          customer_name: request.metadata?.customerName || '',
          phone: request.metadata?.phone || '',
        },
      };
    
    case BillType.TV:
      return {
        endpoint: '/multichoice/vend',
        payload: {
          ref: request.transactionId,
          account: request.recipient,
          service: request.metadata?.service || 'dstv',
          plan_id: request.variationCode,
          customer_name: request.metadata?.customerName || '',
          phone: request.metadata?.phone || '',
          month: request.metadata?.months || 1,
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
        endpoint = '/electricity/validate';
        payload = {
          meter_number: request.recipient,
          meter_type: request.metadata?.meterType || 'prepaid',
          amount: request.amount,
          service: request.metadata?.disco || 'ikedc',
        };
        break;
      
      case BillType.TV:
        endpoint = '/multichoice/validate';
        payload = {
          account: request.recipient,
          service: request.metadata?.service || 'dstv',
          plan_id: request.variationCode,
          month: request.metadata?.months || 1,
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
          'Authorization': `Bearer ${credentials.apiKey}`,
          ...generatePayscribeSigningHeaders(
            'POST',
            endpoint,
            JSON.stringify(payload),
            credentials.signingSecret
          ),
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
    
    const path = `/requery?trans_id=${request.transactionId}`;
    
    const response = await axios.get(
      `${credentials.baseUrl}${path}`,
      {
        headers: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${credentials.apiKey}`,
          ...generatePayscribeSigningHeaders(
            'GET',
            path,
            '', // GET request has no body
            credentials.signingSecret
          ),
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
