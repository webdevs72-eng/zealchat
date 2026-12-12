# Firebase Functions → Express Migration Status

## Overview
Converting 80+ Firebase Cloud Functions to self-hosted Express API for Railway/VPS deployment.

## Strategy
**Key Principle**: Preserve 100% of business logic, only adapt the API wrapper.

### Conversion Pattern
```typescript
// BEFORE (Firebase Cloud Function)
export const myFunction = functions.https.onCall(
  async (data, context) => {
    // ... business logic ...
  }
);

// AFTER (Express Route)
import { myFunction } from '../path/to/myFunction';
import { convertCallableToExpress } from '../utils/convertCallable';

router.post('/my-endpoint', convertCallableToExpress(myFunction));
```

## Progress

### ✅ Completed (2/10 tasks)
1. **Core Infrastructure**
   - [x] Express server (`server.ts`)
   - [x] App setup with Firebase initialization (`app.ts`)
   - [x] Error handlers (`middleware/errorHandler.ts`)
   - [x] Auth middleware (`middleware/auth.ts`)
   - [x] Conversion utility (`utils/convertCallable.ts`)

2. **Fixed Route Files**
   - [x] Removed broken `../../../functions/src/...` imports
   - [x] Created `convertCallableToExpress` wrapper
   - [x] PIN routes implemented as example
   - [x] Webhooks routes updated with correct paths

### 🔄 In Progress

3. **Convert Callable Functions** (60+ functions)
   Need to create route files for:
   - [ ] `routes/admin.ts` - Admin functions (approveTransaction, getDashboardStats, etc.)
   - [ ] `routes/transfer.ts` - Money transfer functions
   - [ ] `routes/wallet.ts` - Wallet operations
   - [ ] `routes/zealPoints.ts` - Loyalty points
   - [ ] `routes/calls.ts` - Voice/video call functions
   - [ ] `routes/checkout.ts` - Checkout/payment links
   - [ ] `routes/notifications.ts` - Push notifications
   - [ ] Update `routes/billPayments.ts` to wrap actual functions

4. **Convert Firestore Triggers** (~15 functions)
   Files to convert from `firestore.onWrite/onCreate/onUpdate`:
   - `notifications/sendDepositNotifications.ts`
   - `notifications/sendBillPaymentNotifications.ts`
   - `messaging/onMessageCreate.ts`
   - `calls/dyteCallFunctions.ts`
   - Others in `notifications/`, `calls/`, `follows/`
   
   **Options**:
   - Convert to webhooks (called manually after DB writes)
   - Convert to background jobs (cron-based polling)
   - Keep as Firebase Functions (run separately)

5. **Convert Scheduled Functions** (~8 functions)
   Files using `pubsub.schedule`:
   - `billPayment/verifyPendingTransactions.ts`
   - `billPayment/syncBillCategories.ts`
   - `statusCleanup.ts`
   - `notifications/checkVTUBalanceScheduled.ts`
   - Others
   
   **Solution**: Create cron job configuration for VPS

6. **Compile & Fix TypeScript Errors**
   - [x] Removed `firebase-functions` dependency
   - [x] Updated `@types/node` to v22
   - [ ] Fix remaining compilation errors
   - [ ] Ensure all imports resolve

### ⏳ Remaining Tasks

7. **Additional Route Files** - Create all missing route files
8. **Test Compilation** - `npm run build` must succeed
9. **Documentation** - Deployment guides for Railway and VPS
10. **Deploy & Verify** - Railway deployment with health checks

## Function Categories

### 📦 Callable Functions (`functions.https.onCall`)
These convert cleanly to Express POST routes:

| Category | File Count | Status | Route File |
|----------|-----------|--------|------------|
| Admin | 12 | Pending | `routes/admin.ts` |
| Bill Payments | 15 | Pending | `routes/billPayments.ts` |
| PIN Management | 5 | ✅ Done | `routes/pin.ts` |
| Transfer | 3 | Pending | `routes/transfer.ts` |
| Wallet | 2 | Pending | `routes/wallet.ts` |
| ZealPoints | 7 | Pending | `routes/zealPoints.ts` |
| Calls | 5 | Pending | `routes/calls.ts` |
| Checkout | 2 | Pending | `routes/checkout.ts` |
| Notifications | 3 | Pending | `routes/notifications.ts` |
| Customer | 4 | Pending | `routes/customer.ts` |
| Test | 2 | Pending | (optional) |

**Total**: ~60 callable functions

### 🔥 Firestore Triggers (`firestore.onWrite/onCreate/onUpdate`)
These need webhook or background job approach:

| File | Trigger Type | Recommendation |
|------|-------------|----------------|
| `sendDepositNotifications.ts` | onWrite | Webhook after deposit |
| `sendBillPaymentNotifications.ts` | onWrite | Webhook after payment |
| `onMessageCreate.ts` | onCreate | Webhook after message |
| `dyteCallFunctions.ts` | onWrite | Webhook from client |
| `followNotifications.ts` | onCreate/onDelete | Webhook |

**Total**: ~15 trigger functions

### ⏰ Scheduled Functions (`pubsub.schedule`)
These need cron job configuration:

| File | Schedule | Purpose |
|------|----------|---------|
| `verifyPendingTransactions.ts` | Every 5 mins | Check pending transactions |
| `syncBillCategories.ts` | Daily | Sync bill categories |
| `statusCleanup.ts` | Hourly | Clean old status |
| `checkVTUBalanceScheduled.ts` | Hourly | Check VTU balance |

**Total**: ~8 scheduled functions

## Files Created
- `backend/src/server.ts` - Express server entry
- `backend/src/app.ts` - Express app with routes
- `backend/src/middleware/errorHandler.ts` - Error handlers
- `backend/src/middleware/auth.ts` - JWT auth (updated)
- `backend/src/utils/convertCallable.ts` - Conversion utility
- `backend/src/routes/pin.ts` - PIN routes (example)
- `backend/src/routes/webhooks.ts` - Webhook routes (updated)

## Files Modified
- `backend/package.json` - Removed firebase-functions, updated types
- `backend/src/middleware/auth.ts` - Use admin.auth() directly
- `backend/src/routes/*.ts` - Fix import paths

## Next Steps

1. **Create route files for all categories** using the PIN routes pattern
2. **Test compilation** to identify remaining issues
3. **Handle Firestore triggers** - convert to webhooks or document as optional
4. **Handle scheduled functions** - create cron job guide
5. **Deploy to Railway** and verify health check passes
6. **Test one endpoint** to verify end-to-end flow
7. **Create deployment guide** for VPS migration

## Notes

- **No business logic changed** - only API wrappers adapted
- **Firebase Admin SDK still used** - Firestore, Auth, etc. work unchanged
- **Webhooks work as-is** - already Express-compatible
- **Gradual migration** - can test incrementally
- **Rollback safe** - original functions unchanged in source

## Resources

- Railway deployment URL: (will be generated)
- Health check: `https://[railway-url]/health`
- API base: `https://[railway-url]/api/v1`
