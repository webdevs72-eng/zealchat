# Permission Audit: ZealChat on Android 17

## ✅ PERMISSIONS CURRENTLY HANDLED CORRECTLY

| Permission | Android 17 Status | ZealChat Implementation | Notes |
|-----------|-------------------|------------------------|-------|
| `INTERNET` | Required | ✅ Declared | OK |
| `RECORD_AUDIO` | Required (WIU) | ✅ Declared + runtime request | OK but needs WIU |
| `CAMERA` | Required (WIU) | ✅ Declared + runtime request | OK but needs WIU |
| `POST_NOTIFICATIONS` | **REQUIRED** | ✅ Declared, ⚠️ Requested too late | Need early request |
| `FOREGROUND_SERVICE` | Required | ✅ Declared | OK |
| `FOREGROUND_SERVICE_PHONE_CALL` | Required | ✅ Declared | OK |
| `READ_CONTACTS` | **RESTRICTED** | ✅ Declared | Need Play Console justification |
| `WRITE_CONTACTS` | Allowed | ✅ Declared | OK |
| `USE_FULL_SCREEN_INTENT` | Required | ✅ Declared | OK |

---

## ❌ PERMISSIONS MISSING FOR ANDROID 17

| Permission | Android 17 Requirement | Impact if Missing | Fix Priority |
|-----------|------------------------|-------------------|--------------|
| `ACCESS_LOCAL_NETWORK` | **NEW** - Required for LAN access | WebRTC connections fail | 🔴 **CRITICAL** |
| N/A (Use Telecom API) | **NEW** - Must use ConnectionService for WIU | Audio fails in background calls | 🔴 **BLOCKER** |

---

## 🚨 CRITICAL FINDINGS

### 1. **BLOCKER: No While-In-Use (WIU) Capabilities**

**Problem:**
```
Current: Generic Foreground Service (no WIU)
Result: Audio APIs FAIL when app starts from background
```

**Required:**
```
Must use: Android Telecom API (ConnectionService)
Grants: System-delegated WIU capabilities
Result: Audio works in background calls ✅
```

**Impact:** **App crashes or has no audio on incoming calls (Android 17)**

---

### 2. **CRITICAL: Missing ACCESS_LOCAL_NETWORK**

**Problem:**
```xml
<!-- ❌ NOT in AndroidManifest.xml -->
<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />
```

**Required for:**
- WebRTC peer connections
- STUN/TURN server connections
- HMS SDK local network access

**Impact:** **Video/audio calls may fail to establish connection**

---

### 3. **HIGH: POST_NOTIFICATIONS Requested Too Late**

**Problem:**
```dart
// Currently requested in call handlers
// But crash occurs BEFORE handlers are initialized
```

**Required:**
```dart
// Must request on app startup (main_screen.dart initState)
if (androidVersion >= 33) {
  await Permission.notification.request();
}
```

**Impact:** **App crashes when FCM tries to show notification without permission**

---

## 🔧 FIX CHECKLIST

### Immediate Fixes (Can Deploy Today):

- [x] **Add `ACCESS_LOCAL_NETWORK` permission to manifest**
  ```xml
  <uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />
  ```

- [x] **Request notification permission early**
  ```dart
  // In main_screen.dart initState()
  await _requestNotificationPermission();
  ```

- [ ] **Add HMS SDK ProGuard rules**
  ```proguard
  -keep class live.hms.** { *; }
  -keep class org.webrtc.** { *; }
  ```

### Long-term Fix (2-3 days work):

- [ ] **Migrate to Telecom API (ConnectionService)**
  - Replace `flutter_callkit_incoming` implementation
  - Use `androidx.core.telecom:telecom` library
  - Implement `ConnectionService` for WIU capabilities

---

## 📋 PLAY STORE REQUIREMENTS (Android 17+)

### Required Declarations:

1. **Foreground Service Types:**
   - ✅ Declared in Play Console: `phoneCall`

2. **Restricted Permissions:**
   - ⚠️ Need to declare: `READ_CONTACTS` usage justification
   - ⚠️ Need to declare: `ACCESS_LOCAL_NETWORK` usage justification

### Justification Template:

**READ_CONTACTS:**
```
ZealChat requires full contact access (not Contact Picker) because:
1. Automatic contact sync for messaging (all contacts at once)
2. Real-time contact name display for incoming calls
3. Call history with contact names
4. Contact-based chat list sorting
Contact Picker does not support bulk sync or background matching.
```

**ACCESS_LOCAL_NETWORK:**
```
ZealChat requires local network access for:
1. WebRTC peer-to-peer video/audio calls
2. STUN/TURN relay server connections
3. HMS (100ms) real-time communication SDK
Device pickers are insufficient for establishing RTC connections.
```

---

## 🧪 VERIFICATION STEPS

### Test on Android 17 Device:

1. **Permission Check:**
   ```bash
   adb shell dumpsys package com.zealchat.com | grep permission
   ```
   Look for: `ACCESS_LOCAL_NETWORK: granted=true`

2. **Audio Hardening Check:**
   ```bash
   adb shell dumpsys audio | grep AudioHardening
   ```
   Should show: `level: none` (WIU granted)
   
   If shows: `level: full` or `level: partial` = ❌ NO WIU

3. **Foreground Service Check:**
   ```bash
   adb shell dumpsys activity services | grep CallConnectionService
   ```
   Should show service running with Telecom binding

---

## 📊 ANDROID VERSION MATRIX

| Feature | Android 13 | Android 14 | Android 15 | Android 16 | **Android 17** |
|---------|-----------|-----------|-----------|-----------|--------------|
| `POST_NOTIFICATIONS` | Required | Required | Required | Required | **REQUIRED** |
| FGS Type | Required | Required | Required | Required | **Required + WIU** |
| `ACCESS_LOCAL_NETWORK` | - | - | - | - | **NEW REQUIRED** |
| Audio in Background | Allowed | Allowed | Allowed | Allowed | **BLOCKED without WIU** |
| `READ_CONTACTS` | Allowed | Allowed | Allowed | Allowed | **RESTRICTED** |
| OTP SMS Delay | None | None | None | None | **3 hours** |

---

## ⚠️ BREAKING CHANGES TIMELINE

| Date | Event | Impact |
|------|-------|--------|
| June 2026 | Android 17 released to Pixel | First users affected |
| Q3-Q4 2026 | Android 17 rollout to other OEMs | More users affected |
| **Mid-2027** | **Play Store requires API 37 target** | **MANDATORY FIXES** |

**Current ZealChat:** Targeting API 35 (Android 15)
**Must update to:** API 37 (Android 17) by mid-2027

---

## 🎯 PRIORITY ACTIONS

### This Week:
1. Get crash logs from Pixel user
2. Add `ACCESS_LOCAL_NETWORK` permission
3. Move notification permission request to app startup
4. Add HMS ProGuard rules
5. Build and test on Android 17 emulator

### Next 2 Weeks:
1. Research Telecom API implementation
2. Create ConnectionService for VoIP calls
3. Test WIU capabilities on Android 17
4. Prepare Play Console declarations

### Before Play Store Update:
1. Complete Telecom API migration
2. Test on real Android 17 device (Pixel)
3. Submit permission justifications
4. Update target SDK to 37

---

## 📝 CONCLUSION

**Current State:**
- ⚠️ App works on Android 13-16
- ❌ **Crashes on Android 17** (Pixel)
- 🔴 **Missing 2 critical requirements**

**After Fixes:**
- ✅ App works on Android 13-17
- ✅ Ready for Play Store API 37 requirement (mid-2027)
- ✅ Future-proof for Android 18+

**Estimated Fix Time:**
- Quick fixes: 1 day
- Telecom migration: 2-3 days
- Testing: 1-2 days
- **Total: 1 week**
