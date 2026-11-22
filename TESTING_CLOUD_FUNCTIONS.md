# Testing Cloud Functions Guide

You're absolutely right! Testing Cloud Functions from terminal is much faster and safer than testing through the app. Here are all the methods:

## Method 1: Check Deployed Function Logs (Easiest)

After testing in the app, immediately check logs:

```powershell
# Check specific function logs
firebase functions:log --only fetchDataPlans -n 30

# Check all function logs
firebase functions:log -n 50

# Follow logs in real-time
firebase functions:log --only fetchDataPlans --limit 10 --follow
```

**Use our helper script:**
```powershell
.\test-deployed-function.ps1 fetchDataPlans '{"network":"mtn"}'
```

## Method 2: Firebase Emulator (Best for Development)

Run functions locally WITHOUT hitting real APIs:

```powershell
# Start emulators
firebase emulators:start

# In another terminal, call the function
curl http://localhost:5001/flutterpay-b3e07/us-central1/fetchDataPlans `
  -H "Content-Type: application/json" `
  -d '{"data":{"network":"mtn"}}'
```

**Benefits:**
- No real API calls (no costs)
- Faster iteration
- Test error scenarios safely
- Can mock Payscribe responses

## Method 3: Firebase Functions Shell

Interactive shell for testing:

```powershell
cd functions
firebase functions:shell

# Inside the shell:
fetchDataPlans({network: 'mtn'})
purchaseData({phone: '08012345678', planId: 'PSPLAN_123', network: 'mtn'})
```

## Method 4: Direct HTTP Call (Production)

Call deployed functions directly:

```powershell
# You need an auth token first
# Get it from: https://console.firebase.google.com > Project Settings > Service Accounts

$token = "YOUR_ID_TOKEN_HERE"
$url = "https://us-central1-flutterpay-b3e07.cloudfunctions.net/fetchDataPlans"

curl -X POST $url `
  -H "Content-Type: application/json" `
  -H "Authorization: Bearer $token" `
  -d '{"data":{"network":"mtn"}}'
```

## Method 5: Postman/Insomnia

1. Create new request
2. Method: POST
3. URL: `https://us-central1-flutterpay-b3e07.cloudfunctions.net/fetchDataPlans`
4. Headers:
   - `Content-Type: application/json`
   - `Authorization: Bearer YOUR_TOKEN`
5. Body (raw JSON):
```json
{
  "data": {
    "network": "mtn"
  }
}
```

## Quick Test Commands

### Test fetchDataPlans
```powershell
# After running in app, check logs:
firebase functions:log --only fetchDataPlans -n 20

# Or use our script:
.\test-deployed-function.ps1 fetchDataPlans
```

### Test purchaseData
```powershell
firebase functions:log --only purchaseData -n 20
```

### Test purchaseAirtime
```powershell
firebase functions:log --only purchaseAirtime -n 20
```

## Recommended Workflow

1. **Development Phase:**
   - Use Firebase Emulator + mock data
   - No real API calls
   - Fast iteration

2. **Testing Phase:**
   - Deploy to Firebase
   - Test through app with small amounts
   - Immediately check logs: `firebase functions:log --only FUNCTION_NAME -n 30`

3. **Debugging:**
   - Add detailed console.log() in function
   - Redeploy
   - Test in app
   - Check logs immediately

## Why This Matters

✅ **Faster feedback** - See results in seconds
✅ **No money wasted** - Test without real purchases
✅ **Better debugging** - See exact errors
✅ **Safer testing** - Catch issues before users see them

## Current Limitation

We don't have the Firebase Admin SDK service account key locally, so we can't run functions completely offline. But checking logs immediately after app testing gives us the same insights!

---

**Note:** Always check function logs after testing in the app. The logs show the exact input, processing, and output of your function calls.
