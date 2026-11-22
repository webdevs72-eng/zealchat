# Final Deployment Commands - Execute These Now

## ✅ All Code Fixed and Built Successfully!

All Dart errors resolved. Cloud Functions TypeScript compiled successfully.

---

## 🚨 CRITICAL: You Must Provide LiveKit Credentials

I cannot deploy the Cloud Functions without your LiveKit API credentials.

### Get Your LiveKit Credentials

1. Go to: **https://cloud.livekit.io/**
2. Log in or create an account
3. Create a new project or select existing project
4. Go to **Settings** → **Keys**
5. You'll see:
   - **API Key** (looks like: `APIxxxxxxxxxxxxxxx`)
   - **API Secret** (looks like: `xxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxxx`)
   - **WebSocket URL** (looks like: `wss://your-project.livekit.cloud`)

---

## Step-by-Step Deployment (Copy & Paste)

### 1. Configure LiveKit in Firebase Functions

```powershell
# Replace YOUR_API_KEY, YOUR_API_SECRET, and YOUR_PROJECT with actual values
firebase functions:config:set livekit.api_key="YOUR_API_KEY_HERE"
firebase functions:config:set livekit.api_secret="YOUR_API_SECRET_HERE"
firebase functions:config:set livekit.url="wss://YOUR_PROJECT.livekit.cloud"
```

**Example (with fake values):**
```powershell
firebase functions:config:set livekit.api_key="APIky6t8ab1c2d3e4f5"
firebase functions:config:set livekit.api_secret="abcdef123456789xyz..."
firebase functions:config:set livekit.url="wss://my-project.livekit.cloud"
```

### 2. Verify Configuration

```powershell
firebase functions:config:get
```

**Expected output:**
```json
{
  "livekit": {
    "api_key": "APIky6t8ab1c2d3e4f5",
    "api_secret": "abcdef123456789xyz...",
    "url": "wss://my-project.livekit.cloud"
  }
}
```

### 3. Deploy Cloud Functions

```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase deploy --only functions:generateLiveKitToken,functions:sendIncomingCallNotificationRTDB
```

**Expected output:**
```
=== Deploying to 'flutterpay-b3e07'...

i  deploying functions
i  functions: ensuring required API cloudfunctions.googleapis.com is enabled...
i  functions: ensuring required API cloudbuild.googleapis.com is enabled...
✔  functions: required API cloudfunctions.googleapis.com is enabled
✔  functions: required API cloudbuild.googleapis.com is enabled
i  functions: preparing codebase default for deployment
i  functions: preparing functions directory for uploading...
i  functions: packaged functions (100 KiB) for uploading
✔  functions: functions folder uploaded successfully
i  functions: creating Node.js 20 function generateLiveKitToken(us-central1)...
i  functions: creating Node.js 20 function sendIncomingCallNotificationRTDB(us-central1)...
✔  functions[generateLiveKitToken(us-central1)]: Successful create operation.
✔  functions[sendIncomingCallNotificationRTDB(us-central1)]: Successful create operation.

✔  Deploy complete!
```

---

## 4. Set Firebase Realtime Database Rules

### Option A: Via Firebase Console (Recommended)

1. Open: **https://console.firebase.google.com/project/flutterpay-b3e07/database**
2. Click **Realtime Database** in left sidebar
3. Go to **Rules** tab
4. Replace existing rules with:

```json
{
  "rules": {
    "calls": {
      "$roomName": {
        ".read": "auth != null",
        ".write": "auth != null && (!data.exists() || data.child('caller').child('uid').val() == auth.uid || data.child('callee').child('uid').val() == auth.uid)"
      }
    }
  }
}
```

5. Click **Publish**

### Option B: Via Command Line

```powershell
# Create firebase-rtdb-rules.json first, then:
firebase deploy --only database
```

---

## 5. Build and Install Android App

```powershell
# Build release APK
flutter build apk --release

# Check if device connected
adb devices

# Install app
adb install build\app\outputs\flutter-apk\app-release.apk
```

---

## 6. Test the System

### Test Scenario: Terminated State (Most Critical)

1. **Install app on Android device** (force stop after install)
2. **Open web app in browser** (as caller)
3. **From web, initiate call to the Android user**
4. **Expected:**
   - CallKit notification appears on Android
   - User can answer/decline
   - On answer, app launches and connects

### Monitor Logs

```powershell
# Open in separate terminal
adb logcat -s flutter | Select-String "CallService-RTDB|CallKit|LiveKit|FCM-Background"
```

---

## What Each Command Does

| Command | Purpose |
|---------|---------|
| `firebase functions:config:set` | Stores LiveKit credentials securely on Firebase servers |
| `firebase functions:config:get` | Verifies credentials were saved |
| `firebase deploy --only functions:...` | Uploads and activates Cloud Functions |
| `firebase deploy --only database` | Uploads RTDB security rules |
| `flutter build apk --release` | Compiles optimized Android app |
| `adb install ...` | Installs APK on connected device |

---

## Troubleshooting

### "Authentication Error"
```powershell
firebase login --reauth
```

### "Function deployment failed"
Check that LiveKit config is set:
```powershell
firebase functions:config:get
```

### "Permission denied" (RTDB)
Verify rules are published in Firebase Console.

### "CallKit doesn't appear"
Check FCM background handler logs:
```powershell
adb logcat -s flutter | Select-String "FCM-Background"
```

---

## Architecture Flow (What Happens When Call is Made)

```
1. Web Caller clicks "Call" button
   ↓
2. App calls Cloud Function: sendIncomingCallNotificationRTDB
   ↓
3. Function creates RTDB entry: /calls/{roomName}
   ↓
4. Function sends FCM notification to callee
   ↓
5. Android device receives FCM (even if app terminated)
   ↓
6. firebaseMessagingBackgroundHandler() executes
   ↓
7. Handler shows CallKit UI (native Android incoming call)
   ↓
8. User taps "Accept" on CallKit
   ↓
9. CallKitEventHandler detects accept event
   ↓
10. Handler updates RTDB: callee.status = "connected"
   ↓
11. App navigates to call screen
   ↓
12. App calls Cloud Function: generateLiveKitToken
   ↓
13. Function generates JWT with LiveKit API secret
   ↓
14. Both parties connect to LiveKit room
   ↓
15. 🎉 Call connected!
```

---

## Files Ready for Production

### Cloud Functions (Already Built ✅)
- `functions/lib/generateLiveKitToken.js` (compiled from .ts)
- `functions/lib/sendIncomingCallNotificationRTDB.js` (compiled from .ts)
- `functions/lib/index.js` (compiled from .ts)

### Flutter App (Ready to Build ✅)
- All Dart analysis errors fixed
- All imports resolved
- Background handlers properly configured
- CallKit integration complete

---

## Current Project Info

- **Firebase Project ID:** `flutterpay-b3e07`
- **Project Display Name:** ZealChat
- **Project Number:** `432926245490`
- **Region:** `us-central`

---

## Ready to Deploy!

Execute the commands in order:

1. ✅ Get LiveKit credentials
2. ✅ Run `firebase functions:config:set` commands
3. ✅ Run `firebase deploy --only functions:...`
4. ✅ Set RTDB rules in console
5. ✅ Run `flutter build apk --release`
6. ✅ Run `adb install ...`
7. ✅ Test with app terminated

**Total deployment time: ~5 minutes** (after you provide LiveKit credentials)

---

## Need LiveKit Credentials Now?

1. Open https://cloud.livekit.io/ in your browser
2. Create account/login
3. Create new project
4. Copy the three values (API Key, API Secret, WebSocket URL)
5. Run the `firebase functions:config:set` commands above
6. Continue with deployment

**You're almost there!** 🚀
