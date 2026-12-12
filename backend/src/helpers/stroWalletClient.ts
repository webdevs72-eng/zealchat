/**
 * StroWallet API Client
 * 
 * HTTP client for making requests to StroWallet API
 * Handles authentication, error handling, and response parsing
 */

import axios, { AxiosError, AxiosRequestConfig, AxiosResponse } from 'axios';
import { getPublicKey, isSandboxMode } from '../config/stroWallet.config';
import {
  CreateVirtualAccountRequest,
  CreateVirtualAccountResponse,
  CheckBalanceResponse,
  BuyAirtimeRequest,
  BuyAirtimeResponse,
  GetDataPlansResponse,
  BuyDataRequest,
  BuyDataResponse,
  GetCableTVPlansResponse,
  VerifySmartCardRequest,
  VerifySmartCardResponse,
  SubscribeCableTVRequest,
  SubscribeCableTVResponse,
  VerifyMeterRequest,
  VerifyMeterResponse,
  BuyElectricityRequest,
  BuyElectricityResponse,
  StroWalletError,
  MobileNetwork,
  DataServiceId,
  CableTVProvider,
  MeterType,
} from '../types/stroWallet.types';

// ============================================================================
// CONFIGURATION
// ============================================================================

const STROWALLET_BASE_URL = 'https://strowallet.com/api';
const REQUEST_TIMEOUT = 45000; // 45 seconds (increased from 30)

// ============================================================================
// HTTP CLIENT
// ============================================================================

/**
 * Make HTTP request to StroWallet API
 */
async function makeRequest<T>(
  method: 'GET' | 'POST',
  endpoint: string,
  data?: any,
  queryParams?: Record<string, string>
): Promise<T> {
  const url = `${STROWALLET_BASE_URL}${endpoint}`;

  const config: AxiosRequestConfig = {
    method,
    url,
    timeout: REQUEST_TIMEOUT,
    headers: {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  };

  // Add query parameters for GET requests
  if (method === 'GET' && queryParams) {
    config.params = queryParams;
  }

  // Add body data for POST requests
  if (method === 'POST' && data) {
    config.data = data;
  }

  try {
    console.log(`StroWallet API Request: ${method} ${endpoint}`);
    console.log(`Request config:`, JSON.stringify({ method, url, data: config.data, params: config.params }));
    
    const response: AxiosResponse<T> = await axios(config);

    console.log(`StroWallet API Response: ${response.status} ${response.statusText}`);

    return response.data;
  } catch (error) {
    if (axios.isAxiosError(error)) {
      const axiosError = error as AxiosError<StroWalletError>;
      
      console.error('StroWallet API Error:', {
        endpoint,
        status: axiosError.response?.status,
        message: axiosError.message,
        data: axiosError.response?.data,
        code: axiosError.code,
        timeout: axiosError.code === 'ECONNABORTED',
      });

      // Parse error response
      const errorMessage = axiosError.response?.data?.message || 
                          axiosError.response?.data?.error ||
                          axiosError.message ||
                          'StroWallet API request failed';

      throw new Error(errorMessage);
    }

    console.error('Unexpected error calling StroWallet API:', error);
    throw new Error('Failed to communicate with StroWallet API');
  }
}

// ============================================================================
// VIRTUAL ACCOUNT APIs
// ============================================================================

/**
 * Create virtual account for user
 */
export async function createVirtualAccount(
  email: string,
  accountName: string,
  phone: string,
  webhookUrl: string,
  bank: 'nomba' | 'paga' | 'sterling' | 'fidelity' = 'nomba'
): Promise<CreateVirtualAccountResponse> {
  const publicKey = await getPublicKey();
  const sandbox = await isSandboxMode();

  // Determine endpoint based on bank
  let endpoint = '/virtual-bank/new-customer/';
  
  switch (bank) {
    case 'paga':
      endpoint = '/virtual-bank/paga';
      break;
    case 'sterling':
      endpoint = '/virtual-bank/sterling';
      break;
    case 'fidelity':
      endpoint = '/virtual-bank/fidelitybank';
      break;
    case 'nomba':
    default:
      endpoint = '/virtual-bank/new-customer/';
      break;
  }

  const requestData: CreateVirtualAccountRequest = {
    public_key: publicKey,
    email,
    account_name: accountName,
    phone,
    webhook_url: webhookUrl,
  };

  // Add sandbox mode parameter if in sandbox
  if (sandbox) {
    requestData.mode = 'sandbox';
  }

  const response = await makeRequest<CreateVirtualAccountResponse>(
    'POST',
    endpoint,
    requestData
  );

  return response;
}

// ============================================================================
// BALANCE APIs
// ============================================================================

/**
 * Check StroWallet merchant wallet balance
 */
export async function checkBalance(): Promise<CheckBalanceResponse> {
  const publicKey = await getPublicKey();

  const response = await makeRequest<CheckBalanceResponse>(
    'GET',
    '/wallet/balance/NGN',
    undefined,
    { public_key: publicKey }
  );

  return response;
}

// ============================================================================
// AIRTIME APIs
// ============================================================================

/**
 * Buy airtime for a phone number
 */
export async function buyAirtime(
  phone: string,
  amount: number,
  network: MobileNetwork
): Promise<BuyAirtimeResponse> {
  const publicKey = await getPublicKey();

  const requestData: BuyAirtimeRequest = {
    public_key: publicKey,
    phone,
    amount: amount.toString(),
    service_name: network, // "mtn", "airtel", "glo", or "etisalat"
  };

  console.log('🔵 buyAirtime request:', JSON.stringify(requestData, null, 2));

  const response = await makeRequest<BuyAirtimeResponse>(
    'POST',
    '/buyairtime/request/',
    requestData
  );

  console.log('🟢 buyAirtime response:', JSON.stringify(response, null, 2));

  return response;
}

// ============================================================================
// DATA APIs
// ============================================================================

/**
 * Get available data plans for a network
 */
export async function getDataPlans(
  serviceName: DataServiceId
): Promise<GetDataPlansResponse> {
  const publicKey = await getPublicKey();

  const response = await makeRequest<GetDataPlansResponse>(
    'GET',
    '/buydata/plans/',
    undefined,
    {
      public_key: publicKey,
      service_name: serviceName,
    }
  );

  return response;
}

/**
 * Buy data bundle for a phone number
 */
export async function buyData(
  phone: string,
  serviceId: DataServiceId,
  variationCode: string,
  amount: number
): Promise<BuyDataResponse> {
  const publicKey = await getPublicKey();

  const requestData: BuyDataRequest = {
    public_key: publicKey,
    phone,
    service_id: serviceId,
    variation_code: variationCode,
    amount: amount.toString(),
  };

  const response = await makeRequest<BuyDataResponse>(
    'POST',
    '/buydata/request/',
    requestData
  );

  return response;
}

// ============================================================================
// CABLE TV APIs
// ============================================================================

/**
 * Get available cable TV plans for a provider
 */
export async function getCableTVPlans(
  serviceId: CableTVProvider
): Promise<GetCableTVPlansResponse> {
  const publicKey = await getPublicKey();

  const response = await makeRequest<GetCableTVPlansResponse>(
    'GET',
    '/cable-subscription/plans/',
    undefined,
    {
      public_key: publicKey,
      service_id: serviceId,
    }
  );

  return response;
}

/**
 * Verify smartcard number
 */
export async function verifySmartCard(
  serviceId: CableTVProvider,
  smartcardNumber: string
): Promise<VerifySmartCardResponse> {
  const publicKey = await getPublicKey();

  const requestData: VerifySmartCardRequest = {
    public_key: publicKey,
    service_id: serviceId,
    smartcard_number: smartcardNumber,
  };

  const response = await makeRequest<VerifySmartCardResponse>(
    'POST',
    '/cable-subscription/validate/',
    requestData
  );

  return response;
}

/**
 * Subscribe to cable TV
 */
export async function subscribeCableTV(
  serviceId: CableTVProvider,
  smartcardNumber: string,
  variationCode: string,
  amount: number,
  phone: string
): Promise<SubscribeCableTVResponse> {
  const publicKey = await getPublicKey();

  const requestData: SubscribeCableTVRequest = {
    public_key: publicKey,
    service_id: serviceId,
    smartcard_number: smartcardNumber,
    variation_code: variationCode,
    amount: amount.toString(),
    phone,
  };

  const response = await makeRequest<SubscribeCableTVResponse>(
    'POST',
    '/cable-subscription/request/',
    requestData
  );

  return response;
}

// ============================================================================
// ELECTRICITY APIs
// ============================================================================

/**
 * Verify meter number
 */
export async function verifyMeter(
  serviceId: string,
  meterNumber: string,
  meterType: MeterType
): Promise<VerifyMeterResponse> {
  const publicKey = await getPublicKey();

  const requestData: VerifyMeterRequest = {
    public_key: publicKey,
    service_id: serviceId as any,
    meter_number: meterNumber,
    meter_type: meterType,
  };

  const response = await makeRequest<VerifyMeterResponse>(
    'POST',
    '/electricity/validate/',
    requestData
  );

  return response;
}

/**
 * Buy electricity/PHCN token
 */
export async function buyElectricity(
  meterNumber: string,
  serviceId: string,
  meterType: MeterType,
  amount: number,
  phone: string
): Promise<BuyElectricityResponse> {
  const publicKey = await getPublicKey();

  const requestData: BuyElectricityRequest = {
    public_key: publicKey,
    meter_number: meterNumber,
    service_id: serviceId as any,
    variation_code: meterType,
    amount: amount.toString(),
    phone,
  };

  const response = await makeRequest<BuyElectricityResponse>(
    'POST',
    '/electricity/request/',
    requestData
  );

  return response;
}

// ============================================================================
// ERROR HANDLING HELPERS
// ============================================================================

/**
 * Check if StroWallet API response indicates success
 */
export function isSuccessResponse(response: any): boolean {
  console.log('🔍 isSuccessResponse - response type:', typeof response);
  console.log('🔍 isSuccessResponse - response keys:', response ? Object.keys(response).join(', ') : 'null');
  console.log('🔍 isSuccessResponse - response.status:', response?.status);
  console.log('🔍 isSuccessResponse - response.success:', response?.success);
  console.log('🔍 isSuccessResponse - response.data:', response?.data ? 'exists' : 'missing');
  
  // Check for success field (boolean)
  if (response && response.success === true) {
    console.log('✅ Found success=true');
    return true;
  }
  
  // Check for status field (string)
  if (response && response.status === 'success') {
    console.log('✅ Found status="success" at top level');
    return true;
  }
  
  // Also check if data.status exists and is success
  if (response && response.data && response.data.status === 'success') {
    console.log('✅ Found status="success" in data.status');
    return true;
  }
  
  console.log('❌ No success indicator found');
  return false;
}

/**
 * Extract error message from StroWallet response
 */
export function getErrorMessage(response: any): string {
  if (!response) {
    return 'No response from StroWallet API';
  }

  return response.message || response.error || 'Unknown error occurred';
}

/**
 * Parse StroWallet API error
 */
export function parseStroWalletError(error: any): string {
  if (error?.response?.data) {
    const data = error.response.data;
    return data.message || data.error || 'StroWallet API error';
  }

  if (error?.message) {
    return error.message;
  }

  return 'Failed to communicate with StroWallet API';
}

// ============================================================================
// TESTING HELPERS
// ============================================================================

/**
 * Test StroWallet API connectivity
 */
export async function testConnection(): Promise<{
  success: boolean;
  balance?: number;
  error?: string;
}> {
  try {
    const response = await checkBalance();
    
    if (isSuccessResponse(response)) {
      return {
        success: true,
        balance: response.balance,
      };
    }

    return {
      success: false,
      error: getErrorMessage(response),
    };
  } catch (error: any) {
    return {
      success: false,
      error: parseStroWalletError(error),
    };
  }
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  // Virtual Accounts
  createVirtualAccount,
  
  // Balance
  checkBalance,
  
  // Airtime
  buyAirtime,
  
  // Data
  getDataPlans,
  buyData,
  
  // Cable TV
  getCableTVPlans,
  verifySmartCard,
  subscribeCableTV,
  
  // Electricity
  verifyMeter,
  buyElectricity,
  
  // Helpers
  isSuccessResponse,
  getErrorMessage,
  parseStroWalletError,
  testConnection,
};

// ============================================================================
// PHASE 2 - BILL CATEGORIES & PRODUCTS
// ============================================================================

/**
 * Get all available data service IDs
 */
export function getDataServiceIds(): DataServiceId[] {
  return [
    DataServiceId.MTN_DATA,
    DataServiceId.AIRTEL_DATA,
    DataServiceId.GLO_DATA,
    DataServiceId.ETISALAT_DATA,
    DataServiceId.SPECTRANET,
    DataServiceId.SMILE_DIRECT,
  ];
}

/**
 * Get all available cable TV providers
 */
export function getCableTVProviders(): CableTVProvider[] {
  return [
    CableTVProvider.DSTV,
    CableTVProvider.GOTV,
    CableTVProvider.STARTIMES,
    CableTVProvider.SHOWMAX,
  ];
}

/**
 * Get all available electricity providers
 */
export function getElectricityProviders(): string[] {
  return [
    'ikeja-electric',
    'eko-electric',
    'kano-electric',
    'portharcourt-electric',
    'jos-electric',
    'kaduna-electric',
    'abuja-electric',
    'ibadan-electric',
    'enugu-electric',
    'benin-electric',
    'aba-electric',
    'yola-electric',
  ];
}

/**
 * Get all mobile networks for airtime
 */
export function getMobileNetworks(): MobileNetwork[] {
  return [
    MobileNetwork.MTN,
    MobileNetwork.AIRTEL,
    MobileNetwork.GLO,
    MobileNetwork.NINE_MOBILE,
  ];
}

/**
 * Fetch all data plans for all networks
 */
export async function getAllDataPlans(): Promise<{
  [key: string]: GetDataPlansResponse;
}> {
  const serviceIds = getDataServiceIds();
  const results: { [key: string]: GetDataPlansResponse } = {};

  for (const serviceId of serviceIds) {
    try {
      const plans = await getDataPlans(serviceId);
      results[serviceId] = plans;
    } catch (error) {
      console.error(`Failed to fetch data plans for ${serviceId}:`, error);
      results[serviceId] = {
        status: 'failed',
        error: parseStroWalletError(error),
      };
    }
  }

  return results;
}

/**
 * Fetch all cable TV plans for all providers
 */
export async function getAllCableTVPlans(): Promise<{
  [key: string]: GetCableTVPlansResponse;
}> {
  const providers = getCableTVProviders();
  const results: { [key: string]: GetCableTVPlansResponse } = {};

  for (const provider of providers) {
    try {
      const plans = await getCableTVPlans(provider);
      results[provider] = plans;
    } catch (error) {
      console.error(`Failed to fetch cable TV plans for ${provider}:`, error);
      results[provider] = {
        status: 'failed',
        error: parseStroWalletError(error),
      };
    }
  }

  return results;
}

/**
 * Map network name to mobile network enum
 */
export function mapNetworkToEnum(network: string): MobileNetwork | null {
  const normalized = network.toLowerCase().trim();
  
  switch (normalized) {
    case 'mtn':
      return MobileNetwork.MTN;
    case 'airtel':
      return MobileNetwork.AIRTEL;
    case 'glo':
    case 'globacom':
      return MobileNetwork.GLO;
    case '9mobile':
    case 'etisalat':
      return MobileNetwork.NINE_MOBILE;
    default:
      return null;
  }
}

/**
 * Map data service name to DataServiceId enum
 */
export function mapDataServiceToEnum(service: string): DataServiceId | null {
  const normalized = service.toLowerCase().trim();
  
  switch (normalized) {
    case 'mtn':
    case 'mtn-data':
    case 'mtn data':
      return DataServiceId.MTN_DATA;
    case 'airtel':
    case 'airtel-data':
    case 'airtel data':
      return DataServiceId.AIRTEL_DATA;
    case 'glo':
    case 'glo-data':
    case 'glo data':
      return DataServiceId.GLO_DATA;
    case '9mobile':
    case 'etisalat':
    case 'etisalat-data':
    case 'etisalat data':
      return DataServiceId.ETISALAT_DATA;
    case 'spectranet':
      return DataServiceId.SPECTRANET;
    case 'smile':
    case 'smile-direct':
      return DataServiceId.SMILE_DIRECT;
    default:
      return null;
  }
}

/**
 * Map cable TV provider name to enum
 */
export function mapCableTVProviderToEnum(provider: string): CableTVProvider | null {
  const normalized = provider.toLowerCase().trim();
  
  switch (normalized) {
    case 'dstv':
      return CableTVProvider.DSTV;
    case 'gotv':
      return CableTVProvider.GOTV;
    case 'startimes':
      return CableTVProvider.STARTIMES;
    case 'showmax':
      return CableTVProvider.SHOWMAX;
    default:
      return null;
  }
}

/**
 * Validate phone number format (Nigerian numbers)
 */
export function validatePhoneNumber(phone: string): {
  isValid: boolean;
  formatted?: string;
  error?: string;
} {
  // Remove all non-digit characters
  const cleaned = phone.replace(/\D/g, '');

  // Check length
  if (cleaned.length === 10) {
    // Format: 0801234567
    return {
      isValid: true,
      formatted: cleaned,
    };
  }

  if (cleaned.length === 11) {
    // Format: 08012345678 or 2348012345678
    if (cleaned.startsWith('0')) {
      return {
        isValid: true,
        formatted: cleaned,
      };
    }
  }

  if (cleaned.length === 13) {
    // Format: 2348012345678
    if (cleaned.startsWith('234')) {
      return {
        isValid: true,
        formatted: '0' + cleaned.substring(3),
      };
    }
  }

  if (cleaned.length === 14) {
    // Format: +2348012345678
    if (cleaned.startsWith('234')) {
      return {
        isValid: true,
        formatted: '0' + cleaned.substring(3),
      };
    }
  }

  return {
    isValid: false,
    error: 'Invalid phone number format. Expected format: 08012345678',
  };
}

/**
 * Validate smartcard number (basic validation)
 */
export function validateSmartcardNumber(smartcard: string): {
  isValid: boolean;
  error?: string;
} {
  // Remove all non-digit characters
  const cleaned = smartcard.replace(/\D/g, '');

  // Smartcard numbers are typically 10 digits
  if (cleaned.length >= 10 && cleaned.length <= 12) {
    return { isValid: true };
  }

  return {
    isValid: false,
    error: 'Invalid smartcard number. Expected 10-12 digits',
  };
}

/**
 * Validate meter number (basic validation)
 */
export function validateMeterNumber(meter: string): {
  isValid: boolean;
  error?: string;
} {
  // Remove all non-alphanumeric characters
  const cleaned = meter.replace(/[^a-zA-Z0-9]/g, '');

  // Meter numbers are typically 11-13 characters
  if (cleaned.length >= 11 && cleaned.length <= 13) {
    return { isValid: true };
  }

  return {
    isValid: false,
    error: 'Invalid meter number. Expected 11-13 characters',
  };
}

// Functions are already exported above with export keyword
