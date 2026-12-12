/**
 * Unsupported Response Logger
 * 
 * Logs unrecognized API and webhook responses to Firestore for admin review
 * This allows the system to learn and grow from every transaction
 */

import * as admin from 'firebase-admin';

/**
 * Log an unrecognized API response from a bill payment provider
 * 
 * @param params - Logging parameters
 * @returns Document ID of the logged response
 */
export async function logUnsupportedAPIResponse(params: {
  bill_category: string;
  provider: string;
  api_endpoint: string;
  request_payload: any;
  response_payload: any;
  transaction_id: string;
  user_id: string;
  amount: number;
  reason: string;
  error_message?: string;
  http_status?: number;
}): Promise<string> {
  const db = admin.firestore();
  
  const logEntry = {
    // Classification
    log_type: 'api_response',
    bill_category: params.bill_category,
    provider: params.provider,
    api_endpoint: params.api_endpoint,
    
    // Transaction context
    transaction_id: params.transaction_id,
    user_id: params.user_id,
    amount: params.amount,
    
    // Request/Response data
    request_payload: params.request_payload,
    response_payload: params.response_payload,
    http_status: params.http_status || null,
    
    // Analysis
    reason: params.reason,
    error_message: params.error_message || null,
    
    // Metadata
    reviewed: false,
    resolved: false,
    admin_notes: null,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
    reviewed_at: null,
    resolved_at: null,
  };
  
  const docRef = await db.collection('unsupported_api_responses').add(logEntry);
  
  console.log(`📝 Logged unsupported API response: ${docRef.id}`);
  console.log(`   Category: ${params.bill_category}`);
  console.log(`   Provider: ${params.provider}`);
  console.log(`   Reason: ${params.reason}`);
  console.log(`   Transaction: ${params.transaction_id}`);
  
  return docRef.id;
}

/**
 * Log an unrecognized webhook response from a payment provider
 * 
 * @param params - Logging parameters
 * @returns Document ID of the logged response
 */
export async function logUnsupportedWebhookResponse(params: {
  webhook_type: string;
  event_type: string;
  reason: string;
  payload: any;
  headers?: Record<string, any>;
  transaction_id?: string;
  payscribe_transaction_id?: string;
  our_reference?: string;
  client_ip?: string;
}): Promise<string> {
  const db = admin.firestore();
  
  const logEntry = {
    // Classification
    log_type: 'webhook_response',
    webhook_type: params.webhook_type,
    event_type: params.event_type,
    
    // Transaction context
    transaction_id: params.transaction_id || null,
    payscribe_transaction_id: params.payscribe_transaction_id || null,
    our_reference: params.our_reference || null,
    
    // Request data
    payload: params.payload,
    headers: params.headers || {},
    client_ip: params.client_ip || null,
    
    // Analysis
    reason: params.reason,
    
    // Metadata
    reviewed: false,
    resolved: false,
    admin_notes: null,
    created_at: admin.firestore.FieldValue.serverTimestamp(),
    reviewed_at: null,
    resolved_at: null,
  };
  
  const docRef = await db.collection('unsupported_webhook_responses').add(logEntry);
  
  console.log(`📝 Logged unsupported webhook response: ${docRef.id}`);
  console.log(`   Webhook Type: ${params.webhook_type}`);
  console.log(`   Event Type: ${params.event_type}`);
  console.log(`   Reason: ${params.reason}`);
  
  return docRef.id;
}

/**
 * Check if an API response contains recognized success indicators
 * 
 * @param response - API response object
 * @returns true if response appears to be successful
 */
export function isRecognizedSuccessResponse(response: any): boolean {
  if (!response || typeof response !== 'object') {
    return false;
  }
  
  // Common success indicators
  const statusField = response.status || response.transaction_status || response.success;
  
  if (typeof statusField === 'boolean') {
    return statusField === true;
  }
  
  if (typeof statusField === 'string') {
    const normalized = statusField.toLowerCase();
    return normalized === 'success' || 
           normalized === 'successful' || 
           normalized === 'completed' || 
           normalized === 'true';
  }
  
  if (typeof statusField === 'number') {
    return statusField === 1 || statusField === 200;
  }
  
  return false;
}

/**
 * Check if an API response contains recognized failure indicators
 * 
 * @param response - API response object
 * @returns true if response appears to be a failure
 */
export function isRecognizedFailureResponse(response: any): boolean {
  if (!response || typeof response !== 'object') {
    return false;
  }
  
  // Common failure indicators
  const statusField = response.status || response.transaction_status || response.success;
  
  if (typeof statusField === 'boolean') {
    return statusField === false;
  }
  
  if (typeof statusField === 'string') {
    const normalized = statusField.toLowerCase();
    return normalized === 'failed' || 
           normalized === 'failure' || 
           normalized === 'error' || 
           normalized === 'false' ||
           normalized === 'declined' ||
           normalized === 'rejected';
  }
  
  if (typeof statusField === 'number') {
    return statusField === 0 || statusField >= 400;
  }
  
  // Check for error fields
  if (response.error || response.error_message || response.errors) {
    return true;
  }
  
  return false;
}

/**
 * Extract transaction ID from various API response formats
 * Handles field variations: transaction_id, trans_id, transactionId, id, reference
 * 
 * @param response - API response object
 * @returns Transaction ID or null
 */
export function extractTransactionId(response: any): string | null {
  if (!response || typeof response !== 'object') {
    return null;
  }
  
  // Check common field names
  const possibleFields = [
    'transaction_id',
    'trans_id',
    'transactionId',
    'id',
    'reference',
    'ref',
    'txn_id',
    'payment_id',
  ];
  
  for (const field of possibleFields) {
    if (response[field]) {
      return String(response[field]);
    }
  }
  
  // Check nested data object
  if (response.data) {
    return extractTransactionId(response.data);
  }
  
  return null;
}

/**
 * Extract status from various API response formats
 * Handles field variations: status, transaction_status, success, state
 * 
 * @param response - API response object
 * @returns Status string or null
 */
export function extractStatus(response: any): string | null {
  if (!response || typeof response !== 'object') {
    return null;
  }
  
  // Check common field names
  const possibleFields = [
    'transaction_status',
    'status',
    'success',
    'state',
    'payment_status',
    'txn_status',
  ];
  
  for (const field of possibleFields) {
    if (response[field] !== undefined && response[field] !== null) {
      return String(response[field]);
    }
  }
  
  // Check nested data object
  if (response.data) {
    return extractStatus(response.data);
  }
  
  return null;
}

/**
 * Extract error message from various API response formats
 * 
 * @param response - API response object
 * @returns Error message or null
 */
export function extractErrorMessage(response: any): string | null {
  if (!response || typeof response !== 'object') {
    return null;
  }
  
  // Check common error field names
  const possibleFields = [
    'error',
    'error_message',
    'message',
    'msg',
    'description',
    'reason',
    'remark',
  ];
  
  for (const field of possibleFields) {
    if (response[field]) {
      return String(response[field]);
    }
  }
  
  // Check errors array
  if (Array.isArray(response.errors) && response.errors.length > 0) {
    return JSON.stringify(response.errors);
  }
  
  // Check nested data object
  if (response.data) {
    return extractErrorMessage(response.data);
  }
  
  return null;
}
