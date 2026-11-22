# Telecom API Migration Plan for ZealChat

## Executive Summary

**Problem:** Android 17 requires VoIP apps to use Telecom API (ConnectionService) to get "While-In-Use" (WIU) capabilities for background audio.

**Current:** ZealChat uses `flutter_callkit_incoming` with generic foreground service (no WIU)

**Required:** Implement ConnectionService to get system-delegated WIU capabilities

**Timeline:** 2-3 days implementation + 1-2 days testing

---

## Phase 1: Immediate Fixes (✅ COMPLETED)

### Implemented Today:
1. ✅ Added `ACCESS_LOCAL_NETWORK` permission to AndroidManifest.xml
2. ✅ Added early notification permission request in `main_screen.dart`
3. ✅ Added HMS SDK ProGuard rules
4. ✅ Added Android 17 permission checks in `hms_call_handler.dart`
5. ✅ Created Android 17 compatibility helper utility

### What This Fixes:
- ✅ Notification permission granted before FCM tries to show notification
- ✅ Local network permission for WebRTC connections
- ✅ HMS SDK classes not stripped in release builds
- ✅ Better error handling and logging

### What's Still Broken:
- ❌ Background audio still fails on Android 17 (no WIU capabilities)
- ❌ Need Telecom API for full Android 17 support

---

## Phase 2: Telecom API Migration (REQUIRED FOR ANDROID 17)

### Option A: Keep flutter_callkit_incoming + Add ConnectionService (Hybrid Approach)

**Pros:**
- Less disruptive
- Keep existing UI/UX
- Add ConnectionService only for audio management

**Cons:**
- Maintains two call systems
- More complex architecture
- May still have edge cases

**Implementation:**
```kotlin
// Create ConnectionService for audio WIU
class ZealChatConnectionService : ConnectionService() {
    override fun onCreateIncomingConnection(
        connectionManagerPhoneAccount: PhoneAccountHandle,
        request: ConnectionRequest
    ): Connection {
        return ZealChatConnection(request).apply {
            setActive() // This grants WIU capabilities!
            setAudioModeIsVoip(true)
        }
    }
}
```

### Option B: Full Migration to Jetpack Telecom (Recommended)

**Pros:**
- Future-proof
- Official Android recommendation
- Better system integration
- Automatic WIU handling

**Cons:**
- More work upfront
- Replace flutter_callkit_incoming
- Rewrite call UI integration

**Implementation:**
```kotlin
// Use Jetpack Telecom CallsManager
implementation("androidx.core:core-telecom:1.1.0")

// Register call
callsManager.registerCall(callEndpoint) { call ->
    call.setActive()  // WIU granted automatically
}
```

### Recommendation: **Option B (Full Migration)**

Why:
- Android 17 is mandatory by mid-2027
- Better long-term maintainability
- Official Google recommendation
- Fixes ALL Android 17 issues

---

## Phase 2 Implementation Steps

### Step 1: Add Dependencies

```yaml
# pubspec.yaml - REMOVE flutter_callkit_incoming
dependencies:
  # flutter_callkit_incoming: ^2.0.0+2  # Remove this
```

```kotlin
// android/app/build.gradle.kts
dependencies {
    implementation("androidx.core:core-telecom:1.1.0")
}
```

### Step 2: Create ConnectionService

```kotlin
// android/app/src/main/kotlin/.../ZealChatConnectionService.kt
class ZealChatConnectionService : ConnectionService() {
    
    private val activeConnections = mutableMapOf<String, ZealChatConnection>()
    
    override fun onCreateIncomingConnection(
        connectionManagerPhoneAccount: PhoneAccountHandle,
        request: ConnectionRequest
    ): Connection {
        val callId = request.extras.getString("callId") ?: ""
        val callerName = request.extras.getString("callerName") ?: "Unknown"
        val callType = request.extras.getString("callType") ?: "audio"
        
        return ZealChatConnection(callId, callerName, callType).apply {
            setCallerDisplayName(callerName, TelecomManager.PRESENTATION_ALLOWED)
            setVideoState(if (callType == "video") 
                VideoProfile.STATE_BIDIRECTIONAL 
                else VideoProfile.STATE_AUDIO_ONLY)
            
            // CRITICAL: This grants WIU capabilities!
            setActive()
            
            activeConnections[callId] = this
        }
    }
    
    override fun onCreateOutgoingConnection(
        connectionManagerPhoneAccount: PhoneAccountHandle,
        request: ConnectionRequest
    ): Connection {
        // Similar to incoming but for outgoing calls
        return ZealChatConnection(/* ... */).apply {
            setDialing()
            // Call setActive() when call is answered
        }
    }
}

class ZealChatConnection(
    private val callId: String,
    private val callerName: String,
    private val callType: String
) : Connection() {
    
    init {
        setAudioModeIsVoip(true)
        connectionProperties = PROPERTY_SELF_MANAGED
    }
    
    override fun onAnswer() {
        setActive() // User answered - grant WIU
        // Notify Flutter
        sendEventToFlutter("call_accepted", callId)
    }
    
    override fun onReject() {
        setDisconnected(DisconnectCause(DisconnectCause.REJECTED))
        destroy()
        sendEventToFlutter("call_rejected", callId)
    }
    
    override fun onDisconnect() {
        setDisconnected(DisconnectCause(DisconnectCause.LOCAL))
        destroy()
        sendEventToFlutter("call_ended", callId)
    }
    
    private fun sendEventToFlutter(event: String, callId: String) {
        // Use EventChannel or MethodChannel to notify Flutter
    }
}
```

### Step 3: Register Service in Manifest

```xml
<!-- AndroidManifest.xml -->
<service
    android:name=".ZealChatConnectionService"
    android:permission="android.permission.BIND_TELECOM_CONNECTION_SERVICE"
    android:exported="true">
    <intent-filter>
        <action android:name="android.telecom.ConnectionService" />
    </intent-filter>
</service>
```

### Step 4: Register Phone Account

```kotlin
// In MainActivity or Application class
private fun registerPhoneAccount() {
    val telecomManager = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
    
    val phoneAccount = PhoneAccount.builder(
        phoneAccountHandle,
        "ZealChat"
    )
        .setCapabilities(PhoneAccount.CAPABILITY_CALL_PROVIDER or
                        PhoneAccount.CAPABILITY_VIDEO_CALLING or
                        PhoneAccount.CAPABILITY_SELF_MANAGED)
        .build()
    
    telecomManager.registerPhoneAccount(phoneAccount)
}
```

### Step 5: Show Incoming Call

```kotlin
// When FCM notification arrives
fun showIncomingCall(
    callId: String,
    callerName: String,
    callType: String,
    roomId: String,
    authToken: String
) {
    val telecomManager = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
    
    val extras = Bundle().apply {
        putString("callId", callId)
        putString("callerName", callerName)
        putString("callType", callType)
        putString("roomId", roomId)
        putString("authToken", authToken)
    }
    
    telecomManager.addNewIncomingCall(phoneAccountHandle, extras)
    // System will call onCreateIncomingConnection()
}
```

### Step 6: Flutter Integration

```dart
// Create method channel
class TelecomCallService {
  static const platform = MethodChannel('zealchat.telecom/calls');
  
  // Show incoming call
  Future<void> showIncomingCall({
    required String callId,
    required String callerName,
    required String callType,
    required String roomId,
    required String authToken,
  }) async {
    await platform.invokeMethod('showIncomingCall', {
      'callId': callId,
      'callerName': callerName,
      'callType': callType,
      'roomId': roomId,
      'authToken': authToken,
    });
  }
  
  // Listen to call events
  void listenToCallEvents() {
    platform.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'call_accepted':
          await _handleCallAccepted(call.arguments['callId']);
          break;
        case 'call_rejected':
          await _handleCallRejected(call.arguments['callId']);
          break;
        case 'call_ended':
          await _handleCallEnded(call.arguments['callId']);
          break;
      }
    });
  }
}
```

---

## Testing Plan

### Phase 1 Testing (Immediate Fixes):
```bash
# 1. Build and install
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk

# 2. Check permissions
adb shell dumpsys package com.zealchat.com | grep permission

# 3. Test notification permission
# - Fresh install should request permission on app start
# - Check logs: "✅ Notification permission granted"

# 4. Test local network permission (Android 17+ only)
# - Should request permission automatically
# - Check logs: "✅ Local network permission granted"

# 5. Test incoming call (app terminated)
# - Kill app
# - Send FCM call notification
# - ❌ Still expected to have no audio on Android 17
# - ✅ Should not crash due to missing permissions
```

### Phase 2 Testing (Telecom API):
```bash
# 1. Test incoming call (app terminated)
# - Kill app
# - Send FCM call notification
# - ✅ Should show system call UI
# - ✅ Should have audio when answered

# 2. Check audio hardening status
adb shell dumpsys audio | grep AudioHardening
# Should show: level: none (WIU granted)

# 3. Test on Android 17 device
# - Incoming call while app terminated
# - Outgoing call
# - Background/foreground transitions
# - All should have working audio
```

---

## Rollout Strategy

### Week 1: Deploy Phase 1 Fixes
- ✅ Permissions fixes
- ✅ ProGuard rules
- ✅ Error handling
- **Target:** Reduce crash rate, improve stability

### Week 2-3: Implement Phase 2 (Telecom API)
- Implement ConnectionService
- Create Flutter bridge
- Update call flows
- **Target:** Full Android 17 compatibility

### Week 4: Testing & Release
- Test on Android 13-17 devices
- QA validation
- Beta release
- **Target:** Production deployment

---

## Risk Mitigation

### Risk 1: Breaking Existing Functionality
**Mitigation:**
- Keep Phase 1 fixes separate from Phase 2
- Deploy incrementally
- Feature flag for Telecom API

### Risk 2: Complex Migration
**Mitigation:**
- Thorough testing plan
- Reference implementation from Google samples
- Fallback to flutter_callkit_incoming for Android <17

### Risk 3: Play Store Rejection
**Mitigation:**
- Prepare permission justifications
- Test on actual Android 17 device before submission
- Document all changes in release notes

---

## Success Criteria

### Phase 1 (Immediate Fixes):
- ✅ No crashes due to missing permissions
- ✅ Notifications work on fresh install (Android 13+)
- ✅ Local network connections succeed (Android 17+)
- ✅ HMS SDK classes preserved in release builds

### Phase 2 (Telecom API):
- ✅ Audio works in background calls (Android 17+)
- ✅ System call UI integration
- ✅ No "AudioHardening" failures in logs
- ✅ All call scenarios pass on Android 17

### Final Goal:
**ZealChat works perfectly on Android 13-17 and future versions**

---

## Resources

- [Android Telecom API Guide](https://developer.android.com/develop/connectivity/telecom/voip-app/telecom)
- [ConnectionService Reference](https://developer.android.com/reference/android/telecom/ConnectionService)
- [Jetpack Telecom Library](https://developer.android.com/jetpack/androidx/releases/core#core-telecom-1.1.0)
- [Background Audio Hardening](https://developer.android.com/about/versions/17/changes/bg-audio)

---

## Current Status

✅ **Phase 1 Completed** (Immediate fixes deployed)
⏳ **Phase 2 Pending** (Telecom API migration - 2-3 days work)

**Next Steps:**
1. Test Phase 1 fixes on Pixel device
2. Get crash logs to confirm diagnosis
3. Begin Phase 2 implementation if Android 17 confirmed
