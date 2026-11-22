# 🚀 Quick Test Guide - Native Decline Detection

## 📋 Pre-Test Checklist

- [ ] Cloud function deployed ✅ (Already done)
- [ ] MainApplication.kt created ✅ (Just implemented)
- [ ] build.gradle.kts updated ✅ (Just implemented)
- [ ] MainActivity.kt updated ✅ (Just implemented)

---

## 🔨 Build & Install

```bash
# Clean and build
flutter clean
flutter pub get
flutter build apk --release

# Install on BOTH test devices
adb -s DEVICE_A_ID install build/app/outputs/flutter-apk/app-release.apk
adb -s DEVICE_B_ID install build/app/outputs/flutter-apk/app-release.apk
```

---

## 🧪 Test Scenarios

### **Test 1: App Open (Should work 100%)**

**Device A (Caller)**:
1. Open app
2. Make call to Device B

**Device B (Callee)**:
1. App is open and visible
2. Full-screen CallKit appears
3. **Tap "Decline"**

**Expected Result**:
- ✅ Device A sees "Call Declined" in **< 2 seconds**
- ✅ Device A navigates away from ActiveCallScreen
- ✅ No persistent notification on Device A

---

### **Test 2: App Minimized (Should work 100%)**

**Device A (Caller)**:
1. Open app
2. Make call to Device B

**Device B (Callee)**:
1. Minimize app to home screen
2. CallKit notification appears
3. **Tap "Decline" in notification**

**Expected Result**:
- ✅ Device A sees "Call Declined" in **< 2 seconds**

---

### **Test 3: Phone Locked (Should work 100%)**

**Device A (Caller)**:
1. Open app
2. Make call to Device B

**Device B (Callee)**:
1. Lock phone
2. CallKit lockscreen notification appears
3. **Tap "Decline"**

**Expected Result**:
- ✅ Device A sees "Call Declined" in **< 2 seconds**

---

### **Test 4: App Killed (Should work 80-90%)**

**Device A (Caller)**:
1. Open app
2. Make call to Device B

**Device B (Callee)**:
1. Open app
2. **Swipe app from recents** (force kill)
3. CallKit notification appears
4. **Tap "Decline"**

**Expected Result**:
- ✅ **90% of time**: Device A sees "Call Declined" in **< 5 seconds**
- ⚠️ **10% of time**: Device A sees "No Answer" after **60 seconds** (cloud function timeout)

---

## 📱 How to Monitor Logs

### **Device B (Callee - The one declining)**

```bash
# Watch for MainApplication logs
adb logcat | grep "ZealChat.MainApplication"
```

**What to look for**:
```
🔔 Native CallKit Event Received!
Event: DECLINE
❌ DECLINE event detected!
✅ Decline sent to Flutter successfully
```

---

### **Device A (Caller - The one waiting)**

```bash
# Watch for call ended notification
adb logcat | grep -E "FCM|CallKit|ActiveCallScreen"
```

**What to look for**:
```
📞 [FCM] Call ended notification received
📞 [FCM] Status: declined, Reason: declined
🌐 [CallKit] SERVER CALL ENDED EVENT
✅ [ActiveCallScreen] Foreground service stopped
```

---

## ✅ Success Criteria

### **Immediate Success (Native Callback Working)**
- Device B logs show: "DECLINE event detected"
- Device B logs show: "Decline sent to Flutter successfully"
- Device A sees "Call Declined" within 2-5 seconds
- No persistent notification on Device A

### **Fallback Success (Cloud Function Working)**
- Device B logs show: Nothing (race condition)
- After 60 seconds: Device A sees "No Answer"
- Cloud function logs show: "Sent call ended notification to caller"

---

## ❌ Failure Scenarios

### **Total Failure**
- Device B declines
- Device A still in ActiveCallScreen after 65 seconds
- No "Call Declined" or "No Answer" message

**What to check**:
1. Cloud function deployed? `firebase functions:list`
2. Firestore updated? Check `calls/{callId}/status`
3. FCM tokens valid? Check `profiles/{userId}/fcm_token`

---

## 🎯 Quick Success Test (2 minutes)

1. **Install** app on both devices
2. **Device A**: Open app, call Device B
3. **Device B**: Keep app open, tap "Decline"
4. **Device A**: Should see "Call Declined" in < 2 seconds

**If this works** ✅:
- Native callback is working
- Cloud function is working
- Everything is good!

**If this fails** ❌:
- Check logs on both devices
- Verify MainApplication is registered
- Rebuild and reinstall

---

## 📊 Performance Targets

| Scenario | Expected Success Rate | Expected Time |
|----------|----------------------|---------------|
| App Open | 100% ✅ | < 2 seconds |
| App Background | 100% ✅ | < 2 seconds |
| Phone Locked | 100% ✅ | < 2 seconds |
| App Killed | 80-90% ✅ | < 5 seconds |
| Cloud Fallback | 100% ✅ | 60 seconds |

---

## 🐛 Common Issues

### Issue 1: "MainApplication onCreate not called"
**Fix**: Check manifestPlaceholders in build.gradle.kts

### Issue 2: "Flutter engine not available"
**Expected**: This is the race condition - cloud function will handle it

### Issue 3: "Room name is null"
**Fix**: Check FCM notification includes 'room_name' in extra data

### Issue 4: No logs at all
**Fix**: Verify adb is connected to correct device

---

## 🎉 What Success Looks Like

```
╔════════════════════════════════════════════════════════╗
║                   DEVICE B (Callee)                    ║
║                                                        ║
║  Incoming Call from Device A                           ║
║  ┌──────────────────────────────────────────────┐    ║
║  │  👤 Device A                                  │    ║
║  │  📞 Voice Call                                │    ║
║  │                                               │    ║
║  │  [ ✅ Answer ]          [ ❌ Decline ]       │    ║
║  └──────────────────────────────────────────────┘    ║
║                        ↓                               ║
║                  User taps Decline                     ║
╚════════════════════════════════════════════════════════╝

                         ⚡ < 2 seconds ⚡

╔════════════════════════════════════════════════════════╗
║                   DEVICE A (Caller)                    ║
║                                                        ║
║  Active Call Screen                                    ║
║  ┌──────────────────────────────────────────────┐    ║
║  │                                               │    ║
║  │  ❌ Call Declined                            │    ║
║  │                                               │    ║
║  │  [Navigates back to chats]                   │    ║
║  └──────────────────────────────────────────────┘    ║
║                                                        ║
║  ✅ No persistent notification                         ║
╚════════════════════════════════════════════════════════╝
```

---

**Ready to test!** 🚀

Just run:
```bash
flutter clean && flutter build apk --release
```

Then install on both devices and follow Test 1 above.
