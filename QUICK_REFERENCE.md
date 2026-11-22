# Voice Call System - Quick Reference Card

## 🚀 What to Do Now (5 Minutes)

### 1. Install Dependencies
```bash
flutter pub get
```

### 2. Add Ringtones
- Add to: `android/app/src/main/res/raw/ringtone.mp3`
- Add to: `assets/sounds/ringtone.mp3`

### 3. Update Android Files
- `AndroidManifest.xml` - Add permissions + activity
- `IncomingCallActivity.kt` - Create new file
- `MainActivity.kt` - Add MethodChannel
- `styles.xml` - Add IncomingCallTheme

### 4. Deploy Server
- Create Cloud Function to send FCM on call creation

### 5. Test
```bash
flutter run
# Test: foreground, background, killed, locked
```

## 📁 Files You Created

All files are in your project root:

### Read These First ⭐
- `VOICE_CALL_COMPLETE_GUIDE.md` - Start here!
- `INSTALLATION_STEPS.md` - Step-by-step instructions

### Android Native Code
- `ANDROID_INCOMING_CALL_ACTIVITY.kt` - Copy to `android/.../`
- `ANDROID_MAINACTIVITY_UPDATE.kt` - Update existing file
- `ANDROID_MANIFEST_ADDITIONS.xml` - Add to manifest
- `ANDROID_STYLES.xml` - Add to styles.xml

### Reference Docs
- `ANDROID_NATIVE_SETUP.md` - Detailed explanations
- `VOICE_CALL_IMPLEMENTATION_SUMMARY.md` - Technical details
- `VOICE_CALL_FIX_PLAN.md` - Original design

## ✅ Flutter Code (Already Done)

These files are already created/updated:
- ✅ `lib/core/services/audio_manager_service.dart`
- ✅ `lib/features/calls/screens/incoming_call_screen.dart`
- ✅ `lib/features/calls/services/call_ringtone_service.dart`
- ✅ `lib/features/calls/services/livekit_service.dart`
- ✅ `lib/app/router.dart`
- ✅ `pubspec.yaml`

## 🔴 Android Code (You Need to Do)

### File Locations
```
android/app/src/main/
├── AndroidManifest.xml              (UPDATE)
├── kotlin/com/zealchat/...
│   ├── IncomingCallActivity.kt      (CREATE)
│   └── MainActivity.kt              (UPDATE)
└── res/
    ├── values/styles.xml            (CREATE/UPDATE)
    └── raw/ringtone.mp3             (ADD)
```

### Package Name
Replace `com.zealchat.zealchat_flutter` with YOUR package name from AndroidManifest.xml

## 🎯 Testing Checklist

| Test | Expected Result |
|------|----------------|
| App foreground | Shows IncomingCallScreen |
| App background | Shows full-screen notification |
| App killed | Wakes app, shows full-screen |
| Lock screen | Shows over lock, can answer |
| WhatsApp call active | Shows "mic unavailable" |

## 🐛 Quick Fixes

### Build fails
```bash
flutter clean
flutter pub get
flutter build apk
```

### Full-screen not working
- Enable: Settings → Apps → ZealChat → Display over other apps

### Screen doesn't wake
- Disable battery optimization for ZealChat

### Ringtone not playing
- Check file is at: `res/raw/ringtone.mp3` (lowercase)
- Check file is at: `assets/sounds/ringtone.mp3`

## 📞 Architecture (Simple)

```
Caller → Firestore → Server → FCM → Receiver

Receiver States:
├─ App Open → Firestore listener → Show UI
├─ App Minimized → FCM → Show notification
└─ App Killed → FCM → Native Activity → Show UI
```

## 🎤 Audio Focus (Important!)

```dart
// Before joining call
await audioManager.requestAudioFocus();

// After ending call
await audioManager.releaseAudioFocus();
```

**Already integrated in LiveKitService - automatic!**

## 📊 Success Criteria

When everything works:
- ✅ Call notifications work (all states)
- ✅ Device wakes for calls
- ✅ Shows over lock screen
- ✅ Doesn't hijack WhatsApp mic
- ✅ Accept/Decline works
- ✅ Ringtone plays

## 🆘 Need Help?

1. Check `INSTALLATION_STEPS.md` - Detailed instructions
2. Check logcat: `adb logcat | grep -E "FCM|Call|LiveKit"`
3. Check Flutter logs: Look for 🔔 📞 🎤 emojis
4. Verify permissions: Settings → Apps → ZealChat → Permissions
5. Test on REAL device (emulators don't work for calls)

## 🎓 Key Files to Understand

1. **audio_manager_service.dart** - Prevents mic hijacking
2. **incoming_call_screen.dart** - Call UI (Flutter)
3. **IncomingCallActivity.kt** - Call UI (Android native)
4. **fcm_service.dart** - Push notifications
5. **livekit_service.dart** - WebRTC calls

## 📈 What Changed

### Before
- ❌ Calls only work when app open
- ❌ Steals mic from other apps
- ❌ No lock screen support

### After
- ✅ Calls work in ALL states
- ✅ Proper audio focus
- ✅ Full lock screen support

## 🔗 Quick Links

- Start here: `VOICE_CALL_COMPLETE_GUIDE.md`
- Installation: `INSTALLATION_STEPS.md`
- Android setup: `ANDROID_NATIVE_SETUP.md`
- Technical details: `VOICE_CALL_IMPLEMENTATION_SUMMARY.md`

---

**Next Step:** Open `INSTALLATION_STEPS.md` and follow from Step 1! 🚀
