# Build and Test Guide - Flutter CallKit Implementation

## ✅ Code Changes Complete

All code changes for the `flutter_callkit_incoming` plugin have been implemented and are ready to test.

## 🔧 Current Build Issue: Java 17 Required

The build is failing because Gradle requires **Java 17** but cannot find it on your system.

### Error:
```
Cannot find a Java installation on your machine matching: {languageVersion=17}
```

## 📋 Solution: Install/Configure Java 17

### Option 1: Install Java 17 (Recommended)

1. **Download Java 17 JDK:**
   - **Eclipse Temurin (OpenJDK)**: https://adoptium.net/temurin/releases/?version=17
   - Choose: **Windows x64**, **JDK**, **Version 17** (LTS)
   - Download and run the `.msi` installer

2. **Verify Installation:**
   ```powershell
   java -version
   ```
   Should show: `openjdk version "17.0.x"`

3. **Set JAVA_HOME (if needed):**
   - Open System Properties → Environment Variables
   - Add new System Variable:
     - Name: `JAVA_HOME`
     - Value: `C:\Program Files\Eclipse Adoptium\jdk-17.x.x-hotspot`
   - Restart your terminal

### Option 2: Let Gradle Auto-Provision Java (Faster)

Add to `android/gradle.properties`:
```properties
org.gradle.java.installations.auto-download=true
```

Then Gradle will automatically download Java 17 on next build.

### Option 3: Configure Gradle Toolchain

Create/edit `android/settings.gradle.kts` and add:
```kotlin
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

plugins {
    id("dev.flutter.flutter-plugin-loader") version "1.0.0"
    id("com.android.application") version "8.1.0" apply false
    id("org.jetbrains.kotlin.android") version "1.9.10" apply false
}

// Auto-provision Java 17
java {
    toolchain {
        languageVersion.set(JavaLanguageVersion.of(17))
    }
}
```

## 🚀 Build Steps (After Java 17 is Configured)

### 1. Clean Previous Build
```powershell
flutter clean
flutter pub get
```

### 2. Build Release APK
```powershell
flutter build apk --release
```

### 3. Install on Device
```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

Or manually install the APK from:
```
build/app/outputs/flutter-apk/app-release.apk
```

## 🧪 Testing the Incoming Call Feature

### 1. Prepare Test Environment
- Open the web localhost caller interface
- Have your Android device ready with the app installed
- Ensure FCM is configured correctly (google-services.json in place)

### 2. Test Scenario 1: App in Foreground
1. Open ZealChat app on device
2. Stay on any screen
3. Trigger call from web caller
4. **Expected**: Native full-screen incoming call UI appears
5. Accept call → should navigate to Active Call Screen

### 3. Test Scenario 2: App in Background
1. Open ZealChat app
2. Press Home button (app goes to background)
3. Trigger call from web caller
4. **Expected**: Native full-screen incoming call UI appears over lock screen
5. Accept call → app opens and navigates to Active Call Screen

### 4. Test Scenario 3: App Killed (Most Important)
1. Force-stop the app:
   ```powershell
   adb shell am force-stop com.zealchat.com
   ```
2. Trigger call from web caller
3. **Expected**: Native full-screen incoming call UI appears (even though app was killed!)
4. Accept call → app launches and navigates to Active Call Screen

### 5. Check Logs
```powershell
adb logcat | Select-String "CallKit|flutter_callkit|FCM|ZealChat"
```

**Look for:**
- `✅ flutter_callkit_incoming call UI displayed`
- `📞 CallKit event: com.hiennv.flutter_callkit_incoming.ACTION_CALL_ACCEPT`
- `✅ Call accepted: [callId]`
- `✅ Navigated to /call/[callId]`

## 🎯 What Should Work

✅ **Native full-screen incoming call UI** (like WhatsApp/Telegram)  
✅ **Works when app is killed/background**  
✅ **Shows caller name, avatar, and call type**  
✅ **Accept button** → navigates to active call screen  
✅ **Decline button** → dismisses call  
✅ **Call timeout** → shows missed call notification  
✅ **Vibration and ringtone** on incoming call  

## 🔍 Troubleshooting

### Issue: "No full-screen UI, just notification"
**Cause:** Android 14+ requires explicit permission for full-screen intents

**Solution:** Add this to your app (already implemented in code):
```dart
await FlutterCallkitIncoming.requestFullIntentPermission();
```

### Issue: "Call doesn't work when app is killed"
**Cause:** FCM high-priority message not being sent or Firebase not configured

**Check:**
1. FCM payload includes `priority: 'high'` and `content_available: true`
2. `google-services.json` is in `android/app/`
3. Internet/WiFi is enabled on device

### Issue: "Event listener not firing"
**Cause:** Event names might be wrong

**Check:** The event listener in `main.dart` uses string literals:
- `'com.hiennv.flutter_callkit_incoming.ACTION_CALL_ACCEPT'`
- `'com.hiennv.flutter_callkit_incoming.ACTION_CALL_DECLINE'`

### Issue: "Build still fails with Java error"
**Solution:** Restart your terminal/IDE after installing Java 17, or use Option 2 (auto-provision).

## 📱 Alternative: Build Debug APK (Faster)

If release build is too slow for testing:
```powershell
flutter build apk --debug
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

Debug builds are faster but larger in size.

## 📊 Expected FCM Payload Format

Your backend should send:
```json
{
  "notification": {
    "title": "Incoming Call",
    "body": "John Doe is calling..."
  },
  "data": {
    "type": "incoming_call",
    "call_id": "unique-call-id",
    "caller_id": "user-id",
    "caller_name": "John Doe",
    "caller_avatar": "https://...",
    "call_type": "voice"
  },
  "priority": "high",
  "content_available": true,
  "android": {
    "priority": "high"
  }
}
```

## ✅ Summary

1. **Install Java 17** (see options above)
2. **Build APK**: `flutter build apk --release`
3. **Install**: `adb install -r build\app\outputs\flutter-apk\app-release.apk`
4. **Test**: Force-stop app, trigger call, see native full-screen UI
5. **Accept call** → should navigate to active call screen

The code is ready - you just need to configure Java 17 to build! 🚀
