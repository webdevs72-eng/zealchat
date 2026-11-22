# Quick Test Commands - Web to Android Call

## Setup (Run Once)

```powershell
# Navigate to project
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter

# Make sure Android device is connected
adb devices
```

## Terminal 1: Run Flutter App on Android

```powershell
flutter run
```

Wait for app to launch, then login on Android device.

## Terminal 2: Monitor Android Logs

### Option A: See all Flutter logs
```powershell
adb logcat -s flutter
```

### Option B: See only debug logs
```powershell
adb logcat | Select-String "DEBUG-"
```

### Option C: Clear logs first, then monitor
```powershell
adb logcat -c
adb logcat -s flutter
```

## Web Browser (Caller)

1. Open browser (Chrome recommended)
2. Go to: `http://localhost:PORT` or your deployed URL
3. Login as different user
4. Open DevTools console (F12)
5. Navigate to chat and click call button

## Watch For Success

### Browser Console:
```
✅ [CallService] Call created: <callId>
✅ [DEBUG-FCM] FCM notification document created
✅ [DEBUG-LIVEKIT] Connected to room
```

### Android Logcat:
```
✅ [DEBUG-CALLEE-FIRESTORE] 1 INCOMING CALL(S) FOUND
✅ [DEBUG-CALLEE-UI] SHOULD SHOW INCOMING CALL SCREEN NOW!
```

## Common Issues

### "No devices found"
```powershell
adb kill-server
adb start-server
adb devices
```

### "Build failed"
```powershell
flutter clean
flutter pub get
flutter run
```

### "Permission denied" on Android
- Enable USB debugging in Developer Options
- Allow USB debugging popup on Android device

### Can't see logs
- Use VS Code Debug Console instead
- Or use Android Studio Logcat tab

## Stop Everything

```powershell
# Stop Flutter app
Ctrl+C in Terminal 1

# Stop log monitoring
Ctrl+C in Terminal 2
```
