# ⚠️ URGENT: Action Required to Complete Migration

## ✅ What's Done

1. **Flutter app fully migrated** - All 50+ function calls now use Railway API
2. **Backend crash fixed** - `convertAirtimeToCash.ts` now uses mock instead of real firebase-functions
3. **Code committed and pushed** - Railway will auto-deploy the fix

## 🚨 What You MUST Do Now

### Step 1: Get Your Railway Public URL (CRITICAL)

The URL `zealchat.railway.internal` is **INTERNAL ONLY** and won't work from Flutter app.

**How to find your PUBLIC URL:**

1. Go to: https://railway.app/dashboard
2. Click on your **ZealChat project**
3. Click on your **backend service**
4. Look for **"Settings" → "Domains"** or **"Public URL"**
5. You'll see something like: `zealchat-production-abc123.up.railway.app`

**Example Railway Public URLs:**
- ✅ `zealchat-production.up.railway.app`
- ✅ `zealchat-backend.railway.app`
- ✅ `web-production-1234.up.railway.app`
- ❌ `zealchat.railway.internal` (THIS WON'T WORK!)

### Step 2: Update Flutter Config

**File:** `lib/core/config/api_config.dart` (line 11)

```dart
class ApiConfig {
  // UPDATE THIS LINE with your REAL Railway public URL:
  static const String baseUrl = 'https://YOUR-ACTUAL-URL-HERE.railway.app';
  
  static const String apiPrefix = '/api';
  static String get apiBaseUrl => '$baseUrl$apiPrefix';
  
  static const Duration requestTimeout = Duration(seconds: 30);
  static const bool debugMode = true;
}
```

**Replace:** `'https://zealchat-production.up.railway.app'`  
**With:** Your actual public Railway URL

### Step 3: Verify Railway Deployment

Check Railway logs to confirm the backend is now running:

```bash
# In Railway dashboard, go to "Deployments" → "View Logs"
# You should see:
✅ Firebase initialized with default credentials
🚀 Server listening on port 3000
✅ Express server ready on Railway
```

**If you still see:** `Error: Cannot find module 'firebase-functions'`  
→ Wait a few minutes for Railway to auto-deploy the latest commit

### Step 4: Build Flutter App

```bash
# Clean and get dependencies
flutter clean
flutter pub get

# Build release APK
flutter build apk --release

# Install on device
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Step 5: Test Core Functionality

**Priority Tests:**
1. ✅ Login with Firebase Auth
2. ✅ Check wallet balance
3. ✅ Place an order (this uses Railway now!)
4. ✅ Check ZealPoints balance
5. ✅ Initiate bank transfer
6. ✅ Set/verify PIN

## 📊 Current Status

| Component | Status |
|-----------|--------|
| Flutter Migration | ✅ Complete |
| Backend Fix | ✅ Pushed to GitHub |
| Railway Deployment | ⏳ Auto-deploying |
| Railway URL Config | ⚠️ **NEEDS UPDATE** |
| Testing | ⏳ Waiting for config update |

## 🔍 How to Get Railway Public URL (Step-by-Step)

**Method 1: Railway Dashboard**
1. Open: https://railway.app
2. Sign in
3. Click on "ZealChat" project (or your project name)
4. Click on the backend service card
5. Click "Settings" tab
6. Scroll to "Domains" section
7. Copy the **public domain** URL

**Method 2: Railway CLI**
```bash
# If you have Railway CLI installed:
railway status

# Look for "URL:" in the output
```

**Method 3: Check Deployment**
1. Railway Dashboard → Your Service
2. Click "Deployments" tab
3. Click latest deployment
4. Look for "Public URL" or "Domain"

## ⚡ Quick Fix if Railway URL is Wrong

If you can't find the Railway public URL right now:

1. **Temporarily use localhost for testing:**
   ```dart
   // For local testing only:
   static const String baseUrl = 'http://localhost:3000';
   ```

2. **Run backend locally:**
   ```bash
   cd backend
   npm run dev
   ```

3. **Test on Android emulator** (can access localhost)

4. **Once Railway URL is found, update and redeploy**

## 🆘 Troubleshooting

### "Connection refused" error in Flutter app
**Cause:** Wrong Railway URL or backend not deployed  
**Fix:** 
- Verify Railway deployment is successful
- Check Railway URL is correct (no typos)
- Try accessing `https://your-railway-url.railway.app/api/health` in browser

### "User not authenticated" error
**Cause:** Firebase Auth token issue  
**Fix:** 
- Ensure user is logged in
- Check Firebase Auth is working
- Try logging out and back in

### Railway keeps crashing
**Cause:** May still have firebase-functions import somewhere  
**Fix:**
- Check Railway logs for the specific file
- Search for `import.*firebase-functions` in backend/src
- Replace with `../firebase-functions-mock`

## 📝 Summary

**You are 99% done!** Just need to:
1. Get the Railway public URL from dashboard
2. Update `lib/core/config/api_config.dart`
3. Run `flutter build apk --release`
4. Test the app

**Expected result:** Flutter app calls Railway instead of Firebase Cloud Functions ✅

---

**Next Step:** Find your Railway public URL NOW and update the config!

**Need help?** Check `RAILWAY_MIGRATION_COMPLETE.md` for full documentation.
