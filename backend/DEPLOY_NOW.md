# 🚂 Deploy to Railway NOW - Final Steps

## ✅ Code Pushed to GitHub!

Your backend is now at: **https://github.com/webdevs72-eng/zealchat**

---

## 🚀 Next: Deploy on Railway (5 Minutes)

### **Step 1: Go to Railway**
1. Open [railway.app](https://railway.app)
2. Log in (you're already registered)

---

### **Step 2: Create New Project**
1. Click **"New Project"** button (top right)
2. Select **"Deploy from GitHub repo"**
3. If asked, authorize Railway to access GitHub
4. Select repository: **`webdevs72-eng/zealchat`**
5. Click **"Deploy Now"**

Railway will automatically:
- ✅ Detect Node.js
- ✅ Install dependencies
- ✅ Build TypeScript
- ✅ Start your server

**Wait 2-3 minutes for first deployment**

---

### **Step 3: Add Environment Variables** ⚠️ **CRITICAL**

In Railway dashboard:

1. Click on your project
2. Go to **"Variables"** tab (left sidebar)
3. Click **"+ New Variable"**

**Add these variables:**

#### **Firebase (From Service Account JSON)**

First, get your Firebase service account:
- Go to [Firebase Console](https://console.firebase.google.com)
- Settings → Service Accounts
- Click **"Generate New Private Key"**
- Download JSON file
- Open it in Notepad

Then add:

```
FIREBASE_PROJECT_ID
```
Value: Copy `project_id` from JSON

```
FIREBASE_CLIENT_EMAIL
```
Value: Copy `client_email` from JSON

```
FIREBASE_PRIVATE_KEY
```
Value: Copy `private_key` from JSON (keep the quotes and \n characters!)

#### **Other Required Variables**

```
NODE_ENV=production
PORT=3000
```

#### **Your API Keys** (Add what you have)

```
PAYSCRIBE_PUBLIC_KEY=your_key
PAYSCRIBE_SECRET_KEY=your_key
PAYSCRIBE_WEBHOOK_SECRET=your_secret

STROWALLET_API_KEY=your_key
STROWALLET_WEBHOOK_SECRET=your_secret

LIVEKIT_API_KEY=your_key
LIVEKIT_API_SECRET=your_secret
LIVEKIT_WS_URL=wss://your-livekit-url.com
```

After adding all variables, Railway will automatically redeploy.

---

### **Step 4: Generate Public URL**

1. In Railway dashboard, go to **"Settings"** tab
2. Scroll to **"Networking"** section
3. Click **"Generate Domain"**
4. Copy your URL (e.g., `zealchat-production.up.railway.app`)

---

### **Step 5: Test Your Deployment** 🧪

Open your Railway URL in browser:

```
https://your-app-name.up.railway.app
```

**Expected response:**
```json
{
  "status": "online",
  "service": "ZealChat Backend",
  "version": "1.0.0",
  "timestamp": "2024-12-12T...",
  "uptime": 123.45
}
```

✅ **If you see this, deployment successful!**

---

### **Step 6: Test Health Endpoint**

```
https://your-app-name.up.railway.app/health
```

**Expected response:**
```json
{
  "status": "healthy",
  "timestamp": 1234567890,
  "memory": {...}
}
```

---

## 🎯 Your Railway URL

Once deployed, **save this URL**:

```
https://your-app-name.up.railway.app
```

You'll use it in Flutter:
- `/api/bill-payments/process`
- `/api/webhooks/payscribe`
- `/api/calls/create`
- etc.

---

## 📱 Update Flutter App

Create a config file:

```dart
// lib/config/api_config.dart
class ApiConfig {
  static const bool useRailway = true; // Toggle for testing
  
  // Your Railway URL
  static const String railwayUrl = 'https://your-app.up.railway.app/api';
  
  // Your Firebase Cloud Functions URL (backup)
  static const String firebaseUrl = 'https://us-central1-your-project.cloudfunctions.net';
  
  // Active base URL
  static String get baseUrl => useRailway ? railwayUrl : firebaseUrl;
  
  // Endpoints
  static String get billPayments => '$baseUrl/bill-payments';
  static String get webhooks => '$baseUrl/webhooks';
  static String get calls => '$baseUrl/calls';
  static String get admin => '$baseUrl/admin';
  static String get wallet => '$baseUrl/wallet';
  static String get notifications => '$baseUrl/notifications';
}
```

Then in your services:

```dart
// Before (Firebase)
final result = await FirebaseFunctions.instance
  .httpsCallable('processBillPaymentV2')
  .call(data);

// After (Railway)
import 'package:http/http.dart' as http;
final user = FirebaseAuth.instance.currentUser;
final token = await user?.getIdToken();

final response = await http.post(
  Uri.parse('${ApiConfig.billPayments}/process'),
  headers: {
    'Authorization': 'Bearer $token',
    'Content-Type': 'application/json',
  },
  body: jsonEncode(data),
);

final result = jsonDecode(response.body);
```

---

## 🔍 Troubleshooting

### **Build Failed?**
Check Railway logs:
1. Go to **"Deployments"** tab
2. Click latest deployment
3. Click **"View Logs"**
4. Look for errors

### **Firebase Error?**
Most common issue: `FIREBASE_PRIVATE_KEY` not formatted correctly.

Make sure it has:
- Opening quotes: `"`
- `\n` for newlines (not actual newlines)
- Closing quotes: `"`

Example:
```
"-----BEGIN PRIVATE KEY-----\nMIIEvQIBADANBgk...\n-----END PRIVATE KEY-----\n"
```

### **500 Internal Server Error?**
Missing environment variables. Check all required vars are added.

---

## 📊 Monitor Your Usage

1. Railway dashboard → **"Usage"** tab
2. Track your $5 credit
3. For 10-user testing, should last 1-2 months

---

## ✅ Deployment Checklist

- [x] Code pushed to GitHub ✅
- [ ] Railway project created
- [ ] Environment variables added
- [ ] Domain generated
- [ ] Health check passes
- [ ] Flutter app updated
- [ ] Test with 1 user
- [ ] Test with 10 users

---

## 🎉 You're Almost Done!

Once you complete the Railway deployment:
1. ✅ Backend will be running 24/7
2. ✅ No cold starts (Railway always-on)
3. ✅ Ready for 10-user testing
4. ✅ $5 credit covers 1-2 months

**After testing:** Decide to keep Railway ($5/mo) or move to your VPS.

---

## 🆘 Need Help?

If stuck:
1. Check Railway **"Logs"** tab for errors
2. Verify all environment variables
3. Test health endpoint first
4. Then test one API endpoint

**Let me know if you hit any issues!**

---

## 🚀 Ready? Go Deploy!

1. Open [railway.app](https://railway.app)
2. New Project → GitHub repo
3. Add environment variables
4. Generate domain
5. Test!

**You got this! 🎉**
