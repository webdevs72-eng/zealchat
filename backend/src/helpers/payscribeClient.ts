/**
 * Payscribe API Client
 * HTTP client for making requests to Payscribe API
 */

import axios, { AxiosError, AxiosRequestConfig, AxiosResponse } from 'axios';
import * as admin from 'firebase-admin';
import { getPayscribeConfig } from '../config/payscribe.config';

// ============================================================================
// TYPES
// ============================================================================

export interface PayscribeResponse<T = any> {
  status: boolean;
  description: string;
  message: {
    details: T;
  };
  status_code: number;
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Log unrecognized or unexpected API responses to Firestore
 */
async function logUnsupportedApiResponse(
  endpoint: string,
  method: string,
  requestData: any,
  responseData: any,
  reason: string,
  error?: any
): Promise<void> {
  try {
    const db = admin.firestore();
    await db.collection('unsupported_api_responses').add({
      endpoint,
      method,
      reason,
      request_data: requestData || null,
      response_data: responseData || null,
      error_message: error?.message || null,
      error_code: error?.code || null,
      created_at: admin.firestore.FieldValue.serverTimestamp(),
    });
    console.log(`📝 Logged unsupported API response to collection: ${endpoint}`);
  } catch (logError) {
    console.error('⚠️ Failed to log unsupported API response:', logError);
  }
}

export interface CustomerAccount {
  account: string;
  currency: string;
  bank: string;
  account_type: 'static' | 'dynamic';
  created_at: string;
  status: 'active' | 'inactive';
}

export interface CustomerDetailsResponse {
  customer_id: string;
  first_name: string;
  last_name: string;
  phone: string;
  email: string;
  dob?: string;
  identification_number?: string;
  identity?: {
    type: string;
    number: string;
    country: string;
    image: string;
  };
  address?: {
    street: string;
    city: string;
    state: string;
    country: string;
    postal_code: string;
  };
  access?: {
    can_create_card: boolean;
    can_create_account: boolean;
    can_save: boolean;
  };
  accounts: CustomerAccount[];
  country: string;
  status: 'active' | 'inactive';
  created_at: string;
  updated_at: string;
}

export interface VirtualAccountWebhookPayload {
  session_id: string;
  sender_account: string;
  sender_name: string;
  bank_name: string;
  bank_code: string;
  amount: number;
  currency: string;
  account_number: string; // Customer's virtual account
  trans_id: string;
  transaction_hash: string; // SHA512 signature
  description: string;
  date: string;
}

// ============================================================================
// HTTP CLIENT
// ============================================================================

const REQUEST_TIMEOUT = 45000; // 45 seconds

/**
 * Make HTTP request to Payscribe API
 */
async function makeRequest<T>(
  method: 'GET' | 'POST' | 'PATCH' | 'DELETE',
  endpoint: string,
  data?: any,
  queryParams?: Record<string, string>
): Promise<T> {
  const config = await getPayscribeConfig();
  const url = `${config.baseUrl}${endpoint}`;

  // Payscribe uses public key for ALL operations (they don't have separate secret key)
  const authKey = config.publicKey;

  const axiosConfig: AxiosRequestConfig = {
    method,
    url,
    timeout: REQUEST_TIMEOUT,
    headers: {
      'Authorization': `Bearer ${authKey}`,
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    },
  };

  // Add query parameters
  if (queryParams) {
    axiosConfig.params = queryParams;
  }

  // Add body data
  if (data) {
    axiosConfig.data = data;
  }

  try {
    console.log(`📡 Payscribe API Request: ${method} ${endpoint}`);
    console.log(`🔑 Using public key: ${authKey.substring(0, 15)}...`);
    console.log(`🌐 Base URL: ${config.baseUrl}`);
    if (data) {
      console.log(`📤 Request body:`, JSON.stringify(data, null, 2));
    }
    
    const response: AxiosResponse<T> = await axios(axiosConfig);

    console.log(`✅ Payscribe API Response: ${response.status}`);
    console.log(`📥 Response:`, JSON.stringify(response.data, null, 2));

    // Check if Payscribe returned an error (status: false in body)
    const payscribeResponse = response.data as any;
    
    // Check if response has expected structure
    if (payscribeResponse && typeof payscribeResponse === 'object') {
      // Log if response structure is unexpected
      if (!('status' in payscribeResponse)) {
        console.warn('⚠️ Response missing "status" field');
        await logUnsupportedApiResponse(
          endpoint,
          method,
          data,
          payscribeResponse,
          'missing_status_field'
        );
      }
      
      // Handle explicit errors
      if (payscribeResponse.status === false) {
        const errorMessage = payscribeResponse.description || 
                            payscribeResponse.message || 
                            'Payscribe API returned error';
        console.error(`❌ Payscribe Error: ${errorMessage}`);
        
        // Log error response
        await logUnsupportedApiResponse(
          endpoint,
          method,
          data,
          payscribeResponse,
          'api_error_response',
          new Error(errorMessage)
        );
        
        throw new Error(errorMessage);
      }
    } else {
      // Response is not an object
      console.error('❌ Response is not an object:', typeof payscribeResponse);
      await logUnsupportedApiResponse(
        endpoint,
        method,
        data,
        payscribeResponse,
        'invalid_response_type'
      );
    }

    return response.data;
  } catch (error) {
    if (axios.isAxiosError(error)) {
      const axiosError = error as AxiosError;
      
      console.error('❌ Payscribe API Error:', {
        endpoint,
        status: axiosError.response?.status,
        message: axiosError.message,
        data: axiosError.response?.data,
        code: axiosError.code,
      });

      // Log HTTP errors
      await logUnsupportedApiResponse(
        endpoint,
        method,
        data,
        axiosError.response?.data,
        `http_error_${axiosError.response?.status || 'unknown'}`,
        axiosError
      );

      const errorMessage = (axiosError.response?.data as any)?.message || 
                          (axiosError.response?.data as any)?.description ||
                          axiosError.message ||
                          'Payscribe API request failed';

      throw new Error(errorMessage);
    }

    console.error('❌ Unexpected error calling Payscribe API:', error);
    
    // Log unexpected errors
    await logUnsupportedApiResponse(
      endpoint,
      method,
      data,
      null,
      'unexpected_error',
      error
    );
    
    throw new Error('Failed to communicate with Payscribe API');
  }
}

// ============================================================================
// CUSTOMER MANAGEMENT
// ============================================================================

/**
 * Create customer (Tier-0)
 */
export async function createCustomer(
  firstName: string,
  lastName: string,
  email: string,
  phone: string
): Promise<{ customer_id: string }> {
  const response = await makeRequest<PayscribeResponse<{ customer_id: string }>>(
    'POST',
    '/customers/create',
    {
      first_name: firstName,
      last_name: lastName,
      email,
      phone,
    }
  );

  return response.message.details;
}

/**
 * Upgrade customer to Tier-1 (Virtual Account Access)
 */
export async function upgradeToTier1(
  customerId: string,
  dob: string, // YYYY-MM-DD
  address: {
    street: string;
    city: string;
    state: string;
    country: string;
    postal_code: string;
  },
  identificationType: 'BVN' | 'NIN' | 'PASSPORT',
  identificationNumber: string,
  photoUrl?: string
): Promise<{ customer_id: string }> {
  const response = await makeRequest<PayscribeResponse<{ customer_id: string }>>(
    'PATCH',
    '/customers/create/tier1',
    {
      customer_id: customerId,
      dob,
      address,
      identification_type: identificationType,
      identification_number: identificationNumber,
      ...(photoUrl && { photo: photoUrl }),
    }
  );

  return response.message.details;
}

/**
 * Upgrade customer to Tier-2 (Collections)
 */
export async function upgradeToTier2(
  customerId: string,
  identity: {
    type: 'NIN' | 'PASSPORT' | 'VIN';
    number: string;
    country: string;
    image: string;
  }
): Promise<{ customer_id: string }> {
  const response = await makeRequest<PayscribeResponse<{ customer_id: string }>>(
    'PATCH',
    '/customers/create/tier2',
    {
      customer_id: customerId,
      identity,
    }
  );

  return response.message.details;
}

/**
 * Get customer details (includes virtual accounts)
 */
export async function getCustomerDetails(
  customerId: string
): Promise<CustomerDetailsResponse> {
  const response = await makeRequest<PayscribeResponse<CustomerDetailsResponse>>(
    'GET',
    `/customers/${customerId}/details`
  );

  return response.message.details;
}

/**
 * Create static virtual account for tier-1 customer
 */
export async function createVirtualAccount(
  customerId: string,
  banks: string[] = ['9PSB'],
  currency: string = 'NGN'
): Promise<{
  account_number: string;
  bank: string;
  currency: string;
  customer_id: string;
  account_name: string;
  status: string;
}> {
  const response = await makeRequest<PayscribeResponse<{
    account_number: string;
    bank: string;
    currency: string;
    customer_id: string;
    account_name: string;
    status: string;
  }>>(
    'POST',
    '/virtual-accounts/create/static',
    {
      customer_id: customerId,
      banks,
      currency,
    }
  );

  return response.message.details;
}

// ============================================================================
// VIRTUAL ACCOUNT OPERATIONS
// ============================================================================

/**
 * Confirm virtual account payment
 */
export async function confirmVirtualAccountPayment(
  transId: string,
  sessionId: string,
  amount: number,
  accountNumber: string
): Promise<{
  trans_id: string;
  amount: number;
  fee: number;
  currency: string;
  transaction: {
    session_id: string;
    date: string;
    bank_name: string;
    sender_account: string;
    sender_name: string;
    amount: number;
    currency: string;
    description: string;
  };
  account: {
    name: string;
    number: string;
    bank: string;
    account_type: string;
  };
  customer: {
    name: string;
    email: string;
    phone: string;
  };
  transaction_hash: string;
}> {
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/collections/virtual-accounts/confirm-payment',
    {
      trans_id: transId,
      session_id: sessionId,
      amount,
      account_number: accountNumber,
    }
  );

  return response.message.details;
}

// ============================================================================
// BILL PAYMENTS
// ============================================================================

/**
 * Purchase airtime
 */
export async function buyAirtimePayscribe(
  phone: string,
  amount: number,
  network: string // 'MTN' | 'GLO' | 'AIRTEL' | '9MOBILE'
): Promise<any> {
  // Generate unique reference
  const reference = `AIR_${Date.now()}_${Math.random().toString(36).substring(2, 8)}`;
  
  console.log(`🎯 Payscribe Airtime Request: ${network.toLowerCase()} - ${phone} - ₦${amount}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/airtime',
    {
      network: network.toLowerCase(), // mtn, glo, airtel, 9mobile
      amount: amount,
      recipient: phone,
      ported: false,
      ref: reference,
    }
  );

  console.log(`✅ Payscribe Airtime Response:`, JSON.stringify(response, null, 2));
  return {
    ...response.message.details,
    reference: response.message.details.trans_id || reference,
    transaction_id: response.message.details.trans_id,
  };
}

/**
 * Lookup data plans for a network using direct HTTP API
 * We use HTTP API instead of SDK because it's simpler for GET requests
 */
export async function lookupDataPlans(
  network: string, // 'mtn' | 'glo' | 'airtel' | '9mobile' | 'smile'
  category?: string // 'sme' | 'gifting' | 'corporate' | 'awoof'
): Promise<any[]> {
  try {
    const config = await getPayscribeConfig();
    const baseUrl = config.baseUrl;
    const apiKey = config.publicKey;
    
    // Build query parameters
    let url = `${baseUrl}/data/lookup?network=${network.toLowerCase()}`;
    if (category) {
      url += `&category=${category.toLowerCase()}`;
    }

    console.log(`[PAYSCRIBE] Fetching data plans for ${network}${category ? ` (${category})` : ''}`);

    // Make direct HTTP GET request using fetch
    const response = await fetch(url, {
      method: 'GET',
      headers: {
        'Authorization': `Bearer ${apiKey}`,
        'Content-Type': 'application/json',
      },
    });

    if (!response.ok) {
      const errorText = await response.text();
      throw new Error(`HTTP ${response.status}: ${errorText}`);
    }

    const data = await response.json() as any;
    
    console.log(`[PAYSCRIBE] Response status: ${data.status}`);
    console.log(`[PAYSCRIBE] Response description: ${data.description}`);
    console.log(`[PAYSCRIBE] RAW RESPONSE:`, JSON.stringify(data).substring(0, 1000));

    // Response format: { status, message: { details: [{ category, plans: [...] }, { category, plans: [...] }] } }
    if (!data.status || !data.message || !data.message.details) {
      console.warn('[PAYSCRIBE] Invalid response format:', JSON.stringify(data).substring(0, 200));
      return [];
    }

    const details = data.message.details;
    if (!Array.isArray(details) || details.length === 0) {
      console.warn('[PAYSCRIBE] No details found in data lookup response');
      return [];
    }

    // Payscribe response structure:
    // details[0].plans = array of category groups
    // details[0].plans[i].plans = array of actual plan objects
    const networkData = details[0];
    const categoryGroups = networkData.plans || [];
    
    const allPlans: any[] = [];
    
    for (const categoryGroup of categoryGroups) {
      const categoryPlans = categoryGroup.plans || [];
      const categoryName = categoryGroup.category || 'unknown';
      
      // Add category to each individual plan
      for (const plan of categoryPlans) {
        allPlans.push({
          ...plan,
          category: categoryName,
        });
      }
    }
    
    console.log(`[PAYSCRIBE] ✅ Extracted ${allPlans.length} plans from ${categoryGroups.length} categories for ${network}`);
    if (allPlans.length > 0) {
      console.log(`[PAYSCRIBE] First 3 plan codes:`, allPlans.slice(0, 3).map((p: any) => p.plan_code || p.code || 'NO_CODE'));
      console.log(`[PAYSCRIBE] Sample plan (FULL):`, JSON.stringify(allPlans[0]));
    }
    
    return allPlans;
  } catch (error: any) {
    console.error(`[PAYSCRIBE] ❌ Error fetching data plans: ${error.message}`);
    throw error;
  }
}

/**
 * Purchase data bundle
 */
export async function buyDataPayscribe(
  phone: string,
  planId: string,
  network: string,
  reference?: string
): Promise<any> {
  const ref = reference || `DATA_${Date.now()}_${Math.random().toString(36).substring(2, 8)}`;
  
  console.log(`🎯 Payscribe Data Request: ${network.toLowerCase()} - ${phone} - Plan: ${planId}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/data/vend',
    {
      plan: planId,
      recipient: phone,
      network: network.toLowerCase(),
      ref: ref,
    }
  );

  console.log(`✅ Payscribe Data Response:`, JSON.stringify(response, null, 2));
  return {
    ...response.message.details,
    reference: response.message.details.ref || ref,
    transaction_id: response.message.details.trans_id,
  };
}

/**
 * Fetch cable TV bouquets
 */
export async function fetchCableTVBouquets(
  service: string // 'gotv' | 'dstv' | 'startimes' | 'dstvshowmax'
): Promise<any[]> {
  const response = await makeRequest<PayscribeResponse<any>>(
    'GET',
    '/bouquets',
    undefined,
    { service: service.toLowerCase() }
  );

  return response.message.details || [];
}

/**
 * Validate cable TV smart card
 */
export async function validateCableTVSmartCard(
  service: string,
  account: string, // Smart card number
  planId: string,
  month?: number
): Promise<{
  customer_name: string;
  info?: any;
}> {
  console.log(`🔍 Validating cable TV: ${service} - ${account}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/multichoice/validate',
    {
      service: service.toLowerCase(),
      account: account,
      plan_id: planId,
      ...(month && { month }),
    }
  );

  console.log(`✅ Smart card validation response:`, JSON.stringify(response, null, 2));
  return response.message.details;
}

/**
 * Validate cable TV smartcard
 */
export async function validateCableSmartcard(
  account: string, // Smart card number (or phone for Startimes)
  service: string, // 'dstv' | 'gotv' | 'startimes'
  planId: string,
  month: number = 1
): Promise<{
  customer_name: string;
  accountNumber: string;
  currentBouquet?: string | null;
  outstandingBalance?: number;
}> {
  console.log(`🔍 Validating cable smartcard: ${account} (${service})`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/multichoice/validate',
    {
      account,
      service: service.toLowerCase(),
      plan_id: planId,
      month,
    }
  );

  console.log(`✅ Smartcard validation response:`, JSON.stringify(response, null, 2));
  
  // Payscribe returns nested structure, flatten it for consistency
  const details = response.message.details;
  const info = details.info || {};
  
  return {
    customer_name: details.customer_name,
    accountNumber: info.accountNumber !== undefined ? info.accountNumber : details.accountNumber,
    currentBouquet: info.currentBouquet !== undefined ? info.currentBouquet : details.currentBouquet,
    outstandingBalance: info.outstandingBalance !== undefined ? info.outstandingBalance : details.outstandingBalance,
  };
}

/**
 * Purchase cable TV subscription
 */
export async function buyCableTVPayscribe(
  planId: string,
  customerName: string,
  account: string, // Smart card number
  service: string,
  reference?: string,
  phone?: string,
  email?: string,
  month?: number
): Promise<any> {
  const ref = reference || `CATV_${Date.now()}_${Math.random().toString(36).substring(2, 8)}`;
  
  console.log(`🎯 Payscribe Cable TV Request: ${service} - ${account} - Plan: ${planId}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/multichoice/vend',
    {
      plan_id: planId,
      customer_name: customerName,
      account: account,
      service: service.toLowerCase(),
      ref: ref,
      ...(phone && { phone }),
      ...(email && { email }),
      ...(month && { month }),
    }
  );

  console.log(`✅ Payscribe Cable TV Response:`, JSON.stringify(response, null, 2));
  
  const details = response.message.details;
  
  // Handle field variations: transaction_id OR trans_id, transaction_status OR status
  return {
    ...details,
    reference: details.ref || ref,
    transaction_id: details.transaction_id || details.trans_id,
    status: details.transaction_status || details.status,
  };
}

/**
 * Validate electricity meter
 */
export async function validateElectricityMeter(
  meterNumber: string,
  meterType: 'prepaid' | 'postpaid',
  service: string, // 'ikedc' | 'ekedc' | 'phedc' | 'aedc' | 'ibedc' | 'kedco'
  amount: number
): Promise<{
  customer_name: string;
  customer_address?: string;
  meter_number: string;
  service: string;
  meter_type: string;
}> {
  console.log(`🔍 Validating electricity meter: ${meterNumber} (${meterType}) - ${service}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/electricity/validate',
    {
      meter_number: meterNumber,
      meter_type: meterType.toLowerCase(),
      service: service.toLowerCase(),
      amount: amount,
    }
  );

  console.log(`✅ Meter validation response:`, JSON.stringify(response, null, 2));
  return response.message.details;
}

/**
 * Purchase electricity
 */
export async function buyElectricityPayscribe(
  meterNumber: string,
  meterType: 'prepaid' | 'postpaid',
  amount: number,
  service: string,
  customerName: string,
  reference?: string,
  phone?: string,
  email?: string,
  address?: string
): Promise<any> {
  const ref = reference || `ELEC_${Date.now()}_${Math.random().toString(36).substring(2, 8)}`;
  
  console.log(`🎯 Payscribe Electricity Request: ${service} - ${meterNumber} - ₦${amount}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/electricity/vend',
    {
      meter_number: meterNumber,
      meter_type: meterType.toLowerCase(),
      amount: amount,
      service: service.toLowerCase(),
      customer_name: customerName,
      ref: ref,
      ...(phone && { phone }),
      ...(email && { email }),
      ...(address && { address }),
    }
  );

  console.log(`✅ Payscribe Electricity Response:`, JSON.stringify(response, null, 2));
  
  const details = response.message.details;
  
  // Handle field variations: transaction_id OR trans_id, transaction_status OR status
  return {
    ...details,
    reference: details.ref || ref,
    transaction_id: details.transaction_id || details.trans_id,
    status: details.transaction_status || details.status,
  };
}

/**
 * List cable TV bouquets
 * 
 * API Endpoint: GET /api/v1/bouquets?service=dstv
 * Response contains: { status, description, message: { details: [...bouquets] }, status_code }
 */
export async function listCableTVBouquets(
  service: string // 'dstv' | 'gotv' | 'startimes' | 'dstvshomax'
): Promise<any[]> {
  console.log(`📺 Fetching cable TV bouquets for: ${service}`);
  
  try {
    const response = await makeRequest<PayscribeResponse<any>>(
      'GET',
      '/bouquets',
      undefined,
      { service: service.toLowerCase() }
    );

    console.log(`✅ Cable TV bouquets response:`, JSON.stringify(response, null, 2));
    
    // The response should contain bouquets in message.details
    const bouquets = response.message?.details || [];
    
    if (!Array.isArray(bouquets)) {
      console.warn(`⚠️ Invalid bouquets response format:`, typeof bouquets);
      return [];
    }
    
    console.log(`✅ Fetched ${bouquets.length} bouquets for ${service}`);
    return bouquets;
  } catch (error: any) {
    console.error(`❌ Failed to fetch cable TV bouquets for ${service}:`, error.message);
    throw new Error(`Failed to fetch ${service} bouquets: ${error.message}`);
  }
}

/**
 * List betting providers
 */
export async function listBettingProviders(): Promise<any[]> {
  const response = await makeRequest<PayscribeResponse<any>>(
    'GET',
    '/betting/list'
  );

  return response.message.details || [];
}

/**
 * Lookup betting customer
 */
export async function lookupBettingCustomer(
  betId: string, // 'bet9ja' | '1xbet' | 'sportybet'
  customerId: string
): Promise<{
  customer_name: string;
  customer_id: string;
  bet_id: string;
}> {
  console.log(`🔍 Looking up betting customer: ${betId} - ${customerId}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'GET',
    '/betting/lookup',
    undefined,
    { 
      bet_id: betId.toLowerCase(),
      customer_id: customerId 
    }
  );

  console.log(`✅ Betting customer lookup response:`, JSON.stringify(response, null, 2));
  return response.message.details;
}

/**
 * Fund betting wallet
 */
export async function fundBettingWalletPayscribe(
  betId: string,
  customerId: string,
  customerName: string,
  amount: number,
  reference?: string
): Promise<any> {
  const ref = reference || `BET_${Date.now()}_${Math.random().toString(36).substring(2, 8)}`;
  
  console.log(`🎯 Payscribe Betting Request: ${betId} - ${customerId} - ₦${amount}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/betting/vend',
    {
      bet_id: betId.toLowerCase(),
      customer_id: customerId,
      customer_name: customerName,
      amount: amount,
      ref: ref,
    }
  );

  console.log(`✅ Payscribe Betting Response:`, JSON.stringify(response, null, 2));
  return {
    ...response.message.details,
    reference: response.message.details.ref || ref,
    transaction_id: response.message.details.trans_id,
  };
}

/**
 * Print recharge card PINs
 */
export async function printRechargePinsPayscribe(
  quantity: number,
  amount: number,
  displayName: string,
  reference?: string
): Promise<{
  trans_id: string;
  qty: number;
  amount: number;
  total_charge: number;
  discount: number;
  pins: Array<{
    network: string;
    pin: string;
    serial: string;
    amount: number;
  }>;
}> {
  console.log(`🎯 Payscribe Recharge Card Request: ${quantity}x ₦${amount}, display: ${displayName}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/recharge/print',
    {
      qty: quantity,
      amount: amount,
      display_name: displayName,
    }
  );

  console.log(`✅ Payscribe Recharge Card Response:`, JSON.stringify(response, null, 2));
  return {
    ...response.message.details,
    transaction_id: response.message.details.trans_id,
  };
}

/**
 * Fetch recharge card PINs for a transaction
 */
export async function fetchRechargePins(
  transId: string
): Promise<any> {
  const response = await makeRequest<PayscribeResponse<any>>(
    'GET',
    '/epins/retrieve',
    undefined,
    { trans_id: transId }
  );

  return response.message.details;
}

/**
 * Lookup airtime-to-cash rates
 */
export async function lookupAirtimeToCashRates(): Promise<{
  networks: Array<{
    network: string;
    phone: string;
    rate: number;
  }>;
}> {
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/airtime_to_wallet'
  );

  return response.message.details;
}

/**
 * Convert airtime to cash
 */
export async function convertAirtimeToCashPayscribe(
  network: string,
  amount: number,
  phoneNumber: string, // Payscribe's receiving number
  from: string, // User's phone number
  reference?: string
): Promise<any> {
  const ref = reference || `A2C_${Date.now()}_${Math.random().toString(36).substring(2, 8)}`;
  
  console.log(`🎯 Payscribe Airtime-to-Cash Request: ${network} - ₦${amount} from ${from}`);
  
  const response = await makeRequest<PayscribeResponse<any>>(
    'POST',
    '/airtime_to_wallet/vend',
    {
      network: network.toLowerCase(),
      amount: amount,
      phone_number: phoneNumber,
      from: from,
      ref: ref,
    }
  );

  console.log(`✅ Payscribe Airtime-to-Cash Response:`, JSON.stringify(response, null, 2));
  return {
    ...response.message.details,
    reference: response.message.details.ref || ref,
    transaction_id: response.message.details.trans_id,
  };
}

// ============================================================================
// TRANSACTION QUERIES
// ============================================================================

/**
 * Get transaction report
 */
export async function getTransactionReport(
  transId: string
): Promise<any> {
  const response = await makeRequest<PayscribeResponse<any>>(
    'GET',
    '/requery/',
    undefined,
    { trans_id: transId }
  );

  return response.message.details;
}

/**
 * Verify transaction status using Payscribe trans_id or reference
 * Used to re-check pending transactions
 * 
 * Response codes:
 * 200 = Success
 * 201 = Transaction Pending - Reverify
 * 404 = Transaction Not Found
 * 408 = Result Not Found
 */
export async function verifyTransactionPayscribe(
  reference: string // Can be our ref or Payscribe trans_id
): Promise<{
  transaction_id: string;
  reference: string;
  status: string;
  transaction_status?: string;
  message?: string;
  description?: string;
  amount?: number;
  created_at?: string;
  success?: boolean;
}> {
  console.log(`🔍 Verifying transaction: ${reference}`);
  
  try {
    const response = await makeRequest<PayscribeResponse<any>>(
      'GET',
      '/requery/',
      undefined,
      { trans_id: reference }
    );

    console.log(`✅ Verification response:`, JSON.stringify(response, null, 2));
    
    // Return the details from response
    const details = response.message?.details || response;
    
    return {
      transaction_id: details.trans_id || details.transaction_id || reference,
      reference: details.ref || details.reference || reference,
      status: details.status || '',
      transaction_status: details.transaction_status || details.status || '',
      message: details.message || response.description || '',
      description: details.description || response.description || '',
      amount: details.amount,
      created_at: details.created_at,
      success: response.status,
    };
  } catch (error: any) {
    console.error(`❌ Error verifying transaction ${reference}:`, error.message);
    
    // If transaction not found (404/408), return pending status
    if (error.message.includes('404') || error.message.includes('408') || error.message.includes('not found')) {
      return {
        transaction_id: reference,
        reference: reference,
        status: 'pending',
        transaction_status: 'pending',
        message: 'Transaction not found or still processing',
        success: false,
      };
    }
    
    throw error;
  }
}

// ============================================================================
// WEBHOOK VERIFICATION
// ============================================================================

/**
 * Verify webhook signature using SHA512
 * Formula: SHA512(secret_key + sender_account + account_number + bank_code + amount + trans_id)
 */
export async function verifyWebhookSignature(
  payload: VirtualAccountWebhookPayload
): Promise<boolean> {
  const crypto = await import('crypto');
  const config = await getPayscribeConfig();

  const string = 
    config.secretKey +
    payload.sender_account +
    payload.account_number +
    payload.bank_code +
    payload.amount.toFixed(2) +
    payload.trans_id;

  const hash = crypto
    .createHash('sha512')
    .update(string)
    .digest('hex')
    .toUpperCase();

  const isValid = hash === payload.transaction_hash;

  if (!isValid) {
    console.error('❌ Webhook signature verification failed');
    console.error('Expected:', hash);
    console.error('Received:', payload.transaction_hash);
  }

  return isValid;
}

/**
 * Check if request is from Payscribe server (IP check)
 */
export function isPayscribeServer(requestIP: string): boolean {
  const config = { webhookIP: '162.254.34.78' }; // Payscribe server IP
  
  // Remove IPv6 prefix if present
  const cleanIP = requestIP.replace(/^::ffff:/, '');
  
  return cleanIP === config.webhookIP;
}

// ============================================================================
// HELPER FUNCTIONS
// ============================================================================

/**
 * Check if response indicates success
 */
export function isSuccessResponse(response: PayscribeResponse): boolean {
  return response.status === true && response.status_code === 200;
}

/**
 * Extract error message from response
 */
export function getErrorMessage(response: PayscribeResponse | any): string {
  if (!response) {
    return 'No response from Payscribe API';
  }

  return response.description || response.message?.details || 'Unknown error occurred';
}

// ============================================================================
// EXPORTS
// ============================================================================

export default {
  // Customer Management
  createCustomer,
  upgradeToTier1,
  upgradeToTier2,
  getCustomerDetails,
  createVirtualAccount,
  
  // Virtual Accounts
  confirmVirtualAccountPayment,
  
  // Bill Payments - Airtime
  buyAirtimePayscribe,
  
  // Bill Payments - Data
  lookupDataPlans,
  buyDataPayscribe,
  
  // Bill Payments - Electricity
  validateElectricityMeter,
  buyElectricityPayscribe,
  
  // Bill Payments - Cable TV
  fetchCableTVBouquets,
  validateCableTVSmartCard,
  buyCableTVPayscribe,
  
  // Bill Payments - Betting
  listBettingProviders,
  lookupBettingCustomer,
  fundBettingWalletPayscribe,
  
  // Bill Payments - Recharge Cards
  printRechargePinsPayscribe,
  fetchRechargePins,
  
  // Bill Payments - Airtime to Cash
  lookupAirtimeToCashRates,
  convertAirtimeToCashPayscribe,
  
  // Transactions
  getTransactionReport,
  verifyTransactionPayscribe,
  
  // Verification
  verifyWebhookSignature,
  isPayscribeServer,
  
  // Helpers
  isSuccessResponse,
  getErrorMessage,
};