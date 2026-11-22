# Android Native Setup for Incoming Calls

## Files to Create/Modify

### 1. Update AndroidManifest.xml

**File:** `android/app/src/main/AndroidManifest.xml`

Add these permissions at the top (before `<application>`):

```xml
<!-- Call permissions -->
<uses-permission android:name="android.permission.RECORD_AUDIO" />
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.MODIFY_AUDIO_SETTINGS" />
<uses-permission android:name="android.permission.BLUETOOTH" />
<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />

<!-- Full-screen intent for incoming calls (Android 10+) -->
<uses-permission android:name="android.permission.USE_FULL_SCREEN_INTENT" />

<!-- Wake device on incoming call -->
<uses-permission android:name="android.permission.WAKE_LOCK" />
<uses-permission android:name="android.permission.DISABLE_KEYGUARD" />
<uses-permission android:name="android.permission.TURN_SCREEN_ON" />

<!-- Foreground service for active calls -->
<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />
<uses-permission android:name="android.permission.FOREGROUND_SERVICE_PHONE_CALL" />

<!-- Vibration -->
<uses-permission android:name="android.permission.VIBRATE" />
```

Inside `<application>` tag, add:

```xml
<application>
    <!-- ... existing content ... -->
    
    <!-- Incoming Call Activity -->
    <activity
        android:name=".IncomingCallActivity"
        android:exported="true"
        android:launchMode="singleTop"
        android:showWhenLocked="true"
        android:turnScreenOn="true"
        android:excludeFromRecents="false"
        android:theme="@style/IncomingCallTheme" />
    
    <!-- Call Foreground Service -->
    <service
        android:name=".CallForegroundService"
        android:exported="false"
        android:foregroundServiceType="phoneCall" />
</application>
```

### 2. Create IncomingCallActivity.kt

**File:** `android/app/src/main/kotlin/com/zealchat/IncomingCallActivity.kt`

(Replace `com.zealchat` with your actual package name)

```kotlin
package com.zealchat.zealchat_flutter

import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Bundle
import android.view.WindowManager
import androidx.appcompat.app.AppCompatActivity
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.embedding.engine.dart.DartExecutor

class IncomingCallActivity : FlutterActivity() {
    
    companion object {
        const val EXTRA_CALL_ID = "call_id"
        const val EXTRA_CALLER_ID = "caller_id"
        const val EXTRA_CALLER_NAME = "caller_name"
        const val EXTRA_CALLER_AVATAR = "caller_avatar"
        const val EXTRA_CALL_TYPE = "call_type"
        
        fun createIntent(
            context: Context,
            callId: String,
            callerId: String,
            callerName: String,
            callerAvatar: String?,
            callType: String
        ): Intent {
            return Intent(context, IncomingCallActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or 
                        Intent.FLAG_ACTIVITY_CLEAR_TOP or
                        Intent.FLAG_ACTIVITY_NO_USER_ACTION
                
                putExtra(EXTRA_CALL_ID, callId)
                putExtra(EXTRA_CALLER_ID, callerId)
                putExtra(EXTRA_CALLER_NAME, callerName)
                putExtra(EXTRA_CALLER_AVATAR, callerAvatar)
                putExtra(EXTRA_CALL_TYPE, callType)
            }
        }
    }
    
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Show on lock screen
        showOnLockScreen()
    }
    
    private fun showOnLockScreen() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
            
            val keyguardManager = getSystemService(Context.KEYGUARD_SERVICE) as KeyguardManager
            keyguardManager.requestDismissKeyguard(this, null)
        } else {
            @Suppress("DEPRECATION")
            window.addFlags(
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_DISMISS_KEYGUARD
            )
        }
        
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
    
    override fun getInitialRoute(): String {
        val callId = intent.getStringExtra(EXTRA_CALL_ID) ?: return "/"
        val callerId = intent.getStringExtra(EXTRA_CALLER_ID) ?: ""
        val callerName = intent.getStringExtra(EXTRA_CALLER_NAME) ?: "Unknown"
        val callerAvatar = intent.getStringExtra(EXTRA_CALLER_AVATAR)
        val callType = intent.getStringExtra(EXTRA_CALL_TYPE) ?: "voice"
        
        // Navigate to incoming call screen with parameters
        return "/incoming-call?callId=$callId&callerId=$callerId&callerName=$callerName&callerAvatar=${callerAvatar ?: ""}&callType=$callType"
    }
    
    override fun onDestroy() {
        super.onDestroy()
        
        // Clear flags
        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
    }
}
```

### 3. Create styles.xml for IncomingCallTheme

**File:** `android/app/src/main/res/values/styles.xml`

Create or update this file:

```xml
<?xml version="1.0" encoding="utf-8"?>
<resources>
    <!-- Base application theme -->
    <style name="LaunchTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">@drawable/launch_background</item>
    </style>
    
    <!-- Incoming call theme - full screen over lock screen -->
    <style name="IncomingCallTheme" parent="@android:style/Theme.Black.NoTitleBar.Fullscreen">
        <item name="android:windowShowWhenLocked">true</item>
        <item name="android:windowTurnScreenOn">true</item>
        <item name="android:windowDisablePreview">true</item>
        <item name="android:windowIsTranslucent">false</item>
    </style>
    
    <!-- Normal activity theme -->
    <style name="NormalTheme" parent="@android:style/Theme.Light.NoTitleBar">
        <item name="android:windowBackground">?android:colorBackground</item>
    </style>
</resources>
```

### 4. Add Ringtone Sound

**File:** `android/app/src/main/res/raw/ringtone.mp3`

- Create folder: `android/app/src/main/res/raw/`
- Add your ringtone file as `ringtone.mp3` or `ringtone.ogg`
- File must be lowercase, no spaces

### 5. Update MainActivity.kt to Handle FCM Intents

**File:** `android/app/src/main/kotlin/com/zealchat/MainActivity.kt`

```kotlin
package com.zealchat.zealchat_flutter

import android.content.Intent
import android.os.Bundle
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity: FlutterActivity() {
    private val CHANNEL = "com.zealchat/incoming_call"
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showIncomingCall" -> {
                        val callId = call.argument<String>("callId")
                        val callerId = call.argument<String>("callerId")
                        val callerName = call.argument<String>("callerName")
                        val callerAvatar = call.argument<String>("callerAvatar")
                        val callType = call.argument<String>("callType")
                        
                        if (callId != null && callerId != null && callerName != null && callType != null) {
                            showIncomingCallActivity(callId, callerId, callerName, callerAvatar, callType)
                            result.success(true)
                        } else {
                            result.error("INVALID_ARGUMENTS", "Missing required arguments", null)
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
    
    private fun showIncomingCallActivity(
        callId: String,
        callerId: String,
        callerName: String,
        callerAvatar: String?,
        callType: String
    ) {
        val intent = IncomingCallActivity.createIntent(
            this,
            callId,
            callerId,
            callerName,
            callerAvatar,
            callType
        )
        startActivity(intent)
    }
}
```

## Testing Steps

### 1. Test with App Open (Foreground)
- User A calls User B
- User B app is open
- Should show incoming call overlay
- Accept/Decline works

### 2. Test with App Background
- User A calls User B
- User B minimizes app (press home button)
- Should see full-screen incoming call
- Should wake screen
- Accept/Decline works

### 3. Test with App Killed
- User A calls User B
- User B force-closes app
- Should wake app via FCM
- Should show full-screen incoming call
- Accept/Decline works

### 4. Test on Lock Screen
- User A calls User B
- User B phone is locked
- Should wake screen
- Should show incoming call over lock screen
- Can answer without unlocking

## Troubleshooting

### Issue: Full-screen not showing
- Check `USE_FULL_SCREEN_INTENT` permission granted
- Check Android 10+ requires user to manually enable in Settings > Apps > ZealChat > Advanced > Display over other apps

### Issue: Not waking screen
- Check `WAKE_LOCK` and `TURN_SCREEN_ON` permissions
- Check battery optimization is disabled for your app

### Issue: Mic hijacking
- Make sure AudioManagerService is properly acquiring/releasing audio focus
- Test: Start WhatsApp call, then receive ZealChat call - WhatsApp should NOT lose audio

### Issue: Not working when app killed
- Check FCM background handler is registered
- Check server is sending FCM push with correct data structure
- Check logcat for FCM messages: `adb logcat | grep FCM`

## Required Package Name Update

**IMPORTANT:** Replace `com.zealchat.zealchat_flutter` with your actual package name in:
- `IncomingCallActivity.kt` (package declaration)
- `MainActivity.kt` (if updated)
- `AndroidManifest.xml` (implicit, based on folder structure)

Find your package name in `android/app/src/main/AndroidManifest.xml` at the top:
```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android"
    package="YOUR_PACKAGE_NAME_HERE">
```

