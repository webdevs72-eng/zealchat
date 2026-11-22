# Android 17 (Pixel) Crash Analysis & Fix

## Current Status

### ✅ What's Already Correct in ZealChat:

1. **AndroidManifest.xml** (verified):
   - ✅ `FOREGROUND_SERVICE` permission declared
   - ✅ `FOREGROUND_SERVICE_PHONE_CALL` permission declared  
   - ✅ `POST_NOTIFICATIONS` permission declared
   - ✅ Foreground service has `android:foregroundServiceType="phoneCall"`
   - ✅ `MANAGE_OWN_CALLS` permission declared (required for phoneCall type)

2. **Plugin Versions** (verified):
   - ✅ `flutter_callkit_incoming: ^2.0.0+2` (latest, Android 12+ compatible)
   - ✅ Includes PendingIntent FLAG_IMMUTABLE fixes

3. **Runtime Permissions** (verified):
   - ✅ App requests `Permission.notification` at runtime
   - ✅ Located in `hms_call_handler.dart` and `call_handler.dart`

### ❌ Potential Issues Causing Crash:

Based on research, the "ZealChat keeps stopping" error on Android 17 is likely caused by:

## Issue 1: Permission Request Timing (HIGH PROBABILITY)

**Problem:** App may crash if it tries to show a notification BEFORE requesting permission on Android 13+.

**Current Code Flow:**
```
App starts → Splash → Main Tab → FCM receives call → Show notification ❌ CRASH
```

**Issue:** If user hasn't granted notification permission yet, the app crashes when trying to show the call notification.

**Fix:** Request notification permission early in app lifecycle.

---

## Issue 2: Full Screen Intent Permission (Android 14+)

**Problem:** Android 14+ requires explicit permission for full-screen intents (call UI that shows over lock screen).

**New Permission Required:**
```xml
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
```

**Status:** ✅ Already declared in AndroidManifest.xml

**But:** On Android 14+, this permission is NOT auto-granted. User must manually enable it in Settings.

**Impact:** If not granted:
- Call notification shows in notification tray only
- Does NOT show full-screen call UI on locked screen
- May cause app to crash when trying to launch full-screen intent

---

## Issue 3: ProGuard Rules for HMS SDK

**Problem:** Release builds use code obfuscation (ProGuard/R8). HMS SDK classes might be stripped, causing crashes.

**Current Status:** ProGuard rules exist but may be missing HMS-specific rules.

**Needed:** Ensure HMS SDK classes are preserved.

---

## FIXES TO IMPLEMENT

### Fix 1: Request Notification Permission on App Start (CRITICAL)

Update `lib/app/main_screen.dart` to request permission immediately:

```dart
@override
void initState() {
  super.initState();
  _currentIndex = widget.initialIndex;

  WidgetsBinding.instance.addPostFrameCallback((_) async {
    if (!mounted) return;
    
    // 🔥 REQUEST NOTIFICATION PERMISSION FIRST (Android 13+)
    await _requestNotificationPermission();
    
    // Then initialize other services
    _pushService.init();
    
    // ... rest of initialization
  });
}

Future<void> _requestNotificationPermission() async {
  if (Platform.isAndroid) {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    
    // Android 13+ requires runtime permission
    if (androidInfo.version.sdkInt >= 33) {
      final status = await Permission.notification.status;
      
      if (!status.isGranted) {
        appLogger.i('📱 Requesting notification permission (Android 13+)');
        final result = await Permission.notification.request();
        
        if (result.isGranted) {
          appLogger.i('✅ Notification permission granted');
        } else if (result.isDenied) {
          appLogger.w('⚠️ Notification permission denied');
          // Show rationale dialog
        } else if (result.isPermanentlyDenied) {
          appLogger.w('⚠️ Notification permission permanently denied');
          // Show "Open Settings" dialog
        }
      } else {
        appLogger.i('✅ Notification permission already granted');
      }
    }
  }
}
```

### Fix 2: Add HMS SDK ProGuard Rules

Update `android/app/proguard-rules.pro` to add HMS-specific rules:

```proguard
# 100ms HMS SDK
-keep class live.hms.** { *; }
-keep interface live.hms.** { *; }
-keep enum live.hms.** { *; }
-dontwarn live.hms.**

# HMS SDK dependencies
-keep class org.webrtc.** { *; }
-dontwarn org.webrtc.**

# HMS SDK models and data classes
-keepclassmembers class * {
    @live.hms.** <fields>;
    @live.hms.** <methods>;
}

# Keep HMS SDK callbacks and listeners
-keep class * extends live.hms.video.sdk.models.HMSPeer { *; }
-keep class * implements live.hms.video.sdk.listeners.** { *; }

# Preserve HMS SDK annotations
-keepattributes *Annotation*,Signature,Exception

# Keep native methods for HMS
-keepclasseswithmembernames class * {
    native <methods>;
}
```

### Fix 3: Check Full Screen Intent Permission (Android 14+)

Add permission check before showing call UI:

```dart
Future<bool> canShowFullScreenIntent() async {
  if (Platform.isAndroid) {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    
    // Android 14+ requires explicit permission
    if (androidInfo.version.sdkInt >= 34) {
      // Check if permission is granted
      final status = await Permission.systemAlertWindow.status;
      
      if (!status.isGranted) {
        appLogger.w('⚠️ Full-screen intent permission not granted (Android 14+)');
        appLogger.w('   User must manually enable in Settings > Apps > ZealChat > Display over other apps');
        return false;
      }
    }
  }
  return true;
}
```

### Fix 4: Add Graceful Crash Handling

Wrap call notification code in try-catch:

```dart
Future<void> showIncomingCall({...}) async {
  try {
    // Check permissions first
    if (Platform.isAndroid) {
      final notificationGranted = await Permission.notification.isGranted;
      if (!notificationGranted) {
        _logger.e('❌ Cannot show call: notification permission not granted');
        return;
      }
    }
    
    // Show call notification
    await FlutterCallkitIncoming.showCallkitIncoming(params);
    
  } catch (e, stackTrace) {
    _logger.e('❌ Error showing incoming call: $e');
    _logger.e('Stack trace: $stackTrace');
    
    // Fallback: show regular notification instead of full-screen
    await _showFallbackNotification();
  }
}
```

---

## DEBUGGING STEPS (For User with Pixel Device)

### Step 1: Enable USB Debugging on Pixel
```
Settings > About Phone > Tap "Build Number" 7 times
Settings > System > Developer Options > Enable USB Debugging
```

### Step 2: Connect Device and Get Crash Logs
```bash
# Connect Pixel via USB
adb devices

# Get real-time crash logs
adb logcat | grep -i "zealchat\|exception\|crash\|fatal"

# Or save to file
adb logcat > zealchat_crash_log.txt
```

### Step 3: Look for These Error Patterns

#### Pattern 1: Permission Denial
```
SecurityException: Permission Denial: 
android.permission.POST_NOTIFICATIONS not granted
```
**Fix:** Request notification permission before showing notifications

#### Pattern 2: Missing Foreground Service Type
```
MissingForegroundServiceTypeException: 
Starting FGS without a type
```
**Fix:** Already fixed (manifest has `foregroundServiceType="phoneCall"`)

#### Pattern 3: PendingIntent Crash
```
IllegalArgumentException: Targeting S+ requires 
FLAG_IMMUTABLE or FLAG_MUTABLE
```
**Fix:** Already fixed (plugin updated to 2.0.0+2)

#### Pattern 4: HMS SDK Class Not Found
```
ClassNotFoundException: live.hms.video.sdk.HMSSDKFactory
NoClassDefFoundError: Failed resolution of: Llive/hms/...
```
**Fix:** Add HMS ProGuard rules (Fix 2 above)

---

## IMMEDIATE ACTION PLAN

### Priority 1: Get Crash Logs (URGENT)
**Without crash logs, we're guessing.** Ask user to:
1. Enable USB debugging
2. Connect device
3. Run: `adb logcat > crash_log.txt`
4. Open app (it will crash)
5. Send `crash_log.txt` file

### Priority 2: Request Notification Permission Early
**Implementation:** Add `_requestNotificationPermission()` to `main_screen.dart` initState (Fix 1)

**Why:** Android 13+ crashes if app tries to show notification without permission

### Priority 3: Add HMS ProGuard Rules
**Implementation:** Update `proguard-rules.pro` with HMS rules (Fix 2)

**Why:** Release builds may strip HMS SDK classes causing crashes

### Priority 4: Test on Android 14+ Emulator
**Steps:**
1. Create Android 14 emulator (API 34)
2. Install release APK
3. Test incoming call when app is:
   - Foreground ✅
   - Background ✅
   - Terminated ❌ (likely crash point)

---

## ALTERNATIVE: DEBUG APK FOR BETTER LOGS

Build a **debug APK** that provides better crash information:

```bash
flutter build apk --debug --split-per-abi
```

**Debug APK Benefits:**
- Better stack traces
- More detailed error messages
- No ProGuard obfuscation
- Easier to diagnose crashes

**Send this to user** instead of release APK for testing.

---

## PERMISSION CHECK UTILITY (Add to Project)

Create `lib/core/utils/android_permission_helper.dart`:

```dart
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';

class AndroidPermissionHelper {
  static Future<int> getAndroidVersion() async {
    if (!Platform.isAndroid) return 0;
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    return androidInfo.version.sdkInt;
  }
  
  static Future<bool> hasNotificationPermission() async {
    final sdkVersion = await getAndroidVersion();
    
    // Android 13+ requires runtime permission
    if (sdkVersion >= 33) {
      return await Permission.notification.isGranted;
    }
    
    // Pre-Android 13: notifications enabled by default
    return true;
  }
  
  static Future<bool> requestNotificationPermission() async {
    final sdkVersion = await getAndroidVersion();
    
    // Android 13+ requires runtime permission
    if (sdkVersion >= 33) {
      final status = await Permission.notification.request();
      return status.isGranted;
    }
    
    return true;
  }
  
  static Future<void> showPermissionSettings() async {
    await openAppSettings();
  }
}
```

**Usage:**
```dart
// Before showing any notification
if (!await AndroidPermissionHelper.hasNotificationPermission()) {
  await AndroidPermissionHelper.requestNotificationPermission();
}
```

---

## SUMMARY

### Root Cause (Most Likely):
1. **Notification permission not granted** when app tries to show call notification
2. App crashes with `SecurityException`
3. Happens ONLY on Android 13+ (including Android 17 on Pixel)

### Why It Wasn't Caught in Testing:
- Emulator may have auto-granted permission
- Testing device upgraded from Android 12 (permission was auto-granted)
- Fresh install on Android 13+ has permission **OFF by default**

### Quick Fix:
1. Request `POST_NOTIFICATIONS` permission on app start
2. Check permission before showing call notification
3. Add proper error handling/fallbacks

### To Confirm:
**Need crash logs from Pixel device**

Run: `adb logcat | grep -i "zealchat"` while reproducing crash

---

## NEXT STEPS

1. ✅ Documentation created (this file + Android 14+ guide)
2. ⏳ Implement Fix 1 (notification permission request)
3. ⏳ Implement Fix 2 (HMS ProGuard rules)
4. ⏳ Get crash logs from user's Pixel device
5. ⏳ Test on Android 14+ emulator
6. ⏳ Build and send debug APK to user for testing

**Ready to implement fixes?**
