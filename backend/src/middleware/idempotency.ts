/**
 * Idempotency Middleware
 * 
 * Prevents duplicate transactions by caching responses
 * Critical for production bill payments and transfers
 */

import { Request, Response, NextFunction } from 'express';

// In-memory cache for development
// For production, use Redis
const responseCache = new Map<string, { response: any; timestamp: number }>();

// Clean up old entries every 10 minutes
setInterval(() => {
  const now = Date.now();
  const ONE_HOUR = 60 * 60 * 1000;
  
  for (const [key, value] of responseCache.entries()) {
    if (now - value.timestamp > ONE_HOUR) {
      responseCache.delete(key);
    }
  }
}, 10 * 60 * 1000);

/**
 * Idempotency middleware
 * 
 * Requires Idempotency-Key header for POST/PUT/PATCH requests
 * Returns cached response if key already processed
 */
export async function idempotencyMiddleware(
  req: Request,
  res: Response,
  next: NextFunction
) {
  // Only apply to mutating operations
  if (!['POST', 'PUT', 'PATCH'].includes(req.method)) {
    return next();
  }

  const idempotencyKey = req.headers['idempotency-key'] as string;
  
  if (!idempotencyKey) {
    return res.status(400).json({
      success: false,
      error: {
        code: 'MISSING_IDEMPOTENCY_KEY',
        message: 'Idempotency-Key header is required for this request',
      },
    });
  }

  // Check cache
  const cached = responseCache.get(idempotencyKey);
  
  if (cached) {
    console.log(`🔄 [Idempotency] Returning cached response for key: ${idempotencyKey}`);
    return res.json(cached.response);
  }

  // Store original res.json
  const originalJson = res.json.bind(res);
  
  // Override res.json to cache successful responses
  res.json = function (body: any) {
    // Only cache successful responses
    if (body.success !== false) {
      responseCache.set(idempotencyKey, {
        response: body,
        timestamp: Date.now(),
      });
      console.log(`💾 [Idempotency] Cached response for key: ${idempotencyKey}`);
    }
    
    return originalJson(body);
  };

  next();
}

/**
 * Optional idempotency (doesn't reject missing keys)
 * Use for non-critical endpoints
 */
export async function optionalIdempotencyMiddleware(
  req: Request,
  res: Response,
  next: NextFunction
) {
  if (!['POST', 'PUT', 'PATCH'].includes(req.method)) {
    return next();
  }

  const idempotencyKey = req.headers['idempotency-key'] as string;
  
  if (!idempotencyKey) {
    // No key provided, proceed without caching
    return next();
  }

  const cached = responseCache.get(idempotencyKey);
  
  if (cached) {
    console.log(`🔄 [Idempotency] Returning cached response for key: ${idempotencyKey}`);
    return res.json(cached.response);
  }

  const originalJson = res.json.bind(res);
  
  res.json = function (body: any) {
    if (body.success !== false) {
      responseCache.set(idempotencyKey, {
        response: body,
        timestamp: Date.now(),
      });
    }
    return originalJson(body);
  };

  next();
}

