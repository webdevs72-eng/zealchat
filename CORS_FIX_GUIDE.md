# CORS Error Fix & StroWallet Integration Guide

## 🚨 Problem Identified

Your web app encountered **two issues**:

### 1. **CORS Error** (Cross-Origin Resource Sharing)
```
Access to fetch at 'https://strowallet.com/api/virtual-bank/new-customer' 
from origin 'http://localhost:8080' has been blocked by CORS policy
```

**Cause:** Web browsers block direct API calls to external services for security reasons.

### 2. **IP Whitelisting**
StroWallet requires whitelisting trusted domains/IPs. Your localhost is not whitelisted.

---

## ✅ Solution Implemented

### **Use Cloud Functions as Proxy**

Instead of calling StroWallet API directly from Flutter web:
```
Flutter Web → ❌ StroWallet API (CORS blocked)
```

We now use Cloud Functions as a secure backend proxy:
```
Flutter Web → ✅ Cloud Function → StroWallet API
```

---

## 📝 What Was Changed

### 1. **Created Cloud Function** (`functions/src/billPayment/createVirtualAccount.ts`)
- Handles virtual account creation
- Calls StroWallet API from backend (no CORS issues)
- Saves account to Firestore
- Initializes wallet balance
- Returns account details to Flutter app

### 2. **Updated Flutter Service** (`lib/features/wallet/services/strowallet_account_service.dart`)
- Changed from direct HTTP call to Cloud Function call
- Uses `FirebaseFunctions.httpsCallable()`
- No more CORS errors on web

---

## 🚀 Deployment Steps

### Step 1: Deploy Cloud Functions

```powershell
# Navigate to functions directory
cd functions

# Install dependencies (if needed)
npm install

# Deploy all functions (or just the new one)
firebase deploy --only functions:createVirtualAccount

# Or deploy all functions
firebase deploy --only functions
```

### Step 2: Whitelist Cloud Functions IP in StroWallet

Your Cloud Functions run from Google's servers, so you need to whitelist Google Cloud's IP range:

1. **Login to StroWallet Dashboard**
   - Go to: https://strowallet.com/login

2. **Navigate to IP Whitelisting**
   - Settings → API Settings → Whitelisted IP Addresses

3. **Add Google Cloud IP Ranges**
   
   **Option A: Whitelist All (Recommended for Development)**
   ```
   0.0.0.0/0
   ```
   ⚠️ This allows all IPs (less secure but works for testing)

   **Option B: Whitelist Google Cloud IPs (Production)**
   Get Cloud Functions IP addresses:
   ```powershell
   gcloud functions describe createVirtualAccount --region=us-central1
   ```
   
   Or use Google Cloud's IP ranges:
   ```
   35.192.0.0/14
   35.196.0.0/14
   35.200.0.0/13
   35.208.0.0/12
   ```

4. **Save Configuration**

---

## 🧪 Testing After Deployment

### Test 1: On Web (localhost)
```powershell
flutter run -d chrome
```

1. Open wallet
2. Click "Create Virtual Account"
3. Fill in details
4. Submit
5. ✅ Should work without CORS errors

### Test 2: Check Cloud Function Logs
```powershell
firebase functions:log --only createVirtualAccount
```

Expected output:
```
📱 Creating virtual account for user: abc123
🌐 Calling StroWallet API...
✅ StroWallet response: {...}
💾 Virtual account saved to Firestore
💰 Wallet balance initialized
```

### Test 3: Verify Firestore
Check Firestore Console:
- Collection: `virtual_accounts/{userId}` - Should have new document
- Collection: `wallet_balances/{userId}` - Should have balance: 0

---

## 🔧 How It Works Now

### Before (CORS Error):
```
┌─────────────┐         ┌──────────────┐
│ Flutter Web │ ──X──→  │  StroWallet  │
│ localhost   │         │     API      │
└─────────────┘         └──────────────┘
     ❌ CORS blocked
```

### After (Working):
```
┌─────────────┐         ┌──────────────┐         ┌──────────────┐
│ Flutter Web │ ─────→  │Cloud Function│ ─────→  │  StroWallet  │
│ localhost   │         │   (Proxy)    │         │     API      │
└─────────────┘         └──────────────┘         └──────────────┘
      ✅                        ✅                        ✅
```

**Flow:**
1. User fills form in Flutter web app
2. App calls Firebase Cloud Function: `createVirtualAccount`
3. Cloud Function authenticates user
4. Cloud Function calls StroWallet API (backend-to-backend, no CORS)
5. StroWallet creates virtual account
6. Cloud Function saves to Firestore
7. Cloud Function returns account details to Flutter app
8. User sees their account number

---

## 🔐 Security Benefits

Using Cloud Functions provides:
- ✅ **No CORS issues** - Backend calls don't have CORS restrictions
- ✅ **API key security** - Keys stay on backend, never exposed to web
- ✅ **Authentication** - Only authenticated users can create accounts
- ✅ **Input validation** - Server-side validation before calling StroWallet
- ✅ **Error handling** - Better error messages and logging
- ✅ **Rate limiting** - Can add throttling if needed

---

## 📋 Deployment Checklist

- [ ] Deploy Cloud Function (`firebase deploy --only functions:createVirtualAccount`)
- [ ] Verify function deployed successfully (check Firebase Console)
- [ ] Whitelist Cloud Functions IP in StroWallet dashboard
- [ ] Test virtual account creation on web (localhost)
- [ ] Check Cloud Function logs for errors
- [ ] Verify Firestore documents created
- [ ] Test on mobile app (should still work)
- [ ] Switch to production mode when ready (`mode: 'live'` in Cloud Function)

---

## 🚨 Troubleshooting

### Issue 1: Cloud Function Times Out
**Solution:** Check Cloud Function logs:
```powershell
firebase functions:log --only createVirtualAccount --limit 100
```

### Issue 2: "Unauthenticated" Error
**Cause:** User not logged in
**Solution:** Ensure user is authenticated before calling function

### Issue 3: Still Getting CORS Error
**Cause:** Old code cached or function not deployed
**Solution:**
```powershell
# Hard refresh browser
Ctrl + Shift + R (Windows/Linux)
Cmd + Shift + R (Mac)

# Redeploy function
firebase deploy --only functions:createVirtualAccount --force
```

### Issue 4: StroWallet API Error
**Check:**
1. API keys configured in admin_settings
2. StroWallet IP whitelisted
3. Correct StroWallet account credentials
4. Not exceeding API rate limits

---

## 📊 Monitoring

### View Function Logs:
```powershell
# Real-time logs
firebase functions:log --only createVirtualAccount

# Last 50 invocations
firebase functions:log --only createVirtualAccount --limit 50
```

### Firebase Console:
1. Go to Firebase Console → Functions
2. Click `createVirtualAccount`
3. View Logs, Metrics, and Usage

---

## 💡 Additional Notes

### For Production:
1. Change `mode: 'sandbox'` to `mode: 'live'` in Cloud Function
2. Use production StroWallet API keys
3. Whitelist specific Google Cloud IP ranges (not 0.0.0.0/0)
4. Enable Cloud Function monitoring/alerts

### For Mobile Apps:
- Mobile apps (Android/iOS) don't have CORS issues
- They will also use the Cloud Function (unified flow)
- Better security since API keys never exposed

---

## ✨ Summary

**Problem:** Web CORS error when calling StroWallet API directly

**Solution:** Cloud Function proxy

**Benefits:**
- ✅ No CORS errors on web
- ✅ Better security (API keys on backend)
- ✅ Works on all platforms (web, iOS, Android)
- ✅ Centralized error handling
- ✅ Easier to maintain

**Next Steps:**
1. Deploy Cloud Function
2. Whitelist IP in StroWallet
3. Test virtual account creation
4. Celebrate! 🎉
