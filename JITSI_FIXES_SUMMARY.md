# Jitsi Video Call System - Comprehensive Fix Summary

## Problem
Users were stuck on prejoin/lobby screens and couldn't join 1-on-1 video calls instantly like WhatsApp.

## Root Causes Identified

### 1. **Missing Firestore Trigger (CRITICAL)**
- The `generateJitsiTokens` function was commented out in `functions/src/index.ts`
- App creates call document → expects tokens to be auto-generated → waits forever
- **Fix**: Uncommented and deployed `generateJitsiTokens` and `updateCallStatusOnJoin`

### 2. **Wrong Moderator Logic**
- Only caller was set as moderator (receiver was guest)
- Guests trigger lobby/waiting room even when lobby is disabled
- **Fix**: Both users in 1-on-1 calls are now moderators

### 3. **Lobby Enabled on VPS**
- Docker environment had `ENABLE_LOBBY` defaulting to `true`
- Even with moderator tokens, lobby module was loaded in Prosody
- **Fix**: Added `ENABLE_LOBBY=0` to `.env` and restarted containers

### 4. **Incorrect Feature Flags in Flutter App**
- Used `'prejoin.enabled'` with hyphens (incorrect)
- Should use `'welcomepage.enabled'` and dot notation per native SDK docs
- **Fix**: Updated to match official Android SDK patterns

### 5. **JWT Structure Issues**
- `moderator` field needs to be at root level AND in `context.user`
- Some Jitsi versions check both locations
- **Fix**: Added `moderator` to both locations in JWT payload

## Changes Made

### Cloud Functions (`functions/src/`)

#### `index.ts`
```typescript
// Re-enabled Firestore triggers
export {
  generateJitsiTokens,
  updateCallStatusOnJoin,
} from './calls/jitsiCallFunctions';
```

#### `jitsiCallFunctions.ts`
1. **Updated moderator logic** (line ~142):
```typescript
// For 1-on-1 calls, BOTH users must be moderators to skip lobby
const isOneOnOne = participantIds.length === 2;
const isModerator = isOneOnOne ? true : (participant.role === "host");
```

2. **Fixed JWT structure** (line ~65):
```typescript
const payload: JitsiTokenPayload = {
  context: {
    user: {
      id: userId,
      name: userName,
      avatar: userAvatar,
      email: userEmail,
      moderator: isModerator, // ADDED: for compatibility
    },
  },
  aud: "jitsi",
  iss: JITSI_CONFIG.appId,
  sub: JITSI_CONFIG.serverDomain,
  room: roomName,
  exp: now + JITSI_CONFIG.tokenExpiration,
  moderator: isModerator, // Primary field at root
};
```

3. **Added comprehensive logging**

#### `jitsiCallableFunctions.ts`
- Added detailed logging to `getCallJoinToken` and `makeToken`
- Both users set as moderators: `moderator: true`

### Flutter App (`lib/features/calls/services/`)

#### `jitsi_call_service.dart`
Updated feature flags to match native SDK patterns:
```dart
featureFlags: {
  // Prejoin and lobby controls (dot notation)
  'welcomepage.enabled': false,
  'prejoin.enabled': false,
  'lobby-mode.enabled': false,
  'security-options.enabled': false,
  
  // Essential controls
  'video-mute.enabled': true,
  'audio-mute.enabled': true,
  'toolbox.enabled': true,
  'filmstrip.enabled': true,
}
```

### VPS Server (`call.zealmessenger.chat`)

#### Docker Configuration
**File**: `/opt/zealchat/docker-jitsi-meet-stable-11248-2/.env`
```bash
ENABLE_AUTH=1
ENABLE_GUESTS=1
ENABLE_LOBBY=0  # ADDED - Critical!
JWT_APP_ID=zealmessenger
JWT_APP_SECRET=2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0
JWT_ACCEPTED_ISSUERS=zealmessenger
JWT_ACCEPTED_AUDIENCES=jitsi
```

**Restarted containers**:
```bash
cd /opt/zealchat/docker-jitsi-meet-stable-11248-2
docker compose down
docker compose up -d
```

#### Web Config
**File**: `/root/.jitsi-meet-cfg/web/config.js`
```javascript
startVideoMuted = 0
prejoinConfig.enabled = false
welcomePage.disabled = true
enableLobbyChat = false
disableLobby = true
```

## Verification Steps

### 1. Check Cloud Functions Deployed
```bash
firebase functions:list
```
Should show:
- ✅ `generateJitsiTokens` (us-central1, Firestore trigger)
- ✅ `updateCallStatusOnJoin` (us-central1, Firestore trigger)
- ✅ `getCallJoinToken` (europe-west1, callable)

### 2. Check VPS Lobby Disabled
```bash
docker logs docker-jitsi-meet-stable-11248-2-prosody-1 2>&1 | grep -i lobby
```
Should show **NO OUTPUT** (lobby module not loaded)

### 3. Test Call Flow
1. **Clear app data**: `adb shell pm clear com.zealchat.com`
2. **Make call** from device A to device B
3. **Check logs**:
   - **Cloud Functions**: `firebase functions:log`
   - **Emulator**: `adb logcat | grep -i jitsi`

### Expected Behavior
1. ✅ Caller initiates call
2. ✅ `generateJitsiTokens` trigger fires automatically
3. ✅ JWT tokens stored in Firestore `participants.{uid}.authToken`
4. ✅ Receiver accepts call
5. ✅ Both users join instantly (NO prejoin screen, NO lobby)
6. ✅ Video works on both devices

## JWT Token Structure (Final)

```json
{
  "aud": "jitsi",
  "iss": "zealmessenger",
  "sub": "call.zealmessenger.chat",
  "room": "zealchat_ROOM_ID_TIMESTAMP",
  "iat": 1731508800,
  "nbf": 1731508795,
  "exp": 1731512400,
  "moderator": true,
  "context": {
    "user": {
      "id": "USER_UID",
      "name": "User Name",
      "email": "user@zealchat.app",
      "avatar": "https://...",
      "moderator": true
    }
  }
}
```

## Architecture Overview

```
1. App creates call document in Firestore
   ↓
2. generateJitsiTokens trigger fires (Firestore onCreate)
   ↓
3. Generates JWT tokens for ALL participants
   ↓
4. Stores tokens: participants.{uid}.authToken
   ↓
5. App reads tokens from Firestore
   ↓
6. Joins Jitsi with token + feature flags
   ↓
7. Jitsi server validates JWT
   ↓
8. Both users are moderators → skip lobby
   ↓
9. Instant WhatsApp-style connection!
```

## Key Lessons Learned

1. **Firestore triggers must be exported** in `index.ts` to deploy
2. **Both users need moderator role** in 1-on-1 calls to skip lobby
3. **Lobby is separate from prejoin** - both must be disabled
4. **Feature flags use dot notation** (`welcomepage.enabled` not `welcome-page.enabled`)
5. **JWT `moderator` field** should be at root AND in context.user for compatibility
6. **Docker .env changes** require container restart to apply
7. **Mobile SDKs** require specific feature flag format per native SDK docs

## Deployed Functions

```bash
firebase deploy --only functions:generateJitsiTokens,functions:updateCallStatusOnJoin,functions:getCallJoinToken
```

**Status**: ✅ All deployed successfully

## References

- [Jitsi Android SDK Docs](https://jitsi.github.io/handbook/docs/dev-guide/android-sdk)
- [JWT Authentication](https://jitsi.github.io/handbook/docs/devops-guide/secure-domain)
- [Feature Flags](https://github.com/jitsi/jitsi-meet/blob/master/config.js)

---

**Date**: 2026-11-13  
**Status**: ✅ Ready for testing
