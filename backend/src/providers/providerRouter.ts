/**
 * Provider Router
 * 
 * Routes bill payment requests to the appropriate provider
 */

import { ProviderId } from '../constants/providers';
import { ProviderBillRequest, ProviderBillResponse } from '../types/provider.types';
import { 
  processVTUngBillPayment, 
  validateVTUngCustomer, 
  requeryVTUngTransaction 
} from './vtung/vtungProvider';
import { 
  processPayscribeBillPayment, 
  validatePayscribeCustomer, 
  requeryPayscribeTransaction 
} from './payscribe/payscribeProvider';

/**
 * Route bill payment to appropriate provider
 * 
 * @param providerId - Provider ID
 * @param request - Bill payment request
 * @returns Provider response
 */
export async function routeToProvider(
  providerId: ProviderId,
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  console.log(`Routing ${request.action} to provider: ${providerId}`);
  
  try {
    switch (request.action) {
      case 'validate':
        return await validateWithProvider(providerId, request);
      
      case 'purchase':
        return await purchaseWithProvider(providerId, request);
      
      case 'requery':
        return await requeryWithProvider(providerId, request);
      
      default:
        throw new Error(`Unknown action: ${request.action}`);
    }
  } catch (error) {
    console.error('Provider routing error:', error);
    return {
      success: false,
      status: 'failed',
      providerReference: null,
      providerMessage: (error as Error).message,
      rawResponse: null,
      extractedFields: {},
      httpStatus: 500,
      responseTime: 0,
      error: (error as Error).message,
    };
  }
}

/**
 * Route validation to provider
 */
async function validateWithProvider(
  providerId: ProviderId,
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  switch (providerId) {
    case ProviderId.VTUNG:
      return await validateVTUngCustomer(request);
    
    case ProviderId.PAYSCRIBE:
      return await validatePayscribeCustomer(request);
    
    default:
      throw new Error(`Unknown provider: ${providerId}`);
  }
}

/**
 * Route purchase to provider
 */
async function purchaseWithProvider(
  providerId: ProviderId,
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  switch (providerId) {
    case ProviderId.VTUNG:
      return await processVTUngBillPayment(request);
    
    case ProviderId.PAYSCRIBE:
      return await processPayscribeBillPayment(request);
    
    default:
      throw new Error(`Unknown provider: ${providerId}`);
  }
}

/**
 * Route requery to provider
 */
async function requeryWithProvider(
  providerId: ProviderId,
  request: ProviderBillRequest
): Promise<ProviderBillResponse> {
  switch (providerId) {
    case ProviderId.VTUNG:
      return await requeryVTUngTransaction(request);
    
    case ProviderId.PAYSCRIBE:
      return await requeryPayscribeTransaction(request);
    
    default:
      throw new Error(`Unknown provider: ${providerId}`);
  }
}
