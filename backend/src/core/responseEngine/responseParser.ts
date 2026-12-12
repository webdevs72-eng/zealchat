/**
 * Response Parser Module
 * 
 * Extracts values from provider responses using various strategies
 */

/**
 * Extract value from response using JSON path notation
 * 
 * Examples:
 * - 'status' → response.status
 * - 'data.message' → response.data.message
 * - 'content.transaction.id' → response.content.transaction.id
 * 
 * @param response - Response object
 * @param path - JSON path
 * @returns Extracted value or null
 */
export function extractValueByPath(response: any, path: string): any {
  if (!response || !path) {
    return null;
  }
  
  // Handle full raw text request
  if (path === 'full_raw_text') {
    return JSON.stringify(response);
  }
  
  // Split path by dots
  const keys = path.split('.');
  let current = response;
  
  for (const key of keys) {
    if (current && typeof current === 'object' && key in current) {
      current = current[key];
    } else {
      return null;
    }
  }
  
  return current;
}

/**
 * Convert value to string for matching
 * 
 * @param value - Value to convert
 * @returns String representation
 */
export function valueToString(value: any): string {
  if (value === null || value === undefined) {
    return '';
  }
  
  if (typeof value === 'string') {
    return value;
  }
  
  if (typeof value === 'number' || typeof value === 'boolean') {
    return String(value);
  }
  
  if (typeof value === 'object') {
    return JSON.stringify(value);
  }
  
  return String(value);
}

/**
 * Check if value matches pattern
 * 
 * @param value - Value to check
 * @param pattern - Pattern to match
 * @param matchType - Match strategy
 * @param caseSensitive - Case sensitivity
 * @returns true if matches
 */
export function matchesPattern(
  value: any,
  pattern: string,
  matchType: 'contains' | 'equals' | 'regex' | 'json_path',
  caseSensitive: boolean
): boolean {
  const valueStr = valueToString(value);
  
  if (!caseSensitive) {
    return matchesPatternInsensitive(valueStr, pattern, matchType);
  }
  
  switch (matchType) {
    case 'contains':
      return valueStr.includes(pattern);
    
    case 'equals':
      return valueStr === pattern;
    
    case 'regex':
      try {
        const regex = new RegExp(pattern);
        return regex.test(valueStr);
      } catch (error) {
        console.error('Invalid regex pattern:', pattern, error);
        return false;
      }
    
    case 'json_path':
      // For json_path, we just check if extraction succeeded
      return value !== null && value !== undefined;
    
    default:
      return false;
  }
}

/**
 * Case-insensitive matching
 * 
 * @param valueStr - Value string
 * @param pattern - Pattern
 * @param matchType - Match type
 * @returns true if matches
 */
function matchesPatternInsensitive(
  valueStr: string,
  pattern: string,
  matchType: 'contains' | 'equals' | 'regex' | 'json_path'
): boolean {
  const valueLower = valueStr.toLowerCase();
  const patternLower = pattern.toLowerCase();
  
  switch (matchType) {
    case 'contains':
      return valueLower.includes(patternLower);
    
    case 'equals':
      return valueLower === patternLower;
    
    case 'regex':
      try {
        const regex = new RegExp(patternLower, 'i');
        return regex.test(valueLower);
      } catch (error) {
        console.error('Invalid regex pattern:', pattern, error);
        return false;
      }
    
    case 'json_path':
      return valueStr !== '';
    
    default:
      return false;
  }
}

/**
 * Extract candidate fields for admin rule creation
 * 
 * Finds fields that might contain status or message information
 * 
 * @param response - Provider response
 * @returns Candidate fields
 */
export function extractCandidateFields(response: any): {
  possibleStatusFields: Array<{ field: string; value: any }>;
  possibleMessageFields: Array<{ field: string; value: any }>;
} {
  const possibleStatusFields: Array<{ field: string; value: any }> = [];
  const possibleMessageFields: Array<{ field: string; value: any }> = [];
  
  // Status field patterns
  const statusPatterns = [
    'status',
    'code',
    'statusCode',
    'status_code',
    'responseCode',
    'response_code',
    'transactionStatus',
    'transaction_status',
  ];
  
  // Message field patterns
  const messagePatterns = [
    'message',
    'msg',
    'description',
    'responseDescription',
    'response_description',
    'responseMessage',
    'response_message',
    'error',
    'errorMessage',
    'error_message',
  ];
  
  // Recursively search response
  searchObject(response, '', statusPatterns, possibleStatusFields, 3);
  searchObject(response, '', messagePatterns, possibleMessageFields, 3);
  
  return {
    possibleStatusFields,
    possibleMessageFields,
  };
}

/**
 * Recursively search object for matching field names
 * 
 * @param obj - Object to search
 * @param prefix - Current path prefix
 * @param patterns - Field name patterns to match
 * @param results - Results array
 * @param maxDepth - Maximum recursion depth
 */
function searchObject(
  obj: any,
  prefix: string,
  patterns: string[],
  results: Array<{ field: string; value: any }>,
  maxDepth: number
): void {
  if (maxDepth <= 0 || !obj || typeof obj !== 'object') {
    return;
  }
  
  for (const key in obj) {
    if (!obj.hasOwnProperty(key)) {
      continue;
    }
    
    const fullPath = prefix ? `${prefix}.${key}` : key;
    const value = obj[key];
    
    // Check if key matches any pattern (case-insensitive)
    const keyLower = key.toLowerCase();
    const matches = patterns.some(pattern => keyLower.includes(pattern.toLowerCase()));
    
    if (matches) {
      results.push({ field: fullPath, value });
    }
    
    // Recurse into nested objects
    if (value && typeof value === 'object' && !Array.isArray(value)) {
      searchObject(value, fullPath, patterns, results, maxDepth - 1);
    }
  }
}

/**
 * Normalize response for consistent handling
 * 
 * @param rawResponse - Raw provider response
 * @returns Normalized response object
 */
export function normalizeResponse(rawResponse: any): Record<string, any> {
  // If already an object, return as-is
  if (typeof rawResponse === 'object' && rawResponse !== null) {
    return rawResponse;
  }
  
  // If string, try to parse as JSON
  if (typeof rawResponse === 'string') {
    try {
      return JSON.parse(rawResponse);
    } catch (error) {
      // If not JSON, wrap in object
      return { raw_text: rawResponse };
    }
  }
  
  // For primitives, wrap in object
  return { value: rawResponse };
}
