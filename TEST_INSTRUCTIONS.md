# 🧪 Testing Instructions - Flutter Presence Migration

## Quick Start - 5 Steps to Test

### 1. Build the App
```bash
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter

# Clean previous builds
flutter clean

# Get dependencies
flutter pub get

# Build debug APK (faster for testing)
flutter build apk --debug
```

**Expected:** Build succeeds without errors (ETA: 2-3 minutes)

---

### 2. Install on Device
```bash
# Install on connected Android device or emulator
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

**Expected:** App installs successfully

---

### 3. Watch Logs (In Separate Terminal)
```bash
# Terminal 1: Flutter logs
adb logcat | grep -E "(Presence|Heartbeat|Railway)"

# Terminal 2: Railway logs (if you have railway CLI)
railway logs --tail
```

---

### 4. Test in the App

#### Test 1: Login
1. Open the app
2. Log in with test account
3. **Watch logs for:** `🟢 [PresenceService] initialize() called (Railway API)`
4. **Watch Railway logs for:** `💚 Heartbeat received: userId=...`

**Expected:** Heartbeats appear every 20 seconds in Railway logs

#### Test 2: Chat List
1. Go to chat list
2. Look at other users' online status
3. **Check:** Green dot = online, gray dot = offline
4. **Check:** "Last seen X ago" for offline users

**Expected:** Online status displays correctly

#### Test 3: Individual Chat
1. Open a chat with another user
2. Look at top bar
3. **Check:** "Online" or "Last seen X ago" displays

**Expected:** Status shows in app bar

#### Test 4: App Lifecycle
1. Lock phone or press home button
2. **Watch logs for:** `🔴 [PresenceService] setOffline() called`
3. Wait 35 seconds
4. Have another user check if you appear offline
5. Unlock phone / open app
6. **Watch logs for:** `🟢 [PresenceService] initialize() called`
7. **Watch Railway logs for:** Heartbeats resume

**Expected:** You go offline when app backgrounds, online when resumed

#### Test 5: Logout
1. Logout from app
2. **Watch logs for:** `🧹 [PresenceService] dispose() called`
3. Have another user check if you appear offline

**Expected:** You go offline immediately, no more heartbeats in logs

---

### 5. Verify Railway Backend

```bash
# Check Railway service status
railway status

# Check health endpoint
curl https://zealchat-production.up.railway.app/health

# Expected response:
# {
#   "status": "ok",
#   "message": "ZealChat Backend is running",
#   "listeners": "Firestore listeners initialized"
# }

# Test presence API (replace USER_ID and TOKEN)
curl https://zealchat-production.up.railway.app/api/v1/presence/USER_ID \
  -H "Authorization: Bearer YOUR_FIREBASE_TOKEN"

# Expected response:
# {
#   "success": true,
#   "data": {
#     "userId": "USER_ID",
#     "isOnline": true,
#     "lastSeen": "2024-01-XX...",
#     "currentConversation": null
#   }
# }
```

---

## 🔍 What to Look For

### Good Signs ✅
- `💚 Heartbeat sent` every 20 seconds in Flutter logs
- `💚 Heartbeat received` in Railway logs
- Online status displays correctly in app
- Users go offline after 35 seconds of no heartbeat
- Users come online immediately on app resume
- No errors in logs

### Bad Signs ❌
- `❌ Heartbeat error` in Flutter logs
- No heartbeats in Railway logs
- Everyone showing offline in app
- Presence not updating after 10+ seconds
- `Failed to get presence` errors
- App crashes or freezes

---

## 🐛 Common Issues & Fixes

### Issue 1: "Everyone showing offline"

**Symptoms:**
- All users appear offline
- Green dots never appear

**Debug:**
```bash
# 1. Check Railway is running
railway status

# 2. Check Railway URL in app
grep -A 5 "baseUrl" lib/core/config/api_config.dart

# 3. Test Railway API
curl https://zealchat-production.up.railway.app/health
```

**Fixes:**
- If Railway down: `railway up`
- If URL wrong: Update `lib/core/config/api_config.dart`
- If API fails: Check Railway logs for errors

---

### Issue 2: "No heartbeats in logs"

**Symptoms:**
- Flutter logs show no `💚 Heartbeat sent`
- Railway logs show no heartbeats

**Debug:**
```bash
# Check if initialize called
adb logcat | grep "initialize"

# Check for errors
adb logcat | grep -E "(ERROR|EXCEPTION)"
```

**Fixes:**
- Verify user is logged in
- Check `app.dart` lifecycle observer is working
- Restart app and watch logs from startup

---

### Issue 3: "Build fails"

**Symptoms:**
- `flutter build apk` fails with errors

**Debug:**
```bash
# Check Flutter version
flutter --version

# Check dependencies
flutter pub get

# Check for syntax errors
flutter analyze
```

**Fixes:**
- Update Flutter if needed: `flutter upgrade`
- Clear cache: `flutter clean`
- Fix any analyzer errors

---

### Issue 4: "API returns 401 Unauthorized"

**Symptoms:**
- Railway API returns 401
- Presence queries fail

**Debug:**
```bash
# Check Firebase Auth token
adb logcat | grep "Authorization"
```

**Fixes:**
- Logout and login again (refresh token)
- Check Firebase Auth is initialized
- Verify Railway backend expects `Bearer` token

---

## 📊 Expected Log Output

### Flutter Logs (adb logcat)
```
🟢 [PresenceService] initialize() called (Railway API)
   userId: abc123
   _currentUserId: null
✅ Railway presence service initialized

💚 Heartbeat sent successfully
💚 Heartbeat sent successfully
💚 Heartbeat sent successfully
(every 20 seconds)

👀 [PresenceService] streamUserOnlineStatus() START (Railway API polling)
   Watching userId: xyz789

🔴 [PresenceService] setOffline() called (Railway API)
✅ Railway presence service set offline
```

### Railway Logs
```
💚 Heartbeat received: userId=abc123, isOnline=true
💚 Heartbeat received: userId=abc123, isOnline=true
💚 Heartbeat received: userId=abc123, isOnline=true
(every 20 seconds per user)

📊 Presence query: userId=xyz789
📊 Batch presence query: 5 users
```

---

## 🎯 Success Criteria

| Test | Expected Result | Status |
|------|----------------|--------|
| App builds | No errors | ⏳ |
| App installs | Succeeds | ⏳ |
| Login shows heartbeats | Every 20s | ⏳ |
| Chat list shows status | Correct online/offline | ⏳ |
| Chat screen shows status | In app bar | ⏳ |
| App background → offline | Within 35 seconds | ⏳ |
| App resume → online | Immediately | ⏳ |
| Logout → offline | Immediately | ⏳ |
| No battery drain | < 1% per hour | ⏳ |

**Pass Criteria:** 8/9 tests pass (battery test may need longer monitoring)

---

## 📸 Screenshots to Capture

1. **Chat list** - showing online/offline indicators
2. **Chat screen** - showing "Online" in app bar
3. **Flutter logs** - showing heartbeats
4. **Railway logs** - showing received heartbeats
5. **Railway API response** - showing presence data

---

## ⏱️ Time Estimates

| Task | Estimated Time |
|------|---------------|
| Build app | 2-3 minutes |
| Install app | 30 seconds |
| Test login | 1 minute |
| Test chat list | 2 minutes |
| Test chat screen | 2 minutes |
| Test lifecycle | 3 minutes (wait time) |
| Test logout | 1 minute |
| Verify Railway | 2 minutes |
| **TOTAL** | **~15 minutes** |

---

## 🚀 After Testing Passes

### Build Release APK
```bash
# Build release (optimized, smaller file size)
flutter build apk --release

# Install
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

### Monitor Production
```bash
# Watch Railway logs for issues
railway logs --tail --filter="ERROR"

# Check Firebase Spark quota
# Go to: Firebase Console → Firestore → Usage

# Should see: < 10K reads/day (well under 50K Spark limit)
```

---

## 📋 Final Checklist

Before marking as complete:

- [ ] App builds without errors
- [ ] App installs successfully
- [ ] Heartbeats appear in logs (every 20s)
- [ ] Online status displays in chat list
- [ ] Online status displays in chat screen
- [ ] User goes offline on app background
- [ ] User goes online on app resume
- [ ] User goes offline on logout
- [ ] No errors in Flutter logs
- [ ] No errors in Railway logs
- [ ] Railway health endpoint returns OK
- [ ] Firebase Spark quota < 50%

---

## 🆘 Get Help

If stuck:

1. **Check documentation:**
   - `FLUTTER_PRESENCE_MIGRATION_COMPLETE.md` - Main guide
   - `PRESENCE_MIGRATION_STATUS.md` - Technical details
   - `FLUTTER_MIGRATION_SUMMARY.md` - Overview

2. **Check logs:**
   - Flutter: `adb logcat`
   - Railway: `railway logs --tail`

3. **Test manually:**
   - Railway health: `curl https://zealchat-production.up.railway.app/health`
   - Presence API: Use curl command above with real USER_ID and TOKEN

4. **Review code:**
   - `lib/core/services/railway_presence_service.dart`
   - `lib/features/authentication/services/presence_service.dart`

---

**Last Updated:** $(date +"%Y-%m-%d %H:%M:%S")
**Estimated Testing Time:** 15 minutes
**Status:** Ready to test
**Next:** Execute steps above and report results
