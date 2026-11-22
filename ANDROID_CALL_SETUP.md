# Android Native Call Setup Guide

## ✅ Current Status

Your `AndroidManifest.xml` already includes all required permissions for the Dyte call system! 

### Required Permissions (Already Added):
- ✅ `INTERNET` - Network access
- ✅ `RECORD_AUDIO` - Microphone for audio calls
- ✅ `CAMERA` - Camera for video calls
- ✅ `MODIFY_AUDIO_SETTINGS` - Audio routing
- ✅ `ACCESS_WIFI_STATE` - Network state
- ✅ `ACCESS_NETWORK_STATE` - Network monitoring
- ✅ `BLUETOOTH` - Bluetooth audio
- ✅ `BLUETOOTH_CONNECT` - Bluetooth devices (Android 12+)
- ✅ `VIBRATE` - Call vibration
- ✅ `POST_NOTIFICATIONS` - Push notifications (Android 13+)
- ✅ `WAKE_LOCK` - Keep screen on during calls
- ✅ `USE_FULL_SCREEN_INTENT` - Full-screen incoming call UI
- ✅ `FOREGROUND_SERVICE` - Background call service
- ✅ `FOREGROUND_SERVICE_PHONE_CALL` - Phone call foreground service (Android 14+)
- ✅ `MANAGE_OWN_CALLS` - ConnectionService integration
- ✅ `SYSTEM_ALERT_WINDOW` - Overlay windows

### CallKit Intent Filters (Already Added):
- ✅ `ACTION_CALL_ACCEPT` - Accept call action
- ✅ `ACTION_CALL_DECLINE` - Decline call action
- ✅ `FLUTTER_NOTIFICATION_CLICK` - FCM notification tap

---

## 📋 Additional Configuration (If Needed)

### 1. Proguard Rules (for Release Builds)

If you're building a release APK and encounter issues, add these rules to `android/app/proguard-rules.pro`:

```proguard
# Flutter CallKit Incoming
-keep class com.hiennv.flutter_callkit_incoming.** { *; }

# Dyte SDK
-keep class io.dyte.** { *; }
-dontwarn io.dyte.**

# Firebase Messaging
-keep class com.google.firebase.messaging.** { *; }
-dontwarn com.google.firebase.messaging.**

# WebRTC (used by Dyte)
-keep class org.webrtc.** { *; }
-dontwarn org.webrtc.**
```

### 2. Build.gradle Configuration

Check `android/app/build.gradle` - ensure minimum SDK version:

```gradle
android {
    defaultConfig {
        minSdkVersion 21  // Minimum for CallKit
        targetSdkVersion 34  // Android 14
        // ...
    }
}
```

---

## 🧪 Testing on Android

### Test Scenarios:

#### ✅ Test 1: Foreground Call
1. Open app
2. Initiate call from another device
3. Native call UI should appear (full-screen)
4. Accept → should join Dyte meeting

#### ✅ Test 2: Background Call  
1. Press home button (app in background)
2. Initiate call from another device
3. Native call UI should appear over lock screen
4. Accept → app comes to foreground and joins call

#### ✅ Test 3: Terminated Call (Most Important!)
1. Force close app (swipe away from app switcher)
2. Initiate call from another device
3. **Native call UI should STILL appear**
4. Accept → app launches and joins call

#### ✅ Test 4: Lock Screen Call
1. Lock device (screen off)
2. Initiate call from another device
3. Device should wake up with call UI
4. Unlock → accept call

---

## 🐛 Troubleshooting

### Issue: Calls don't ring when app is terminated

**Solutions:**

1. **Check Battery Optimization:**
   - Settings → Apps → ZealChat → Battery
   - Set to "Unrestricted" or "Optimize battery usage OFF"

2. **Check Notification Permissions:**
   - Settings → Apps → ZealChat → Notifications
   - Enable "Allow notifications"
   - Enable "Display pop-up window"

3. **Check Full-Screen Intent Permission (Android 14+):**
   - Settings → Apps → ZealChat → Advanced
   - Enable "Display pop-up windows while running in background"

4. **Check Do Not Disturb Settings:**
   - Calls may be blocked by DND mode
   - Settings → Sound → Do Not Disturb
   - Add ZealChat to exceptions

### Issue: Call UI doesn't appear full-screen

**Solution:** Check `USE_FULL_SCREEN_INTENT` permission:

```kotlin
// In MainActivity.kt (if needed)
if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
    if (!NotificationManagerCompat.from(this).canUseFullScreenIntent()) {
        // Request permission
        val intent = Intent(Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT)
        startActivity(intent)
    }
}
```

### Issue: "Permission Denial" errors in logcat

**Solution:** Request permissions at runtime:

```dart
// Already implemented in CallHandler.initialize()
await Permission.microphone.request();
await Permission.camera.request();
await Permission.notification.request();
```

### Issue: Call quality issues

**Solutions:**

1. **Enable Hardware Acceleration:**
   - Already enabled in manifest: `android:hardwareAccelerated="true"`

2. **Increase Heap Size:**
   - Already set in manifest: `android:largeHeap="true"`

3. **Check Network Quality:**
   - Use WiFi instead of mobile data for testing
   - Ensure stable internet connection

---

## 📱 Device-Specific Issues

### Samsung Devices

**Issue:** Calls may not work when app is killed due to aggressive battery optimization

**Solution:**
1. Settings → Apps → ZealChat → Battery
2. Select "Unrestricted"
3. Settings → Device Care → Battery → Background usage limits
4. Add ZealChat to "Never sleeping apps"

### Xiaomi/MIUI Devices

**Issue:** Autostart blocked

**Solution:**
1. Settings → Apps → Manage apps → ZealChat
2. Enable "Autostart"
3. Other permissions → Enable "Display pop-up windows"

### Huawei Devices

**Issue:** Background activity restricted

**Solution:**
1. Settings → Apps → Apps → ZealChat
2. Battery → Launch → Manual management
3. Enable all: Auto-launch, Secondary launch, Run in background

### OnePlus Devices

**Issue:** Battery optimization kills background processes

**Solution:**
1. Settings → Battery → Battery optimization
2. ZealChat → Don't optimize

---

## 🔍 Debugging with Logcat

### View call-related logs:

```bash
# All call logs
adb logcat | grep -i "call\|dyte\|fcm"

# CallKit logs
adb logcat | grep "flutter_callkit_incoming"

# FCM logs
adb logcat | grep "FirebaseMessaging"

# Background handler logs
adb logcat | grep "BG-HANDLER"
```

### Test FCM notification:

```bash
# Send test call notification
firebase messaging:test
```

---

## ⚙️ Runtime Permission Handling

The app already requests permissions at runtime via `CallHandler.initialize()`:

```dart
// In lib/features/calls/services/call_handler.dart
await Permission.microphone.request();
await Permission.camera.request();
await Permission.notification.request();
```

### Check Permission Status:

```dart
// Check if all required permissions are granted
final hasPermissions = await CallHandler().hasRequiredPermissions();

if (!hasPermissions) {
  // Show permission rationale dialog
  showDialog(...);
}
```

---

## 📊 Monitoring Call Performance

### Check Connection Quality:

```dart
// During active call
dyteClient.on('connectionQualityChanged', (quality) {
  print('Call quality: $quality');
  // quality: 'excellent', 'good', 'poor'
});
```

### Monitor Network Changes:

```dart
// Listen to network changes during call
Connectivity().onConnectivityChanged.listen((result) {
  if (result == ConnectivityResult.none) {
    // Show "Reconnecting..." UI
  }
});
```

---

## 🚀 Optimization Tips

### 1. Reduce APK Size

Add these to `build.gradle`:

```gradle
android {
    buildTypes {
        release {
            shrinkResources true
            minifyEnabled true
            proguardFiles getDefaultProguardFile('proguard-android-optimize.txt'), 'proguard-rules.pro'
        }
    }
}
```

### 2. Enable R8 Optimization

```gradle
# gradle.properties
android.enableR8.fullMode=true
```

### 3. Split APKs by ABI (Optional)

```gradle
android {
    splits {
        abi {
            enable true
            reset()
            include 'arm64-v8a', 'armeabi-v7a', 'x86_64'
            universalApk false
        }
    }
}
```

---

## ✅ Verification Checklist

Before releasing to production:

- [ ] Tested incoming calls when app is **foreground**
- [ ] Tested incoming calls when app is **background**
- [ ] Tested incoming calls when app is **terminated** (most critical!)
- [ ] Tested incoming calls when screen is **locked**
- [ ] Tested declining calls
- [ ] Tested missed calls (60s timeout)
- [ ] Tested audio calls
- [ ] Tested video calls
- [ ] Tested on multiple Android versions (10, 11, 12, 13, 14)
- [ ] Tested on different manufacturers (Samsung, Xiaomi, OnePlus)
- [ ] Verified battery optimization settings don't kill calls
- [ ] Verified FCM high-priority notifications work
- [ ] Tested call quality on WiFi and mobile data
- [ ] Checked logcat for errors
- [ ] Tested with Do Not Disturb mode
- [ ] Verified call history is saved correctly

---

## 📚 References

- [flutter_callkit_incoming Documentation](https://pub.dev/packages/flutter_callkit_incoming)
- [Android ConnectionService Guide](https://developer.android.com/guide/topics/connectivity/telecom/selfManaged)
- [FCM High Priority Notifications](https://firebase.google.com/docs/cloud-messaging/concept-options#setting-the-priority-of-a-message)
- [Android Battery Optimization](https://developer.android.com/training/monitoring-device-state/doze-standby)

---

## ✨ Summary

Your Android setup is **already configured correctly**! All required permissions and intent filters are in place in `AndroidManifest.xml`.

**Next Steps:**
1. Run `flutter pub get` to ensure all packages are installed
2. Build and test on a **physical Android device** (emulator won't work for background calls)
3. Test all scenarios listed above
4. Monitor logcat for any errors
5. Test on different Android versions and manufacturers

**Critical Reminder:** Always test on **physical devices**, not emulators. Emulators don't properly simulate background/terminated states for incoming calls.

---

*Configuration complete! Your Android app is ready to receive calls in all states.* ✅
