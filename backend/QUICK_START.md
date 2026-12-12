# ⚡ Quick Start - Get Running in 15 Minutes

## 🎯 Goal
Deploy your ZealChat backend to Railway and test with 10 users.

---

## 📋 What You Need

1. ✅ Railway account (you have this)
2. ⬜ GitHub account
3. ⬜ Firebase service account JSON

---

## 🚀 15-Minute Deployment

### **Minute 1-2: Get Firebase Service Account**

1. Open [Firebase Console](https://console.firebase.google.com)
2. Click ⚙️ → **Service Accounts**
3. Click **"Generate New Private Key"**
4. Save the JSON file

---

### **Minute 3-5: Push to GitHub**

```powershell
# In PowerShell, navigate to backend folder
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter\backend

# Initialize git
git init
git add .
git commit -m "Initial commit"

# Create repo on GitHub, then:
git remote add origin https://github.com/YOUR_USERNAME/zealchat-backend.git
git branch -M main
git push -u origin main
```

---

### **Minute 6-8: Deploy on Railway**

1. Go to [railway.app](https://railway.app)
2. **New Project** → **Deploy from GitHub**
3. Select `zealchat-backend` repo
4. Wait for build (2-3 minutes)

---

### **Minute 9-12: Add Environment Variables**

In Railway dashboard → **Variables** tab, add:

**From your Firebase JSON:**
```
FIREBASE_PROJECT_ID=your-project-id
FIREBASE_CLIENT_EMAIL=firebase-adminsdk@your-project.iam.gserviceaccount.com
FIREBASE_PRIVATE_KEY="-----BEGIN PRIVATE KEY-----\nYOUR\nKEY\nHERE\n-----END PRIVATE KEY-----\n"
```

**Your API Keys:**
```
PAYSCRIBE_PUBLIC_KEY=pk_xxx
PAYSCRIBE_SECRET_KEY=sk_xxx
PAYSCRIBE_WEBHOOK_SECRET=whsec_xxx

STROWALLET_API_KEY=your_key
STROWALLET_WEBHOOK_SECRET=your_secret

LIVEKIT_API_KEY=your_key
LIVEKIT_API_SECRET=your_secret
LIVEKIT_WS_URL=wss://your-server.com
```

**General:**
```
NODE_ENV=production
PORT=3000
```

---

### **Minute 13-14: Get Your URL & Test**

1. Railway → **Settings** → **Generate Domain**
2. Copy URL (e.g., `https://zealchat-backend.up.railway.app`)
3. Open in browser - should see:

```json
{
  "status": "online",
  "service": "ZealChat Backend"
}
```

---

### **Minute 15: Update Flutter**

Create a config file in Flutter:

```dart
// lib/config/api_config.dart
class ApiConfig {
  static const String baseUrl = 'https://zealchat-backend.up.railway.app/api';
  
  static String get billPayments => '$baseUrl/bill-payments';
  static String get webhooks => '$baseUrl/webhooks';
  static String get calls => '$baseUrl/calls';
  // ... etc
}
```

---

## ✅ You're Done!

Your backend is now:
- ✅ Running on Railway
- ✅ Connected to Firebase
- ✅ Ready to receive API calls
- ✅ Ready for testing with 10 users

---

## 🧪 Next: Test Everything

1. Update 1-2 endpoints in Flutter to use Railway
2. Build debug APK
3. Test on your device
4. If works → update all endpoints
5. Test with 10 users
6. Profit! 🎉

---

## 🆘 Troubleshooting

**Server won't start?**
→ Check Railway logs: **Deployments** tab → **View Logs**

**Firebase errors?**
→ Double-check the `FIREBASE_PRIVATE_KEY` has `\n` for newlines

**401 Unauthorized?**
→ Make sure you're sending Firebase ID token: `Bearer <token>`

---

## 📱 Flutter Integration Example

**Before (Firebase Functions):**
```dart
final result = await FirebaseFunctions.instance
  .httpsCallable('processBillPaymentV2')
  .call(data);
```

**After (Railway):**
```dart
import 'package:http/http.dart' as http;
import 'dart:convert';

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

## 💡 Pro Tips

1. **Test locally first:** Run `npm run dev` to test on your machine
2. **Use Postman:** Test endpoints before updating Flutter
3. **Monitor Railway:** Check **Usage** tab to track your $5 credit
4. **Keep logs:** Railway keeps 7 days of logs for debugging

---

## 🎯 Success Criteria

- [ ] Railway deployment successful
- [ ] Health check returns 200 OK
- [ ] Can call 1 endpoint from Postman/Flutter
- [ ] Firebase authentication works
- [ ] Ready to test with users

**All checked? You're production-ready! 🚀**

---

**Need the full guide?** See `RAILWAY_DEPLOYMENT_GUIDE.md`
