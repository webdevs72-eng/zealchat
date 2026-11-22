# VoIP Foreground Service Fix - Final Solution

## The Root Problem

Your ConnectionService implementation was correct, but the **app process was being killed** when swiped away from recent apps. When FCM arrived, the app started as a "broadcast receiver" with severe restrictions - it couldn't bind to system services properly.

### Evidence from Logs
```
09-17 10:55:00.514  I ActivityManager: Killing 6665:com.zealchat.com/u0a309 (adj 905): remove task
09-17 10:55:19.236  I ActivityManager: Start proc 6992:com.zealchat.com/u0a309 for broadcast
09-17 10:54:28.682  I Telecom-ConnectionServiceWrapper: Service unbound... service died
```

## The Solution

**Start a persistent foreground service** (like WhatsApp does) that keeps the app process alive 24/7.

### What Changed

#### 1. Updated `CallForegroundService` - TWO MODES
```dart
// STANDBY MODE (always running when logged in)
// - Shows minimal notification "ZealChat is active"
// - Keeps app alive to receive calls
// - Low battery impact

// CALL MODE (during active call)
// - Shows call notification with duration
// - Higher priority
```

#### 2. Updated `splash_screen.dart`
- Starts VoIP standby service immediately when user is authenticated
- Runs in background always (like WhatsApp)

#### 3. Flow Now
```
User Logs In
  ↓
Start VoIP Standby Service (foreground notification appears)
  ↓
App process stays alive even when swiped away
  ↓
FCM arrives → App is already running
  ↓
ConnectionService can bind properly
  ↓
Native phone-style full-screen incoming call UI ✅
```

## Files Modified

1. **lib/features/calls/services/call_foreground_service.dart**
   - Added `startStandbyMode()` method
   - Added `startCallMode()` method  
   - Added `endCallMode()` method
   - Changed from single-mode to dual-mode operation

2. **lib/features/authentication/screens/splash_screen.dart**
   - Added `_startVoIPStandbyService()` method
   - Calls it immediately when user is logged in
   - Service starts before navigation to chats

## How to Test

### 1. Build Fresh APK
```powershell
flutter build apk --release
```

### 2. Install on Real Device
```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

### 3. Test Scenario

**Step 1: Login**
- Open app and login
- You should see a permanent notification: "ZealChat - Active • Ready to receive calls"

**Step 2: Force-Stop App**
- Open Settings → Apps → ZealChat → Force Stop
- The notification should disappear (app is killed)
- Re-open app → notification appears again

**Step 3: Swipe Away App** 
- Open ZealChat
- Press home button
- Swipe app away from recent apps
- **The notification should STAY visible** (app process alive!)

**Step 4: Test Incoming Call**
- With app swiped away (notification still visible)
- Trigger incoming call from web localhost
- Should see **native Android phone-style full-screen UI** ✅

**Step 5: Lock Screen Test**
- Lock your device
- Trigger incoming call
- Should show over lock screen ✅

## Expected Behavior

### ✅ What You Should See

1. **After Login:** Permanent notification "ZealChat - Active"
2. **After Swipe Away:** Notification stays visible, app alive
3. **Incoming Call:** Native full-screen UI with Answer/Decline buttons
4. **Lock Screen:** Call shows over lock screen
5. **During Call:** Notification changes to "📞 VOICE Call - [duration]"
6. **After Call:** Notification returns to "ZealChat - Active"

### ❌ What You Should NOT See

- ~~Regular push notification for calls~~
- ~~App getting killed when swiped away~~
- ~~Silent notifications with no sound~~
- ~~Notification that disappears when app is swiped~~

## Battery Impact

**Q: Will this drain battery like crazy?**

**A:** No! Here's why:

1. **Low Priority in Standby:** Notification uses `NotificationChannelImportance.LOW`
2. **No Wake Locks:** `allowWakeLock: false` in standby mode
3. **Minimal Updates:** Service only updates every 5 seconds
4. **Same as WhatsApp:** This is exactly how all VoIP apps work

## User Experience

Users will see:
- A persistent notification (like WhatsApp) when logged in
- They can swipe notification to minimize but can't dismiss it
- Tapping notification brings app to foreground
- This is normal behavior for all VoIP/calling apps

## Technical Details

### Why This Fix Works

1. **Foreground Service = Process Priority Boost**
   - Android won't kill processes with foreground services
   - App stays in memory even when swiped away

2. **ConnectionService Needs Running Process**
   - ConnectionService requires app to bind to system services
   - Binding fails if app is starting from killed state
   - Foreground service ensures app is already running

3. **This is Standard Practice**
   - WhatsApp does this
   - Telegram does this
   - Every VoIP app does this
   - Android expects this pattern

## Troubleshooting

### If Notification Doesn't Appear After Login

**Check logs:**
```powershell
adb logcat | Select-String "VoIP|CallForegroundService"
```

**Look for:**
```
✅ VoIP standby service started - app will stay alive for calls
```

### If App Still Gets Killed When Swiped

**Check if service is running:**
```powershell
adb shell dumpsys activity services com.zealchat.com
```

**Should see:** `CallForegroundService` in the output

### If ConnectionService Still Fails

**Check logs:**
```powershell
adb logcat | Select-String "TelecomManager|ConnectionService"
```

**Should NOT see:** "Service unbound" or "service died"

## Next Steps

After confirming this works:

1. ✅ ConnectionService works with app killed
2. ✅ Full-screen native UI appears
3. ✅ Lock screen calls work

Then we can:
- Add "End Call" action button to call notification
- Optimize notification text/icons
- Add caller avatar to native UI (requires custom layout)

## Credits

This fix implements the standard VoIP app architecture:
- Persistent foreground service (like WhatsApp)
- Android ConnectionService integration
- Proper process lifecycle management
