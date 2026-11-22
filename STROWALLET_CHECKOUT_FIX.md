# StroWallet Checkout - Fixed Implementation

## Problem Discovered
StroWallet Checkout does NOT use traditional webhooks (POST with JSON body). Instead, it uses **callback URLs** with query parameters.

## How StroWallet Checkout Works

### 1. Checkout Initialization
When you create a checkout link, you provide these URLs in query parameters:
- `callback_url` - Where StroWallet sends payment notification
- `success_url` - Where user is redirected after successful payment
- `cancel_url` - Where user is redirected after cancelling payment

### 2. Payment Flow
```
User clicks "Fund Wallet"
  ↓
generateCheckoutLink Cloud Function creates checkout URL:
  https://strowallet.com/pay/?public_key=XXX&amount=100&...
                              &callback_url=https://your-function-url
                              &success_url=https://your-app/success
                              &cancel_url=https://your-app/cancel
  ↓
User completes payment on StroWallet page
  ↓
StroWallet makes GET request to callback_url:
  https://your-function-url?reference=CKO-XXX&status=paid
  ↓
Your Cloud Function:
  1. Receives GET request with query params
  2. Calls StroWallet Status API to verify payment
  3. Credits user wallet
  4. Updates transaction status
  ↓
User is redirected to success_url
```

### 3. Webhook Dashboard Confusion
The webhook page in StroWallet dashboard is ONLY for:
- Virtual Account webhooks (Nombank, Palmpay, Paga, Sterling)
- Card Issuing webhooks

**Checkout payments DO NOT use that webhook page!**

## What Was Changed

### Cloud Function: `generateCheckoutLink`

**Before (Wrong):**
```typescript
callback_url: callbackUrl,
success_url: redirectUrl,
cancel_url: redirectUrl,  // Same URL for both
```

**After (Correct):**
```typescript
callback_url: 'https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook',
success_url: 'https://flutterpay-b3e07.web.app/payment/success?reference=CKO-XXX',
cancel_url: 'https://flutterpay-b3e07.web.app/payment/cancelled?reference=CKO-XXX',
```

### Cloud Function: `strowalletCheckoutWebhook`

**Before (Wrong):**
```typescript
// Expected POST with JSON body
if (req.method !== 'POST') return 405;
const payload = req.body;
const { reference, amount, status } = payload;
```

**After (Correct):**
```typescript
// Accept GET with query parameters
if (req.method !== 'GET' && req.method !== 'POST') return 405;
const reference = req.query.reference as string;
const status = req.query.status as string;

// IMPORTANT: Verify payment with StroWallet API
const statusResponse = await axios.get(
  `https://strowallet.com/api/checkout/status/?public_key=${publicKey}&reference=${reference}`
);

const paymentData = statusResponse.data.data;
const amount = parseFloat(paymentData.amount);
const paymentStatus = paymentData.payment_status; // 'paid', 'pending', 'failed'

// Only credit wallet if payment_status === 'paid'
if (paymentStatus === 'paid') {
  await creditWalletFromCheckout(userId, amount, reference);
}
```

## Key Changes

### 1. Callback URL Format
**Old:** Expected POST webhook like traditional payment processors
**New:** GET request with query parameters: `?reference=XXX&status=paid`

### 2. Payment Verification
**Critical Addition:** Always verify payment status using StroWallet Status API before crediting wallet.

```typescript
GET https://strowallet.com/api/checkout/status/?public_key=YOUR_KEY&reference=CKO-XXX
```

Response:
```json
{
  "status": true,
  "message": "Payment status fetched successfully.",
  "data": {
    "reference": "CKO-XXX",
    "amount": "100.00",
    "currency": "NGN",
    "payment_status": "paid"  // "paid", "pending", or "failed"
  }
}
```

**Why verify?** Callback query parameters can be manipulated. Always verify with StroWallet API.

### 3. Success/Cancel URLs
Users are now redirected to proper URLs after payment:
- Success: `https://flutterpay-b3e07.web.app/payment/success?reference=CKO-XXX`
- Cancel: `https://flutterpay-b3e07.web.app/payment/cancelled?reference=CKO-XXX`

You'll need to create these pages in your Flutter web app.

## Testing

### Option 1: Use the HTML Test Page
```bash
# Open in browser
start test-checkout.html
```

This page:
- Generates a proper checkout URL with all parameters
- Opens StroWallet checkout in a new window
- Shows console logs of what's happening
- Tests the full payment flow

### Option 2: Use Your Flutter App
After deployment completes:
1. Open your app
2. Go to Wallet screen
3. Click "Fund Wallet"
4. Enter ₦100
5. Complete payment
6. Check Cloud Function logs:
   ```bash
   firebase functions:log | findstr strowalletCheckoutWebhook
   ```

## Expected Flow

### Successful Payment:
```
1. User initiates ₦100 deposit
2. generateCheckoutLink creates transaction in Firestore (status: "pending")
3. User redirected to StroWallet checkout page
4. User completes payment
5. StroWallet calls: 
   https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook?reference=CKO-XXX&status=paid
6. Cloud Function:
   - Verifies payment with Status API
   - Credits wallet: ₦100
   - Updates transaction status to "success"
   - Sends push notification
7. User redirected to success page
8. Wallet balance updated in app
```

### Failed/Cancelled Payment:
```
1. User initiates ₦100 deposit
2. generateCheckoutLink creates transaction (status: "pending")
3. User redirected to StroWallet checkout page
4. User cancels or payment fails
5. StroWallet calls:
   https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook?reference=CKO-XXX&status=failed
6. Cloud Function:
   - Verifies status with API
   - Updates transaction status to "failed"
   - Does NOT credit wallet
7. User redirected to cancel page
8. Wallet balance unchanged
```

## Deployment Status

Functions being deployed:
- ✅ `generateCheckoutLink` - Creates checkout with correct callback URLs
- ✅ `strowalletCheckoutWebhook` - Handles GET callback and verifies payment

Check deployment progress:
```bash
firebase functions:list | findstr Checkout
```

## What About Your Previous Payment?

If you already paid but wallet wasn't credited:

### Option 1: Check Transaction Reference
1. Find your transaction in `checkout_transactions` collection
2. Note the `reference` (e.g., CKO-1234567890)
3. Manually call the webhook:
   ```
   https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook?reference=CKO-1234567890&status=paid
   ```
4. The function will verify with StroWallet API and credit your wallet

### Option 2: Contact StroWallet
- Log into your merchant dashboard
- Find the transaction
- Get the payment reference
- Use Option 1 above to manually trigger the callback

### Option 3: Manual Credit
If the payment was successful in StroWallet but webhook fails:
1. Verify payment in StroWallet dashboard
2. Manually update Firestore (see PAYMENT_NOT_REFLECTED_SOLUTION.md)

## Security

The implementation now includes proper security:

1. **Always verifies with StroWallet API** - Never trusts query parameters alone
2. **Checks payment status** - Only credits if status === 'paid'
3. **Prevents duplicates** - Won't credit the same reference twice
4. **Validates amount** - Ensures paid amount matches expected amount
5. **Logs everything** - Full audit trail in Cloud Functions logs

## Summary

**The fix:**
1. ✅ Checkout uses callback URLs with query parameters (not POST webhooks)
2. ✅ Always verify payment with StroWallet Status API
3. ✅ Separate success and cancel URLs for better UX
4. ✅ Proper error handling and logging

**No webhook configuration needed in StroWallet dashboard** - It's all handled in the checkout URL parameters!

Once deployment completes, test with the HTML page or your Flutter app. The payment should now credit your wallet automatically! 🎉
