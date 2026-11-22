# VoIP Service Not Starting - Diagnosis & Fix

## Problem
1. ✅ Full-screen incoming call works when **app is active**
2. ❌ Only push notification when **app is stopped**
3. ❌ No "ZealChat - Active" notification visible

## Root Cause
The VoIP foreground service (`CallForegroundService`) is not starting because:

1. **Notification permission may not be granted**
2. **Foreground service permission may not be requested**
3. **The 2-second delay in main.dart is not reliable**

## Solution

### Step 1: Check Notification Permission

The app needs POST_NOTIFICATIONS permission (Android 13+). When user logs in, we need to:
1. Request notification permission explicitly
2. Only THEN start the VoIP service

### Step 2: Request Permission on Login

Update `splash_screen.dart` to request permission before starting VoIP service:

```dart
Future<void> _startVoIPStandbyService() async {
  try {
    // REQUEST NOTIFICATION PERMISSION FIRST (Android 13+)
    if (Platform.isAndroid) {
      final status = await Permission.notification.status;
      if (!status.isGranted) {
        await Permission.notification.request();
      }
    }
    
    final service = CallForegroundService();
    await service.initialize();
    await service.startStandbyMode();
    appLogger.i('✅ VoIP standby service started');
  } catch (e) {
    appLogger.e('Failed to start VoIP standby service: $e');
  }
}
```

### Step 3: Verify Service is Running

After login, check if notification appears:
- Open app → Login → Should see "ZealChat - Active" notification
- Swipe app away → Notification should stay
- If notification disappears = Service didn't start

## Testing Steps

1. **Fresh Install**
   ```powershell
   adb uninstall com.zealchat.com
   adb install -r build\app\outputs\flutter-apk\app-release.apk
   ```

2. **Open app and login**
   - Grant notification permission when prompted
   - Look for "ZealChat - Active" notification

3. **Test with app stopped**
   - Swipe app away (notification should stay)
   - Trigger incoming call from web
   - Should see full-screen IncomingCallActivity

## Debugging

### Check if service is running:
```powershell
adb shell "dumpsys activity services com.zealchat.com | grep Foreground"
```

**Should see:**
```
ServiceRecord{... com.zealchat.com/.../ForegroundService}
```

### Check notifications:
```powershell
adb shell "cmd notification list"
```

**Should see:**
```
ZealChat notification active
```

## Alternative Fix (If Permission Not the Issue)

The flutter_foreground_task plugin might have initialization issues. Try:

1. **Increase delay in main.dart**:
   ```dart
   Future.delayed(const Duration(seconds: 5), () async {
   ```

2. **Or move VoIP start to a user action**:
   - Start VoIP service when user taps a button
   - Or on first navigation to chat screen

## Expected Behavior After Fix

✅ "ZealChat - Active" notification appears after login
✅ Notification persists when app is swiped away
✅ Full-screen incoming call works with app stopped
✅ App process stays alive due to foreground service

## If Still Not Working

Check these:
1. **Battery optimization** - Disable for ZealChat in phone settings
2. **Autostart permission** - Some phones (Xiaomi, Oppo) need this
3. **Background restrictions** - Check app's background data settings

## The Caller Side

Based on your suggestion, let me also verify the caller creates the call correctly. The call flow should be:

```
Caller initiates call
  ↓
createCall() in Firestore
  ↓
Cloud Function triggers
  ↓
Sends FCM with type: "incoming_call"
  ↓
Receiver gets FCM
  ↓
Shows incoming call UI
```

Make sure the FCM payload includes:
- `type: "incoming_call"`
- `call_id`
- `caller_id`
- `caller_name`
- `call_type`

If any of these are missing, the ConnectionService won't trigger.
