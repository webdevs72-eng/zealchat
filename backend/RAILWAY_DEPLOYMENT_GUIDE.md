# 🚂 Railway Deployment Guide - Step by Step

## ✅ Prerequisites

- [x] Railway account created
- [ ] GitHub account
- [ ] Firebase service account JSON

---

## 📋 Step-by-Step Deployment

### **Step 1: Get Firebase Service Account**

1. Go to [Firebase Console](https://console.firebase.google.com)
2. Select your project
3. Click ⚙️ **Settings** → **Project Settings**
4. Go to **Service Accounts** tab
5. Click **"Generate New Private Key"**
6. Download the JSON file (keep it safe!)

---

### **Step 2: Prepare Code for GitHub**

Open PowerShell in the `backend` folder:

```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter\backend

# Initialize git
git init

# Add all files
git add .

# Commit
git commit -m "Initial ZealChat backend setup"
```

---

### **Step 3: Create GitHub Repository**

1. Go to [github.com/new](https://github.com/new)
2. Name: `zealchat-backend`
3. Make it **Private**
4. Don't initialize with README
5. Click **"Create repository"**

Then push your code:

```powershell
# Add GitHub as remote
git remote add origin https://github.com/YOUR_USERNAME/zealchat-backend.git

# Push
git branch -M main
git push -u origin main
```

---

### **Step 4: Deploy on Railway**

1. Go to [railway.app](https://railway.app)
2. Click **"New Project"**
3. Select **"Deploy from GitHub repo"**
4. Connect your GitHub account (if not already)
5. Select **`zealchat-backend`** repository
6. Railway will start building automatically

**Wait 2-3 minutes for first deployment to complete**

---

### **Step 5: Add Environment Variables** ⚠️ **CRITICAL**

In Railway dashboard:

1. Click your project
2. Go to **"Variables"** tab
3. Click **"+ New Variable"**

Add these variables one by one:

#### **Firebase Variables** (From your service account JSON):

```
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nYour\nKey\nHere\n-----END PRIVATE KEY-----\n"
FIREBASE_CLIENT_EMAIL=firebase-adminsdk-xxxxx@your-project.iam.gserviceaccount.com
```

**How to get these:**
- Open the JSON file you downloaded
- Copy `project_id` → paste as `FIREBASE_PROJECT_ID`
- Copy `private_key` → paste as `FIREBASE_PRIVATE_KEY` (keep the quotes and \n)
- Copy `client_email` → paste as `FIREBASE_CLIENT_EMAIL`

#### **Payscribe Variables:**

```
PAYSCRIBE_PUBLIC_KEY=your-payscribe-public-key
PAYSCRIBE_SECRET_KEY=your-payscribe-secret-key
PAYSCRIBE_WEBHOOK_SECRET=your-payscribe-webhook-secret
```

#### **StroWallet Variables:**

```
STROWALLET_API_KEY=your-strowallet-api-key
STROWALLET_WEBHOOK_SECRET=your-strowallet-webhook-secret
```

#### **LiveKit Variables:**

```
LIVEKIT_API_KEY=your-livekit-api-key
LIVEKIT_API_SECRET=your-livekit-api-secret
LIVEKIT_WS_URL=wss://your-livekit-server.com
```

#### **Other Variables:**

```
NODE_ENV=production
PORT=3000
```

---

### **Step 6: Get Your Railway URL**

1. In Railway dashboard, go to **"Settings"** tab
2. Under **"Domains"**, click **"Generate Domain"**
3. You'll get a URL like: `https://zealchat-backend-production.up.railway.app`

**Copy this URL - you'll need it for Flutter!**

---

### **Step 7: Test Your Deployment**

Open your Railway URL in browser:

```
https://your-app.up.railway.app
```

You should see:

```json
{
  "status": "online",
  "service": "ZealChat Backend",
  "version": "1.0.0",
  "timestamp": "2024-12-12T10:30:00.000Z"
}
```

✅ **If you see this, deployment successful!**

---

### **Step 8: Test an Endpoint**

Use PowerShell to test bill payment validation:

```powershell
# Replace YOUR_RAILWAY_URL with your actual URL
$url = "https://your-app.up.railway.app/api/bill-payments/validate"

# Replace with a real Firebase ID token from your Flutter app
$token = "YOUR_FIREBASE_ID_TOKEN_HERE"

$headers = @{
    "Authorization" = "Bearer $token"
    "Content-Type" = "application/json"
}

$body = @{
    billType = "electricity"
    recipient = "1234567890"
} | ConvertTo-Json

Invoke-RestMethod -Uri $url -Method Post -Headers $headers -Body $body
```

---

## 🔧 Common Issues & Fixes

### **Issue 1: Build Failed**

**Error:** `Cannot find module 'express'`

**Fix:** Railway didn't install dependencies. Check `package.json` exists in root.

---

### **Issue 2: Firebase Not Initialized**

**Error:** `Failed to initialize Firebase`

**Fix:** Double-check these variables are set correctly:
- `FIREBASE_PROJECT_ID`
- `FIREBASE_PRIVATE_KEY` (must have `\n` for newlines)
- `FIREBASE_CLIENT_EMAIL`

---

### **Issue 3: 401 Unauthorized**

**Error:** When calling endpoints

**Fix:** You need a valid Firebase ID token from your Flutter app. See Step 9 below.

---

## 📱 Step 9: Update Flutter App

In your Flutter code, replace Firebase callable functions with HTTP calls:

### **Before (Firebase):**

```dart
final result = await FirebaseFunctions.instance
  .httpsCallable('processBillPaymentV2')
  .call({
    'userId': userId,
    'billType': 'electricity',
    'recipient': meterNumber,
    'amount': amount,
    'pin': pin,
    'idempotencyKey': uuid,
  });
```

### **After (Railway):**

```dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';

// Get Firebase ID token
final user = FirebaseAuth.instance.currentUser;
final token = await user?.getIdToken();

// Call Railway API
final response = await http.post(
  Uri.parse('https://your-app.up.railway.app/api/bill-payments/process'),
  headers: {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  },
  body: jsonEncode({
    'userId': userId,
    'billType': 'electricity',
    'recipient': meterNumber,
    'amount': amount,
    'pin': pin,
    'idempotencyKey': uuid,
  }),
);

final result = jsonDecode(response.body);
```

---

## 🎯 Testing with 10 Users

1. Deploy backend on Railway ✅
2. Update Flutter app URLs to point to Railway
3. Build test APK: `flutter build apk --debug`
4. Install on 10 test devices
5. Test all features:
   - [ ] Bill payments
   - [ ] Calls (LiveKit/HMS/Dyte)
   - [ ] Wallet transfers
   - [ ] Admin panel
   - [ ] Notifications
   - [ ] ZealPoints

---

## 💰 Railway Free Tier Info

- **$5 credit** (should last 1-2 months for testing)
- **No sleep** (always-on)
- **8GB RAM**
- **Automatic HTTPS**

**Monitor usage:** Railway dashboard → **"Usage"** tab

---

## 🚀 Next Steps After Testing

Once everything works on Railway:

1. **Option A:** Keep using Railway ($5/month after free credit)
2. **Option B:** Pay your VPS bill and migrate to self-hosted
3. **Option C:** Move to Render ($7/month, more stable)

---

## 📞 Need Help?

If you get stuck:

1. Check Railway logs: Dashboard → **"Deployments"** → Click latest deployment → **"View Logs"**
2. Check environment variables are all set
3. Verify Firebase service account JSON is correct

---

## ✅ Deployment Checklist

- [ ] Code pushed to GitHub
- [ ] Railway project created
- [ ] All environment variables added
- [ ] Domain generated
- [ ] Health check passes (`/health` endpoint)
- [ ] Test endpoint works
- [ ] Flutter app updated with new URLs
- [ ] Test APK built and installed
- [ ] 10 users testing

**When all checked, you're ready for production! 🎉**
