/**
 * Express Adapter for Firebase Cloud Functions
 * 
 * Converts Firebase callable functions to Express route handlers
 * while preserving 100% of business logic
 */

import { Request, Response } from 'express';
import { AuthRequest } from '../middleware/auth';

/**
 * Firebase-compatible context interface
 */
export interface CallableContext {
  auth: {
    uid: string;
    token: any;
  } | null;
  rawRequest: Request;
}

/**
 * Adapter to convert Firebase Cloud Function to Express handler
 * 
 * @param cloudFunction - Original Cloud Function (unchanged business logic)
 * @returns Express route handler
 */
export function adaptCallableToExpress<TRequest, TResponse>(
  cloudFunction: (data: TRequest, context: CallableContext) => Promise<TResponse>
) {
  return async (req: AuthRequest, res: Response) => {
    try {
      // Build Firebase-compatible context
      const context: CallableContext = {
        auth: req.user ? {
          uid: req.user.uid,
          token: req.user,
        } : null,
        rawRequest: req,
      };

      // Call original business logic (unchanged)
      const result = await cloudFunction(req.body, context);
      
      res.json(result);
    } catch (error: any) {
      console.error('Function error:', error);
      
      // Map Firebase HttpsError to Express response
      if (error.code && error.message) {
        const statusMap: Record<string, number> = {
          'unauthenticated': 401,
          'permission-denied': 403,
          'not-found': 404,
          'invalid-argument': 400,
          'failed-precondition': 400,
          'aborted': 409,
          'already-exists': 409,
          'resource-exhausted': 429,
          'cancelled': 499,
          'data-loss': 500,
          'unknown': 500,
          'internal': 500,
          'not-implemented': 501,
          'unavailable': 503,
          'deadline-exceeded': 504,
        };
        
        const status = statusMap[error.code] || 500;
        
        return res.status(status).json({
          success: false,
          error: {
            code: error.code.toUpperCase().replace(/-/g, '_'),
            message: error.message,
            details: error.details || undefined,
          },
        });
      }
      
      // Generic error
      res.status(500).json({
        success: false,
        error: {
          code: 'INTERNAL_ERROR',
          message: 'An unexpected error occurred',
        },
      });
    }
  };
}

/**
 * Wrapper for GET endpoints (no body, uses query params)
 */
export function adaptCallableToExpressGET<TResponse>(
  cloudFunction: (data: any, context: CallableContext) => Promise<TResponse>
) {
  return async (req: AuthRequest, res: Response) => {
    try {
      const context: CallableContext = {
        auth: req.user ? {
          uid: req.user.uid,
          token: req.user,
        } : null,
        rawRequest: req,
      };

      // Use query params as data
      const result = await cloudFunction(req.query, context);
      
      res.json(result);
    } catch (error: any) {
      console.error('Function error:', error);
      
      if (error.code && error.message) {
        const statusMap: Record<string, number> = {
          'unauthenticated': 401,
          'permission-denied': 403,
          'not-found': 404,
          'invalid-argument': 400,
          'failed-precondition': 400,
          'internal': 500,
        };
        
        const status = statusMap[error.code] || 500;
        
        return res.status(status).json({
          success: false,
          error: {
            code: error.code.toUpperCase().replace(/-/g, '_'),
            message: error.message,
          },
        });
      }
      
      res.status(500).json({
        success: false,
        error: {
          code: 'INTERNAL_ERROR',
          message: 'An unexpected error occurred',
        },
      });
    }
  };
}

