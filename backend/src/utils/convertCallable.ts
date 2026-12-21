/**
 * Utility to convert Firebase callable functions to Express handlers
 * Preserves all business logic while adapting the API surface
 */

import { Response } from 'express';
import { AuthRequest } from '../middleware/auth';

/**
 * Wraps a Firebase callable function handler for Express
 * 
 * @param handler - Original Firebase callable handler function
 * @returns Express route handler
 */
export function convertCallableToExpress<TRequest = any, TResponse = any>(
  handler: (data: TRequest, context: CallableContext) => Promise<TResponse>
) {
  return async (req: AuthRequest, res: Response) => {
    try {
      // Build Firebase-compatible context from Express request
      const context: CallableContext = {
        auth: req.user ? {
          uid: req.user.uid,
          token: {
            uid: req.user.uid,
            email: req.user.email,
            phone_number: req.user.phoneNumber,
            email_verified: req.user.emailVerified,
          },
        } : undefined,
        rawRequest: req as any,
      };

      // Call original handler with converted context
      const result = await handler(req.body, context);

      // Wrap result in 'data' field for Firebase callable compatibility
      // Flutter expects: { data: {...} }
      res.json({ data: result });
    } catch (error: any) {
      console.error('Callable function error:', error);

      // Handle HttpsError-like objects
      if (error.code && error.message) {
        const statusCode = httpErrorCodeToStatus(error.code);
        res.status(statusCode).json({
          error: {
            code: error.code,
            message: error.message,
            details: error.details,
          },
        });
      } else {
        // Generic error
        res.status(500).json({
          error: {
            code: 'internal',
            message: error.message || 'Internal server error',
          },
        });
      }
    }
  };
}

/**
 * Firebase-compatible context interface
 */
export interface CallableContext {
  auth?: {
    uid: string;
    token: {
      uid: string;
      email?: string;
      phone_number?: string;
      email_verified?: boolean;
      [key: string]: any;
    };
  };
  rawRequest?: any;
}

/**
 * Map Firebase HttpsError codes to HTTP status codes
 */
function httpErrorCodeToStatus(code: string): number {
  const mapping: Record<string, number> = {
    'ok': 200,
    'cancelled': 499,
    'unknown': 500,
    'invalid-argument': 400,
    'deadline-exceeded': 504,
    'not-found': 404,
    'already-exists': 409,
    'permission-denied': 403,
    'resource-exhausted': 429,
    'failed-precondition': 400,
    'aborted': 409,
    'out-of-range': 400,
    'unimplemented': 501,
    'internal': 500,
    'unavailable': 503,
    'data-loss': 500,
    'unauthenticated': 401,
  };

  return mapping[code] || 500;
}

/**
 * Create a Firebase-style HttpsError for compatibility
 */
export class HttpsError extends Error {
  constructor(
    public code: string,
    message: string,
    public details?: any
  ) {
    super(message);
    this.name = 'HttpsError';
  }
}
