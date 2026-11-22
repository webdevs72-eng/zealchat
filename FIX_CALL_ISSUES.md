# Fixing Call System Issues

## Problems Identified

1. **App uses OLD Firestore call service** instead of new RTDB service
2. **Custom modal shows when app is open** (should use CallKit exclusively)
3. **Race condition**: User accepts from terminated → app opens → shows custom modal again
4. **Inconsistent behavior**: Works sometimes, fails other times (due to mixing old/new systems)

## Root Causes

### 1. Two Call Services Running
- `call_service.dart` (OLD - Firestore, 20+ second delay)
- `call_service_rtdb.dart` (NEW - RTDB, < 100ms)
- App providers still reference OLD service

### 2. Duplicate Call Handling
- **CallKit** handles incoming calls in background/terminated
- **Custom Modal** (`main_screen.dart`) listens to Firestore and shows dialog
- Both try to handle the same call → race condition

### 3. Flow Mismatch
```
CURRENT BROKEN FLOW:
1. FCM → CallKit shows (good)
2. User accepts in CallKit
3. App opens
4. main_screen.dart sees Firestore call → shows custom modal (BAD!)
5. User confused - already accepted in CallKit

CORRECT FLOW SHOULD BE:
1. FCM → CallKit shows
2. User accepts in CallKit
3. CallKitEventHandler updates RTDB: status = "connected"
4. App opens, detects RTDB status = "connected"
5. Navigate DIRECTLY to ActiveCallScreen (no modal!)
```

## Solution

### Step 1: Use RTDB Service Everywhere
✅ DONE: Updated `call_providers.dart` to use `CallServiceRTDB`

### Step 2: Remove Custom Modal Listener
Need to DISABLE the `incomingCallsProvider` listener in `main_screen.dart`
- CallKit handles ALL incoming calls (foreground, background, terminated)
- No need for custom Flutter modal

### Step 3: Handle CallKit Accept Event
When user accepts from CallKit:
- `CallKitEventHandler` updates RTDB
- App detects RTDB change
- Navigate to `ActiveCallScreen` immediately
- Skip any custom modals

### Step 4: Remove Old Functions
The logs show old functions still running:
- `sendIncomingCallNotification` (old Firestore-based)
- Should be: `sendIncomingCallNotificationRTDB` (new RTDB-based)

## Implementation Plan

1. ✅ Switch providers to RTDB service
2. ⏳ Comment out custom modal listener in main_screen.dart
3. ⏳ Update CallKit handler to navigate directly to call screen
4. ⏳ Ensure CallKit works in ALL states (foreground, background, terminated)
5. ⏳ Remove old call service file (call_service.dart)
6. ⏳ Test all scenarios

## Expected Behavior After Fix

### Scenario 1: App Terminated
1. FCM arrives → CallKit UI shows immediately
2. User taps Accept → CallKitEventHandler fires
3. Handler updates RTDB: callee.status = "connected"
4. App launches → reads RTDB
5. Sees status = "connected" → navigate to ActiveCallScreen
6. LiveKit connects → call active!

### Scenario 2: App in Foreground
1. FCM arrives → CallKit UI shows (overlays app)
2. User taps Accept → CallKitEventHandler fires
3. Handler updates RTDB: callee.status = "connected"
4. App already running, listens to RTDB
5. Detects change → navigate to ActiveCallScreen
6. LiveKit connects → call active!

### Scenario 3: App in Background
Same as terminated state - CallKit handles everything!

## Why This Will Work

1. **Single source of truth**: RTDB only (no Firestore mixing)
2. **Single UI**: CallKit only (no custom modal)
3. **Clear state machine**: 
   - ringing → CallKit shows
   - connected → navigate to call screen
   - declined → dismiss
   - missed → show notification
4. **Fast**: RTDB < 100ms (vs Firestore 20+ seconds)
5. **Reliable**: Native CallKit APIs designed for this exact use case
