# StroWallet Checkout Webhook Troubleshooting

## Problem
You made a payment via checkout but your wallet balance didn't update. This means the webhook is not being called or is failing.

## Webhook URL
Your webhook URL is:
```
https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook
```

## Step 1: Verify Webhook is Deployed

✅ **CONFIRMED**: The `strowalletCheckoutWebhook` function is deployed and running.

Run this command to verify:
```bash
firebase functions:list | findstr strowalletCheckoutWebhook
```

Expected output:
```
│ strowalletCheckoutWebhook        │ v1      │ https                                                │ us-central1 │ 256    │ nodejs20 │
```

## Step 2: Check StroWallet Webhook Configuration

The issue is most likely that **StroWallet is not configured to call your webhook**.

### How to Configure Webhook in StroWallet:

1. **Log in to StroWallet Dashboard**
   - Go to: https://strowallet.com/dashboard
   - Log in with your merchant account

2. **Navigate to Webhook Settings**
   - Look for: Settings → Developer → Webhooks
   - OR: API → Webhooks
   - OR: Settings → Notifications → Webhooks

3. **Add Your Webhook URL**
   - Webhook URL: `https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook`
   - Method: POST
   - Events to subscribe:
     - ✅ `payment.success` or `checkout.success`
     - ✅ `payment.failed` or `checkout.failed`
     - ✅ `payment.completed` (if available)

4. **Test the Webhook**
   - StroWallet usually has a "Test Webhook" button
   - Click it to send a test payload
   - Check Cloud Function logs after testing

5. **Save Configuration**
   - Make sure to save/enable the webhook

## Step 3: Check Cloud Function Logs

After making a payment, check if the webhook was called:

```bash
firebase functions:log | findstr strowalletCheckoutWebhook
```

### Expected Log Patterns:

**If webhook is being called:**
```
📨 Received checkout webhook from StroWallet
✅ Found checkout transaction for user: <user_id>
💰 Crediting wallet: userId=<user_id>, amount=₦<amount>
✅ Wallet credited successfully
```

**If webhook is NOT being called:**
- No logs with `strowalletCheckoutWebhook` after payment
- This means StroWallet is not sending webhooks to your URL

## Step 4: Verify Firestore Transaction Record

Check the `checkout_transactions` collection in Firebase Console:

1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data/~2Fcheckout_transactions

2. Find your recent transaction

3. Check the fields:
   - `status`: Should be "pending" (if payment succeeded but webhook didn't fire)
   - `reference`: Your payment reference (CKO-XXXXXXXXXX)
   - `amount`: Amount you paid
   - `created_at`: When you initiated payment
   - `checkout_url`: The payment link

## Step 5: Manual Webhook Testing

If StroWallet doesn't have a test feature, you can test the webhook manually:

### Using PowerShell:
```powershell
$body = @{
    reference = "CKO-TEST123"
    amount = 100
    status = "success"
    customer_email = "test@example.com"
    payment_method = "card"
    paid_at = (Get-Date).ToString("o")
} | ConvertTo-Json

Invoke-RestMethod -Uri "https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook" `
    -Method Post `
    -Body $body `
    -ContentType "application/json"
```

**Note:** This will only work if you have a transaction with reference "CKO-TEST123" in your Firestore.

### Using curl (if available):
```bash
curl -X POST https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook \
  -H "Content-Type: application/json" \
  -d '{
    "reference": "CKO-TEST123",
    "amount": 100,
    "status": "success",
    "customer_email": "test@example.com",
    "payment_method": "card",
    "paid_at": "2026-09-29T10:00:00Z"
  }'
```

## Step 6: Check Webhook Implementation

Let me verify the webhook function is correctly implemented:

### Webhook Endpoint: `functions/src/checkout/strowalletCheckoutWebhook.ts`

Key requirements:
1. ✅ Accepts POST requests
2. ✅ Validates required fields (reference, amount, status)
3. ✅ Checks payment status (success/completed)
4. ✅ Prevents duplicate processing
5. ✅ Credits wallet via `creditWalletFromCheckout()`
6. ✅ Updates transaction status to "success"
7. ✅ Sends push notification (optional)

## Step 7: Common Issues & Solutions

### Issue 1: StroWallet Webhook Not Configured
**Symptoms:**
- No webhook logs in Cloud Functions
- Transaction stays "pending" forever
- Wallet not credited after successful payment

**Solution:**
- Configure webhook URL in StroWallet dashboard (see Step 2)
- Make sure webhook is enabled/active
- Verify you subscribed to payment success events

### Issue 2: Webhook URL is Wrong
**Symptoms:**
- StroWallet shows webhook delivery failed
- 404 error in StroWallet logs

**Solution:**
- Double-check the webhook URL:
  - Must be: `https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook`
  - NOT: `generateCheckoutLink` (that's a different function)
  - NOT: `stroWalletWebhook` (that's for virtual accounts)

### Issue 3: Webhook is Being Called But Fails
**Symptoms:**
- See webhook logs but with errors
- Transaction stays "pending"
- Wallet not credited

**Solution:**
- Check Cloud Function logs for error messages:
  ```bash
  firebase functions:log | findstr "Error"
  ```
- Common errors:
  - "Transaction not found" → Reference mismatch
  - "Amount mismatch" → Payment amount doesn't match transaction
  - "Already processed" → Duplicate webhook call (this is OK, wallet won't be double-credited)

### Issue 4: Payment Succeeded But StroWallet Shows "Pending"
**Symptoms:**
- Money deducted from customer
- StroWallet dashboard shows payment as "processing" or "pending"
- Webhook never fires

**Solution:**
- Wait 5-10 minutes (some payment methods take time to settle)
- If still pending after 1 hour, contact StroWallet support
- StroWallet will send webhook once payment settles

### Issue 5: Using Test/Sandbox Mode
**Symptoms:**
- Test payments succeed
- But webhooks don't fire in test mode

**Solution:**
- Check if StroWallet requires separate webhook URLs for test/live modes
- Some payment processors don't send webhooks in test mode
- You may need to manually mark test transactions as successful

## Step 8: Verify Wallet Balance Update

After webhook succeeds, verify:

1. **Check `wallet_balances` collection:**
   - Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data/~2Fwallet_balances
   - Find your user ID
   - Verify `balance` field increased

2. **Check `wallet_transactions` collection:**
   - Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data/~2Fwallet_transactions
   - Look for a new transaction with:
     - `type`: "credit"
     - `description`: "Wallet funding via checkout"
     - `amount`: Your payment amount
     - `reference`: Your checkout reference

3. **Check app:**
   - Refresh wallet screen
   - Balance should update
   - Transaction should appear in history

## Step 9: Manual Credit (Temporary Workaround)

If you've verified payment succeeded but webhook isn't working, you can manually credit the wallet:

### Run this script in Firebase Console (Firestore):

1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore/data/~2Fwallet_balances

2. Find your user document

3. Edit the `balance` field:
   - Current: 0
   - New: 0 + (payment amount)

4. Add a transaction record to `wallet_transactions`:
   - Collection: `wallet_transactions`
   - Document ID: Auto-generate
   - Fields:
     ```json
     {
       "user_id": "<your_user_id>",
       "type": "credit",
       "amount": 100,
       "description": "Wallet funding via checkout (manual)",
       "reference": "<your_checkout_reference>",
       "timestamp": <current_timestamp>,
       "status": "completed"
     }
     ```

**⚠️ Warning:** This is a temporary workaround. You MUST fix the webhook configuration to avoid manual intervention for every payment.

## Step 10: Contact StroWallet Support

If webhook still doesn't work after configuration:

1. **Prepare Information:**
   - Merchant ID
   - Transaction reference
   - Payment amount
   - Payment date/time
   - Webhook URL

2. **Contact Methods:**
   - Email: support@strowallet.com (check their site for correct email)
   - WhatsApp: Check StroWallet dashboard for support number
   - Live chat: If available on their site

3. **Ask Them To:**
   - Verify webhook is configured correctly
   - Check their webhook delivery logs
   - Manually trigger a webhook for your transaction
   - Provide webhook payload format documentation

## Summary Checklist

- [ ] Webhook function is deployed (`strowalletCheckoutWebhook`)
- [ ] Webhook URL is correct (`https://us-central1-flutterpay-b3e07.cloudfunctions.net/strowalletCheckoutWebhook`)
- [ ] Webhook is configured in StroWallet dashboard
- [ ] Subscribed to `payment.success` events
- [ ] Webhook is enabled/active in StroWallet
- [ ] Test payment made and succeeded
- [ ] Cloud Function logs checked (no webhook calls = not configured)
- [ ] Firestore transaction record exists with status "pending"
- [ ] Contacted StroWallet support if issue persists

## Next Steps

1. **Check StroWallet dashboard NOW** - Most likely the webhook URL is not configured
2. **Add the webhook URL** as shown in Step 2
3. **Make a small test payment** (₦100)
4. **Check Cloud Function logs** immediately after payment
5. **Verify wallet balance updated** in Firestore and app

If you see webhook logs after payment, the issue is solved! 🎉

If you still don't see webhook logs, contact StroWallet support with your webhook URL.
