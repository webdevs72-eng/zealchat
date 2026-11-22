# Manual Setup Instructions - StroWallet Admin Settings

## Overview
The Cloud Functions are deployed and working, but they need configuration data in Firestore to function properly. Follow these steps to complete the setup.

---

## Step 1: Add Admin Settings to Firestore

### Open Firebase Console
1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore
2. Log in with your Google account (pomosoro@gmail.com)

### Create Collection
1. Click **"Start collection"** (if this is your first collection) OR **"+ Start collection"** button
2. Collection ID: `admin_settings`
3. Click **"Next"**

### Add Document 1: StroWallet Config

**Document ID:** `strowallet_config`

Click **"Add field"** for each field below:

| Field Name | Type | Value |
|------------|------|-------|
| `public_key` | string | `mptp_f831c912be844f2fbd460565449c5b17_2b1526` |
| `environment` | string | `sandbox` |
| `default_bank` | string | `nomba` |
| `last_updated` | timestamp | (Click clock icon → "Set to current time") |
| `updated_by` | string | `system_init` |

Click **"Save"**

### Add Document 2: Bill Payment Settings

1. In the `admin_settings` collection, click **"Add document"**
2. **Document ID:** `bill_payment_settings`

Click **"Add field"** for each field below:

| Field Name | Type | Value |
|------------|------|-------|
| `bill_payment_enabled` | boolean | `true` |
| `maintenance_mode` | boolean | `false` |
| `minimum_wallet_balance` | number | `100` |
| `maximum_transaction_amount` | number | `100000` |
| `default_profit_percentage` | number | `5` |
| `default_profit_amount` | number | `10` |
| `profit_mode` | string | `percentage` |
| `transactions_per_minute` | number | `5` |
| `transactions_per_hour` | number | `50` |
| `max_concurrent_transactions` | number | `3` |
| `last_updated` | timestamp | (Click clock icon → "Set to current time") |
| `updated_by` | string | `system_init` |

Click **"Save"**

---

## Step 2: Configure Webhook in StroWallet Dashboard

### Login to StroWallet
1. Go to: https://strowallet.com/
2. Login with your account credentials
3. Navigate to: **Developer** → **Webhooks** (or **API Settings**)

### Add Webhook URL

**Webhook URL:**
```
https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook
```

**Important Notes:**
- Event Type: Select "Deposit/Credit" or "All Events"
- Make sure webhook is **enabled**
- Save the configuration

---

## Step 3: Create Test User (Optional but Recommended)

### Via Firebase Console

1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/authentication
2. Click **"Add user"**
3. **Email:** `testuser@example.com`
4. **Password:** `TestPass123!`
5. Copy the **User UID** (you'll need this)
6. Click **"Add user"**

### Via Your Flutter App
- Simply register a new user through your app's sign-up flow
- The user will be added to Firebase Authentication automatically

---

## Step 4: Test Virtual Account Creation

### Option A: Via Flutter App (Recommended)
1. Login as the test user in your app
2. Navigate to wallet/virtual account section
3. Click "Create Virtual Account" or similar button
4. The app should call `createVirtualAccount` Cloud Function
5. You should receive a StroWallet virtual account number

### Option B: Via Firebase Console (Advanced)
1. Go to: https://console.firebase.google.com/project/flutterpay-b3e07/functions
2. Click on `createVirtualAccount` function
3. Go to **Logs** tab
4. Use Firebase CLI to test:
```powershell
firebase functions:call createVirtualAccount --data '{}'
```

---

## Step 5: Test Deposit Flow

### Make a Test Deposit

1. **Get your virtual account number** from Step 4
2. **Transfer money** to this account using:
   - Bank transfer from your bank app
   - OR use StroWallet's test deposit feature (if available in sandbox)
3. **Amount:** Start with small amount (e.g., ₦100)

### Verify Deposit Received

1. **Check Cloud Function Logs:**
```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase functions:log --only stroWalletWebhook
```

2. **Check Firestore:**
   - Go to `wallet_transactions` collection
   - You should see a new transaction document

3. **Check Realtime Database:**
   - Go to `wallet_balance_updates/{userId}`
   - Should show the updated balance

4. **Check in Your App:**
   - Wallet balance should update in real-time
   - Should receive notification about deposit

---

## Step 6: Monitor & Debug

### View Function Logs

**All functions:**
```powershell
firebase functions:log
```

**Specific function:**
```powershell
firebase functions:log --only stroWalletWebhook
firebase functions:log --only createVirtualAccount
firebase functions:log --only getWalletBalance
```

### Check Firestore Data

Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore

**Check these collections:**
- `wallets` - Wallet records
- `virtual_accounts` - Virtual account mappings
- `wallet_transactions` - Transaction history
- `admin_activity_logs` - Admin actions

### Check Realtime Database

Go to: https://console.firebase.google.com/project/flutterpay-b3e07/database

**Check these paths:**
- `wallet_balance_updates/{userId}` - Balance changes
- `deposit_notifications/{userId}` - Deposit alerts

---

## Troubleshooting

### Issue: "Admin settings not found"

**Symptom:** Functions return errors about missing config  
**Solution:** Complete Step 1 above - add both documents to Firestore

### Issue: "Virtual account not found" (404)

**Symptom:** Webhook returns 404  
**Solution:** This is normal if you haven't created a virtual account yet. Complete Step 4 first.

### Issue: "Unauthorized" errors

**Symptom:** Cannot call functions  
**Solution:** Make sure you're authenticated and the user's ID token is valid

### Issue: Webhook not receiving deposits

**Symptom:** No logs in `stroWalletWebhook` after deposit  
**Solution:**
1. Verify webhook URL is configured correctly in StroWallet dashboard
2. Check that webhook is **enabled** in StroWallet
3. Verify you're depositing to the correct virtual account number
4. Contact StroWallet support if issue persists

### Issue: TypeScript compilation errors

**Symptom:** `npm run build` fails  
**Solution:** Already fixed in `functions/tsconfig.json`. If still occurring, run:
```powershell
cd functions
npm run build
```

---

## Verification Checklist

Use this checklist to verify everything is set up correctly:

- [ ] Firestore collection `admin_settings` exists
- [ ] Document `admin_settings/strowallet_config` exists with 5 fields
- [ ] Document `admin_settings/bill_payment_settings` exists with 11 fields
- [ ] Webhook URL configured in StroWallet dashboard
- [ ] Test user created in Firebase Authentication
- [ ] Virtual account created for test user
- [ ] Test deposit made to virtual account
- [ ] Webhook received and logged in Cloud Functions
- [ ] Transaction recorded in `wallet_transactions` collection
- [ ] Balance updated in `wallets` collection
- [ ] Real-time update received in app

---

## Quick Reference

### Deployed Functions

| Function Name | URL |
|---------------|-----|
| `stroWalletWebhook` | https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook |
| `createVirtualAccount` | (Callable - use Firebase SDK) |
| `getWalletBalance` | (Callable - use Firebase SDK) |

### Firebase Console Links

| Resource | URL |
|----------|-----|
| Project Overview | https://console.firebase.google.com/project/flutterpay-b3e07 |
| Firestore Database | https://console.firebase.google.com/project/flutterpay-b3e07/firestore |
| Realtime Database | https://console.firebase.google.com/project/flutterpay-b3e07/database |
| Authentication | https://console.firebase.google.com/project/flutterpay-b3e07/authentication |
| Functions | https://console.firebase.google.com/project/flutterpay-b3e07/functions |
| Functions Logs | https://console.firebase.google.com/project/flutterpay-b3e07/functions/logs |

### StroWallet Info

| Item | Value |
|------|-------|
| API Key | `mptp_f831c912be844f2fbd460565449c5b17_2b1526` |
| Environment | `sandbox` |
| Dashboard | https://strowallet.com/ |

---

## Need Help?

**Documentation:**
- See `STROWALLET_BILL_PAYMENT_SYSTEM.md` for technical details
- See `STROWALLET_TEST_REPORT.md` for test results
- See `STROWALLET_SETUP_GUIDE.md` for development guide

**Firebase CLI Commands:**
```powershell
# View functions
firebase functions:list

# View logs
firebase functions:log

# Deploy functions
firebase deploy --only functions

# Deploy specific function
firebase deploy --only functions:stroWalletWebhook
```

---

**Last Updated:** September 23, 2026  
**Version:** 1.0  
**Status:** Ready for Setup
