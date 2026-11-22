# StroWallet Webhook Setup Guide

## ✅ Current Status

Your Cloud Functions are deployed, including a comprehensive webhook handler at:
- **Function Name:** `stroWalletWebhook`
- **File Location:** `functions/src/billPayment/stroWalletWebhook.ts`

## 🔗 Getting Your Webhook URL

After deploying your Cloud Functions, your webhook URL will be:

```
https://us-central1-YOUR-PROJECT-ID.cloudfunctions.net/stroWalletWebhook
```

To find your exact URL:

### Method 1: Firebase Console
1. Go to https://console.firebase.google.com
2. Select your project
3. Click **Build** → **Functions**
4. Find `stroWalletWebhook` in the list
5. Copy the **Trigger URL**

### Method 2: Command Line
```powershell
firebase functions:list
```

Look for the `stroWalletWebhook` function and copy its URL.

---

## 📝 Configure Webhook in StroWallet Dashboard

### Step 1: Login to StroWallet
1. Go to https://strowallet.com/login
2. Login with your credentials

### Step 2: Navigate to Webhook Settings
1. Go to **Settings** → **API Settings** or **Webhooks**
2. Look for **Virtual Account Webhook** or **Notification URL**

### Step 3: Add Your Webhook URL
1. Paste your Cloud Function URL:
   ```
   https://us-central1-YOUR-PROJECT-ID.cloudfunctions.net/stroWalletWebhook
   ```

2. **Save the configuration**

3. **Test the webhook** (if StroWallet provides a test button)

---

## 🔧 Update Your Flutter App with the Webhook URL

Now update your virtual account creation service to use the actual webhook URL:

### File: `lib/features/wallet/services/strowallet_account_service.dart`

Find this line:
```dart
'webhook_url': webhookUrl ?? 'https://yourapp.com/webhook/strowallet',
```

Replace with your actual Cloud Function URL:
```dart
'webhook_url': webhookUrl ?? 'https://us-central1-YOUR-PROJECT-ID.cloudfunctions.net/stroWalletWebhook',
```

**Example:**
```dart
Future<Map<String, dynamic>> generateVirtualAccount({
  required String userId,
  required String fullName,
  required String email,
  required String phone,
  String? webhookUrl,
}) async {
  final response = await _post(_accountsEndpoint, {
    'email': email,
    'account_name': fullName,
    'phone': phone,
    'webhook_url': webhookUrl ?? 'https://us-central1-zealchat-12345.cloudfunctions.net/stroWalletWebhook', // ← YOUR ACTUAL URL
    'mode': 'sandbox', // Change to 'live' for production
  });
  
  // ... rest of code
}
```

---

## 🧪 Testing the Webhook

### Test Flow:
1. **Create a virtual account** in your app
2. **Get the account number** (e.g., 1234567890 - Nombank MFB)
3. **Make a test transfer** to that account number
4. **Check Cloud Function logs:**
   ```powershell
   firebase functions:log --only stroWalletWebhook
   ```
5. **Verify balance updated** in your app

### Expected Log Output:
```
✅ Received webhook from StroWallet
✅ Webhook payload received: {...}
✅ Found virtual account for user: abc123xyz
✅ Crediting wallet: userId=abc123xyz, amount=₦5000
✅ Wallet credited successfully: newBalance=₦5000
✅ Webhook processed successfully in 234ms
```

---

## 🔍 How the Webhook Works

```
┌─────────────────────────────────────────────────────┐
│              WEBHOOK FLOW                           │
└─────────────────────────────────────────────────────┘

1. User transfers ₦5,000 to virtual account
   ↓
2. StroWallet receives the transfer
   ↓
3. StroWallet sends webhook to your Cloud Function:
   POST https://us-central1-YOUR-PROJECT-ID.cloudfunctions.net/stroWalletWebhook
   {
     "accountNumber": "1234567890",
     "transactionAmount": 5000,
     "sessionId": "STW_12345",
     "sourceBankName": "GTBank",
     "sourceAccountName": "John Sender"
   }
   ↓
4. Cloud Function processes webhook:
   - Verifies signature ✓
   - Checks for duplicates ✓
   - Finds user by account number ✓
   - Credits Firestore wallet_balances ✓
   - Records transaction ✓
   - Sends push notification ✓
   ↓
5. User sees updated balance in app: ₦5,000 ✓
```

---

## 🚨 Common Issues & Solutions

### Issue 1: Webhook URL Not Working
**Solution:** Make sure Cloud Functions are deployed:
```powershell
cd functions
npm run deploy
```

### Issue 2: Webhook Receiving But Not Crediting
**Check:**
1. Firebase console logs for errors
2. Firestore rules allow backend writes to `wallet_balances`
3. Virtual account exists in Firestore

### Issue 3: Duplicate Transactions
**The webhook handles this!** It checks `sessionId` to prevent duplicate credits.

### Issue 4: StroWallet Sandbox Not Sending Webhooks
**Solution:** StroWallet sandbox may not always trigger webhooks. Test in **live mode** with real (small) transfers.

---

## 📊 Monitoring Webhooks

### View Webhook Logs:
```powershell
# Real-time logs
firebase functions:log --only stroWalletWebhook

# Last 100 lines
firebase functions:log --only stroWalletWebhook --limit 100
```

### Check in Firebase Console:
1. Go to **Functions** tab
2. Click on `stroWalletWebhook`
3. Click **Logs** tab
4. Filter by date/time

---

## 🔐 Security Features (Already Implemented)

Your webhook includes:
- ✅ Signature verification
- ✅ IP validation
- ✅ Duplicate detection (idempotency)
- ✅ Request sanitization
- ✅ Error handling
- ✅ Transaction logging

---

## 📋 Checklist

- [ ] Deploy Cloud Functions (`npm run deploy` in functions folder)
- [ ] Get webhook URL from Firebase Console
- [ ] Configure webhook URL in StroWallet dashboard
- [ ] Update Flutter app with actual webhook URL
- [ ] Test with a transfer
- [ ] Verify balance updates
- [ ] Check Cloud Function logs
- [ ] Switch to production mode when ready

---

## 🎯 Next Steps After Webhook Setup

1. **Create a virtual account** through your app
2. **Make a test transfer** (₦100 or small amount)
3. **Verify webhook triggers** in logs
4. **Check balance updates** in app
5. **Try buying airtime** to test debit flow
6. **Review transaction history**

---

## 📞 Support

If you encounter issues:
1. Check Cloud Function logs
2. Verify StroWallet dashboard settings
3. Test with StroWallet support team
4. Review Firestore rules

---

## Summary: What You Need to Do

1. **Get your webhook URL:**
   - Go to Firebase Console → Functions
   - Copy the `stroWalletWebhook` URL

2. **Configure in StroWallet:**
   - Login to StroWallet dashboard
   - Go to Settings → Webhooks/API
   - Paste your Cloud Function URL
   - Save

3. **Update Flutter code:**
   - Edit `strowallet_account_service.dart`
   - Replace placeholder webhook URL with actual URL
   - Redeploy app

4. **Test:**
   - Create virtual account
   - Transfer money
   - Check logs
   - Verify balance

That's it! Your webhook is ready to receive payments! 🎉
