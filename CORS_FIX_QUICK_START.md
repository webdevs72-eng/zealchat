# ⚡ CORS Error - Quick Fix

## 🎯 Problem
Web app shows this error:
```
Access to 'https://strowallet.com/api/...' blocked by CORS policy
```

## ✅ Solution (3 Steps)

### Step 1: Deploy Cloud Function

Run this command:
```powershell
.\deploy-virtual-account-fix.ps1
```

Or manually:
```powershell
cd functions
firebase deploy --only functions:createVirtualAccount
cd ..
```

---

### Step 2: Whitelist IP in StroWallet

1. **Login:** https://strowallet.com/login

2. **Go to:** Settings → API Settings → **IP Whitelist**

3. **Add this IP range:**
   ```
   0.0.0.0/0
   ```
   (This allows all IPs - good for testing)

4. **Click Save**

---

### Step 3: Test

```powershell
flutter run -d chrome
```

1. Go to "My Wallet"
2. Click "Create Virtual Account"
3. Fill form and submit
4. ✅ Should work without CORS errors

---

## 🔍 Check If It's Working

### View Cloud Function Logs:
```powershell
firebase functions:log --only createVirtualAccount
```

### Expected Success Log:
```
📱 Creating virtual account for user: xyz123
🌐 Calling StroWallet API...
✅ StroWallet response: {...}
💾 Virtual account saved to Firestore
```

---

## 🚨 Still Not Working?

### 1. Clear Browser Cache
```
Press: Ctrl + Shift + R
```

### 2. Check Function Deployed
```powershell
firebase functions:list
```
Look for `createVirtualAccount` in the list

### 3. Verify IP Whitelisted
- Login to StroWallet dashboard
- Check IP whitelist settings
- Ensure `0.0.0.0/0` is added and saved

### 4. Check Firestore Rules
The function needs to write to Firestore. Rules should allow backend writes.

---

## 💡 Why This Works

**Before (CORS Error):**
```
Flutter Web → ❌ StroWallet (blocked by browser)
```

**After (Working):**
```
Flutter Web → ✅ Cloud Function → ✅ StroWallet
```

Cloud Functions run on Google's servers (backend), so no CORS restrictions!

---

## 📚 More Info

See detailed guide: `CORS_FIX_GUIDE.md`

---

## ✅ Summary

1. ✅ Deploy Cloud Function
2. ✅ Whitelist IP in StroWallet (0.0.0.0/0)
3. ✅ Test on web

That's it! 🎉
