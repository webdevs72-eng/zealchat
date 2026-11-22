# 🚀 StroWallet Webhook Setup - Quick Start

## Your Webhook URL

```
https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook
```

---

## ✅ What You Need to Do (3 Steps)

### Step 1: Configure Webhook in StroWallet Dashboard

1. **Login to StroWallet:**
   - Go to: https://strowallet.com/login
   - Enter your credentials

2. **Find Webhook Settings:**
   - Look for: **Settings** → **API Settings** or **Webhooks** or **Virtual Accounts**
   - Find field called: **Webhook URL** or **Notification URL** or **Callback URL**

3. **Paste Your Webhook URL:**
   ```
   https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook
   ```

4. **Save the configuration**

5. **Test the webhook** (if StroWallet dashboard has a "Test" button, click it)

---

### Step 2: Update Flutter App Code

Open this file: `lib/features/wallet/services/strowallet_account_service.dart`

Find this line (around line 50-60):
```dart
'webhook_url': webhookUrl ?? 'https://yourapp.com/webhook/strowallet',
```

Replace with:
```dart
'webhook_url': webhookUrl ?? 'https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook',
```

**Save the file.**

---

### Step 3: Test the Complete Flow

1. **Build and run your app:**
   ```powershell
   flutter run
   ```

2. **Create a virtual account:**
   - Open app → Go to "My Wallet"
   - Click "Create Virtual Account"
   - Fill in: Name, Email, Phone
   - Submit

3. **Get your account number:**
   - You'll receive an account number (e.g., `7012345678`)
   - Bank name will be shown (e.g., `Nombank MFB`)

4. **Make a test transfer:**
   - Transfer ₦100 from any bank to your virtual account number
   - Wait 1-2 minutes

5. **Check if balance updated:**
   - Refresh your wallet screen
   - Balance should show ₦100

6. **Buy airtime to test debit:**
   - Try buying ₦50 airtime
   - Balance should reduce to ₦50

---

## 📊 How to Monitor Webhook Activity

### Check Cloud Function Logs:
```powershell
firebase functions:log --only stroWalletWebhook
```

### Expected Success Log:
```
✅ Received webhook from StroWallet
✅ Found virtual account for user: abc123
✅ Wallet credited successfully: newBalance=₦100
✅ Webhook processed successfully
```

---

## 🚨 Troubleshooting

### Issue: Balance not updating after transfer

**Solution 1: Check if webhook is configured**
- Login to StroWallet dashboard
- Verify webhook URL is saved
- Make sure it's the exact URL (no trailing slash)

**Solution 2: Check Cloud Function logs**
```powershell
firebase functions:log --only stroWalletWebhook --limit 50
```

Look for errors or check if webhook was received.

**Solution 3: Test webhook manually**
You can test by sending a POST request:
```powershell
# Save this as test_webhook.ps1
$body = @{
    accountNumber = "YOUR_ACCOUNT_NUMBER"
    transactionAmount = 100
    sessionId = "TEST_123"
    sourceBankName = "Test Bank"
    sourceAccountName = "Test User"
} | ConvertTo-Json

Invoke-RestMethod -Uri "https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook" -Method Post -Body $body -ContentType "application/json"
```

---

## 🎯 Expected Behavior

### When transfer is successful:

1. **StroWallet receives transfer** → Sends webhook
2. **Cloud Function processes** → Credits Firestore balance
3. **User gets notification** → "💰 Wallet Funded"
4. **Balance updates** → Shows in app immediately
5. **Transaction recorded** → Shows in history

---

## 📋 Final Checklist

- [ ] Webhook URL configured in StroWallet dashboard
- [ ] Flutter code updated with webhook URL
- [ ] App rebuilt and installed
- [ ] Virtual account created
- [ ] Test transfer made
- [ ] Balance updated successfully
- [ ] Airtime purchase tested
- [ ] Transaction history showing

---

## 🔗 Important URLs

- **StroWallet Dashboard:** https://strowallet.com/login
- **Firebase Console:** https://console.firebase.google.com/project/flutterpay-b3e07
- **Cloud Functions:** https://console.firebase.google.com/project/flutterpay-b3e07/functions
- **Your Webhook:** https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook

---

## 💡 Pro Tips

1. **Start with small amounts** (₦50-100) for testing
2. **Check logs frequently** during initial setup
3. **StroWallet sandbox** may not always send webhooks - use live mode for real testing
4. **Keep webhook URL handy** - you may need to reconfigure if you change projects

---

## ✨ That's It!

Your virtual account system is fully configured and ready to receive payments!

**Any questions?** Check the detailed guide in `STROWALLET_WEBHOOK_SETUP_GUIDE.md`
