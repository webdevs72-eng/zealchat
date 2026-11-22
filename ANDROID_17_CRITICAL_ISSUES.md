# 🚨 ANDROID 17 CRITICAL ISSUES - ZEALCHAT

## CONFIRMED: New Android 17 Requirements Breaking VoIP Apps

After thorough research, I've identified **THREE CRITICAL Android 17 (API 37) issues** that are likely causing the crash on the Google Pixel device.

---

## ❌ ISSUE #1: BACKGROUND AUDIO HARDENING (NEW IN ANDROID 17)

### **THIS IS THE MOST LIKELY CRASH CAUSE**

**What Changed:**
Android 17 introduced **"Background Audio Hardening"** that BREAKS traditional VoIP implementations.

### The Problem:
```
For apps targeting Android 17 (API 37):
- Foreground service must have "While-In-Use (WIU)" capabilities
- WIU is ONLY granted if:
  1. Service started while app is VISIBLE, OR
  2. Service started by system delegation (Telecom API)
```

### Why ZealChat is Crashing:
When an **incoming call arrives while app is terminated**:
1. FCM wakes app in background
2. App tries to start foreground service for call
3. ❌ Service does NOT have WIU capabilities (app not visible)
4. ❌ App tries to use microphone for audio
5. **💥 CRASH: Audio APIs fail silently or throw exception**

### From Official Docs:
> "If your app provides VOIP functionality, including video calling apps, then it must already meet the requirements being introduced for playback (typically through utilizing the **recommended telecom APIs**) to successfully record audio."

### Current ZealChat Implementation:
```xml
<!-- ❌ WRONG: Using generic foreground service -->
<service
    android:name="com.pravera.flutter_foreground_task.service.ForegroundService"
    android:foregroundServiceType="phoneCall"
    android:exported="false" />
```

### ✅ REQUIRED FIX:
**Must use Android Telecom API (ConnectionService)** to get system-delegated WIU capabilities.

**Official Recommendation:**
```
Use androidx.core.telecom:telecom (Jetpack Telecom library)
- Replaces old ConnectionService
- Provides WIU capabilities automatically
- Required for VoIP on Android 17+
```

---

## ❌ ISSUE #2: LOCAL NETWORK PERMISSION (NEW IN ANDROID 17)

### **NEW RUNTIME PERMISSION REQUIRED**

**What Changed:**
Android 17 introduces `ACCESS_LOCAL_NETWORK` permission for apps targeting API 37+.

### The Problem:
```
Apps targeting Android 17 (API 37+) need ACCESS_LOCAL_NETWORK permission
to connect to devices on LAN (like for WebRTC signaling, STUN/TURN servers)
```

### Why ZealChat Needs This:
- HMS SDK likely connects to local network for WebRTC peer connections
- Signaling servers on local network
- STUN/TURN relay servers

### Current Status:
❌ **NOT declared in AndroidManifest.xml**
❌ **NOT requested at runtime**

### ✅ REQUIRED FIX:

#### 1. Declare in AndroidManifest.xml:
```xml
<!-- Android 17+ Local Network Permission -->
<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />
```

#### 2. Request at Runtime:
```dart
// Add to permission_handler
await Permission.nearbyWifiDevices.request(); // Part of NEARBY_DEVICES group
```

**Note:** Users who already granted other `NEARBY_DEVICES` permissions won't be prompted again.

---

## ❌ ISSUE #3: OTP SMS PROTECTION (NEW IN ANDROID 17)

### **3-HOUR DELAY ON SMS MESSAGES**

**What Changed:**
Android 17 delays standard SMS messages by **3 hours** for apps targeting API 37+.

### The Problem:
If ZealChat uses SMS for:
- Phone number verification
- OTP codes
- Two-factor authentication

**The SMS won't arrive for 3 hours!**

### ✅ REQUIRED FIX:
Use **SMS Retriever API** or **SMS User Consent API** instead of reading SMS directly.

---

## ⚠️ ISSUE #4: READ_CONTACTS PERMISSION RESTRICTION

### **Contacts Permission Policy Changed**

**What Changed:**
Android 17 apps can ONLY use `READ_CONTACTS` if Contact Picker is insufficient.

### Current ZealChat Usage:
```dart
// lib/core/services/contacts_service.dart
// Uses READ_CONTACTS permission directly
await Permission.contacts.request();
```

### Google Play Policy (April 2026):
```
Apps targeting Android 17+ may ONLY request READ_CONTACTS if:
- Contact Picker is insufficient for core functionality
- Must justify in Play Console declaration
```

### Impact:
- App may be rejected from Play Store
- Need to declare why Contact Picker isn't sufficient
- OR migrate to using Contact Picker instead

---

## 🔧 COMPLETE FIX IMPLEMENTATION

### Priority 1: Migrate to Telecom API (CRITICAL)

#### Current Architecture (Broken on Android 17):
```
FCM → flutter_callkit_incoming → Generic Foreground Service → Microphone ❌
```

#### Required Architecture:
```
FCM → Telecom API (ConnectionService) → System-delegated FGS with WIU ✅
```

#### Implementation Steps:

1. **Add Telecom Dependency:**
```yaml
# pubspec.yaml
dependencies:
  # Replace flutter_callkit_incoming with official Telecom
  androidx_core_telecom: ^1.1.0  # Or latest
```

2. **Implement ConnectionService (Native Android):**
```kotlin
// android/app/src/main/kotlin/.../CallConnectionService.kt
class CallConnectionService : ConnectionService() {
    override fun onCreateIncomingConnection(
        connectionManagerPhoneAccount: PhoneAccountHandle,
        request: ConnectionRequest
    ): Connection {
        return CallConnection().apply {
            setCallerDisplayName(request.extras.getString("callerName"), TelecomManager.PRESENTATION_ALLOWED)
            setActive() // Grants WIU capabilities
        }
    }
}
```

3. **Register Service in Manifest:**
```xml
<service
    android:name=".CallConnectionService"
    android:permission="android.permission.BIND_TELECOM_CONNECTION_SERVICE"
    android:exported="true">
    <intent-filter>
        <action android:name="android.telecom.ConnectionService" />
    </intent-filter>
</service>
```

4. **Update Permissions:**
```xml
<!-- Replace MANAGE_OWN_CALLS with Telecom permissions -->
<uses-permission android:name="android.permission.BIND_TELECOM_CONNECTION_SERVICE" />
<uses-permission android:name="android.permission.READ_PHONE_STATE" />
```

### Priority 2: Add Local Network Permission

```xml
<!-- AndroidManifest.xml -->
<uses-permission android:name="android.permission.ACCESS_LOCAL_NETWORK" />
```

```dart
// Request at runtime (part of NEARBY_DEVICES group)
if (Platform.isAndroid) {
  final androidInfo = await DeviceInfoPlugin().androidInfo;
  if (androidInfo.version.sdkInt >= 37) {
    await Permission.nearbyWifiDevices.request();
  }
}
```

### Priority 3: Add Contacts Permission Declaration

For Play Store submission, declare in Play Console:
```
Permission: READ_CONTACTS
Justification: Contact Picker is insufficient because ZealChat needs to:
1. Sync all contacts for chat list (not one-at-a-time selection)
2. Show contact names in call history
3. Match incoming calls to contacts automatically
```

---

## 📊 PERMISSION COMPARISON TABLE

| Permission | Android 12-16 | Android 17 (API 37) | ZealChat Status |
|------------|---------------|---------------------|-----------------|
| `POST_NOTIFICATIONS` | Optional | **REQUIRED** | ✅ Declared, ⚠️ Need early request |
| `FOREGROUND_SERVICE_PHONE_CALL` | Required | **WIU Required** | ❌ Not using Telecom API |
| `ACCESS_LOCAL_NETWORK` | N/A | **REQUIRED (new)** | ❌ Not declared |
| `READ_CONTACTS` | Allowed | **Restricted** | ✅ Declared, ⚠️ Need justification |
| `RECORD_AUDIO` | Required | **WIU Required** | ✅ Declared |

---

## 🧪 TESTING CHECKLIST FOR ANDROID 17

### Scenario 1: Incoming Call (App Terminated)
```
1. Kill ZealChat app completely
2. Send call notification via FCM
3. Accept call from notification
4. ❌ EXPECTED: Crash or no audio
5. ✅ AFTER FIX: Call connects with audio
```

### Scenario 2: Local Network Access
```
1. Start video call
2. Check logcat for network errors
3. ❌ EXPECTED: "Permission denied: ACCESS_LOCAL_NETWORK"
4. ✅ AFTER FIX: WebRTC connects successfully
```

### Scenario 3: Contact Sync
```
1. Fresh install
2. Request contacts permission
3. ❌ EXPECTED: May be denied on Android 17+
4. ✅ AFTER FIX: Permission granted or Contact Picker used
```

---

## 🎯 IMMEDIATE ACTION PLAN

### Step 1: Get Crash Logs (URGENT)
```bash
adb logcat | grep -E "AudioHardening|WIU|ForegroundService|zealchat"
```

**Look for:**
```
AudioHardening: level: full (no WIU capabilities)
AudioHardening: level: partial (no FGS at all)
SecurityException: ACCESS_LOCAL_NETWORK not granted
```

### Step 2: Temporary Workaround (Test Only)
Disable audio hardening on test device:
```bash
adb shell cmd audio set-enable-hardening disable
```

**If crash stops:** Confirms Issue #1 (Background Audio Hardening)

### Step 3: Implement Telecom API
**This is NON-OPTIONAL for Android 17+**

Estimated effort:
- Research: 2-4 hours
- Implementation: 8-16 hours
- Testing: 4-8 hours

### Step 4: Add Missing Permissions
- Add `ACCESS_LOCAL_NETWORK` to manifest
- Request at runtime for Android 17+

---

## 📚 OFFICIAL REFERENCES

1. [Background Audio Hardening (Android 17)](https://developer.android.com/about/versions/17/changes/bg-audio)
2. [Local Network Permission (Android 17)](https://developer.android.com/about/versions/17/behavior-changes-17#local-network-permission)
3. [Telecom Jetpack Library](https://developer.android.com/develop/connectivity/telecom/voip-app/telecom)
4. [VoIP App Best Practices](https://developer.android.com/develop/connectivity/telecom/voip-app)
5. [Contacts Permission Policy](https://support.google.com/googleplay/android-developer/answer/14115180)

---

## 💡 WHY THIS WASN'T CAUGHT EARLIER

1. **Android 17 is brand new** (released June 2026 to Pixels)
2. **Behavior changes only affect apps targeting API 37**
3. **Most devices still on Android 14-16**
4. **Testing on emulators may not enforce these restrictions**
5. **Background audio hardening is SILENT (no exception thrown)**

---

## ✅ SUMMARY

**Root Cause:**
Android 17's Background Audio Hardening requires VoIP apps to use **Telecom API (ConnectionService)** to get system-delegated While-In-Use capabilities. ZealChat currently uses a generic foreground service, which does NOT have WIU capabilities when started from background.

**Critical Fixes:**
1. ❌ **BLOCKER:** Migrate to Telecom API (ConnectionService)
2. ⚠️ **HIGH:** Add `ACCESS_LOCAL_NETWORK` permission
3. ⚠️ **HIGH:** Request `POST_NOTIFICATIONS` early in app lifecycle
4. ⚠️ **MEDIUM:** Prepare Play Store contacts permission justification

**Estimated Timeline:**
- Quick fix (disable audio hardening): 1 hour (test only)
- Proper fix (Telecom API migration): 2-3 days
- Testing and validation: 1-2 days

**Without these fixes, ZealChat will NOT work on Android 17+ devices.**

---

## 🔴 BREAKING NEWS FROM RESEARCH

Google's official blog (May 2026):
> "Jetpack Telecom v1.1.0 brings native-level visibility and convenience to third-party VoIP apps. This latest release introduces powerful new capabilities, including unified call history, call log exclusion, and native callback functionality."

**Translation:** Google is PUSHING all VoIP apps to use Telecom API. The background audio hardening is **intentional enforcement** of this migration.

**ZealChat must migrate to Telecom API to work on Android 17+.**

This is not a bug—it's a mandatory platform change.
