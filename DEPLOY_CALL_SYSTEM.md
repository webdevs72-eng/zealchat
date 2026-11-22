# Deploy Call System - Production Setup Guide

This guide walks you through deploying the complete call system to production.

---

## Prerequisites

✅ Firebase Realtime Database enabled  
✅ Firebase Cloud Functions enabled  
✅ LiveKit account created (https://livekit.io/)  
✅ Node.js 20 installed (or compatible version)

---

## Step 1: Configure LiveKit Credentials

You need to set your LiveKit credentials in Firebase Functions configuration.

### Get LiveKit Credentials

1. Go to https://cloud.livekit.io/
2. Sign in and create a project (if you haven't)
3. Go to Settings → Keys
4. Note down:
   - **API Key** (e.g., `APIxxxxxx`)
   - **API Secret** (e.g., `xxxxxxxxxx`)
   - **WebSocket URL** (e.g., `wss://your-project.livekit.cloud`)

### Set Firebase Functions Config

Run these commands from your project root:

```powershell
# Set LiveKit API Key
firebase functions:config:set livekit.api_key="YOUR_LIVEKIT_API_KEY"

# Set LiveKit API Secret
firebase functions:config:set livekit.api_secret="YOUR_LIVEKIT_API_SECRET"

# Set LiveKit URL
firebase functions:config:set livekit.url="wss://your-project.livekit.cloud"

# Verify configuration
firebase functions:config:get
```

**Expected Output:**
```json
{
  "livekit": {
    "api_key": "APIxxxxxx",
    "api_secret": "xxxxxxxxxx",
    "url": "wss://your-project.livekit.cloud"
  }
}
```

---

## Step 2: Configure Firebase Realtime Database Security Rules

Set up security rules for production (IMPORTANT):

```json
{
  "rules": {
    "calls": {
      "$roomName": {
        ".read": "auth != null",
        ".write": "auth != null && (
          !data.exists() || 
          data.child('caller').child('uid').val() == auth.uid || 
          data.child('callee').child('uid').val() == auth.uid
        )"
      }
    }
  }
}
```

**To deploy:**
1. Go to Firebase Console → Realtime Database → Rules
2. Paste the rules above
3. Click "Publish"

**What these rules do:**
- ✅ Only authenticated users can read/write
- ✅ Only call participants can modify call data
- ✅ Prevents unauthorized access to call signaling

---

## Step 3: Build and Deploy Cloud Functions

### Build TypeScript

```powershell
cd functions
npm run build
```

### Deploy All Functions

```powershell
# From project root
firebase deploy --only functions

# Or deploy specific functions (faster)
firebase deploy --only functions:generateLiveKitToken,functions:sendIncomingCallNotificationRTDB
```

**Expected Output:**
```
✔  functions[generateLiveKitToken(us-central1)] Successful create operation.
✔  functions[sendIncomingCallNotificationRTDB(us-central1)] Successful create operation.
```

### Verify Deployment

```powershell
firebase functions:list
```

**You should see:**
- `generateLiveKitToken`
- `sendIncomingCallNotificationRTDB`
- (plus existing functions)

---

## Step 4: Update Flutter App

### Required Files Created

All these files have been created:

✅ `lib/features/calls/services/call_service_rtdb.dart`  
✅ `lib/features/calls/services/livekit_token_service.dart`  
✅ `lib/core/services/fcm_background_handler.dart`  
✅ `lib/core/services/callkit_event_handler.dart`  
✅ `lib/main.dart` (updated with background handler)

### No Additional Dependencies Needed

All required packages are already in `pubspec.yaml`:
- ✅ `firebase_database: ^11.0.4`
- ✅ `firebase_functions: ^4.8.0`
- ✅ `flutter_callkit_incoming: ^2.5.8`
- ✅ `livekit_client: ^2.11.0`

---

## Step 5: Test Cloud Functions Locally (Optional)

Before deploying, you can test functions locally:

```powershell
# Start Firebase emulators
cd functions
npm run serve
```

This starts the Functions emulator. You can test:
- http://localhost:5001/flutterpay-b3e07/us-central1/generateLiveKitToken
- http://localhost:5001/flutterpay-b3e07/us-central1/sendIncomingCallNotificationRTDB

---

## Step 6: Build and Deploy Flutter App

### Android

```powershell
# Build APK for testing
flutter build apk --release

# Or build App Bundle for Play Store
flutter build appbundle --release
```

### Web

```powershell
flutter build web --release
firebase deploy --only hosting
```

---

## Step 7: Verify Production Deployment

### Check Cloud Functions

```powershell
# View function logs
firebase functions:log

# Or real-time logs
firebase functions:log --follow
```

### Test Call Flow

1. **Make a call from web** (caller)
2. **Watch Android device** (callee)
3. **Expected behavior:**
   - FCM notification received instantly (< 1 second)
   - CallKit UI shows immediately
   - User can accept/decline
   - LiveKit connects both parties

### Monitor Logs

```powershell
# Android logs
adb logcat -s flutter | Select-String "CallService-RTDB|CallKit|LiveKit|FCM-Background"

# Cloud Functions logs
firebase functions:log --only generateLiveKitToken,sendIncomingCallNotificationRTDB
```

---

## Expected Log Flow (Success)

### 1. Caller Creates Call
```
📞 [CallService-RTDB] Creating call in Realtime Database...
📞 [CallService-RTDB] Room: room_1789671266_abc123
✅ [CallService-RTDB] Call created in RTDB
📤 [CallService-RTDB] Triggering FCM notification...
✅ [CallService-RTDB] FCM notification sent
```

### 2. Cloud Function Sends FCM
```
📞 [CallNotification-RTDB] Sending to receiver: 5AgXTgDmFBNMuZ7WXga4rXLEnLv1
✅ [CallNotification-RTDB] Found FCM token
✅ [CallNotification-RTDB] FCM sent successfully
```

### 3. Android Receives FCM
```
🔔 [FCM-Background] INCOMING CALL DETECTED
📞 [FCM-Background] From: Paul
✅ [FCM-Background] CallKit UI shown successfully
```

### 4. User Accepts Call
```
✅ [CallKit] User accepted call: room_1789671266_abc123
✅ [CallKit] Updated call status to connected in RTDB
```

### 5. LiveKit Connection
```
🔐 [LiveKitToken] Requesting token...
✅ [LiveKitToken] Token received successfully
✅ Connected to LiveKit
```

---

## Troubleshooting

### Issue: "LiveKit credentials not configured"

**Solution:**
```powershell
firebase functions:config:set livekit.api_key="YOUR_KEY"
firebase functions:config:set livekit.api_secret="YOUR_SECRET"
firebase functions:config:set livekit.url="wss://your-project.livekit.cloud"
firebase deploy --only functions
```

### Issue: "No FCM token for receiver"

**Solution:**
- Ensure user is logged in
- Check that `fcm_token` is saved in `profiles/{userId}`
- Call `FCMService().initialize()` on app start

### Issue: "CallKit UI not showing"

**Solution:**
- Check Android permissions (notifications, full screen intent for Android 14+)
- Verify `firebaseMessagingBackgroundHandler` is registered in main.dart
- Test with: `await FlutterCallkitIncoming.requestNotificationPermission()`

### Issue: "Firestore permission denied"

**Solution:**
- This is expected! We're now using Realtime Database for signaling
- Firestore is only for `call_history` (after call ends)

---

## Scaling for 100K Monthly Users

### LiveKit Cloud Pricing

**Free Tier:**
- 50 GB egress/month
- Unlimited participants
- Perfect for testing

**Pro Tier (for 100K users):**
- ~$1-2 per GB egress
- Estimate: 100K users × 5 min avg × 2MB/min = 1TB/month
- Cost: ~$1,000-2,000/month for voice calls

### Firebase Realtime Database Scaling

**Pricing:**
- Stored data: $5/GB/month
- Downloaded data: $1/GB
- Simultaneous connections: 100K connections supported

**For 100K monthly users:**
- Concurrent calls estimate: 100-500 simultaneous
- Storage: < 1 GB (calls deleted after archiving)
- Cost: ~$50-100/month

### Total Estimated Cost

For 100K monthly users with ~5 min average call duration:
- **LiveKit:** $1,000-2,000/month
- **Firebase RTDB:** $50-100/month
- **Firebase Functions:** $25-50/month
- **Total:** ~$1,100-2,150/month

---

## Production Checklist

Before going live:

- [ ] LiveKit credentials configured
- [ ] RTDB security rules deployed (production rules, not test)
- [ ] Cloud Functions deployed and tested
- [ ] FCM background handler registered
- [ ] CallKit events handled
- [ ] Android permissions requested (notifications, full screen)
- [ ] iOS VoIP configured (if targeting iOS)
- [ ] Call history archiving tested
- [ ] Load testing completed
- [ ] Monitoring/alerting set up (Firebase Console)

---

## Next Steps

1. **Deploy everything** using this guide
2. **Test thoroughly** with multiple devices
3. **Monitor logs** for any errors
4. **Optimize** based on actual usage patterns

---

## Support & Documentation

- **LiveKit Docs:** https://docs.livekit.io/
- **Firebase RTDB:** https://firebase.google.com/docs/database
- **flutter_callkit_incoming:** https://pub.dev/packages/flutter_callkit_incoming

---

**Ready to deploy? Start with Step 1!** 🚀
