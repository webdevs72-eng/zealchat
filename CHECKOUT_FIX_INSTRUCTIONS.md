# StroWallet Checkout API Fix

## Problem
The `generateCheckoutLink` Cloud Function was returning a 500 error:
```
StroWallet error: Validation error
```

## Root Cause
The StroWallet Checkout API expects **query parameters**, not a JSON body. The API documentation shows:

**Required Query Parameters:**
- `public_key` (string) - required
- `amount` (string) - required
- `currency` (string) - required (NGN and USD supported)
- `description` (string) - required (example: "Purchase Software")
- `customer_name` (string) - required (example: "John Doe")
- `customer_email` (string) - required
- `callback_url` (string) - required
- `success_url` (string) - required (where to redirect after successful payment)
- `cancel_url` (string) - required (where to redirect after cancel payment)

## Fix Applied

Changed the API call in `functions/src/checkout/generateCheckoutLink.ts`:

### Before (WRONG):
```typescript
const strowalletResponse = await axios.post<StroWalletCheckoutResponse>(
  'https://strowallet.com/pay/',
  {
    public_key: publicKey,
    amount: data.amount,
    email: userEmail,
    phone: data.phone || '',
    currency: 'NGN',
    reference: reference,
    redirect_url: redirectUrl,
    callback_url: callbackUrl,
    metadata: { ... },
  },
  {
    headers: {
      'Content-Type': 'application/json',
      'Authorization': `Bearer ${secretKey}`,
    },
    timeout: 30000,
  }
);
```

### After (CORRECT):
```typescript
// Note: StroWallet expects query parameters, not JSON body
const queryParams = new URLSearchParams({
  public_key: publicKey,
  amount: data.amount.toString(),
  currency: 'NGN',
  description: `ZealChat wallet funding - ${reference}`,
  customer_name: context.auth.token.name || 'ZealChat User',
  customer_email: userEmail,
  callback_url: callbackUrl,
  success_url: redirectUrl,
  cancel_url: redirectUrl, // Use same URL for cancel
});

const strowalletResponse = await axios.post<StroWalletCheckoutResponse>(
  `https://strowallet.com/pay/?${queryParams.toString()}`,
  null,
  {
    headers: {
      'Content-Type': 'application/json',
    },
    timeout: 30000,
  }
);
```

## Changes Made:
1. ✅ Changed from JSON body to query parameters
2. ✅ Added required `description` field
3. ✅ Added required `customer_name` field (from auth token)
4. ✅ Changed `email` to `customer_email`
5. ✅ Changed `redirect_url` to `success_url`
6. ✅ Added required `cancel_url` field
7. ✅ Removed `Authorization` header (not needed, public_key in query params)
8. ✅ Removed unsupported fields (`phone`, `reference`, `metadata`)

## Deployment Status

✅ **DEPLOYED SUCCESSFULLY!**

The `generateCheckoutLink` function has been deployed to:
```
https://us-central1-flutterpay-b3e07.cloudfunctions.net/generateCheckoutLink
```

Deployment completed at: September 27, 2026
Region: us-central1

## Testing After Deployment

1. Open your ZealChat Flutter web app
2. Navigate to the Wallet section
3. Click "Fund Wallet"
4. Enter ₦100
5. Click "Continue"
6. You should now receive a valid checkout URL instead of the validation error

## Expected API Call
After the fix, the Cloud Function will call StroWallet like this:
```
POST https://strowallet.com/pay/?public_key=pub_ZrqDv3jm3BcadGCHne05X4I3x34HExJdbLBu3w03&amount=100&currency=NGN&description=ZealChat%20wallet%20funding%20-%20CKO-1234567890&customer_name=John%20Doe&customer_email=user@example.com&callback_url=https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook&success_url=https://yourapp.com/payment/success?reference=CKO-1234567890&cancel_url=https://yourapp.com/payment/success?reference=CKO-1234567890
```

## Success Response
StroWallet should return:
```json
{
  "status": true,
  "data": {
    "payment_url": "https://strowallet.com/checkout/xyz123",
    "reference": "CKO-1234567890"
  }
}
```

## Notes
- The webhook handler (`strowalletCheckoutWebhook`) does not need changes
- All frontend code is correct
- This was purely a backend API integration issue
- StroWallet documentation: https://strowallet.readme.io/reference/checkout-payment
