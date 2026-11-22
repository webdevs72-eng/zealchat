# Temporary Error Logging Implementation Guide

## Overview
The temp error logging system is now fully set up and ready to be integrated throughout the codebase. This guide shows how to use it.

## Quick Start: Using tempErrorLogger in Cloud Functions

### Basic Usage Pattern
```typescript
import { logTempError } from '../helpers/tempErrorLogger';

// In your try/catch block:
try {
  // Your operation here
} catch (error) {
  // Log the error to tempErrors collection
  await logTempError(
    error, // The actual error object
    'User-friendly message here', // What users see
    {
      function_name: 'purchaseCableTV',
      operation: 'processing cable TV subscription',
      request_data: {
        // Sanitize sensitive data before including
        provider: service_id,
        amount: amount,
        // PIN will be auto-redacted
      },
      user_id: userId,
      environment: 'production',
    }
  );

  // Then throw a sanitized error to user
  throw new functions.https.HttpsError(
    'internal',
    'User-friendly error message'
  );
}
```

## Examples by Error Type

### Network/API Errors
```typescript
await logTempError(
  apiError,
  'Failed to connect to payment provider. Please try again.',
  {
    function_name: 'purchaseAirtime',
    operation: 'calling Payscribe API',
    request_data: { network: 'mtn', amount: 1000 },
    user_id: userId,
  }
);
```

### Validation Errors
```typescript
await logTempError(
  new Error('Invalid phone format'),
  'Phone number format is invalid. Please check and try again.',
  {
    function_name: 'purchaseData',
    operation: 'validating phone number',
    request_data: { phone: inputPhone },
    user_id: userId,
  }
);
```

### Payment/Wallet Errors
```typescript
await logTempError(
  balanceError,
  'Insufficient balance. Please top up your wallet.',
  {
    function_name: 'purchaseElectricity',
    operation: 'checking wallet balance',
    request_data: { required: amount, available: balance },
    user_id: userId,
  }
);
```

### Database Errors
```typescript
await logTempError(
  firestoreError,
  'Failed to save transaction. Your request is being processed.',
  {
    function_name: 'createBillPaymentTransaction',
    operation: 'writing to Firestore',
    request_data: { transaction_type: 'cable_tv' },
    user_id: userId,
  }
);
```

## Files That Need Updates

### Cloud Functions to Update:
1. **functions/src/billPayment/purchaseAirtime.ts** - Network/API errors
2. **functions/src/billPayment/purchaseData.ts** - API errors
3. **functions/src/billPayment/purchaseCableTV.ts** - Already partially implemented, needs completion
4. **functions/src/billPayment/purchaseElectricity.ts** - Already partially implemented, needs completion
5. **functions/src/billPayment/fundBettingWallet.ts** - Betting wallet funding errors
6. **functions/src/billPayment/validateElectricityMeter.ts** - Validation errors
7. **functions/src/billPayment/validateCableSmartcard.ts** - Validation errors
8. **functions/src/billPayment/printRechargePins.ts** - API/printing errors
9. **functions/src/checkout/payscribeVirtualAccountWebhook.ts** - Webhook processing errors
10. **functions/src/helpers/transactionHelpers.ts** - Transaction helper errors

## Admin Dashboard Access

### For Admins:
1. **Settings Screen**: `/admin/error-logging`
   - Toggle error logging on/off
   - View error statistics
   - Access full error log

2. **Full Error Log**: `/admin/temp-errors`
   - View all unresolved errors
   - Filter by type (network, auth, validation, payment, etc)
   - Filter by severity (critical, high, medium, low)
   - Expand errors to see technical details
   - Mark errors as resolved with notes

## How It Works

### User-Facing Behavior
- Raw errors are NEVER shown to users
- Users always see friendly, actionable messages
- Errors are logged behind the scenes for admin review

### Admin Behavior
- Admins see the actual technical error
- Auto-categorization by error type and severity
- Can review request data (with sensitive fields redacted)
- Can mark as resolved with resolution notes
- Historical tracking of all errors

### Automatic Features
- **Error Type Detection**: Network, Auth, Validation, Payment, Database, API, etc.
- **Severity Classification**: Critical, High, Medium, Low
- **Data Sanitization**: PINs, tokens, card data, passwords automatically redacted
- **Cleanup**: Resolved errors older than 30 days auto-deleted
- **Statistics**: Real-time stats by type and severity

## Enable/Disable Toggle

The system can be controlled from:
1. **Admin Settings**: Error Logging Settings screen
2. **Firestore**: `admin_settings/temp_error_logging` doc with `enabled: boolean`
3. **Code**: `logTempError()` checks this setting automatically

## Testing

To test the system:
1. Enable error logging from admin settings
2. Trigger an error (e.g., invalid phone number)
3. Check admin dashboard -> Temp Errors
4. Verify error is logged with correct type/severity
5. Mark as resolved with notes
6. Verify it moves to resolved state

## Next Steps

**Ready for Integration**: Tell me which specific errors you want to replace first, and I'll update those functions with proper tempError logging. Just notify me of raw errors you see, and I'll replace them.
