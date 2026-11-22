# Call System Architecture Audit

**Date:** 2026-09-17  
**Firebase Project:** flutterpay-b3e07  
**Status:** INCOMPLETE IMPLEMENTATION - Multiple critical issues found

---

## Executive Summary

The current call system has **critical architectural flaws** that prevent incoming calls from working when the app is in background/terminated state. The root cause is **NOT LiveKit** - it's the signaling and notification layer.

### Critical Issues Found

1. **❌ Agora SDK Leftovers**: Multiple references to Agora despite migration to LiveKit
2. **❌ Wrong Database Usage**: Using only Firestore when Firebase Realtime Database is needed for real-time signaling
3. **❌ Firestore Listener Delay**: 20+ second delay receiving call documents (as confirmed by logs)
4. **❌ No Proper CallKit Integration**: flutter_callkit_incoming not properly integrated with FCM
5. **❌ Background Handler Issues**: FCM background handler doesn't wake app properly

---

## Current Architecture

### Database Structure
```
Firestore (Only)
├── calls/
│   ├── {callId}
│   │   ├── caller_id
│   │   ├── receiver_id
│   │   ├── status: "ringing" | "ongoing" | "ended" | "missed" | "declined"
│   │   ├── room_name (LiveKit room)
│   │   ├── type: "voice" | "video"
│   │   ├── created_at
│   │   └── livekit_token
│   └── ...
├── profiles/
│   └── {userId}/fcm_token
└── fcm_notifications/
    └── {notifId} (triggers Cloud Function)
```

**Problem:** Firestore is NOT suitable for real-time call signaling. It has inherent latency (as seen in logs: 22 second delay).

### Call Flow (Current - BROKEN)

```
┌─────────┐                  ┌──────────┐                  ┌─────────┐
│  Web    │                  │Firebase  │                  │ Android │
│ Caller  │                  │ Backend  │                  │ Callee  │
└─────────┘                  └──────────┘                  └─────────┘
     │                             │                             │
     │ 1. Create call doc          │                             │
     ├────────────────────────────>│                             │
     │    calls/{callId}            │                             │
     │    status: "ringing"         │                             │
     │                              │                             │
     │                              │ 2. Cloud Function triggers  │
     │                              │    sendIncomingCallNotification
     │                              ├────────────>│               │
     │                              │             │               │
     │                              │ 3. Send FCM │               │
     │                              ├─────────────────────────────>│
     │                              │             │               │
     │                              │             │ 4. FCM received
     │                              │             │    (shows notification)
     │                              │             │               │
     │                              │             │ 5. User taps notification
     │                              │             │    App opens │
     │                              │             │               ├──┐
     │                              │             │               │  │ 6. Firestore listener
     │                              │             │               │<─┘    starts watching
     │                              │             │                      "calls" collection
     │                              │             │               │
     │                              │             │ ⏱️ 20+ SECONDS DELAY!
     │                              │             │               │
     │                              │ 7. Snapshot delivered       │
     │                              │<────────────────────────────│
     │                              │             │               │
     │                              │             │ 8. UI shows call
     │                              │             │    (too late) │
     └──────────────────────────────┴─────────────────────────────┘

**Issue:** By the time Firestore delivers the snapshot, 20+ seconds have passed.
The call has likely already been missed/declined.
```

---

## Agora Remnants Found

### Files with Agora References

1. **web/index.html** (Lines 21-31)
   ```html
   <!-- Agora Web SDK -->
   <script src="https://download.agora.io/sdk/release/AgoraRTC_N-4.21.0.js"></script>
   ```

2. **Documentation Files**
   - `VOICE_CALL_API_COMPARISON.md` - Recommends Agora
   - `PROJECT_SPECIFICATION.md` - References AgoraService
   - `FIREBASE_SETUP_INSTRUCTIONS.md` - Has `agora_app_id` config
   - Multiple SQL migration files in `supabase_migrations/`

3. **Database Schema**
   - `supabase_migrations/voice_call_schema.sql` - Agora-specific columns
   - `supabase_migrations/admin_settings_rpc.sql` - Returns `agora_app_id`

4. **Test Logs**
   - `dyte_test_logs.txt` - Shows "Agora not initialized" errors

### Code Files
✅ **Good News:** No Agora SDK in `pubspec.yaml` or Dart code.  
The Flutter app is clean - only documentation/web/SQL files need cleanup.

---

## Cloud Functions Analysis

### Current Cloud Functions

Located in `functions/src/`:

1. **sendFCMNotification.ts** - Generic FCM sender (triggers on `fcm_notifications/{id}`)
2. **sendChatNotification.ts** - Chat message notifications
3. **sendCallNotification.ts** - Incoming call notifications ✅ **EXISTS & DEPLOYED**

### Call Notification Function

```typescript
// Trigger: onCreate 'calls/{callId}'
export const sendIncomingCallNotification = functions.firestore
  .document('calls/{callId}')
  .onCreate(async (snapshot, context) => {
    // 1. Get receiver's FCM token from profiles/{receiverId}
    // 2. Send high-priority FCM with data:
    //    - type: "incoming_call"
    //    - call_id, caller_id, caller_name, call_type, room_name
    // 3. Update call doc: notification_sent=true
  });
```

**Status:** ✅ Function exists and **IS WORKING** (confirmed by caller logs showing FCM sent)

**Problem:** The function works, but the Android app doesn't handle the notification properly when terminated.

---

## Recommended Architecture (Industry Standard)

### 1. Database Structure

```
Firebase Realtime Database (NEW - for signaling)
└── calls/
    └── {roomName}/
        ├── caller/
        │   ├── uid
        │   ├── name
        │   └── status: "calling" | "connected" | "ended"
        ├── callee/
        │   ├── uid
        │   ├── name
        │   └── status: "ringing" | "connected" | "ended"
        └── metadata/
            ├── created_at
            ├── answered_at
            └── type: "voice" | "video"

Firestore (for history/archive only)
└── call_history/
    └── {callId}/ (archived after call ends)
```

**Why Realtime Database?**
- **< 100ms latency** vs Firestore's 2-20+ seconds
- **Built for signaling**: Presence detection, offline handling
- **Industry standard**: Used by all major calling apps (WhatsApp, Messenger, etc.)

### 2. Proper CallKit Integration

For Android when app is terminated, use **flutter_callkit_incoming** properly:

```dart
// In FCM background handler (top-level function)
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (message.data['type'] == 'incoming_call') {
    // Show native CallKit UI IMMEDIATELY
    await FlutterCallkitIncoming.showCallkitIncoming(params);
    
    // When user accepts:
    // 1. Write to Realtime Database: calls/{roomName}/callee/status = "connected"
    // 2. Connect to LiveKit
  }
}
```

### 3. Recommended Call Flow

```
┌─────────┐              ┌──────────┐              ┌─────────┐
│  Web    │              │ Firebase │              │ Android │
│ Caller  │              │ Realtime │              │ Callee  │
│         │              │    DB    │              │         │
└─────────┘              └──────────┘              └─────────┘
     │                        │                         │
     │ 1. Write to RTDB       │                         │
     ├───────────────────────>│                         │
     │ calls/{room}/caller    │                         │
     │                         │ 2. INSTANT listener    │
     │                         │    triggers (< 100ms)  │
     │                         ├────────────────────────>│
     │                         │                         │
     │                         │ 3. Show CallKit UI      │
     │                         │    (even if terminated) │
     │                         │                         │
     │ 4. Callee accepts       │                         │
     │<────────────────────────┼─────────────────────────┤
     │                         │                         │
     │ 5. Both connect to LiveKit room                   │
     ├─────────────────────────────────────────────────>│
     │                                                   │
     │ 6. Voice call established                         │
     │<──────────────────────────────────────────────────┤
     │                                                   │
     │ 7. On end: Archive to Firestore call_history     │
     └───────────────────────────────────────────────────┘
```

**Key Difference:** Use Realtime Database for signaling, Firestore for history.

---

## Testing Cloud Functions

### To test if Cloud Functions are working:

```bash
# 1. Check deployed functions
firebase functions:list

# 2. Watch function logs in real-time
firebase functions:log --follow

# 3. Test FCM notification manually
node functions/test_send_fcm.js

# 4. Check function execution
firebase functions:log --only sendIncomingCallNotification
```

### Expected in logs (when working):
```
📞 [CallNotification] New call created: {callId}
✅ [CallNotification] Found FCM token for receiver
✅ [CallNotification] FCM notification sent successfully: {messageId}
```

---

## Action Items

### Priority 1: Remove Agora Remnants ✅

- [ ] Remove Agora script from `web/index.html`
- [ ] Archive/delete Agora documentation files
- [ ] Remove Agora SQL migrations (if not using Supabase)

### Priority 2: Fix Database Architecture

- [ ] Enable Firebase Realtime Database
- [ ] Create call signaling structure in RTDB
- [ ] Keep Firestore only for call_history

### Priority 3: Fix CallKit Integration

- [ ] Properly handle FCM in background handler
- [ ] Show CallKit UI immediately when notification received
- [ ] Listen to Realtime Database for call status changes

### Priority 4: Update Call Flow

- [ ] Caller writes to RTDB instead of Firestore
- [ ] Callee listens to RTDB (instant)
- [ ] Both connect to LiveKit room
- [ ] Archive completed calls to Firestore

---

## References

### Official Documentation
- [LiveKit Flutter SDK](https://docs.livekit.io/reference/client-sdk-flutter/)
- [Firebase Realtime Database](https://firebase.google.com/docs/database)
- [flutter_callkit_incoming](https://pub.dev/packages/flutter_callkit_incoming)
- [FCM Background Messages](https://firebase.google.com/docs/cloud-messaging/flutter/receive#background_messages)

### Example Implementations
- [WebTrit CallKeep](https://github.com/WebTrit/webtrit_callkeep) - Flutter VoIP example
- [flutter_webrtc/callkeep](https://github.com/flutter-webrtc/callkeep) - Industry standard

---

## Conclusion

**The problem is NOT LiveKit.** LiveKit works perfectly for media transport.

**The problem IS the signaling layer:**
1. Using Firestore for real-time signaling (20+ second delay)
2. Not properly integrating CallKit with FCM
3. No Realtime Database for instant updates

**Solution:** Follow the industry-standard architecture:
- **Realtime Database** for call signaling (instant)
- **CallKit** for native incoming call UI (works when terminated)
- **LiveKit** for media transport (already working ✅)
- **Firestore** for call history only (not real-time)
