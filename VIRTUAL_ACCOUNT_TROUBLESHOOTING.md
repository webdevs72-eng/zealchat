# Virtual Account Creation - Troubleshooting Guide

## 🚨 Current Issue

**Error:** `500 Internal Server Error` when creating virtual account

**Root Cause:** StroWallet API returned `400 Bad Request`

---

## 🔍 Diagnostic Steps

### Step 1: Check StroWallet API Keys

1. **Login to StroWallet Dashboard:**
   - Go to: https://strowallet.com/login

2. **Navigate to API Settings:**
   - Find: Settings → API Keys

3. **Verify Keys Match Firebase:**
   - Check if `public_key` and `secret_key` match what's in:
   - Firebase Console → Firestore → `admin_settings/default`

4. **Check Mode:**
   - Are you using **Sandbox** or **Live** keys?
   - Current code uses: `mode: 'sandbox'`

---

### Step 2: Verify IP Whitelist

1. **Go to StroWallet Dashboard → IP Whitelist**

2. **Confirm Entry Exists:**
   ```
   IP: 0.0.0.0
   Domain: cloudfunctions.net
   Status: Active
   ```

3. **If missing, add it again**

---

### Step 3: Test StroWallet API Directly

Run this test to see what StroWallet returns:

```powershell
# Create test script
$body = @{
    email = "test@example.com"
    account_name = "Test User"
    phone = "+2348012345678"
    webhook_url = "https://us-central1-flutterpay-b3e07.cloudfunctions.net/stroWalletWebhook"
    mode = "sandbox"
    public_key = "YOUR_PUBLIC_KEY_HERE"
} | ConvertTo-Json

$headers = @{
    "Content-Type" = "application/json"
    "Authorization" = "Bearer YOUR_SECRET_KEY_HERE"
}

Invoke-RestMethod -Uri "https://strowallet.com/api/virtual-bank/new-customer" -Method Post -Body $body -Headers $headers -ContentType "application/json"
```

**Expected Response:**
```json
{
  "status": true,
  "message": "Virtual account created",
  "data": {
    "account_number": "7012345678",
    "account_name": "Test User",
    "bank_name": "Nombank MFB",
    "bank_code": "999999"
  }
}
```

---

### Step 4: Check Firestore Admin Settings

1. **Open Firebase Console:**
   - Go to: https://console.firebase.google.com/project/flutterpay-b3e07/firestore

2. **Navigate to:**
   - Collection: `admin_settings`
   - Document: `default`

3. **Verify Fields Exist:**
   - ✅ `strowallet_public_key`: Should start with `pub_`
   - ✅ `strowallet_secret_key`: Should start with `sec_`
   - ✅ Both should NOT be empty

---

## 🔧 Common Issues & Solutions

### Issue 1: Wrong API Keys
**Symptom:** 401 Unauthorized or 400 Bad Request

**Solution:**
1. Copy fresh keys from StroWallet dashboard
2. Update in Firebase:
   ```
   Firestore → admin_settings → default
   - strowallet_public_key: pub_...
   - strowallet_secret_key: sec_...
   ```

---

### Issue 2: Sandbox vs Live Mode Mismatch
**Symptom:** 400 Bad Request

**Solution:**
- If using **Sandbox keys**, ensure code has: `mode: 'sandbox'`
- If using **Live keys**, change to: `mode: 'live'`

**File to update:** `functions/src/billPayment/createVirtualAccount.ts`
```typescript
mode: 'sandbox', // ← Change this to 'live' for production
```

---

### Issue 3: IP Not Whitelisted
**Symptom:** Request rejected or timeout

**Solution:**
Add Google Cloud IP ranges in StroWallet:
```
35.192.0.0/14
35.196.0.0/14
35.200.0.0/13
35.208.0.0/12
```

Or use wildcard for testing:
```
0.0.0.0/0
```

---

### Issue 4: Missing Required Fields
**Symptom:** 400 Bad Request with "Missing required field"

**Solution:**
Ensure all fields are sent:
- ✅ email
- ✅ account_name
- ✅ phone (format: +234...)
- ✅ webhook_url
- ✅ mode

---

## 📊 View Detailed Logs

### Check Cloud Function Logs:
```powershell
firebase functions:log --only createVirtualAccount
```

### Look for:
- `🌐 Calling StroWallet API...` - API call initiated
- `✅ StroWallet response:` - Success response
- `❌ Error creating virtual account:` - Error details

---

## 🧪 Test Sequence

1. **Verify API Keys in Firestore**
   - [ ] Keys exist
   - [ ] Keys start with `pub_` and `sec_`
   - [ ] Keys are not empty

2. **Verify IP Whitelist in StroWallet**
   - [ ] Entry exists
   - [ ] Status is "Active"
   - [ ] Domain includes `cloudfunctions.net`

3. **Test API Call Directly**
   - [ ] Use PowerShell/Postman to test endpoint
   - [ ] Verify you get 200 response

4. **Test via App**
   - [ ] Create virtual account in app
   - [ ] Check logs for detailed error

5. **Check Strowallet API Logs**
   - [ ] Check if API calls are being made to strowallet

---

## 📞 Contact StroWallet Support

If issue persists:

1. **Email:** support@strowallet.com
2. **Provide:**
   - Your account email
   - Timestamp of failed request
   - Error message received
   - Sandbox or Live mode

---

## ✅ Quick Fix Checklist

- [ ] API keys correct in Firestore
- [ ] IP whitelisted in StroWallet (`0.0.0.0/0` or `cloudfunctions.net`)
- [ ] Using correct mode (sandbox/live)
- [ ] Phone number format correct (+234...)
- [ ] Email format valid
- [ ] Webhook URL correct
- [ ] Cloud Function deployed successfully

---

## 🎯 Next Steps

1. **Check API Keys First** - Most common issue
2. **Verify IP Whitelist** - Second most common
3. **Test API Directly** - Confirm StroWallet is working
4. **Check Logs** - See exact error from StroWallet
5. **Contact Support** - If all else fails

---

**Current Status:**
- ✅ Cloud Function deployed
- ✅ Flutter app calling function correctly
- ❌ StroWallet API returning 400 error
- ⚠️ Need to verify API keys and whitelist

**Most Likely Causes:**
1. API keys incorrect or expired
2. IP not properly whitelisted
3. Using live keys in sandbox mode (or vice versa)
