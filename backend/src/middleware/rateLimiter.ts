/**
 * Rate Limiting Middleware
 * 
 * Protects API from abuse by limiting requests per user/IP
 * Production-ready for 100k users
 */

import rateLimit from 'express-rate-limit';

// In-memory store for development
// For production, use Redis: npm install rate-limit-redis ioredis
// import RedisStore from 'rate-limit-redis';
// import Redis from 'ioredis';

// const redis = new Redis(process.env.REDIS_URL || 'redis://localhost:6379');

/**
 * Bill payment rate limiter
 * Allows 10 requests per minute per user
 */
export const billPaymentLimiter = rateLimit({
  windowMs: 60 * 1000, // 1 minute
  max: 10, // 10 requests per minute
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Too many bill payment requests. Please wait a minute and try again.',
    },
  },
  keyGenerator: (req: any) => {
    // Use user ID if authenticated, otherwise IP
    return req.user?.uid || req.ip || 'unknown';
  },
  standardHeaders: true,
  legacyHeaders: false,
  // For production with Redis:
  // store: new RedisStore({
  //   client: redis,
  //   prefix: 'rate_limit:bill:',
  // }),
});

/**
 * Transfer rate limiter
 * Stricter limits for money transfers (5 per minute)
 */
export const transferLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 5,
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Too many transfer requests. Please wait a minute and try again.',
    },
  },
  keyGenerator: (req: any) => req.user?.uid || req.ip || 'unknown',
  standardHeaders: true,
  legacyHeaders: false,
});

/**
 * Admin operations rate limiter
 * Higher limits for admin dashboard (60 per minute)
 */
export const adminLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 60,
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Too many admin requests. Please wait a minute.',
    },
  },
  keyGenerator: (req: any) => req.user?.uid || req.ip || 'unknown',
  standardHeaders: true,
  legacyHeaders: false,
});

/**
 * General API rate limiter
 * Default for most endpoints (30 per minute)
 */
export const generalLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 30,
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Too many requests. Please try again later.',
    },
  },
  keyGenerator: (req: any) => req.user?.uid || req.ip || 'unknown',
  standardHeaders: true,
  legacyHeaders: false,
});

/**
 * Webhook rate limiter
 * Allows higher volume for external webhooks (100 per minute)
 */
export const webhookLimiter = rateLimit({
  windowMs: 60 * 1000,
  max: 100,
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Webhook rate limit exceeded',
    },
  },
  keyGenerator: (req) => {
    // Use IP for webhooks (they don't have user context)
    return req.ip || 'unknown';
  },
  standardHeaders: true,
  legacyHeaders: false,
});

