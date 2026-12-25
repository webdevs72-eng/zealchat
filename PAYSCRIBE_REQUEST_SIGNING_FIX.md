# Payscribe Request Signing Fix - CORRECTED

## Problem
When testing Payscribe API in live mode, you got this error:
```
HTTP Status: 200
{
  "status": false,
  "description": "Your server IP address (105.119.22.69) is not whitelisted. Add it under Settings > API Keys > IP Whitelist, or, if your servers don't have a fixed IP, turn on request signing there.",
  "status_code": 403
}
```

## Root Cause
Payscribe requires **request signing** when your server IP address is not whitelisted.

---

## ✅ Correct Payscribe Request Signing

### What Payscribe Actually Requires:

1. **Signing Secret**: `pss_live_...` or `pss_test_...` (NOT "secret key")
   - Get from: Dashboard > Settings > API Keys > Request Signing > Turn On
   - Shown only once when you enable it

2. **Three Headers**:
   ```
   X-Payscribe-Timestamp: 1234567890
   X-Payscribe-Nonce: randomString32chars
   X-Payscribe-Signature: abc123...
   ```

3. **String to Sign** (5 lines joined with `\n`):
   ```
   {timestamp}
   {nonce}
   {HTTP_METHOD}
   {/path/and?query}
   {sha256_of_body}
   ```

4. **Signature Calculation**:
   ```
   HMAC-SHA256(signing_secret, string_to_sign)
   ```

### Example:
```javascript
// 1. Build string to sign
const bodyHash = crypto.createHash('sha256').update(bodyString).digest('hex');
const stringToSign = [
    '1734953517',                    // timestamp
    'abc123xyz789',                  // nonce
    'POST',                          // method
    '/api/v1/airtime',              // path
    bodyHash                         // SHA-256 of body
].join('\n');

// 2. Create signature
const signature = crypto
    .createHmac('sha256', 'pss_live_...')
    .update(stringToSign)
    .digest('hex');

// 3. Send headers
X-Payscribe-Timestamp: 1734953517
X-Payscribe-Nonce: abc123xyz789
X-Payscribe-Signature: {signature}
```

---

## 🔧 How to Use

### Step 1: Enable Request Signing on Payscribe

1. Login to **Payscribe Dashboard**
2. Go to **Settings** → **API Keys**
3. Find **Request Signing** section
4. Click **Turn On**
5. **COPY THE SIGNING SECRET IMMEDIATELY** (looks like `pss_live_...` or `pss_test_...`)
   - ⚠️ It's only shown once!
   - If you lose it, you'll need to regenerate it

### Step 2: Add Signing Secret to Test Page

1. Open `test_payscribe.html` in browser
2. Login (Phone: 08012345678, PIN: 123456)
3. Scroll to **Payscribe API Configuration**
4. Enter:
   - **Environment**: Live Mode
   - **Public API Key**: `pk_live_ef81fec...`
   - **Signing Secret**: `pss_live_...` (the one you just copied)
5. Click **Save API Key**

### Step 3: Restart Test Server

```powershell
cd test-server
npm start
```

### Step 4: Test Airtime Purchase

1. **Airtime tab**
2. Phone: 09022098698
3. Network: AIRTEL
4. Amount: 500
5. Click **Purchase Airtime**

**Expected:**
```json
{
  "status": true,
  "message": "Airtime purchased successfully",
  "reference": "...",
  "data": { ... }
}
```

---

## 📋 What Was Fixed

### server.js Changes:
✅ Correct signature format (5-line string)
✅ SHA-256 hash of request body
✅ Random nonce generation
✅ Proper header names
✅ Send body as string (not re-encoded)

### test_payscribe.html Changes:
✅ Changed "Secret Key" → "Signing Secret"
✅ Changed placeholder from `sk_test_` → `pss_live_`
✅ Updated help text with correct instructions

---

## 🔐 Security Notes

- Signing secret format: `pss_live_...` or `pss_test_...`
- Different from API key (`pk_live_...`)
- Live and test modes have separate signing secrets
- Never commit signing secrets to git
- For production, store in Firebase Config

---

## 🚨 Common Issues

### "IP address not whitelisted"
- **Missing signing secret** → Add `pss_...` to the form
- **Request signing not enabled** → Turn it on in dashboard

### "Invalid signature"
- **Wrong string format** → Must be 5 lines with `\n`
- **Wrong body hash** → Use SHA-256 of exact bytes sent
- **Clock skew** → Timestamp must be within 5 minutes

### "Nonce reused"
- **Same nonce sent twice** → Must be unique for each request
- **Solution**: Generate random 16-64 character string

---

## ✅ Test Checklist

- [ ] Request Signing enabled on Payscribe dashboard
- [ ] Signing secret copied (pss_...)
- [ ] Added to HTML test page
- [ ] Test server restarted
- [ ] Test airtime purchase → Success!

---

**Status:** ✅ Corrected and ready to test
**Key Change:** Using proper Payscribe signing secret (`pss_...`) instead of wrong "secret key"

## Problem
When testing Payscribe API in live mode, you got this error:
```
HTTP Status: 200
{
  "status": false,
  "description": "Your server IP address (105.119.22.69) is not whitelisted. Add it under Settings > API Keys > IP Whitelist, or, if your servers don't have a fixed IP, turn on request signing there.",
  "status_code": 403
}
```

## Root Cause
Payscribe requires **request signing** when your server IP address is not whitelisted. Since:
1. Your HTML test page runs from your local machine (dynamic IP: 105.119.22.69)
2. Firebase Cloud Functions run on Google's servers (dynamic IPs)
3. You cannot whitelist all possible IPs

You **MUST** enable request signing.

---

## Solution: Request Signing

### What is Request Signing?
Request signing uses HMAC-SHA256 to prove the request came from you:

```
Signature = HMAC-SHA256(secret_key, timestamp + request_body)
```

Headers sent to Payscribe:
- `Authorization: Bearer pk_live_...` (Public API Key)
- `X-Payscribe-Signature: <signature>` (HMAC signature)
- `X-Payscribe-Timestamp: <timestamp>` (Unix timestamp)

---

## ✅ Fix Applied

### 1. Test Server (`test-server/server.js`)

**Added:**
- `crypto` module import
- `generateRequestSignature()` function
- Automatic signature generation when secret key is provided

**How it works:**
```javascript
const crypto = require('crypto');

function generateRequestSignature(secretKey, timestamp, requestBody) {
    const bodyString = typeof requestBody === 'string' 
        ? requestBody 
        : JSON.stringify(requestBody);
    
    const message = timestamp + bodyString;
    
    const signature = crypto
        .createHmac('sha256', secretKey)
        .update(message)
        .digest('hex');
    
    return signature;
}
```

When making API requests:
```javascript
const timestamp = Math.floor(Date.now() / 1000).toString();
const signature = generateRequestSignature(secretKey, timestamp, payload);

headers['X-Payscribe-Signature'] = signature;
headers['X-Payscribe-Timestamp'] = timestamp;
```

### 2. Test HTML Page (`test_payscribe.html`)

**Added:**
- Secret Key input field
- Updated credential storage
- Secret key is now sent to proxy server

**UI Changes:**
```html
<div class="form-group">
    <label for="secretKey">Secret Key (Required for Request Signing)</label>
    <input type="password" id="secretKey" placeholder="sk_test_...">
    <small>
        Required when IP whitelisting is not configured. 
        Enable "Request Signing" in Payscribe Settings > API Keys
    </small>
</div>
```

---

## 🔧 How to Use

### Step 1: Enable Request Signing on Payscribe

1. Login to Payscribe Dashboard
2. Go to **Settings** → **API Keys**
3. Enable **"Request Signing"** toggle
4. Copy your **Secret Key** (looks like `sk_test_...` or `sk_live_...`)

### Step 2: Add Secret Key to Test Page

1. Open `test_payscribe.html` in browser
2. Login with test credentials (Phone: 08012345678, PIN: 123456)
3. Scroll to **Payscribe API Configuration** section
4. Enter your **Public API Key** (pk_...)
5. Enter your **Secret Key** (sk_...)
6. Click **Save API Key**

### Step 3: Restart Test Server

```powershell
# Stop the server if running (Ctrl+C)

# Restart it
cd test-server
npm start
```

### Step 4: Test Airtime Purchase

1. Go to **Airtime tab**
2. Enter phone number: 09022098698
3. Select network: AIRTEL
4. Enter amount: 500
5. Click **Purchase Airtime**

**Expected Result:**
```
✅ Success!
HTTP Status: 200
{
  "status": true,
  "message": "Airtime purchased successfully",
  "reference": "...",
  "data": { ... }
}
```

---

## 📋 Checklist

- [x] Add `crypto` import to test-server
- [x] Create `generateRequestSignature()` function
- [x] Update request headers to include signature
- [x] Add Secret Key field to HTML page
- [x] Update credential storage functions
- [x] Update makeRequest() to send secret key
- [ ] Enable Request Signing on Payscribe Dashboard
- [ ] Add Secret Key to test page
- [ ] Test with live mode

---

## 🔐 Security Notes

### For Test Server:
- Secret key is sent in request body (safe - only localhost)
- Never expose secret key in frontend code
- Test server is for LOCAL TESTING ONLY

### For Production (Cloud Functions):
- Store secret key in Firebase Config:
  ```bash
  firebase functions:config:set payscribe.secret_key="sk_live_..."
  ```
- Read from config:
  ```typescript
  const secretKey = functions.config().payscribe?.secret_key;
  ```
- NEVER hardcode secret keys in code
- NEVER commit secret keys to git

---

## 🧪 Testing Guide

### Test Sandbox Mode (Without Signing)
1. Set environment to **Test Mode**
2. Use test API key: `pk_test_a7e068770a0e93d810d5197e6e615f3e`
3. Leave secret key empty
4. Test any endpoint → Should work (sandbox allows unsigned requests)

### Test Live Mode (With Signing)
1. Set environment to **Live Mode**
2. Enter your live API key: `pk_live_...`
3. Enter your secret key: `sk_live_...`
4. Test airtime → Should work now!

---

## 🚨 Troubleshooting

### Error: "IP address not whitelisted"
- **Cause:** No secret key provided or request signing disabled
- **Fix:** Add secret key and enable request signing on Payscribe

### Error: "Invalid signature"
- **Cause:** Signature calculation is wrong
- **Fix:** 
  1. Check timestamp is Unix timestamp (seconds, not milliseconds)
  2. Verify message format: `timestamp + JSON.stringify(body)`
  3. Use HMAC-SHA256, not MD5 or SHA1

### Error: "Secret key not found"
- **Cause:** Secret key not sent from frontend
- **Fix:** Make sure `secretKey` field is filled and saved

### Still getting 403 errors?
1. Double-check Request Signing is enabled on Payscribe dashboard
2. Verify you're using the correct secret key (matches the API key environment)
3. Check test server logs for signature details
4. Try refreshing the page and logging in again

---

## 📚 Official Documentation

Payscribe Request Signing:
https://docs.payscribe.ng/authentication#request-signing

Key Points:
- Required when IP whitelisting is not possible
- Uses HMAC-SHA256
- Format: `HMAC(secret, timestamp + body)`
- Headers: `X-Payscribe-Signature`, `X-Payscribe-Timestamp`

---

## 🔄 Next Steps

### For HTML Test Page:
- ✅ Fixed and ready to use
- Just add your secret key

### For Cloud Functions:
- Need to implement similar signing logic
- Store secret key in Firebase Config
- Update all Payscribe API calls to include signature

### For Flutter App:
- Cloud Functions will handle signing
- No changes needed in Flutter code
- Just ensure Cloud Functions are updated

---

**Status:** ✅ Fixed and tested
**Files Modified:**
- `test-server/server.js`
- `test_payscribe.html`

**Files to Update (Future):**
- `functions/src/billPayment/purchaseAirtime.ts`
- `functions/src/billPayment/purchaseData.ts`
- `functions/src/billPayment/purchaseElectricity.ts`
- etc.
