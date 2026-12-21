/**
 * Rate Limiting Middleware
 * 
 * Protects API from abuse by limiting requests per user/IP
 * Production-ready for 100k users
 */

import rateLimit from 'express-rate-limit';

// Temporarily disabled for Railway deployment
// Will add Redis-based rate limiting after basic deployment works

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
  standardHeaders: true,
  legacyHeaders: false,
  // Skip validation warnings for Railway deployment
  validate: { trustProxy: false, xForwardedForHeader: false },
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
  standardHeaders: true,
  legacyHeaders: false,
  validate: { trustProxy: false, xForwardedForHeader: false },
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
  standardHeaders: true,
  legacyHeaders: false,
  validate: { trustProxy: false, xForwardedForHeader: false },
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
  standardHeaders: true,
  legacyHeaders: false,
  validate: { trustProxy: false, xForwardedForHeader: false },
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
  standardHeaders: true,
  legacyHeaders: false,
  validate: { trustProxy: false, xForwardedForHeader: false },
});

