# Payment Not Reflected - Solution

## Problem Summary
You made a payment via checkout but your wallet balance didn't update.

## Root Cause
**StroWallet is not calling your webhook URL after successful payments.**

The webhook function is deployed and working correctly, but StroWallet doesn't know where to send payment notifications.

## Solution: Configure Webhook in StroWallet

### Your Webhook URL:
```
https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook
```

### Steps to Fix:

1. **Log in to StroWallet Merchant Dashboard**
   - URL: https://strowallet.com/dashboard
   - Use your merchant account credentials

2. **Find Webhook Settings**
   - Look for one of these menu paths:
     - Settings → Developer → Webhooks
     - API → Webhooks
     - Settings → Notifications
     - Developer Tools → Webhooks

3. **Add Webhook URL**
   - Click "Add Webhook" or "New Webhook"
   - **Webhook URL:** `https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook`
   - **Method:** POST
   - **Content Type:** application/json

4. **Select Events**
   Check these event types:
   - ✅ `payment.success` (most common)
   - ✅ `payment.completed`
   - ✅ `checkout.success`
   - ✅ `transaction.success`
   - ✅ `payment.failed` (to mark failed payments)

   *Note: Event names may vary. Select all payment success-related events.*

5. **Test Webhook (if available)**
   - Many payment platforms have a "Test Webhook" button
   - Click it to send a test payload
   - You should see logs in Firebase Cloud Functions

6. **Save and Enable**
   - Click "Save" or "Create Webhook"
   - Make sure the webhook is **enabled/active**
   - Some platforms have an enable toggle

### Verification

After configuration, test with a small payment (₦100):

1. Make a test payment
2. Immediately check Cloud Function logs:
   ```bash
   firebase functions:log | findstr strowalletCheckoutWebhook
   ```

3. You should see:
   ```
   📨 Received checkout webhook from StroWallet
   ✅ Found checkout transaction for user: <user_id>
   💰 Crediting wallet: userId=<user_id>, amount=₦<amount>
   ✅ Wallet credited successfully
   ```

4. Check your wallet balance in the app - it should update immediately

## For Your Previous Payment

If you already paid but didn't receive credit:

### Option 1: StroWallet Retry (Best)
1. In StroWallet dashboard, find your transaction
2. Look for "Retry Webhook" or "Resend Notification" button
3. Click it - this will trigger the webhook for your existing payment
4. Your wallet will be credited automatically

### Option 2: Contact StroWallet Support
If no retry option exists:
1. Contact: support@strowallet.com (or their support channel)
2. Provide:
   - Your merchant ID
   - Transaction reference
   - Payment amount and date
   - Ask them to manually trigger the webhook

3. They can either:
   - Manually trigger the webhook (best)
   - Provide transaction details for manual verification

### Option 3: Manual Credit (Last Resort)
If webhook cannot be triggered for old transaction:

1. Verify payment succeeded in StroWallet dashboard
2. Note the exact amount paid
3. Manually update Firestore:
   - Go to `wallet_balances/<your_user_id>`
   - Increase `balance` by payment amount
   - Add record to `wallet_transactions`:
     ```json
     {
       "user_id": "<your_user_id>",
       "type": "credit",
       "amount": 100,
       "description": "Wallet funding via checkout (manual credit)",
       "reference": "<checkout_reference>",
       "timestamp": <now>,
       "status": "completed"
     }
     ```

4. Update `checkout_transactions/<transaction_id>`:
   - Change `status` from "pending" to "success"

**⚠️ Important:** This is only for recovering your previous payment. Future payments will work automatically once webhook is configured.

## Expected Behavior After Fix

Once webhook is configured:

1. User initiates wallet funding
2. Checkout link opens (webview/browser)
3. User completes payment
4. StroWallet sends webhook to your Cloud Function
5. Cloud Function:
   - Verifies payment
   - Credits wallet balance
   - Updates transaction status
   - Sends push notification
6. User sees updated balance immediately

## Troubleshooting

If webhook still doesn't work after configuration:

### Check 1: Webhook Delivery Logs in StroWallet
- Most payment platforms show webhook delivery attempts
- Look for your URL in delivery logs
- Check for errors (401, 404, 500, etc.)

### Check 2: Firewall/Security Rules
- Ensure your Cloud Function URL is publicly accessible
- No IP whitelist blocking StroWallet's servers

### Check 3: Payload Format
- StroWallet may have different payload format than expected
- Check their webhook documentation
- May need to adjust webhook code to match their format

### Check 4: Webhook Secret/Signature
- Some platforms require webhook signature verification
- Check if StroWallet sends a signature header
- May need to implement signature verification

## Testing

Test with small amounts (₦100) until you confirm it works:

1. Configure webhook in StroWallet
2. Make ₦100 test payment
3. Check Cloud Function logs
4. Verify wallet balance updated
5. Once confirmed working, use normally

## Need Help?

If you're stuck:

1. **Check Firebase Console logs**
   - https://console.firebase.google.com/project/flutterpay-b3e07/functions/logs

2. **Check Firestore transactions**
   - https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data/~2Fcheckout_transactions

3. **Contact StroWallet Support**
   - They can verify webhook configuration
   - Check their delivery logs
   - Manually trigger webhooks for existing payments

## Summary

**The fix is simple:**
1. Add webhook URL to StroWallet dashboard
2. Enable webhook
3. Test with small payment
4. For previous payment, ask StroWallet to retry webhook or manually credit

**This is a one-time setup issue. Once configured, all future payments will work automatically.**
