# Current Issue Analysis

## What You're Seeing

**Symptom:** After accepting call:
- Callee (you) sees empty/connecting screen (no mute/speaker/end buttons)
- Caller sees "connecting..." forever
- Call doesn't actually connect

## Root Cause

The app is now in a **hybrid state** - using BOTH systems:

### What's Working (RTDB):
1. ✅ CallKit shows incoming call
2. ✅ You accept → CallKit updates RTDB
3. ✅ App navigates to `/call/room_xyz`

### What's Broken (Firestore):
4. ❌ `ActiveCallScreen` receives `room_name` (e.g., `room_1789678020641_LQ87wI_5AgXTg`)
5. ❌ It calls `getCall(room_name)` → looks in **Firestore** for a document with that ID
6. ❌ Doesn't find it (because it's in **RTDB**, not Firestore)
7. ❌ Shows empty/loading screen forever

## The Code Flow

```dart
// main.dart - CallKit accept handler
navigatorKey.currentState?.context.go('/call/$roomName');
// Passes: room_1789678020641_LQ87wI_5AgXTg

// ActiveCallScreen - tries to load
final call = await ref.read(callServiceProvider).getCall(widget.callId);
// Looks in Firestore for document ID: room_1789678020641_LQ87wI_5AgXTg
// NOT FOUND! (it's in RTDB, not Firestore)

// Result: Shows loading/connecting forever
```

## Why This Happened

We switched the **signaling** to RTDB but the **UI** still expects Firestore:

| Component | Old System | New System | Status |
|-----------|-----------|------------|--------|
| Call Creation | Firestore | **RTDB** ✅ | Updated |
| FCM Notification | Old functions | **New Cloud Functions** ✅ | Updated |
| CallKit Display | Works | **Works** ✅ | Working |
| CallKit Accept | N/A | **Updates RTDB** ✅ | Working |
| Navigation | Firestore callId | **RTDB room_name** ✅ | Updated |
| ActiveCallScreen | **Firestore** ❌ | Needs RTDB | **BROKEN** |
| LiveKit Connection | Works | Works | Waiting for data |

## Solutions

### Option A: Quick Fix - Hybrid Approach (RECOMMENDED)
Keep Firestore for UI state, RTDB for signaling:

1. `createCall()` saves to **BOTH** Firestore AND RTDB
2. Firestore document ID = room_name
3. RTDB path = `/calls/{room_name}`
4. ActiveCallScreen reads from Firestore (existing code works)
5. CallKit updates RTDB (fast signaling)

**Pros:**
- Minimal code changes
- Existing screens work as-is
- Fast RTDB signaling
- Firestore for complex queries/history

**Cons:**
- Data in two places (but they serve different purposes)

### Option B: Full RTDB Rewrite
Rewrite `ActiveCallScreen` to use RTDB:

1. Replace all `getCall()` with RTDB reads
2. Replace all `watchCall()` with RTDB streams
3. Update all call status changes to RTDB
4. Remove Firestore dependencies

**Pros:**
- Single source of truth
- Fully consistent

**Cons:**
- Major refactoring needed
- High risk of bugs
- Time-consuming

## Recommended Fix (Option A)

Update `createCall()` to save the SAME data to Firestore WITH room_name as the document ID:

```dart
// Create in RTDB
await _rtdb.child('calls/$roomName').set(callData);

// ALSO create in Firestore with roomName as document ID
await _firestore.collection('calls').doc(roomName).set(call.toFirestore());

// Now ActiveCallScreen can find it!
```

This way:
- RTDB provides fast signaling (< 100ms)
- Firestore provides UI state (what ActiveCallScreen expects)
- Both use the SAME ID (room_name)
- Minimal code changes

## Files That Need Updates

1. **lib/features/calls/services/call_service.dart** ✅
   - Update `createCall()` to save to Firestore with roomName as doc ID

2. **lib/features/calls/screens/active_call_screen.dart** (Maybe)
   - Might work as-is if we save to Firestore with correct ID
   - If not, add RTDB reads

3. **lib/features/calls/services/call_service_rtdb.dart** (Future)
   - Eventually migrate everything here

## Next Step

Update `createCall()` to use `.doc(roomName)` instead of `.add()` so the Firestore ID matches the RTDB room_name.
