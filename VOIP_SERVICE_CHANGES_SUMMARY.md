# VoIP Service Changes Summary

## Problem Solved
App process was being killed when swiped away → ConnectionService couldn't bind → No full-screen incoming call UI.

## Solution
Persistent VoIP foreground service that keeps app alive (like WhatsApp).

---

## Files Modified

### 1. **lib/features/calls/services/call_foreground_service.dart**
**Changes:**
- Renamed `startService()` → `startCallMode()` (for active calls)
- Added `startStandbyMode()` (minimal notification, keeps app alive)
- Added `endCallMode()` (returns to standby instead of stopping)
- `stopService()` now only used on logout

**New Methods:**
```dart
startStandbyMode()    // Show: "ZealChat - Active • Ready to receive calls"
startCallMode()       // Show: "📞 VOICE Call - [caller name]"
endCallMode()         // Return to standby notification
stopService()         // Completely stop (logout only)
```

---

### 2. **lib/main.dart**
**Changes:**
- Added `import 'package:firebase_auth/firebase_auth.dart'`
- Added `_startVoIPStandbyIfLoggedIn()` method
- Checks if user is already logged in (2-second delay for Firebase init)
- If logged in → automatically starts VoIP standby service

**Why:** Handles case where user opens app already logged in (doesn't go through splash screen).

---

### 3. **lib/features/authentication/screens/splash_screen.dart**
**Changes:**
- Added `import '../../calls/services/call_foreground_service.dart'`
- Added `_startVoIPStandbyService()` method
- Calls it when user authentication is detected

**Why:** Handles case where user logs in fresh → starts VoIP service immediately.

---

### 4. **lib/features/authentication/services/auth_service.dart**
**Changes:**
- Added `import '../../../calls/services/call_foreground_service.dart'`
- Updated `signOut()` method to call `stopService()` before logging out

**Why:** Removes the persistent notification when user logs out.

---

### 5. **lib/features/calls/screens/active_call_screen.dart**
**Changes:**
- Line ~370: `startService()` → `startCallMode()`
- Line ~313: `stopService()` → `endCallMode()`
- Line ~422: `stopService()` → `endCallMode()`

**Why:** Uses new method names. Returns to standby mode after call instead of stopping completely.

---

## How It Works Now

### User Flow

```
┌─────────────────────────────────────────────────┐
│ User Opens App                                  │
└────────────┬────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│ main.dart checks: FirebaseAuth.currentUser      │
└────────────┬────────────────────────────────────┘
             │
      ┌──────┴──────┐
      │             │
      ▼             ▼
┌──────────┐  ┌──────────────┐
│ Logged   │  │ Not Logged   │
│ In       │  │ In           │
└─────┬────┘  └──────┬───────┘
      │              │
      ▼              ▼
┌─────────────┐  ┌─────────────┐
│ Start VoIP  │  │ Wait for    │
│ Standby     │  │ Login       │
└─────┬───────┘  └──────┬──────┘
      │                 │
      │                 ▼
      │          ┌─────────────┐
      │          │ User Logs   │
      │          │ In          │
      │          └──────┬──────┘
      │                 │
      │                 ▼
      │          ┌─────────────┐
      │          │ splash_     │
      │          │ screen.dart │
      │          │ starts VoIP │
      │          └──────┬──────┘
      │                 │
      └─────────┬───────┘
                │
                ▼
┌─────────────────────────────────────────────────┐
│ Persistent Notification:                        │
│ "ZealChat - Active • Ready to receive calls"    │
└────────────┬────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│ App Process Stays Alive Even When Swiped Away   │
└────────────┬────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│ FCM Incoming Call Arrives                       │
└────────────┬────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│ ConnectionService Can Bind (App Already Running)│
└────────────┬────────────────────────────────────┘
             │
             ▼
┌─────────────────────────────────────────────────┐
│ ✅ Native Full-Screen Phone UI Appears          │
└─────────────────────────────────────────────────┘
```

### Call Flow

```
Incoming Call → Notification changes to:
"📞 VOICE Call - [Caller Name]"
                ↓
User Answers → active_call_screen.dart
                ↓
Notification shows duration:
"📞 VOICE Call - [Caller Name] • 00:42"
                ↓
Call Ends → endCallMode()
                ↓
Notification returns to:
"ZealChat - Active • Ready to receive calls"
```

### Logout Flow

```
User Taps Logout
        ↓
auth_service.signOut()
        ↓
stopService() called
        ↓
Notification disappears
        ↓
App process can be killed safely
```

---

## Testing Checklist

### ✅ Test 1: Fresh Login
1. Fresh install or after logout
2. Login
3. **Check:** "ZealChat - Active" notification appears

### ✅ Test 2: Already Logged In
1. Kill app completely
2. Re-open app (already logged in)
3. **Check:** "ZealChat - Active" notification appears within 2-3 seconds

### ✅ Test 3: Swipe Away
1. Open app (logged in)
2. Press home, swipe away from recent apps
3. **Check:** Notification stays visible (app alive)

### ✅ Test 4: Incoming Call (App Killed)
1. Force-stop app via Settings
2. Open app briefly (wait for notification)
3. Close app (swipe away)
4. Trigger incoming call from web
5. **Check:** Full-screen native UI appears with Answer/Decline

### ✅ Test 5: Lock Screen Call
1. Lock device
2. Trigger incoming call
3. **Check:** Call shows over lock screen

### ✅ Test 6: During Call
1. Answer call
2. **Check:** Notification changes to "📞 VOICE Call - [duration]"

### ✅ Test 7: After Call
1. End call
2. **Check:** Notification returns to "ZealChat - Active"

### ✅ Test 8: Logout
1. Logout from settings
2. **Check:** Notification disappears

---

## Build & Install

```powershell
# Clean build
flutter clean

# Build release APK
flutter build apk --release

# Install on device
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

---

## Expected Logs

### On App Start (Logged In)
```
✅ Call foreground service initialized
✅ User already logged in - starting VoIP standby service
✅ VoIP standby service started from main.dart
```

### On Incoming Call
```
📞 Incoming call notification received
📱 Launching native incoming call activity...
✅ Native ConnectionService incoming call triggered
```

### On Answer Call
```
✅ [ActiveCallScreen] Foreground service started in CALL mode
```

### On End Call
```
✅ [ActiveCallScreen] Call ended successfully
```

### On Logout
```
✅ VoIP service stopped on logout
Sign out successful
```

---

## Battery Impact

**Q: Will this kill battery?**

**A: No.** Here's why:

1. **Low Priority:** Uses `NotificationChannelImportance.LOW` in standby
2. **No Wake Lock:** Doesn't prevent device sleep
3. **Minimal Updates:** Only updates every 5 seconds
4. **Standard Practice:** Same as WhatsApp, Telegram, all VoIP apps

Users expect this behavior from messaging/calling apps.

---

## User-Facing Changes

### What Users Will See
- ✅ Persistent notification when logged in (like WhatsApp)
- ✅ Full-screen incoming calls even when app is closed
- ✅ Calls work on lock screen
- ✅ Clean notification text

### What Users Won't See
- ❌ No more silent/failed calls
- ❌ No more "app not responding" when receiving calls
- ❌ No more need to keep app open

---

## Troubleshooting

### If notification doesn't appear:
```powershell
adb logcat | Select-String "VoIP|Foreground"
```

### If ConnectionService fails:
```powershell
adb logcat | Select-String "Telecom|Connection"
```

### If app still gets killed:
```powershell
adb shell dumpsys activity services com.zealchat.com
```

---

## Complete! 🎉

All files updated. Ready to build and test.
