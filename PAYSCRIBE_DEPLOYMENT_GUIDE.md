# 🚀 PAYSCRIBE DEPLOYMENT GUIDE

## Overview

This guide covers deploying the Payscribe migration for ZealChat, including backend Cloud Functions, database configuration, and Flutter app updates.

---

## ✅ PRE-DEPLOYMENT CHECKLIST

### 1. Payscribe Account Setup
- [ ] Sign up for Payscribe account at https://payscribe.ng
- [ ] Complete business verification
- [ ] Obtain API credentials:
  - [ ] Public Key (`pk_live_...` or `pk_test_...`)
  - [ ] Secret Key (`sk_live_...` or `sk_test_...`)
- [ ] Test sandbox environment first
- [ ] Configure webhook URLs in Payscribe dashboard

### 2. Firebase Project
- [ ] Firebase project ready
- [ ] Firestore database enabled
- [ ] Firebase Storage enabled (for KYC photos)
- [ ] Cloud Functions enabled
- [ ] Firebase Admin SDK configured

### 3. Development Environment
- [ ] Node.js 18+ installed
- [ ] Firebase CLI installed (`npm install -g firebase-tools`)
- [ ] Logged into Firebase (`firebase login`)
- [ ] Flutter SDK installed
- [ ] Android Studio / Xcode configured

---

## 📦 PHASE 1: DEPLOY BACKEND (Cloud Functions)

### Step 1: Install Dependencies

```bash
cd functions
npm install
```

### Step 2: Build TypeScript

```bash
npm run build
```

### Step 3: Test Locally (Optional)

```bash
firebase emulators:start --only functions,firestore
```

### Step 4: Deploy to Firebase

```bash
# Deploy all functions
firebase deploy --only functions

# Or deploy specific functions
firebase deploy --only functions:generatePayscribePaymentLink,functions:payscribeVirtualAccountWebhook,functions:createPayscribeCustomer,functions:upgradePayscribeToTier1,functions:getVirtualAccountDetails,functions:payscribePaymentLinkWebhook
```

### Step 5: Verify Deployment

After deployment, you should see:

```
✔  functions[generatePayscribePaymentLink]: Successful create operation.
✔  functions[payscribeVirtualAccountWebhook]: Successful create operation.
✔  functions[payscribePaymentLinkWebhook]: Successful create operation.
✔  functions[createPayscribeCustomer]: Successful create operation.
✔  functions[upgradePayscribeToTier1]: Successful create operation.
✔  functions[getVirtualAccountDetails]: Successful create operation.
```

### Step 6: Get Webhook URLs

```bash
firebase functions:list
```

Note the URLs for these webhooks:
- `payscribeVirtualAccountWebhook`
- `payscribePaymentLinkWebhook`

Example:
```
https://us-central1-YOUR-PROJECT.cloudfunctions.net/payscribeVirtualAccountWebhook
https://us-central1-YOUR-PROJECT.cloudfunctions.net/payscribePaymentLinkWebhook
```

---

## 🗄️ PHASE 2: CONFIGURE FIRESTORE

### Step 1: Configure Admin Settings

1. Open Firebase Console: https://console.firebase.google.com
2. Select your project
3. Navigate to **Firestore Database**
4. Find collection: `admin_settings`
5. Select document: `default`
6. Click **Edit** and add these fields:

```json
{
  "payscribe_public_key": "pk_test_YOUR_PUBLIC_KEY_HERE",
  "payscribe_secret_key": "sk_test_YOUR_SECRET_KEY_HERE",
  "payscribe_base_url": "https://sandbox.payscribe.ng/api/v1",
  "use_payscribe": false
}
```

**IMPORTANT:** Start with `use_payscribe: false` to keep using StroWallet while testing.

### Step 2: Test Configuration

Create a test script (`test-config.js`):

```javascript
const admin = require('firebase-admin');
const serviceAccount = require('./serviceAccountKey.json');

admin.initializeApp({
  credential: admin.credential.cert(serviceAccount)
});

const db = admin.firestore();

async function testConfig() {
  const doc = await db.collection('admin_settings').doc('default').get();
  const data = doc.data();
  
  console.log('Payscribe Config:');
  console.log('  Public Key:', data.payscribe_public_key ? '✅ Set' : '❌ Missing');
  console.log('  Secret Key:', data.payscribe_secret_key ? '✅ Set' : '❌ Missing');
  console.log('  Base URL:', data.payscribe_base_url || '❌ Missing');
  console.log('  Feature Flag:', data.use_payscribe ? '✅ ON' : '⚠️ OFF');
}

testConfig();
```

Run:
```bash
node test-config.js
```

---

## 🌐 PHASE 3: CONFIGURE PAYSCRIBE WEBHOOKS

### Step 1: Login to Payscribe Dashboard

Go to: https://dashboard.payscribe.ng/settings/webhooks

### Step 2: Add Virtual Account Webhook

- **Name:** ZealChat Virtual Account Webhook
- **URL:** `https://us-central1-YOUR-PROJECT.cloudfunctions.net/payscribeVirtualAccountWebhook`
- **Events:** Select "Virtual Account Payment Received"
- **Save**

### Step 3: Add Payment Link Webhook

- **Name:** ZealChat Payment Link Webhook
- **URL:** `https://us-central1-YOUR-PROJECT.cloudfunctions.net/payscribePaymentLinkWebhook`
- **Events:** Select "Payment Success", "Payment Failed"
- **Save**

### Step 4: Test Webhooks

Use Payscribe's webhook testing tool or curl:

```bash
curl -X POST \
  https://us-central1-YOUR-PROJECT.cloudfunctions.net/payscribeVirtualAccountWebhook \
  -H 'Content-Type: application/json' \
  -d '{
    "session_id": "test_session_123",
    "sender_account": "1234567890",
    "sender_name": "Test User",
    "bank_name": "Test Bank",
    "bank_code": "999",
    "amount": 1000,
    "currency": "NGN",
    "account_number": "9999999999",
    "trans_id": "test_trans_123",
    "transaction_hash": "test_hash",
    "description": "Test deposit",
    "date": "2024-12-01 10:00:00"
  }'
```

---

## 📱 PHASE 4: UPDATE FLUTTER APP

### Step 1: Update Dependencies

```yaml
# pubspec.yaml
dependencies:
  cloud_functions: ^4.6.0
  firebase_storage: ^11.6.0
  image_picker: ^1.0.7
  intl: ^0.19.0
```

Run:
```bash
flutter pub get
```

### Step 2: Create Onboarding Provider

Create `lib/features/onboarding/providers/onboarding_provider.dart`:

```dart
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final onboardingProvider = StateNotifierProvider<OnboardingNotifier, OnboardingState>((ref) {
  return OnboardingNotifier();
});

class OnboardingState {
  final bool isLoading;
  final String? error;
  final String? customerId;
  final String tier;

  OnboardingState({
    this.isLoading = false,
    this.error,
    this.customerId,
    this.tier = 'tier0',
  });

  OnboardingState copyWith({
    bool? isLoading,
    String? error,
    String? customerId,
    String? tier,
  }) {
    return OnboardingState(
      isLoading: isLoading ?? this.isLoading,
      error: error,
      customerId: customerId ?? this.customerId,
      tier: tier ?? this.tier,
    );
  }
}

class OnboardingNotifier extends StateNotifier<OnboardingState> {
  OnboardingNotifier() : super(OnboardingState());

  Future<bool> createCustomer({
    required String firstName,
    required String lastName,
    required String email,
    required String phone,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('createPayscribeCustomer')
          .call({
        'first_name': firstName,
        'last_name': lastName,
        'email': email,
        'phone': phone,
      });

      if (result.data['success']) {
        state = state.copyWith(
          isLoading: false,
          customerId: result.data['customer_id'],
          tier: result.data['tier'],
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result.data['error'] ?? 'Failed to create customer',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return false;
    }
  }

  Future<Map<String, dynamic>?> upgradeToTier1({
    required String dob,
    required Map<String, String> address,
    required String identificationType,
    required String identificationNumber,
    String? photoUrl,
  }) async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('upgradePayscribeToTier1')
          .call({
        'dob': dob,
        'address': address,
        'identification_type': identificationType,
        'identification_number': identificationNumber,
        if (photoUrl != null) 'photo_url': photoUrl,
      });

      if (result.data['success']) {
        state = state.copyWith(
          isLoading: false,
          tier: result.data['tier'],
        );
        return result.data['virtual_account'];
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result.data['error'] ?? 'Failed to upgrade',
        );
        return null;
      }
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString(),
      );
      return null;
    }
  }
}
```

### Step 3: Update fund_wallet_dialog.dart

Add virtual account option:

```dart
// Show virtual account details if tier-1
final virtualAccountResult = await FirebaseFunctions.instance
    .httpsCallable('getVirtualAccountDetails')
    .call();

if (virtualAccountResult.data['has_virtual_account']) {
  // Show virtual account details
  final account = virtualAccountResult.data['virtual_account'];
  // Display: account['account_number'], account['bank']
}
```

### Step 4: Build and Deploy

```bash
# Android
flutter build apk --release

# iOS
flutter build ios --release

# Web
flutter build web --release
```

---

## 🧪 PHASE 5: TESTING

### Test 1: Customer Creation

```dart
// Call from Flutter
final result = await FirebaseFunctions.instance
    .httpsCallable('createPayscribeCustomer')
    .call({
  'first_name': 'Test',
  'last_name': 'User',
  'email': 'test@example.com',
  'phone': '2348012345678',
});

print(result.data);
// Expected: { success: true, customer_id: 'xxx', tier: 'tier0' }
```

### Test 2: Payment Link Generation

```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('generatePayscribePaymentLink')
    .call({
  'amount': 5000,
  'email': 'test@example.com',
});

print(result.data);
// Expected: { success: true, paymentUrl: 'https://...', reference: 'xxx' }
```

### Test 3: Tier-1 Upgrade

```dart
final result = await FirebaseFunctions.instance
    .httpsCallable('upgradePayscribeToTier1')
    .call({
  'dob': '1990-01-01',
  'address': {
    'street': '123 Test St',
    'city': 'Lagos',
    'state': 'Lagos',
    'country': 'NG',
    'postal_code': '100001',
  },
  'identification_type': 'BVN',
  'identification_number': '12345678901',
  'photo_url': 'https://...',
});

print(result.data);
// Expected: { success: true, tier: 'tier1', virtual_account: {...} }
```

---

## 🚦 PHASE 6: GRADUAL ROLLOUT

### Week 1: Testing (use_payscribe: false)
```
✅ All users use StroWallet
✅ Payscribe functions deployed but inactive
✅ Test with sandbox credentials manually
```

### Week 2: 1% Rollout
```json
{
  "use_payscribe": true,
  "payscribe_rollout_percentage": 1
}
```

Monitor:
- Success rate
- Error logs
- Webhook delivery
- User feedback

### Week 3: 10% Rollout
```json
{
  "use_payscribe": true,
  "payscribe_rollout_percentage": 10
}
```

### Week 4: 50% Rollout
```json
{
  "use_payscribe": true,
  "payscribe_rollout_percentage": 50
}
```

### Week 5: 100% Rollout
```json
{
  "use_payscribe": true,
  "payscribe_rollout_percentage": 100
}
```

---

## 🔧 TROUBLESHOOTING

### Issue: "Payscribe API keys not configured"

**Solution:**
1. Check `admin_settings/default` in Firestore
2. Verify `payscribe_secret_key` and `payscribe_public_key` are set
3. Restart Cloud Functions

### Issue: "Webhook signature verification failed"

**Solution:**
1. Check secret key in Firestore matches Payscribe dashboard
2. Verify webhook payload format
3. Check logs: `firebase functions:log`

### Issue: "Virtual account not found after tier-1 upgrade"

**Solution:**
1. Check Payscribe dashboard for customer status
2. Verify KYC data (BVN, DOB, address)
3. Payscribe may take time to provision account

### Issue: "Payment not credited"

**Solution:**
1. Check webhook logs
2. Verify transaction in Firestore (`wallet_transactions`)
3. Check for duplicate trans_id

---

## 📊 MONITORING

### Cloud Functions Logs

```bash
# View all logs
firebase functions:log

# View specific function
firebase functions:log --only generatePayscribePaymentLink

# View errors only
firebase functions:log --only payscribeVirtualAccountWebhook | grep ERROR
```

### Firestore Monitoring

Monitor these collections:
- `checkout_transactions` - Payment link transactions
- `wallet_transactions` - All wallet transactions
- `bill_payment_transactions` - Bill payments
- `users` - Customer tier status

### Success Metrics

Track:
- Payment link success rate
- Virtual account deposit success rate
- Webhook delivery rate
- Average transaction time
- Error rate

---

## 🎯 POST-DEPLOYMENT CHECKLIST

- [ ] All Cloud Functions deployed successfully
- [ ] Firestore configured with Payscribe credentials
- [ ] Webhooks registered in Payscribe dashboard
- [ ] Flutter app updated and deployed
- [ ] Sandbox testing completed
- [ ] Production credentials configured
- [ ] Monitoring and logging set up
- [ ] Rollout percentage set (start with 0% or 1%)
- [ ] User notification prepared
- [ ] Rollback plan documented

---

## 🔄 ROLLBACK PROCEDURE

If issues arise:

1. **Disable Payscribe:**
   ```json
   {
     "use_payscribe": false
   }
   ```

2. **All users revert to StroWallet** (no code changes needed)

3. **Investigate issues**

4. **Fix and re-deploy**

5. **Re-enable gradually**

---

**Last Updated:** December 2024
**Version:** 1.0
