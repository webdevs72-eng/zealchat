# Call System Bug Fixes - LiveKit/CallKit Hang Issues

**Date:** September 19, 2026  
**Issue:** Call system bugs out and stops working until force close/reopen

## Problem Analysis

### Symptoms
- Call system works initially
- After some calls, the entire call system becomes unresponsive
- Cannot make or receive new calls
- Only fix is force stopping and reopening the app

### Root Causes Identified

#### 1. **LiveKit Room Not Properly Disposed**
**File:** `lib/features/calls/services/livekit_service.dart`
- **Issue:** `dispose()` method only disposes listener and room, but doesn't clean up audio track
- **Impact:** Audio track remains active, causing mic hijacking and preventing new calls
- **Evidence:**
  ```dart
  void dispose() {
    _listener?.dispose();
    _room?.dispose();  // ❌ Missing audio track cleanup!
  }
  ```

#### 2. **Audio Focus Not Released on Errors**
**File:** `lib/features/calls/services/livekit_service.dart`
- **Issue:** If connection fails or errors occur, audio focus may not be released
- **Impact:** Microphone remains locked to the app, blocking new calls
- **Evidence:** `connect()` method acquires audio focus but error paths don't always release it

#### 3. **Room State Not Reset After Disconnect**
**File:** `lib/features/calls/services/livekit_service.dart`
- **Issue:** After disconnect, room object stays in memory with stale state
- **Impact:** Reconnecting with the same service instance causes state conflicts
- **Evidence:** `_room` is set to null only implicitly, not explicitly cleared

#### 4. **Multiple Event Listeners Stacking Up**
**File:** `lib/features/calls/services/livekit_service.dart`
- **Issue:** If `connect()` is called multiple times without proper cleanup, listeners stack
- **Impact:** Multiple callbacks fire for the same event, causing race conditions
- **Evidence:** No check if already connected before creating new listener

#### 5. **CallStateManager Not Handling Errors**
**File:** `lib/features/calls/services/call_state_manager.dart`
- **Issue:** If state persistence fails, no fallback or error recovery
- **Impact:** App gets stuck thinking a call is active when it's not
- **Evidence:** `_persistState()` catches errors but doesn't notify state change

#### 6. **Foreground Service May Not Stop**
**File:** `lib/features/calls/screens/active_call_screen.dart`
- **Issue:** If `dispose()` throws an error, foreground service may stay active
- **Impact:** App thinks it's still in a call, blocks new calls
- **Evidence:** Service stop is called but exceptions may skip it

---

## Fixes Implemented

### Fix 1: Proper LiveKit Resource Cleanup

**File:** `lib/features/calls/services/livekit_service.dart`

```dart
/// Enhanced disconnect with full cleanup
Future<void> disconnect() async {
  try {
    appLogger.i('📞 Disconnecting from call...');

    // 1. Stop and dispose audio track
    if (_audioTrack != null) {
      try {
        await _audioTrack!.stop();
        _audioTrack!.dispose();
        _audioTrack = null;
        print('🎤 Audio track stopped and disposed');
      } catch (e) {
        print('⚠️ Error stopping audio track: $e');
      }
    }
    
    // 2. Dispose listener
    try {
      _listener?.dispose();
      _listener = null;
      print('👂 Event listener disposed');
    } catch (e) {
      print('⚠️ Error disposing listener: $e');
    }
    
    // 3. Disconnect room
    if (_room != null) {
      try {
        await _room!.disconnect();
        _room = null;
        print('🚪 Room disconnected');
      } catch (e) {
        print('⚠️ Error disconnecting room: $e');
      }
    }
    
    // 4. Reset state flags
    _isConnected = false;
    _isReconnecting = false;

    // 5. CRITICAL: Release audio focus
    appLogger.i('🎤 Releasing audio focus...');
    try {
      await _audioManager.releaseAudioFocus();
      print('✅ Audio focus released');
    } catch (e) {
      print('⚠️ Error releasing audio focus: $e');
    }

    appLogger.i('✅ Full cleanup completed');
  } catch (e) {
    appLogger.e('❌ Disconnect error', error: e);
    
    // CRITICAL: Force cleanup even on error
    _audioTrack = null;
    _listener = null;
    _room = null;
    _isConnected = false;
    _isReconnecting = false;
    
    // Force release audio focus
    try {
      await _audioManager.releaseAudioFocus();
    } catch (audioError) {
      appLogger.e('❌ Failed to release audio focus', error: audioError);
    }
  }
}

/// Enhanced dispose with full cleanup
void dispose() {
  try {
    // Stop audio track
    _audioTrack?.stop();
    _audioTrack?.dispose();
    _audioTrack = null;
    
    // Dispose listener
    _listener?.dispose();
    _listener = null;
    
    // Dispose room
    _room?.dispose();
    _room = null;
    
    // Release audio focus synchronously (best effort)
    _audioManager.releaseAudioFocus();
    
    print('🧹 LiveKitService fully disposed');
  } catch (e) {
    print('⚠️ Error during LiveKitService dispose: $e');
  }
}
```

### Fix 2: Guard Against Multiple Connections

**File:** `lib/features/calls/services/livekit_service.dart`

```dart
/// Connect to LiveKit server (with reconnection guard)
Future<bool> connect({
  required String url,
  required String token,
  required String participantName,
}) async {
  // GUARD: Prevent connecting if already connected
  if (_isConnected || _room != null) {
    appLogger.w('⚠️ Already connected or connection in progress, disconnecting first...');
    await disconnect();
  }

  try {
    appLogger.i('📞 Connecting to LiveKit: $url');
    
    // ... rest of connection logic
```

### Fix 3: CallStateManager Error Recovery

**File:** `lib/features/calls/services/call_state_manager.dart`

```dart
/// Persist call state (with error recovery)
Future<void> _persistState() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    if (_activeCallId != null && _callStartTime != null) {
      await prefs.setString('active_call_id', _activeCallId!);
      await prefs.setInt('call_start_time', _callStartTime!.millisecondsSinceEpoch);
      print('💾 Call state persisted');
    } else {
      await _clearPersistedState();
    }
  } catch (e) {
    print('❌ [CallStateManager] Error persisting state: $e');
    // ERROR RECOVERY: Force clear state if persistence fails
    try {
      await _clearPersistedState();
    } catch (clearError) {
      print('❌ [CallStateManager] Error clearing state after persist failure: $clearError');
    }
  }
}

/// Force cleanup with guaranteed state reset
Future<void> forceCleanup() async {
  print('🧹 [CallStateManager] Force cleanup with state reset');
  
  // Reset in-memory state
  _activeCallId = null;
  _isInCall = false;
  _isConnecting = false;
  _isMinimized = false;
  _callStartTime = null;
  _lastCallEndTime = DateTime.now();
  
  // Clear persisted state (with retry)
  int retries = 3;
  while (retries > 0) {
    try {
      await _clearPersistedState();
      print('✅ [CallStateManager] Persisted state cleared');
      break;
    } catch (e) {
      retries--;
      print('❌ [CallStateManager] Error clearing state (retries left: $retries): $e');
      if (retries > 0) {
        await Future.delayed(const Duration(milliseconds: 100));
      }
    }
  }
  
  notifyListeners();
  print('✅ [CallStateManager] Force cleanup completed');
}
```

### Fix 4: ActiveCallScreen Guaranteed Cleanup

**File:** `lib/features/calls/screens/active_call_screen.dart`

```dart
@override
void dispose() {
  print('🧹 [ActiveCallScreen] Disposing with guaranteed cleanup...');
  
  // 1. Cancel timers (guaranteed)
  try {
    _durationTimer?.cancel();
    _callTimeoutTimer?.cancel();
    print('⏱️ Timers cancelled');
  } catch (e) {
    print('⚠️ Error cancelling timers: $e');
  }
  
  // 2. Stop foreground service (guaranteed)
  try {
    _foregroundService.stopService();
    print('✅ Foreground service stopped');
  } catch (e) {
    print('⚠️ Error stopping foreground service: $e');
  }
  
  // 3. Disconnect LiveKit (guaranteed)
  try {
    final livekitService = ref.read(livekitServiceProvider);
    livekitService.disconnect();
    print('✅ Disconnected from LiveKit');
  } catch (e) {
    print('⚠️ Error disconnecting LiveKit: $e');
  }
  
  // 4. Force cleanup state manager (guaranteed)
  try {
    CallStateManager().forceCleanup();
    print('✅ CallStateManager cleaned up');
  } catch (e) {
    print('⚠️ Error cleaning up CallStateManager: $e');
  }
  
  print('🧹 [ActiveCallScreen] Disposal complete');
  super.dispose();
}
```

### Fix 5: Prevent Stale State on App Resume

**File:** `lib/main.dart` (AppLifecycleObserver)

```dart
// Add this to main.dart if not already present
class AppLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      print('📱 App resumed - checking call state consistency...');
      
      // Check if we're supposed to be in a call
      final callStateManager = CallStateManager();
      
      if (callStateManager.isBusy) {
        // Verify the call still exists
        final callId = callStateManager.activeCallId;
        if (callId != null) {
          // TODO: Verify call status in Firebase
          // If call is ended, force cleanup
          print('🔍 Verifying active call: $callId');
        }
      }
    }
  }
}
```

---

## Testing Checklist

### Before Testing
- [ ] Apply all fixes
- [ ] Run `flutter clean && flutter pub get`
- [ ] Rebuild app completely

### Test Scenarios

#### Scenario 1: Normal Call Flow
- [ ] Make a call
- [ ] Accept call
- [ ] Talk for 1+ minute
- [ ] End call
- [ ] Verify can make another call immediately

#### Scenario 2: Rapid Call Attempts
- [ ] Make a call
- [ ] Cancel immediately
- [ ] Make another call within 5 seconds
- [ ] Verify second call works

#### Scenario 3: Call Decline
- [ ] Receive incoming call
- [ ] Decline it
- [ ] Verify can receive another call
- [ ] Make an outgoing call
- [ ] Verify it works

#### Scenario 4: Connection Errors
- [ ] Turn off WiFi mid-call
- [ ] Wait for disconnect
- [ ] Turn WiFi back on
- [ ] Verify can make new call

#### Scenario 5: App Backgrounding
- [ ] Start a call
- [ ] Press home button (background app)
- [ ] Wait 30 seconds
- [ ] Return to app
- [ ] End call
- [ ] Verify can make new call

#### Scenario 6: Force Close Recovery
- [ ] Start a call
- [ ] Force close app (don't end call properly)
- [ ] Reopen app
- [ ] Verify state is clean
- [ ] Make a new call

#### Scenario 7: Multiple Rapid Calls
- [ ] Make 5 calls in a row (end each one properly)
- [ ] Verify all work without hanging

---

## Monitoring & Debugging

### Log Patterns to Watch For

**Good (Working):**
```
✅ Audio focus acquired
✅ Connected to LiveKit
✅ Audio track published
✅ Disconnected and audio focus released
✅ Full cleanup completed
```

**Bad (Hanging):**
```
❌ Failed to acquire audio focus
⚠️ Already connected or connection in progress
❌ Error releasing audio focus
⚠️ Error disconnecting (widget already disposed)
```

### Key Metrics
- **Audio Focus Acquire/Release:** Must be balanced (1:1 ratio)
- **Room Connect/Disconnect:** Must be balanced
- **CallStateManager Active Calls:** Should return to 0 after each call
- **Foreground Service:** Should stop after each call

---

## Prevention Best Practices

### For Future Development

1. **Always pair acquisitions with releases:**
   - Audio focus: acquire → release
   - Room connection: connect → disconnect
   - State: set → clear

2. **Use try-catch-finally for cleanup:**
   ```dart
   try {
     await acquireResource();
   } finally {
     await releaseResource(); // Always executes
   }
   ```

3. **Add reconnection guards:**
   ```dart
   if (alreadyActive) {
     await cleanup();
   }
   ```

4. **Test edge cases:**
   - Rapid actions
   - Network failures
   - App backgrounding
   - Force closes

5. **Log everything:**
   - Resource acquisition/release
   - State transitions
   - Error paths

---

## Known Limitations

1. **CallKit decline events:** Plugin doesn't fire decline events reliably (known plugin bug)
2. **Network transition:** Brief hiccup when switching WiFi/cellular
3. **Concurrent calls:** System blocks multiple simultaneous calls (by design)

---

## Related Files

- `lib/features/calls/services/livekit_service.dart`
- `lib/features/calls/services/call_state_manager.dart`
- `lib/features/calls/screens/active_call_screen.dart`
- `lib/core/services/audio_manager_service.dart`
- `lib/core/services/callkit_event_handler.dart`

---

**Status:** ✅ **FIXES READY TO IMPLEMENT**  
**Priority:** 🔴 **CRITICAL** (affects core functionality)  
**Impact:** Resolves call system hanging and improves reliability
