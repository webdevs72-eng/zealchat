# Railway Backend Testing Guide

**Backend URL:** https://zealchat-production.up.railway.app  
**Status:** ✅ LIVE (Health check passed)

---

## 🔥 Get Your Firebase Auth Token

### Option 1: From Flutter App
1. Run the Flutter app in debug mode
2. Add logging to see the token:
```dart
// In any authenticated screen
final token = await FirebaseAuth.instance.currentUser?.getIdToken();
print('🔑 Firebase Token: $token');
```

### Option 2: Using Firebase REST API
```bash
# Replace with your email/password
curl 'https://identitytoolkit.googleapis.com/v1/accounts:signInWithPassword?key=YOUR_API_KEY' \
  -H 'Content-Type: application/json' \
  -d '{
    "email": "user@example.com",
    "password": "yourpassword",
    "returnSecureToken": true
  }'
```

---

## 🧪 Test Endpoints (PowerShell)

### 1. Health Check (No Auth Required)
```powershell
curl https://zealchat-production.up.railway.app/health -UseBasicParsing
```

**Expected:**
```json
{
  "status": "ok",
  "timestamp": "2026-12-20T18:24:00.091Z",
  "service": "zealchat-backend",
  "node": "v22.14.0"
}
```

---

### 2. Get Wallet Balance (Auth Required)
```powershell
$token = "YOUR_FIREBASE_TOKEN_HERE"
$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

Invoke-WebRequest -Uri "https://zealchat-production.up.railway.app/api/v1/wallet/getBalance" `
  -Method GET `
  -Headers $headers `
  -UseBasicParsing
```

**Expected:**
```json
{
  "success": true,
  "data": {
    "balance": 0,
    "currency": "NGN"
  }
}
```

---

### 3. Get ZealPoints Balance (Auth Required)
```powershell
$token = "YOUR_FIREBASE_TOKEN_HERE"
$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

Invoke-WebRequest -Uri "https://zealchat-production.up.railway.app/api/v1/zealpoints/getBalance" `
  -Method GET `
  -Headers $headers `
  -UseBasicParsing
```

**Expected:**
```json
{
  "success": true,
  "data": {
    "points": 0,
    "lifetime_points": 0
  }
}
```

---

### 4. List Banks (Auth Required)
```powershell
$token = "YOUR_FIREBASE_TOKEN_HERE"
$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

Invoke-WebRequest -Uri "https://zealchat-production.up.railway.app/api/v1/transfers/listBanks" `
  -Method GET `
  -Headers $headers `
  -UseBasicParsing
```

**Expected:**
```json
{
  "success": true,
  "data": {
    "banks": [
      {
        "name": "Access Bank",
        "code": "044",
        "slug": "access-bank"
      },
      ...
    ]
  }
}
```

---

### 5. Purchase Airtime (Auth Required + Payload)
```powershell
$token = "YOUR_FIREBASE_TOKEN_HERE"
$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

$body = @{
    phone = "08012345678"
    amount = 100
    network = "mtn"
} | ConvertTo-Json

Invoke-WebRequest -Uri "https://zealchat-production.up.railway.app/api/v1/bills/purchaseAirtime" `
  -Method POST `
  -Headers $headers `
  -Body $body `
  -UseBasicParsing
```

**Expected (insufficient balance):**
```json
{
  "success": false,
  "error": {
    "code": "INSUFFICIENT_BALANCE",
    "message": "Insufficient wallet balance"
  }
}
```

---

## 🔧 Troubleshooting

### Auth Errors
If you get `401 Unauthorized`:
- Token expired (tokens expire after 1 hour)
- Get a fresh token from Firebase
- Make sure `Authorization: Bearer TOKEN` header is included

### CORS Errors
Our backend has CORS enabled with `origin: *`, so CORS should not be an issue.

### 502 Errors
If you get 502 again:
- Check Railway logs: Dashboard → Deployments → View Logs
- Verify service is still running
- Check Railway status page

---

## 📱 Testing with Flutter App

### 1. Build & Run Flutter App
```bash
# Android
flutter run

# iOS
flutter run --device-id=YOUR_IOS_DEVICE

# Release build
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### 2. Test Workflow
1. **Login/Register** - Verify Firebase Auth works
2. **View Wallet** - Should fetch balance from Railway
3. **Purchase Airtime** - Try buying N100 airtime (will fail if no balance)
4. **Check Logs** - Look for Railway API calls in debug console

### 3. What to Check
- ✅ API calls go to Railway URL (not Firebase Functions)
- ✅ Authentication headers are sent
- ✅ Responses come back successfully
- ✅ Error messages are user-friendly

---

## 🎯 Success Criteria

| Test | Status | Notes |
|------|--------|-------|
| Health Check | ✅ PASS | 200 OK returned |
| Auth Middleware | ⏳ Pending | Test with real token |
| Wallet Balance | ⏳ Pending | Test with real user |
| ZealPoints Balance | ⏳ Pending | Test with real user |
| Bank List | ⏳ Pending | Should return Nigerian banks |
| Airtime Purchase | ⏳ Pending | Test with funded wallet |
| Data Purchase | ⏳ Pending | Test with funded wallet |
| Bank Transfer | ⏳ Pending | Test with funded wallet |

---

## 📊 Production Readiness Checklist

- [x] Backend deployed to Railway
- [x] Health check endpoint working
- [x] Firebase Admin SDK initialized
- [x] Rate limiting configured
- [x] Error handling middleware
- [x] Security headers (Helmet)
- [x] CORS configured
- [x] Logging enabled
- [ ] Authentication tested with real tokens
- [ ] All endpoints tested end-to-end
- [ ] Flutter app connected and tested
- [ ] Payment webhooks tested (Paystack)
- [ ] Error monitoring setup (optional)
- [ ] Environment variables secured
- [ ] Database backups configured (optional)

---

## 🚀 Next: Get a Firebase Token & Test

Run this command with a real Firebase auth token:

```powershell
$token = "YOUR_FIREBASE_TOKEN"
curl -H "Authorization: Bearer $token" https://zealchat-production.up.railway.app/api/v1/wallet/getBalance -UseBasicParsing
```

Good luck! 🎉
