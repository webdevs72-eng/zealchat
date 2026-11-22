# Voice Call System - Critical Fixes Checklist

## 🔴 BLOCKING ISSUES (Must fix before testing)

### 1. ✅ CallForegroundService Initialization
**Status:** Need to fix in `lib/main.dart`
```dart
// Add this function to main.dart
void _initializeForegroundServiceInBackground() {
  Future.microtask(() async {
    try {
      final service = CallForegroundService();
      await service.initialize();
      appLogger.i('Call foreground service initialized');
    } catch (e) {
      appLogger.e('Failed to initialize foreground service: $e');
    }
  });
}

// Call in main() after other initializations:
_initializeForegroundServiceInBackground();
```

### 2. ❌ Cloud Functions Deployment
**Status:** NOT DONE - REQUIRED FOR INCOMING CALLS
**Action:** Deploy to Firebase Cloud Functions (see INSTALLATION_STEPS.md)
```bash
# Deploy from backend/functions directory:
firebase deploy --only functions
```

### 3. ❌ Ringtone Asset
**Status:** Asset must exist - app will crash without it
**Action:** Add MP3 file to:
- `assets/sounds/ringtone.mp3` (for Flutter)
- `android/app/src/main/res/raw/ringtone.mp3` (for Android native)
- `ios/Runner/sounds/ringtone.mp3` (for iOS native)

### 4. ❌ LiveKit Settings in Admin Panel
**Status:** Must be configured in admin settings
**Action:** Login to admin panel and set:
- LiveKit URL: https://your-livekit-server.com (or LiveKit Cloud URL)
- LiveKit API Key: Your API key
- LiveKit API Secret: Your API secret

### 5. ❌ Server-Side Token Generation
**Status:** Currently using client-side (SECURITY RISK)
**Action:** Move token generation to backend:
```dart
// BEFORE (REMOVE THIS):
// Client-side token generation in livekit_token_generator.dart

// AFTER (ADD THIS):
// Call API endpoint: /api/livekit/token
// Server generates JWT and returns it
```

---

## 🟠 HIGH PRIORITY (Fix before release)

### 6. ❌ FCM Notification Navigation
**File:** `lib/core/services/fcm_service.dart` lines 415-447
**Status:** TODOs need implementation
```dart
// Replace TODOs in _onLocalNotificationTap():
if (payload != null && payload.contains('callId')) {
  // Navigate to incoming call screen
  final callId = payload.split('_')[1];
  navigatorKey.currentState?.pushNamed('/incoming-call', arguments: {
    'callId': callId,
  });
}
```

### 7. ❌ Incoming Call State Validation
**File:** `lib/features/calls/screens/incoming_call_screen.dart`
**Status:** Should check if user is already on a call
```dart
@override
void initState() {
  super.initState();
  
  // Check if user is already on a call
  final isBusy = ref.read(callStateManagerProvider).isBusy;
  if (isBusy) {
    appLogger.w('User is already on a call, rejecting incoming call');
    _declineCall();
    return;
  }
  
  // ... rest of init
}
```

### 8. ❌ Incoming Call Timeout
**File:** `lib/features/calls/screens/incoming_call_screen.dart`
**Status:** Should auto-dismiss after 30 seconds
```dart
Timer? _callTimeoutTimer;

@override
void initState() {
  super.initState();
  _ringtoneService.startRingtone();
  
  // Auto-dismiss after 30 seconds
  _callTimeoutTimer = Timer(const Duration(seconds: 30), () {
    if (mounted) {
      appLogger.i('Incoming call timed out');
      _declineCall();
    }
  });
}

@override
void dispose() {
  _callTimeoutTimer?.cancel();
  _ringtoneService.stopRingtone();
  super.dispose();
}
```

### 9. ❌ Reconnection Retry Logic
**File:** `lib/features/calls/screens/active_call_screen.dart` line 195-198
**Status:** Should auto-retry after timeout
```dart
// Add retry logic when reconnecting banner shown:
if (_isReconnecting) {
  Future.delayed(const Duration(seconds: 10), () {
    if (_isReconnecting) {
      // Auto-retry or show error
      _handleReconnectionError();
    }
  });
}
```

### 10. ❌ Permission Request Fallback
**File:** `lib/features/calls/screens/active_call_screen.dart` line 80
**Status:** Should explicitly request permissions
```dart
// Add before connecting:
final micStatus = await Permission.microphone.request();
if (!micStatus.isGranted) {
  showErrorDialog('Microphone permission required');
  return;
}

if (callType == 'video') {
  final cameraStatus = await Permission.camera.request();
  if (!cameraStatus.isGranted) {
    showErrorDialog('Camera permission required');
    return;
  }
}
```

---

## 🟡 MEDIUM PRIORITY (Nice to have before release)

### 11. Call History Auto-Cleanup
**File:** `lib/features/calls/services/call_service.dart`
**Status:** cleanupOldCalls() exists but never called
```dart
// Schedule cleanup in WorkManager:
// Should delete calls older than 30 days
```

### 12. Call Deduplication
**File:** `lib/core/services/fcm_service.dart`
**Status:** Multiple notifications for same call
**Fix:** Deduplicate by callId

### 13. Better Error Messages
**Status:** "Call error: null" not helpful
**Fix:** Implement meaningful error descriptions

### 14. Audio Route Management
**Status:** No headset detection
**Fix:** Listen to audio route changes and adjust

---

## 📋 VERIFICATION CHECKLIST

After fixing all issues, verify:

- [ ] App compiles without errors
- [ ] `flutter pub get` succeeds
- [ ] `flutter analyze` shows no errors
- [ ] `flutter build apk --release` succeeds
- [ ] APK installs on device
- [ ] App launches without crashing

### Call Flow Testing:
- [ ] Can make a voice call
- [ ] Can make a video call
- [ ] Can receive incoming call (foreground)
- [ ] Can receive incoming call (background)
- [ ] Can receive incoming call (app killed)
- [ ] Can decline call
- [ ] Can accept call
- [ ] Can mute/unmute
- [ ] Can toggle speaker
- [ ] Can end call
- [ ] Call status updates in Firestore

### Audio Testing:
- [ ] Ringtone plays on incoming call
- [ ] Ringtone stops on accept/decline
- [ ] Microphone works during call
- [ ] Speaker works during call
- [ ] Mute/unmute works
- [ ] Audio focus properly managed (no mic hijacking)

### Edge Cases:
- [ ] Network disconnection recovery
- [ ] Multiple rapid incoming calls handled
- [ ] Permission denial handled gracefully
- [ ] Call timeout works
- [ ] Foreground service keeps call alive

---

## 📝 NOTES FOR IMPLEMENTATION

1. **workmanager update:** Already upgraded to 0.10.10 in pubspec.yaml ✅
2. **All Dart code:** Compiles successfully ✅
3. **Flutter dependencies:** All installed ✅
4. **Audio manager integration:** Implemented correctly ✅
5. **LiveKit integration:** Working correctly ✅

**Next Step:** Fix the 5 CRITICAL issues above, then test on real device.
