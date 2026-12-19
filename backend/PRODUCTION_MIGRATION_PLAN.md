# Production-Ready Railway Migration Plan

## Current Situation

**Good News:** The business logic is **production-grade** with:
- ✅ Comprehensive error handling
- ✅ Transaction safety (refunds on failure)
- ✅ Idempotency keys
- ✅ ZealPoints integration
- ✅ 3-way API verification
- ✅ Admin alerts
- ✅ Logging & monitoring

**Problem:** Functions are wrapped for Firebase Cloud Functions:
```typescript
export const purchaseAirtime = async (
  data: PurchaseAirtimeCallableRequest,
  context: CallableContext  // ❌ Firebase-specific
): Promise<PurchaseAirtimeCallableResponse>
```

**Solution:** Adapt wrappers to Express while keeping 100% of business logic.

---

## Production-Ready Architecture for 100k Users

### 1. Request Flow
```
Flutter App 
  → Firebase Auth Token 
  → Railway Express API 
  → Auth Middleware (verify token)
  → Rate Limiter (prevent abuse)
  → Business Logic (unchanged)
  → Response
```

### 2. Middleware Stack

#### A. Authentication Middleware (`middleware/auth.ts`)
```typescript
import * as admin from 'firebase-admin';
import { Request, Response, NextFunction } from 'express';

export interface AuthRequest extends Request {
  user?: admin.auth.DecodedIdToken;
}

export async function authenticateToken(
  req: AuthRequest,
  res: Response,
  next: NextFunction
) {
  try {
    const authHeader = req.headers.authorization;
    
    if (!authHeader?.startsWith('Bearer ')) {
      return res.status(401).json({
        success: false,
        error: {
          code: 'UNAUTHENTICATED',
          message: 'Missing or invalid authorization header',
        },
      });
    }

    const token = authHeader.substring(7);
    const decodedToken = await admin.auth().verifyIdToken(token);
    req.user = decodedToken;
    
    next();
  } catch (error: any) {
    console.error('Auth error:', error);
    res.status(401).json({
      success: false,
      error: {
        code: 'UNAUTHENTICATED',
        message: 'Invalid or expired token',
      },
    });
  }
}
```

#### B. Rate Limiting (`middleware/rateLimiter.ts`)
```typescript
import rateLimit from 'express-rate-limit';
import RedisStore from 'rate-limit-redis';
import Redis from 'ioredis';

const redis = new Redis(process.env.REDIS_URL || 'redis://localhost:6379');

// Different limits for different endpoints
export const billPaymentLimiter = rateLimit({
  store: new RedisStore({
    client: redis,
    prefix: 'rate_limit:bill:',
  }),
  windowMs: 60 * 1000, // 1 minute
  max: 10, // 10 requests per minute per user
  message: {
    success: false,
    error: {
      code: 'RATE_LIMIT_EXCEEDED',
      message: 'Too many requests. Please try again later.',
    },
  },
  keyGenerator: (req: any) => req.user?.uid || req.ip,
});

export const transferLimiter = rateLimit({
  store: new RedisStore({
    client: redis,
    prefix: 'rate_limit:transfer:',
  }),
  windowMs: 60 * 1000,
  max: 5, // Stricter for transfers
  keyGenerator: (req: any) => req.user?.uid || req.ip,
});

export const adminLimiter = rateLimit({
  store: new RedisStore({
    client: redis,
    prefix: 'rate_limit:admin:',
  }),
  windowMs: 60 * 1000,
  max: 60, // Higher for admin operations
  keyGenerator: (req: any) => req.user?.uid || req.ip,
});
```

#### C. Idempotency Middleware (`middleware/idempotency.ts`)
```typescript
import Redis from 'ioredis';
import { Request, Response, NextFunction } from 'express';

const redis = new Redis(process.env.REDIS_URL || 'redis://localhost:6379');

export async function idempotencyMiddleware(
  req: Request,
  res: Response,
  next: NextFunction
) {
  const idempotencyKey = req.headers['idempotency-key'] as string;
  
  if (!idempotencyKey) {
    return res.status(400).json({
      success: false,
      error: {
        code: 'MISSING_IDEMPOTENCY_KEY',
        message: 'Idempotency-Key header is required for this endpoint',
      },
    });
  }

  const cacheKey = `idempotency:${idempotencyKey}`;
  
  // Check if we've seen this request before
  const cachedResponse = await redis.get(cacheKey);
  
  if (cachedResponse) {
    console.log(`🔄 Returning cached response for key: ${idempotencyKey}`);
    return res.json(JSON.parse(cachedResponse));
  }

  // Store original res.json
  const originalJson = res.json.bind(res);
  
  // Override res.json to cache successful responses
  res.json = function (body: any) {
    if (body.success) {
      // Cache for 24 hours
      redis.setex(cacheKey, 86400, JSON.stringify(body));
    }
    return originalJson(body);
  };

  next();
}
```

### 3. Function Adapter Pattern

Create adapter that converts Firebase callable to Express handler:

#### `helpers/expressAdapter.ts`
```typescript
import { Request, Response } from 'express';
import { AuthRequest } from '../middleware/auth';

/**
 * Adapter to convert Firebase Cloud Function to Express handler
 * Preserves 100% of business logic
 */
export function adaptCallableToExpress<TRequest, TResponse>(
  cloudFunction: (data: TRequest, context: any) => Promise<TResponse>
) {
  return async (req: AuthRequest, res: Response) => {
    try {
      // Build Firebase-compatible context
      const context = {
        auth: req.user ? {
          uid: req.user.uid,
          token: req.user,
        } : null,
        rawRequest: req,
      };

      // Call original business logic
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
```

### 4. Route Implementation

#### `routes/billPaymentsCallable.ts` (Production-Ready)
```typescript
import { Router } from 'express';
import { purchaseAirtime } from '../billPayment/purchaseAirtime';
import { purchaseData } from '../billPayment/purchaseData';
import { purchaseElectricity } from '../billPayment/purchaseElectricity';
import { purchaseCableTV } from '../billPayment/purchaseCableTV';
import { fundBettingWallet } from '../billPayment/fundBettingWallet';
import { validateBillCustomer } from '../billPayment/validateBillCustomer';
import { printRechargePins } from '../billPayment/printRechargePins';
import { adaptCallableToExpress } from '../helpers/expressAdapter';
import { billPaymentLimiter } from '../middleware/rateLimiter';
import { idempotencyMiddleware } from '../middleware/idempotency';

const router = Router();

// All bill payment endpoints require idempotency
router.use(idempotencyMiddleware);
router.use(billPaymentLimiter);

// Convert each Cloud Function to Express handler
router.post('/purchaseAirtime', adaptCallableToExpress(purchaseAirtime));
router.post('/purchaseData', adaptCallableToExpress(purchaseData));
router.post('/purchaseElectricity', adaptCallableToExpress(purchaseElectricity));
router.post('/purchaseCableTV', adaptCallableToExpress(purchaseCableTV));
router.post('/fundBettingWallet', adaptCallableToExpress(fundBettingWallet));
router.post('/validateBillCustomer', adaptCallableToExpress(validateBillCustomer));
router.post('/printRechargePins', adaptCallableToExpress(printRechargePins));

export default router;
```

### 5. Update App.ts with Production Middleware

```typescript
import express from 'express';
import cors from 'cors';
import helmet from 'helmet';
import compression from 'compression';
import morgan from 'morgan';
import * as admin from 'firebase-admin';

// Initialize Firebase
if (!admin.apps.length) {
  admin.initializeApp();
}

// Import routes
import billPaymentCallableRoutes from './routes/billPaymentsCallable';
import zealPointsRoutes from './routes/zealPoints';
import transferRoutes from './routes/transfer';
import walletRoutes from './routes/wallet';
import adminRoutes from './routes/admin';
import pinRoutes from './routes/pin';
import callsRoutes from './routes/calls';
import webhookRoutes from './routes/webhooks';

// Import middleware
import { authenticateToken } from './middleware/auth';
import { errorHandler } from './middleware/errorHandler';

const app = express();

// Security & performance middleware
app.use(helmet());
app.use(compression()); // Compress responses
app.use(cors({
  origin: process.env.ALLOWED_ORIGINS?.split(',') || '*',
  credentials: true,
}));

// Request logging (use 'combined' for production)
app.use(morgan(process.env.NODE_ENV === 'production' ? 'combined' : 'dev'));

// Body parsing (with size limits)
app.use(express.json({ limit: '1mb' }));
app.use(express.urlencoded({ extended: true, limit: '1mb' }));

// Health check (no auth required)
app.get('/health', (req, res) => {
  res.json({
    status: 'ok',
    timestamp: new Date().toISOString(),
    service: 'zealchat-backend',
    node: process.version,
    uptime: process.uptime(),
  });
});

// Readiness check (checks Firebase connection)
app.get('/ready', async (req, res) => {
  try {
    // Test Firebase connection
    await admin.firestore().collection('_healthcheck').limit(1).get();
    res.json({ status: 'ready' });
  } catch (error) {
    res.status(503).json({ status: 'not_ready', error: 'Firebase unavailable' });
  }
});

// API routes (all require authentication)
app.use('/api/v1/bills', authenticateToken, billPaymentCallableRoutes);
app.use('/api/v1/zealpoints', authenticateToken, zealPointsRoutes);
app.use('/api/v1/transfer', authenticateToken, transferRoutes);
app.use('/api/v1/wallet', authenticateToken, walletRoutes);
app.use('/api/v1/admin', authenticateToken, adminRoutes);
app.use('/api/v1/pin', authenticateToken, pinRoutes);
app.use('/api/v1/calls', authenticateToken, callsRoutes);

// Webhooks (no auth - validated internally)
app.use('/webhooks', webhookRoutes);

// 404 handler
app.use((req, res) => {
  res.status(404).json({
    success: false,
    error: {
      code: 'NOT_FOUND',
      message: `Route ${req.method} ${req.path} not found`,
    },
  });
});

// Global error handler
app.use(errorHandler);

export default app;
```

### 6. Update Flutter App API Service

```dart
// lib/core/services/railway_api_service.dart

Future<Map<String, dynamic>> call(
  String endpoint, {
  Map<String, dynamic>? data,
  String? idempotencyKey,
}) async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) throw Exception('User not authenticated');

  // Generate idempotency key if not provided
  final iKey = idempotencyKey ?? const Uuid().v4();

  final token = await user.getIdToken();
  final url = '${ApiConfig.baseUrl}/api/v1/$endpoint';

  final response = await http.post(
    Uri.parse(url),
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'Idempotency-Key': iKey, // ✅ Add idempotency
    },
    body: json.encode(data ?? {}),
  ).timeout(ApiConfig.requestTimeout);

  if (response.statusCode == 200) {
    return json.decode(response.body);
  }

  // Handle errors
  final error = json.decode(response.body);
  throw RailwayApiException(
    error['error']['code'],
    error['error']['message'],
    response.statusCode,
  );
}
```

---

## Deployment Checklist

### Environment Variables (Railway)
```bash
# Firebase
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\n..."
FIREBASE_CLIENT_EMAIL=firebase-adminsdk@...

# Redis (for rate limiting & caching)
REDIS_URL=redis://red-xxx.railway.app:6379

# API Keys
VTUNG_API_KEY=your-vtu-key
VTUNG_PUBLIC_KEY=your-vtu-public-key
STROWALLET_PUBLIC_KEY=...
STROWALLET_SECRET_KEY=...
PAYSCRIBE_API_KEY=...

# Security
ALLOWED_ORIGINS=https://your-app.com,https://staging.your-app.com
NODE_ENV=production

# Monitoring (optional)
SENTRY_DSN=https://...
```

### Railway Services Required
1. **Backend** (Node.js)
2. **Redis** (for rate limiting)
3. **PostgreSQL** (optional - for analytics)

---

## Completion Timeline

### Week 1: Core Infrastructure
- ✅ Day 1-2: Implement adapters & middleware
- ✅ Day 3-4: Migrate bill payment functions (8 functions)
- ✅ Day 5: Test with cURL & fix issues

### Week 2: Business Functions
- Day 6-7: Migrate ZealPoints (5 functions)
- Day 8-9: Migrate transfers & wallet (8 functions)
- Day 10: Migrate admin functions (12 functions)

### Week 3: Advanced Features
- Day 11-12: Migrate PIN & customer management
- Day 13-14: Migrate call system
- Day 15: Migrate orders & products

### Week 4: Webhooks & Testing
- Day 16-17: Migrate webhooks (3 webhooks)
- Day 18-19: Integration testing
- Day 20: Load testing (simulate 100k users)
- Day 21: Production deployment

---

## Load Testing for 100k Users

```bash
# Install k6
brew install k6  # Mac
# or
choco install k6  # Windows

# Create load test script
cat > load-test.js << 'EOF'
import http from 'k6/http';
import { check, sleep } from 'k';

export let options = {
  stages: [
    { duration: '2m', target: 100 },   // Ramp up to 100 users
    { duration: '5m', target: 1000 },  // Ramp up to 1000 users
    { duration: '10m', target: 10000 }, // Stress test: 10k concurrent
    { duration: '5m', target: 0 },     // Ramp down
  ],
};

export default function () {
  const url = 'https://your-railway-app.up.railway.app/api/v1/bills/purchaseAirtime';
  const payload = JSON.stringify({
    phone: '08012345678',
    amount: 100,
    network: 'mtn',
    pin: '1234',
  });

  const params = {
    headers: {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer test-token',
      'Idempotency-Key': `test-${__VU}-${__ITER}`,
    },
  };

  const res = http.post(url, payload, params);
  
  check(res, {
    'status is 200': (r) => r.status === 200,
    'response time < 500ms': (r) => r.timings.duration < 500,
  });

  sleep(1);
}
EOF

# Run load test
k6 run load-test.js
```

---

## Production Monitoring

### Metrics to Track:
1. **Request Rate** (requests/second)
2. **Response Time** (p50, p95, p99)
3. **Error Rate** (% failed requests)
4. **Firebase Quota** (reads/writes per second)
5. **Redis Memory** (cache hit rate)
6. **Transaction Success Rate** (by bill type)

### Alerts:
- Error rate > 5%
- Response time > 2 seconds (p95)
- API balance < ₦10,000 (StroWallet, VTU.ng)
- Redis memory > 80%

---

## Next Steps

1. **Create the adapter & middleware** (1 hour)
2. **Refactor 1 function completely** (purchaseAirtime) - (2 hours)
3. **Test with cURL** (30 mins)
4. **Establish pattern for remaining 79 functions** (copy-paste with modifications)

Ready to start?
