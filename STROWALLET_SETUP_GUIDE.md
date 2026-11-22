# StroWallet Bill Payment System - Phase 1 Setup Guide

## 📋 Table of Contents
1. [Prerequisites](#prerequisites)
2. [Quick Start](#quick-start)
3. [Step-by-Step Setup](#step-by-step-setup)
4. [Testing & Verification](#testing--verification)
5. [Troubleshooting](#troubleshooting)
6. [Next Steps](#next-steps)

---

## Prerequisites

### Required Accounts & Tools

✅ **Firebase Project**
- Active Firebase project with Blaze plan (required for Cloud Functions)
- Firebase CLI installed: `npm install -g firebase-tools`
- Logged in: `firebase login`

✅ **StroWallet Account**
- Sign up at: https://strowallet.com/
- Sandbox account for testing
- Production account for live deployment

✅ **Development Environment**
- Node.js v16+ and npm
- Firebase Admin SDK
- PowerShell (for deployment scripts)

✅ **Required Credentials**
- StroWallet Public Key (from StroWallet dashboard)
- Firebase service account credentials (optional for Node.js import)

---

## Quick Start

For experienced developers, here's the condensed version:

```powershell
# 1. Initialize admin settings
.\INITIALIZE_STROWALLET_SETTINGS.ps1

# 2. Import to Firestore
npm install firebase-admin
node scripts\import_strowallet_settings.js

# 3. Deploy Phase 1
.\DEPLOY_STROWALLET_PHASE1.ps1

# 4. Configure webhook in StroWallet dashboard
# URL: https://REGION-PROJECT_ID.cloudfunctions.net/stroWalletWebhook

# 5. Test virtual account creation from Flutter app
```

---

## Step-by-Step Setup

### Step 1: Get StroWallet Credentials

#### 1.1 Create StroWallet Account

**For Sandbox (Testing):**
1. Go to https://strowallet.com/
2. Sign up for a sandbox account
3. Verify your email
4. Log into the dashboard

**For Production:**
1. Complete KYC verification
2. Submit business documents
3. Wait for approval
4. Access production dashboard

#### 1.2 Locate Your API Credentials

1. Log into StroWallet dashboard
2. Navigate to: **Developer** or **API Settings**
3. Find your **Public Key**
   - Format: `mptp_XXXXXXXXXXXXXXXXXXXXXXXX_XXXXXX`
4. (Optional) Generate a **Webhook Secret** for signature verification

**⚠️ Important:**
- Keep your public key secure
- Never commit credentials to version control
- Use sandbox keys for testing, production keys for live

---

### Step 2: Initialize Admin Settings

#### 2.1 Run Initialization Script

Open PowerShell in your project root:

```powershell
.\INITIALIZE_STROWALLET_SETTINGS.ps1
```

#### 2.2 Enter Configuration

The script will prompt you for:

**StroWallet Credentials:**
- Public Key: `mptp_...` (required)
- Environment: `sandbox` or `production` (default: sandbox)
- Webhook Secret: (optional, press Enter to skip)
- Default Bank: `nomba`, `paga`, `sterling`, or `fidelity` (default: nomba)

**Bill Payment Settings:**
- Enable System: `yes` or `no` (default: yes)
- Maintenance Mode: `yes` or `no` (default: no)

**Transaction Limits:**
- Min Balance: Default `100` (₦100)
- Max Transaction: Default `100000` (₦100,000)

**Profit Configuration:**
- Profit Percentage: Default `5` (5%)
- Fixed Profit Amount: Default `10` (₦10)
- Profit Mode: `percentage`, `fixed`, or `hybrid` (default: percentage)

**Rate Limits:**
- Per Minute: Default `5` transactions
- Per Hour: Default `50` transactions
- Max Concurrent: Default `3` transactions

#### 2.3 Review Generated Files

The script creates:
- `strowallet_admin_settings.json` - Firestore import data
- `scripts/import_strowallet_settings.js` - Node.js import script

**⚠️ Security Note:**
```powershell
# Add to .gitignore if not already present
echo "strowallet_admin_settings.json" >> .gitignore
```

---

### Step 3: Import Settings to Firestore

You have three options to import settings:

#### Option A: Node.js Script (Recommended)

**Install Dependencies:**
```powershell
npm install firebase-admin
```

**Set Service Account:**
```powershell
# Download service account key from Firebase Console
# Project Settings > Service Accounts > Generate New Private Key

# Set environment variable
$env:GOOGLE_APPLICATION_CREDENTIALS="path\to\service-account-key.json"
```

**Run Import:**
```powershell
node scripts\import_strowallet_settings.js
```

**Expected Output:**
```
Reading settings from strowallet_admin_settings.json...
Importing strowallet_config...
✅ strowallet_config imported
Importing bill_payment_settings...
✅ bill_payment_settings imported
🎉 Admin settings initialized successfully!
```

#### Option B: Firebase Console (Manual)

1. Go to: https://console.firebase.google.com/
2. Select your project
3. Navigate to: **Firestore Database**
4. Create collection: `admin_settings`
5. Create two documents:
   - Document ID: `strowallet_config`
   - Document ID: `bill_payment_settings`
6. Copy field values from `strowallet_admin_settings.json`
7. Convert timestamps:
   - `last_updated`: Use Firestore Timestamp type
   - Value: Current server timestamp

#### Option C: Firebase CLI

```powershell
firebase firestore:import strowallet_admin_settings.json
```

---

### Step 4: Deploy Cloud Functions & Rules

#### 4.1 Build TypeScript

```powershell
cd functions
npm run build
cd ..
```

**Verify compilation:**
```powershell
# Should complete without errors
```

#### 4.2 Run Deployment Script

```powershell
.\DEPLOY_STROWALLET_PHASE1.ps1
```

**What gets deployed:**
- ✅ Firestore security rules
- ✅ Realtime Database security rules
- ✅ Cloud Functions:
  - `createVirtualAccount` (Callable)
  - `stroWalletWebhook` (HTTP)
  - `getWalletBalance` (Callable)

**Deployment Process:**
1. Pre-deployment checks (Firebase CLI, login, compilation)
2. Confirmation prompt
3. Deploy Firestore rules (~10 seconds)
4. Deploy RTDB rules (~10 seconds)
5. Deploy Cloud Functions (~2-5 minutes)
6. Display webhook URL

**Example Output:**
```
✅ Firestore rules deployed successfully!
✅ Realtime Database rules deployed successfully!
✅ Cloud Functions deployed successfully!

✅ Webhook URL:
   https://us-central1-your-project.cloudfunctions.net/stroWalletWebhook
```

#### 4.3 Save Webhook URL

Copy the webhook URL displayed after deployment. You'll need it for Step 5.

---

### Step 5: Configure StroWallet Webhook

#### 5.1 Access StroWallet Dashboard

1. Log into https://strowallet.com/
2. Navigate to: **Developer** > **Webhooks** or **Settings** > **Webhooks**

#### 5.2 Add Webhook URL

1. Click **Add Webhook** or **Configure**
2. Paste your webhook URL:
   ```
   https://REGION-PROJECT_ID.cloudfunctions.net/stroWalletWebhook
   ```
3. Select events (if available):
   - ✅ Transaction Completed
   - ✅ Deposit Received
4. (Optional) Enter webhook secret if you configured one
5. Click **Save**

#### 5.3 Test Webhook

StroWallet may provide a "Test Webhook" button:
1. Click **Test Webhook**
2. Review test payload
3. Check Cloud Function logs:
   ```powershell
   firebase functions:log --only stroWalletWebhook --limit 10
   ```

---

## Testing & Verification

### Test 1: Virtual Account Creation

#### From Flutter App:

```dart
import 'package:cloud_functions/cloud_functions.dart';

Future<void> createVirtualAccount() async {
  try {
    final functions = FirebaseFunctions.instance;
    final result = await functions
        .httpsCallable('createVirtualAccount')
        .call({
      'email': 'user@example.com',
      'account_name': 'John Doe',
      'phone': '08012345678',
      'bank': 'nomba', // optional
    });

    if (result.data['success']) {
      print('Account Number: ${result.data['account_number']}');
      print('Account Name: ${result.data['account_name']}');
      print('Bank: ${result.data['bank_name']}');
    } else {
      print('Error: ${result.data['error']}');
    }
  } catch (e) {
    print('Exception: $e');
  }
}
```

#### Verify in Firestore:

1. Go to Firestore Console
2. Open collection: `virtual_accounts`
3. Verify new document created with:
   - `user_id`
   - `account_number`
   - `account_name`
   - `bank_name`
   - `status: "active"`

#### Check Logs:

```powershell
firebase functions:log --only createVirtualAccount --limit 5
```

**Expected log entries:**
```
Creating virtual account for user: USER_ID
Calling StroWallet API to create virtual account...
StroWallet virtual account created successfully
Virtual account saved to Firestore: ACCOUNT_ID
Virtual account created successfully in XXXms
```

---

### Test 2: Wallet Balance Query

#### From Flutter App:

```dart
Future<void> getWalletBalance() async {
  try {
    final functions = FirebaseFunctions.instance;
    final result = await functions
        .httpsCallable('getWalletBalance')
        .call();

    if (result.data['success']) {
      print('Balance: ₦${result.data['balance']}');
      print('Currency: ${result.data['currency']}');
    } else {
      print('Error: ${result.data['error']}');
    }
  } catch (e) {
    print('Exception: $e');
  }
}
```

#### Verify in Firestore:

1. Open collection: `wallets`
2. Find document by `user_id`
3. Check `balance` field

---

### Test 3: Deposit Flow (Sandbox)

#### 3.1 Make Test Deposit

**Using Bank Transfer (Sandbox):**
1. Get your virtual account number from Test 1
2. Use StroWallet test tools (if available) to simulate deposit
3. OR: Transfer funds from a sandbox bank account

**Typical StroWallet sandbox test:**
- Use virtual account number
- Transfer any amount (e.g., ₦1,000)
- Wait for webhook notification (~5-30 seconds)

#### 3.2 Monitor Webhook

```powershell
# Watch logs in real-time
firebase functions:log --only stroWalletWebhook
```

**Expected webhook log:**
```
Received webhook from StroWallet
Webhook payload received: { sessionId: 'XXX', amount: 1000 }
Found virtual account for user: USER_ID
Crediting wallet: userId=USER_ID, amount=₦975
Wallet credited successfully: newBalance=₦975
FCM notification sent successfully
Webhook processed successfully in XXXms
```

#### 3.3 Verify Wallet Credit

**Check Firestore:**
1. Open `wallets` collection
2. Find user's wallet document
3. Verify `balance` increased
4. Check `total_deposits` incremented

**Check wallet_transactions:**
1. Open `wallet_transactions` collection
2. Find transaction with matching `metadata.session_id`
3. Verify:
   - `type: "credit"`
   - `amount: 975` (transaction amount - fees)
   - `source: "virtual_account"`
   - `status: "completed"`

**Check RTDB:**
1. Open Realtime Database
2. Navigate to: `wallet_balance_updates/{userId}`
3. Verify `balance` updated
4. Check `deposit_notifications/{userId}/{sessionId}`

#### 3.4 Check FCM Notification

User should receive push notification:
```
💰 Wallet Funded
₦975 credited to your wallet
```

---

## Troubleshooting

### Issue: "StroWallet configuration not found"

**Cause:** Admin settings not initialized in Firestore

**Solution:**
```powershell
# Re-run initialization
.\INITIALIZE_STROWALLET_SETTINGS.ps1
node scripts\import_strowallet_settings.js

# Verify in Firestore Console
# Collection: admin_settings
# Documents: strowallet_config, bill_payment_settings
```

---

### Issue: "Virtual account not found" in webhook

**Cause:** Account number in webhook doesn't match Firestore

**Solution:**
1. Check webhook payload in logs
2. Verify `accountNumber` field
3. Query Firestore `virtual_accounts` collection:
   ```javascript
   // In Firebase Console > Firestore
   // Filter by: account_number == "6280XXXXXXX"
   ```
4. Ensure account was created successfully

---

### Issue: Webhook not receiving requests

**Possible Causes:**
1. **Wrong URL in StroWallet dashboard**
   - Verify webhook URL matches deployed function
   - Check for typos or extra characters

2. **Function not deployed**
   ```powershell
   firebase functions:list
   # Should show: stroWalletWebhook (HTTP)
   ```

3. **Function has errors**
   ```powershell
   firebase functions:log --only stroWalletWebhook --limit 20
   # Look for errors
   ```

4. **Webhook secret mismatch**
   - If using signature verification, ensure secrets match

**Test webhook manually:**
```powershell
# Use curl or Postman to send test payload
$headers = @{
    "Content-Type" = "application/json"
}

$body = @{
    sessionId = "TEST_123"
    accountNumber = "6280123456"
    transactionAmount = 1000
    settledAmount = 975
    feeAmount = 25
    # ... (see webhookVerification.ts for full structure)
} | ConvertTo-Json

Invoke-WebRequest `
    -Uri "YOUR_WEBHOOK_URL" `
    -Method POST `
    -Headers $headers `
    -Body $body
```

---

### Issue: "Insufficient balance" error

**Cause:** User wallet balance < transaction amount

**Solution:**
1. Check wallet balance:
   ```dart
   final result = await functions.httpsCallable('getWalletBalance').call();
   ```
2. User needs to deposit funds first
3. Verify minimum balance requirement in settings

---

### Issue: TypeScript compilation errors

**Solution:**
```powershell
cd functions

# Clear build cache
Remove-Item -Recurse -Force lib
Remove-Item -Recurse -Force node_modules

# Reinstall dependencies
npm install

# Rebuild
npm run build
```

---

### Issue: "Permission denied" errors

**Causes:**
1. **Security rules not deployed**
   ```powershell
   firebase deploy --only firestore:rules,database
   ```

2. **User not authenticated**
   - Ensure user is logged in via Firebase Auth

3. **Wrong user trying to access data**
   - Users can only read their own wallets/transactions

---

## Monitoring & Logs

### View All Function Logs

```powershell
# All functions
firebase functions:log

# Specific function
firebase functions:log --only createVirtualAccount

# Last N entries
firebase functions:log --limit 50

# Real-time logs
firebase functions:log --follow
```

### Common Log Filters

**Errors only:**
```powershell
firebase functions:log --only stroWalletWebhook | Select-String "error"
```

**Successful deposits:**
```powershell
firebase functions:log --only stroWalletWebhook | Select-String "Wallet credited"
```

### Function Performance

```powershell
# List all functions with URLs
firebase functions:list

# Delete function (if needed)
firebase functions:delete FUNCTION_NAME
```

---

## Next Steps

### ✅ Phase 1 Complete

You now have:
- ✅ Virtual account creation
- ✅ Deposit webhook processing
- ✅ Wallet management
- ✅ Real-time balance updates
- ✅ FCM notifications

### 🚀 Phase 2: Bill Payments

Next implementation phase includes:
1. **Bill Categories Sync**
   - Fetch data plans from StroWallet
   - Cache in Firestore
   - Display in Flutter app

2. **Bill Payment Processing**
   - Airtime purchase
   - Data bundle purchase
   - Cable TV subscription
   - Electricity payment

3. **Transaction Management**
   - Status tracking
   - Refund handling
   - Transaction history

4. **Profit System**
   - Calculate markup
   - Record profits
   - Generate reports

See `STROWALLET_BILL_PAYMENT_SYSTEM.md` for Phase 2 details.

---

## Support & Resources

### Documentation
- **API Reference**: `STROWALLET_BILL_PAYMENT_SYSTEM.md`
- **StroWallet API Docs**: https://strowallet.readme.io/

### Firebase Resources
- **Functions Docs**: https://firebase.google.com/docs/functions
- **Firestore Docs**: https://firebase.google.com/docs/firestore
- **RTDB Docs**: https://firebase.google.com/docs/database

### Useful Commands

```powershell
# Deploy everything
firebase deploy

# Deploy specific components
firebase deploy --only functions
firebase deploy --only firestore:rules
firebase deploy --only database

# Logs
firebase functions:log --only FUNCTION_NAME --limit 50

# Function info
firebase functions:list
firebase functions:config:get

# Firestore operations
firebase firestore:indexes
firebase firestore:delete --all-collections
```

---

## Security Checklist

Before going to production:

- [ ] Rotate API keys (if exposed)
- [ ] Enable webhook signature verification
- [ ] Configure IP whitelist (if StroWallet provides)
- [ ] Review Firestore security rules
- [ ] Review RTDB security rules
- [ ] Set up monitoring/alerting
- [ ] Test rate limiting
- [ ] Verify error handling
- [ ] Test refund mechanism
- [ ] Load test with concurrent requests
- [ ] Audit admin access logs
- [ ] Document incident response procedures

---

**🎉 Congratulations! Phase 1 is now deployed and ready for testing.**
