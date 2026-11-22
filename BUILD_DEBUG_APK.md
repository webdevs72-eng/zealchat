# Build Debug APK to See Logs

Release builds strip logs. We need a debug build to see what's happening.

## Build Debug APK

```powershell
flutter build apk --debug
```

## Install

```powershell
adb install -r build\app\outputs\flutter-apk\app-debug.apk
```

## View Logs

```powershell
# Clear old logs
adb logcat -c

# Watch live logs (filter for our app)
adb logcat | Select-String -Pattern "VoIP|Foreground|Starting ZealChat|Firebase initialized"
```

## What to Look For

When you open the app and login, you should see:

```
Starting ZealChat...
Firebase initialized successfully
✅ User already logged in - starting VoIP standby service
Call foreground service initialized
📞 VoIP service initialized, starting standby mode...
✅ VoIP standby service started - app will stay alive for calls
```

If you see:
- ❌ "Failed to start VoIP standby service" → Check the error
- Nothing at all → Service initialization is failing silently

## Common Issues

### 1. Notification Permission Not Granted
**Error**: "Notification permission required"
**Fix**: Grant notification permission in app settings

### 2. Foreground Service Permission
**Error**: "Foreground service type required"
**Fix**: Already added to AndroidManifest (FOREGROUND_SERVICE_PHONE_CALL)

### 3. Flutter Foreground Task Not Initialized
**Error**: "FlutterForegroundTask not initialized"
**Fix**: Call `initialize()` before `startService()`

## Test Flow

1. Build debug APK
2. Install on device
3. Open terminal with logcat running
4. Open app → Login
5. **Watch for VoIP logs**
6. Check if "ZealChat - Active" notification appears
7. If yes → Test incoming call with app stopped
8. If no → Check error in logs

## Next Steps After Debug

Once we see the logs, we'll know exactly what's failing and can fix it.
