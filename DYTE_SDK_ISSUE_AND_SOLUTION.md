# Dyte SDK Build Issue & Recommended Solution

## Critical Problem

The `dyte_core_android` package (v0.3.9+1) has a **fundamental compatibility issue** with modern Android Gradle Plugin:

### Issues:
1. **Unresolved reference 'R' in Kotlin code** - The package's layout resources aren't being generated
2. **Package is DISCONTINUED** - `pub.dev` shows it's replaced by `realtimekit_core`
3. **Incompatible with AGP 8+** - Namespace conflicts and build system changes
4. **Cannot be fixed locally** - The R class generation requires package-level fixes

### Root Cause:
The package references layout resources (`R.layout.*`) in its Kotlin code, but with the new namespace system in Android Gradle Plugin 8+, these resources aren't being generated properly.

```kotlin
// These files have "Unresolved reference 'R'" errors:
- LivestreamView.kt
- DytePluginView.kt
- ScreenShareView.kt  
- DyteSelfVideoView.kt
- DyteVideoView.kt
```

## ⚠️ THIS PACKAGE CANNOT BUILD ON MODERN FLUTTER

## Recommended Solutions

### Option 1: Remove Dyte SDK (RECOMMENDED)

Implement calls using WebRTC directly or simpler alternatives:

**Pros:**
- Actually works with modern Android/Flutter
- Smaller app size
- More control over implementation
- No discontinued dependencies

**Cons:**
- More implementation work
- Need to handle WebRTC signaling ourselves

**Implementation:**
1. Remove `dyte_core` and `dyte_core_android` from `pubspec.yaml`
2. Use `flutter_webrtc` package instead
3. Implement custom signaling with Firebase RTDB
4. Keep call_handler.dart, call_service.dart (they don't depend on Dyte)
5. Replace ActiveCallScreen with custom WebRTC UI

### Option 2: Wait for Package Update (NOT RECOMMENDED)

Wait for `dyte_core_android` to fix namespace compatibility.

**Pros:**
- Might work eventually

**Cons:**
- Package is DISCONTINUED  
- No guarantee of fix
- Can't ship app now
- Blocks all development

### Option 3: Use Updated Package (IF AVAILABLE)

Try the replacement package mentioned:
```yaml
dependencies:
  realtimekit_core: ^latest  # Successor to dyte_core
```

**Pros:**
- Official successor
- Should be compatible

**Cons:**
- API may be different
- Would require code rewrite
- Not verified to work

## Implementation Guide for Option 1 (WebRTC)

### 1. Update pubspec.yaml

```yaml
dependencies:
  # Remove these:
  # dyte_core: ^0.3.0
  
  # Add these:
  flutter_webrtc: ^0.11.7
  # Keep existing:
  firebase_database: ^11.1.4
  flutter_callkit_incoming: ^2.0.0+2
  cloud_functions: ^5.0.0
```

### 2. Create WebRTC Service

```dart
// lib/features/calls/services/webrtc_service.dart
class WebRTCService {
  final RTCPeerConnection? _peerConnection;
  final FirebaseDatabase _rtdb;
  
  Future<void> initializeCall(String callId) async {
    // Create peer connection
    // Handle ICE candidates via RTDB
    // Setup media streams
  }
  
  Future<void> joinCall(String callId) async {
    // Get offer from RTDB
    // Create answer
    // Exchange ICE candidates
  }
}
```

### 3. Update ActiveCallScreen

Replace Dyte UI with custom WebRTC UI:
```dart
class ActiveCallScreen extends StatefulWidget {
  // Use RTCVideoRenderer instead of Dyte views
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();
}
```

### 4. Keep Existing Infrastructure

These files work without Dyte:
- ✅ `call_handler.dart` - Background call handling
- ✅ `call_service.dart` - Firestore/RTDB management
- ✅ `call_model.dart` - Data models
- ✅ Cloud Functions - Call notifications
- ✅ `incoming_call_screen.dart` - Answer UI
- ✅ `outgoing_call_screen.dart` - Calling UI

Only replace:
- ❌ `dyte_call_service.dart` → `webrtc_service.dart`
- ❌ `active_call_screen.dart` (Dyte UI) → Custom WebRTC UI

## Current State Summary

### ✅ Working Components (No Dyte Dependency)
- Call data models
- Firebase integration (Firestore + RTDB)
- Cloud Functions for call orchestration
- FCM notifications
- Background call handling (CallKit/ConnectionService)
- Android permissions and configuration
- Call UI screens (incoming/outgoing)

### ❌ Broken Component (Dyte Dependency)
- Active call screen with video rendering
- Dyte SDK initialization
- Dyte meeting management

## Decision Required

**You must choose:**

1. **Remove Dyte and use WebRTC** (1-2 days work, but will actually work)
2. **Try realtimekit_core** (unknown amount of work, may not work)
3. **Accept that build is impossible with current packages**

## Immediate Next Steps

If choosing Option 1 (WebRTC):

```powershell
# 1. Remove Dyte
# Edit pubspec.yaml, remove dyte_core lines

# 2. Add WebRTC
flutter pub add flutter_webrtc

# 3. Delete files using Dyte
rm lib/features/calls/services/dyte_call_service.dart
rm lib/features/calls/screens/dyte_call_screen.dart

# 4. Update active_call_screen.dart to not use Dyte

# 5. Build should work
flutter build apk --debug
```

---

**Bottom Line**: The Dyte SDK package is fundamentally broken for modern Flutter/Android and is discontinued. You cannot build your app with it. Choose an alternative path forward.

