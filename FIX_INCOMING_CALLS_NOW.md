# Fix Incoming Calls - Step by Step

## 🔍 Problem Identified

Your Cloud Function is sending FCM with `type: "call"` but your Android app expects `type: "incoming_call"`.

**Proof:**
- Web console: "✅ FCM call notification sent" ✅
- Android: Receives 2 normal notifications (not full-screen) ❌
- Root cause: Type mismatch → background handler doesn't recognize it

## ✅ Fixes Applied

1. **Flutter app** (`lib/core/services/fcm_notification_sender.dart`):
   - Changed `type: 'call'` → `type: 'incoming_call'` ✅

2. **Cloud Functions** (`functions/src/sendFCMNotification.ts`):
   - Changed `type === 'call'` → `type === 'incoming_call'` ✅

## 🚀 Deploy Steps

### Step 1: Deploy Cloud Functions (5 minutes)

```powershell
cd functions
npm run build
npm run deploy
cd ..
```

**Expected output:**
```
✔  Deploy complete!
Functions deployed:
- sendFCMNotification
- sendFCMTopicNotification
- cleanupOldNotifications
```

### Step 2: Rebuild Flutter App (3 minutes)

```powershell
# Set Java 17
$env:JAVA_HOME = "C:\Program Files\Eclipse Adoptium\jdk-17.0.20.101-hotspot"
$env:Path = "$env:JAVA_HOME\bin;$env:Path"

# Build
flutter build apk --release
```

### Step 3: Install on Device (1 minute)

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

### Step 4: Test! 🎉

```powershell
# Force-stop app
adb shell am force-stop com.zealchat.com

# Now trigger call from web...
```

**Expected Result:**
✅ **NATIVE FULL-SCREEN INCOMING CALL UI** (like WhatsApp!)

---

## 🔍 How to Verify It Works

### Check Android Logcat:
```powershell
adb logcat -s flutter:I FirebaseMessaging:I | Select-String -Pattern "(incoming_call|CallKit)"
```

**Should see:**
```
I flutter: 📨 FCM background message received
I flutter: Type: incoming_call
I flutter: ✅ flutter_callkit_incoming call UI displayed
```

### Check Web Console:
Should still see:
```
✅ [CallService] FCM call notification sent
```

---

## 🆘 If It Still Doesn't Work

### Issue: Cloud Functions not deploying
```powershell
# Install Firebase CLI if needed
npm install -g firebase-tools

# Login to Firebase
firebase login

# Try again
cd functions
firebase deploy --only functions
```

### Issue: Still seeing normal notifications
1. Check Firestore collection `fcm_notifications`
2. Look at the `type` field - should be `"incoming_call"` not `"call"`
3. If still wrong, the Cloud Functions didn't deploy properly

### Issue: No FCM received at all
1. Check device FCM token is saved in Firestore users collection
2. Check Firebase Console → Cloud Messaging is enabled
3. Check google-services.json is correct

---

## 📊 What Changed

### Before:
```
Web → Firestore (type: "call") → Cloud Function → FCM (type: "call") 
→ Android → Normal notification ❌
```

### After:
```
Web → Firestore (type: "incoming_call") → Cloud Function → FCM (type: "incoming_call")
→ Android → Native full-screen call UI ✅
```

---

## ⚡ Quick Deploy (One Command)

Or use the automated script:
```powershell
.\DEPLOY_FIXES.ps1
```

This will:
1. Deploy Cloud Functions
2. Build Flutter APK  
3. Install on device
4. Show test instructions

---

## 🎯 Success Criteria

✅ Cloud Functions deployed  
✅ Flutter app rebuilt & installed  
✅ Force-stop app  
✅ Trigger call from web  
✅ **SEE NATIVE FULL-SCREEN INCOMING CALL UI**  

That's it! The flutter_callkit_incoming plugin will handle the rest! 🚀
