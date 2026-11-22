# Android 14+ Compatibility Guide for ZealChat

## Critical Android Compatibility Issues (Android 14+/API 34+)

This document covers three major compatibility requirements that can cause crashes on Android 14+ devices (including Android 17 on Google Pixel):

---

## 1. FOREGROUND SERVICE TYPE REQUIREMENT (Android 14+)

### Problem
Starting with Android 14 (API level 34), **all foreground services MUST declare explicit service types**. If not declared, the app will throw `MissingForegroundServiceTypeException` and crash.

### Official Documentation
[Android Developer Docs: Foreground Service Types Required](https://developer.android.com/about/versions/14/changes/fgs-types-required)

### What Changed
- Android 10 introduced `android:foregroundServiceType` as optional
- **Android 14 made it MANDATORY** for all apps targeting API 34+
- Each service type requires a specific permission

### Available Service Types
```
camera, connectedDevice, dataSync, health, location, 
mediaPlayback, mediaProjection, microphone, phoneCall, 
remoteMessaging, shortService, specialUse, systemExempted
```

### For VoIP/Call Apps (like ZealChat)

#### Required Declaration in AndroidManifest.xml:
```xml
<!-- 1. Declare the permissions -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_PHONE_CALL" />

<!-- Optional but recommended for calls -->
<uses-permission android:name="android.permission.MANAGE_OWN_CALLS" />
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />

<application>
    <!-- 2. Declare service type in service definition -->
    <service
        android:name="com.pravera.flutter_foreground_task.service.ForegroundService"
        android:foregroundServiceType="phoneCall"
        android:exported="false"
        android:stopWithTask="true" />
</application>
```

#### Runtime Requirements for `phoneCall` Type:
At least ONE of these must be true:
1. App declares `MANAGE_OWN_CALLS` permission in manifest
2. App is the default dialer app (has `ROLE_DIALER` role)

### Other Service Types Relevant to VoIP Apps:

#### `microphone` Type (for audio calls):
```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_MICROPHONE" />
```
**Runtime requirement:** Must have `RECORD_AUDIO` permission granted

#### `camera` Type (for video calls):
```xml
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_CAMERA" />
```
**Runtime requirement:** Must have `CAMERA` permission granted

### Starting Foreground Service (Code):
```kotlin
// Use ServiceCompat.startForeground() from androidx-core 1.12+
ServiceCompat.startForeground(
    serviceId,
    notification,
    ServiceInfo.FOREGROUND_SERVICE_TYPE_PHONE_CALL
)
```

### Common Errors:
```
MissingForegroundServiceTypeException: Starting FGS without 
a type android.app.MissingForegroundServiceTypeException
```

**Fix:** Add `android:foregroundServiceType="phoneCall"` to service in manifest

---

## 2. PENDINGINTENT MUTABILITY FLAGS (Android 12+/API 31+)

### Problem
Starting with Android 12 (API 31), **ALL PendingIntents MUST explicitly specify mutability flags**. Missing flags cause `IllegalArgumentException` crash.

### Official Requirement
Every `PendingIntent` created in Android 12+ MUST include either:
- `FLAG_IMMUTABLE` (recommended for most cases)
- `FLAG_MUTABLE` (only for inline replies, bubbles, or modifiable intents)

### Error Message:
```
java.lang.IllegalArgumentException: com.zealchat.com: 
Targeting S+ (version 31 and above) requires that one of 
FLAG_IMMUTABLE or FLAG_MUTABLE be specified when creating a PendingIntent.
```

### Flutter CallKit Incoming Issue
The `flutter_callkit_incoming` plugin may create PendingIntents without proper flags on older versions.

### Solution for Flutter Apps:

#### Check Plugin Version:
Ensure `flutter_callkit_incoming` is updated to latest version (2.0.0+) which includes Android 12+ fixes:

```yaml
# pubspec.yaml
dependencies:
  flutter_callkit_incoming: ^2.0.0  # Or latest
```

#### Manual Fix (if using custom notification code):

**WRONG (Causes crash on Android 12+):**
```kotlin
val pendingIntent = PendingIntent.getActivity(
    context,
    requestCode,
    intent,
    PendingIntent.FLAG_UPDATE_CURRENT  // Missing mutability flag
)
```

**CORRECT:**
```kotlin
val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
} else {
    PendingIntent.FLAG_UPDATE_CURRENT
}

val pendingIntent = PendingIntent.getActivity(
    context,
    requestCode,
    intent,
    flags
)
```

### When to Use FLAG_MUTABLE:
Only for:
- Notification actions with inline reply
- Notification bubbles
- Intents that need to be modified after creation

For call notifications, **always use `FLAG_IMMUTABLE`**.

### Common Locations to Check:
1. Notification creation (FCM, local notifications)
2. AlarmManager intents
3. CallKit notification actions (accept/decline buttons)
4. Widget intents
5. Broadcast receiver intents

---

## 3. POST_NOTIFICATIONS PERMISSION (Android 13+/API 33+)

### Problem
Starting with Android 13 (API 33), **notifications require runtime permission**. Apps cannot show notifications without user consent.

### Official Documentation
[Android Developer Docs: Notification Runtime Permission](https://developer.android.com/develop/ui/compose/notifications/notification-permission)

### What Changed
- **Before Android 13:** Notifications enabled by default
- **Android 13+:** `POST_NOTIFICATIONS` permission required
- **Default state:** Notifications **OFF** for newly installed apps

### Implementation Steps:

#### 1. Declare Permission in AndroidManifest.xml:
```xml
<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
```

#### 2. Request Permission at Runtime (Flutter):
```dart
import 'package:permission_handler/permission_handler.dart';

Future<void> requestNotificationPermission() async {
  if (Platform.isAndroid) {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    
    // Android 13+ requires runtime permission
    if (androidInfo.version.sdkInt >= 33) {
      final status = await Permission.notification.request();
      
      if (status.isGranted) {
        print('✅ Notification permission granted');
      } else if (status.isDenied) {
        print('❌ Notification permission denied');
        // Show rationale and ask again
      } else if (status.isPermanentlyDenied) {
        print('⚠️ Permission permanently denied - open settings');
        await openAppSettings();
      }
    }
  }
}
```

#### 3. Check Permission Status Before Showing Notifications:
```dart
Future<bool> canShowNotifications() async {
  if (Platform.isAndroid) {
    final androidInfo = await DeviceInfoPlugin().androidInfo;
    if (androidInfo.version.sdkInt >= 33) {
      return await Permission.notification.isGranted;
    }
  }
  return true; // Pre-Android 13 or iOS
}
```

### Best Practices:

#### ✅ DO:
1. **Request in context:** Ask when user performs an action that requires notifications (e.g., "Enable call notifications")
2. **Explain why:** Show a rationale before requesting
3. **Delay request:** Don't ask immediately on first launch - let users explore app first
4. **One-time request:** Don't spam users with repeated requests

#### ❌ DON'T:
1. Don't request on app launch without context
2. Don't assume permission is granted
3. Don't send notifications before checking permission

### User Actions & Results:

| User Action | Result | Can Send Notifications? |
|------------|--------|------------------------|
| Tap "Allow" | Permission granted | ✅ Yes |
| Tap "Don't Allow" | Permission denied | ❌ No (except exemptions) |
| Swipe away dialog | No change | ❌ No (if never granted before) |

### Exemptions (No Permission Required):
These notification types work WITHOUT `POST_NOTIFICATIONS`:
1. **Media session notifications** (MediaStyle)
2. **Self-managed phone calls** (apps with `MANAGE_OWN_CALLS` + ConnectionService)
3. **Foreground service notifications** (shown in Task Manager, not notification drawer)

### App Upgrade Scenario:
If user upgrades from Android 12 to Android 13:
- **Permission auto-granted** if:
  - App had notification channel created
  - User hadn't disabled notifications
- **Permission stays denied** if:
  - User disabled notifications on Android 12

---

## COMPLETE IMPLEMENTATION CHECKLIST FOR ZEALCHAT

### ✅ AndroidManifest.xml Requirements:
```xml
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    
    <!-- Foreground Service Permissions (Issue #1) -->
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_PHONE_CALL" />
    
    <!-- Notification Permission (Issue #3) -->
    <uses-permission android:name="android.permission.POST_NOTIFICATIONS" />
    
    <!-- Call-related permissions -->
    <uses-permission android:name="android.permission.MANAGE_OWN_CALLS" />
    <uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />
    <uses-permission android:name="android.permission.SYSTEM_ALERT_WINDOW" />
    
    <!-- Audio/Video permissions -->
    <uses-permission android:name="android.permission.RECORD_AUDIO" />
    <uses-permission android:name="android.permission.CAMERA" />
    <uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
    
    <application>
        <!-- Foreground Service Declaration (Issue #1) -->
        <service
            android:name="com.pravera.flutter_foreground_task.service.ForegroundService"
            android:foregroundServiceType="phoneCall"
            android:exported="false"
            android:stopWithTask="true" />
            
        <!-- CallKit Service (if separate) -->
        <service
            android:name="com.hiennv.flutter_callkit_incoming.service.CallkitService"
            android:foregroundServiceType="phoneCall"
            android:exported="false" />
    </application>
</manifest>
```

### ✅ Flutter Code Requirements:

#### 1. Request Notification Permission (Android 13+):
```dart
// Call this BEFORE showing any notifications
await requestNotificationPermission();
```

#### 2. Check Permission Before Starting Foreground Service:
```dart
Future<void> startCallService() async {
  // Check notification permission first
  if (!await canShowNotifications()) {
    await requestNotificationPermission();
  }
  
  // Start foreground service
  await FlutterForegroundTask.startService(
    notificationTitle: 'Incoming Call',
    notificationText: 'Call from ...',
  );
}
```

#### 3. Update Plugin Dependencies:
```yaml
dependencies:
  flutter_callkit_incoming: ^2.0.0  # Android 12+ compatible
  permission_handler: ^11.0.0       # For POST_NOTIFICATIONS
  device_info_plus: ^10.0.0         # Check Android version
```

---

## DEBUGGING ANDROID 17 CRASH

### Get Crash Logs from Pixel Device:

#### Method 1: ADB Logcat (if device connected):
```bash
adb logcat *:E | grep -i "zealchat\|exception\|crash"
```

#### Method 2: Android Studio Logcat:
1. Connect Pixel device
2. Open Android Studio > Logcat
3. Filter by package: `com.zealchat.com`
4. Look for red error lines

#### Method 3: Google Play Console Crash Reports:
If app is distributed via Play Store, crashes are auto-reported.

### Common Crash Patterns:

#### Crash 1: Missing Foreground Service Type
```
MissingForegroundServiceTypeException: 
Starting FGS without a type
```
**Fix:** Add `android:foregroundServiceType="phoneCall"` to service

#### Crash 2: PendingIntent Missing Flags
```
IllegalArgumentException: Targeting S+ requires FLAG_IMMUTABLE or FLAG_MUTABLE
```
**Fix:** Update `flutter_callkit_incoming` plugin or add flags manually

#### Crash 3: Notification Permission Denied
```
SecurityException: Permission Denial: notification from pid=...
```
**Fix:** Request `POST_NOTIFICATIONS` permission before showing notifications

---

## TESTING CHECKLIST

### Test on Android 14+ Device:
1. ✅ Fresh install (notifications OFF by default)
2. ✅ Accept incoming call when app is:
   - Foreground
   - Background
   - Terminated (killed)
3. ✅ Make outgoing call
4. ✅ Foreground service starts without crash
5. ✅ Full-screen intent shows on lock screen
6. ✅ Notification permission requested at appropriate time
7. ✅ App doesn't crash if permission denied

### Test Permission Scenarios:
1. ✅ Permission granted → Notifications work
2. ✅ Permission denied → No crash, graceful handling
3. ✅ Permission permanently denied → Show "Open Settings" option

---

## REFERENCES

1. [Android 14 Foreground Service Types Required](https://developer.android.com/about/versions/14/changes/fgs-types-required)
2. [Foreground Service Types Documentation](https://developer.android.com/develop/background-work/services/fgs/service-types)
3. [Android 13 Notification Permission](https://developer.android.com/develop/ui/compose/notifications/notification-permission)
4. [PendingIntent Best Practices](https://developer.android.com/reference/android/app/PendingIntent)
5. [flutter_callkit_incoming GitHub](https://github.com/hiennguyen92/flutter_callkit_incoming)

---

## SUMMARY

**For ZealChat to work on Android 14+ (including Pixel with Android 17):**

1. ✅ **AndroidManifest.xml** already has:
   - `FOREGROUND_SERVICE` permission ✅
   - `FOREGROUND_SERVICE_PHONE_CALL` permission ✅
   - `POST_NOTIFICATIONS` permission ✅
   - Service with `foregroundServiceType="phoneCall"` ✅

2. ⚠️ **Flutter Code needs:**
   - Runtime notification permission request (Android 13+)
   - Updated `flutter_callkit_incoming` plugin (for PendingIntent fix)
   - Permission checks before showing notifications

3. 🐛 **Crash on Pixel Android 17:**
   - Most likely: Missing runtime `POST_NOTIFICATIONS` permission
   - Possibly: Outdated plugin creating PendingIntent without flags
   - Need crash logs to confirm exact cause

**Next Steps:**
1. Get crash logs from Pixel device
2. Implement runtime notification permission request
3. Update `flutter_callkit_incoming` to latest version
4. Test on Android 14+ device
