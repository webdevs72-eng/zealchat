# Proper Jitsi Implementation - Based on Your Research

## What Was Wrong ❌

Your previous implementation had:
1. **Firestore onCreate triggers** - causing conflicts when multiple systems listen to the same event
2. **Hardcoded secrets** - security issue
3. **Wrong app ID** - `zealchat` instead of `zealmessenger`
4. **Complex state management** - unnecessary participant tracking
5. **Wrong region** - default instead of `europe-west1`

## Correct Implementation ✅

Based on your research, I've implemented the proper version:

### Firebase Functions (Backend)

**File:** `functions/src/calls/jitsiCallableFunctions.ts`

**Key Features:**
- ✅ Uses Firebase Functions **v2** (`onCall`)
- ✅ Uses **`defineSecret`** for secure secret management
- ✅ **Callable functions** instead of Firestore triggers
- ✅ Simple JWT generation with proper claims
- ✅ Region set to `europe-west1`
- ✅ Correct app ID: `zealmessenger`
- ✅ App Check enforcement

**Functions:**
1. `createCall` - Initiates a call and returns JWT token
2. `getCallJoinToken` - Generates JWT for receiver to join
3. `acceptCall` - Marks call as accepted
4. `rejectCall` - Rejects incoming call
5. `endCall` - Ends active call

### Flutter Service (Client)

Your research shows the simple client implementation:

```dart
class ZealChatCallService {
  final FirebaseFunctions functions =
      FirebaseFunctions.instanceFor(region: 'europe-west1');
  final JitsiMeet jitsi = JitsiMeet();

  Future<Map<String, dynamic>> createCall({
    required String receiverId,
    required String callType,
  }) async {
    final result = await functions
        .httpsCallable('createCall')
        .call({
      'receiverId': receiverId,
      'callType': callType,
    });
    return Map<String, dynamic>.from(result.data);
  }

  Future<Map<String, dynamic>> acceptCall(String callId) async {
    await functions.httpsCallable('acceptCall').call({
      'callId': callId,
    });
    final result = await functions
        .httpsCallable('getCallJoinToken')
        .call({'callId': callId});
    return Map<String, dynamic>.from(result.data);
  }

  Future<void> joinCall({
    required String roomName,
    required String token,
    required String callType,
    required String displayName,
  }) async {
    final options = JitsiMeetConferenceOptions(
      serverURL: 'https://call.zealmessenger.chat',
      room: roomName,
      token: token,
      userInfo: JitsiMeetUserInfo(
        displayName: displayName,
      ),
      configOverrides: {
        'startWithAudioMuted': false,
        'startWithVideoMuted': callType == 'audio',
        'prejoinPageEnabled': false,
      },
    );
    await jitsi.join(options);
  }

  Future<void> hangUp(String callId) async {
    await jitsi.hangUp();
    await functions.httpsCallable('endCall').call({
      'callId': callId,
    });
  }

  Future<void> rejectCall(String callId) async {
    await functions.httpsCallable('rejectCall').call({
      'callId': callId,
    });
  }
}
```

## Deployment Steps ✅

### 1. Set the Secret
```bash
cd functions
echo "2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0" | firebase functions:secrets:set JITSI_JWT_SECRET
```

### 2. Deploy Functions
```bash
cd functions
npm run build
firebase deploy --only functions:createCall,functions:getCallJoinToken,functions:acceptCall,functions:rejectCall,functions:endCall
```

### 3. Delete Old Functions (Optional)
```bash
firebase functions:delete generateJitsiTokens handleJitsiCallTimeout updateCallStatusOnJoin calculateCallDuration verifyJitsiConfig sendJitsiIncomingCallNotification --force
```

## JWT Token Structure ✅

```json
{
  "aud": "zealmessenger",
  "iss": "zealmessenger",
  "sub": "call.zealmessenger.chat",
  "room": "zc_<uuid>",
  "iat": 1234567890,
  "nbf": 1234567885,
  "exp": 1234568190,
  "context": {
    "user": {
      "id": "userId",
      "name": "User Name",
      "moderator": true
    }
  }
}
```

## Call Flow ✅

### Initiating a Call:
1. **Caller** calls `createCall(receiverId, callType)`
2. Function creates call document in Firestore
3. Function generates JWT token for caller
4. Function sends FCM notification to receiver
5. Function returns `{callId, roomName, jwt, jitsiDomain}`
6. **Caller** calls `joinCall()` with the JWT token

### Receiving a Call:
1. **Receiver** gets FCM notification with `{callId, callerId, callerName, roomName, callType}`
2. **Receiver** shows incoming call UI
3. **Receiver** calls `acceptCall(callId)`
4. Function marks call as "accepted"
5. **Receiver** calls `getCallJoinToken(callId)`
6. Function generates JWT token for receiver
7. Function returns `{jwt, roomName, jitsiDomain}`
8. **Receiver** calls `joinCall()` with the JWT token

### Ending a Call:
1. Either participant calls `hangUp(callId)`
2. Jitsi SDK ends the conference
3. Function marks call as "ended"
4. Function notifies the other participant

## Why This is Better ✅

### Security:
- ✅ Secret stored in Google Secret Manager (not in code)
- ✅ App Check enforcement
- ✅ Authentication required for all functions
- ✅ Permission checks (only participants can join/end calls)

### Simplicity:
- ✅ No Firestore triggers = no conflicts
- ✅ Client calls functions directly = predictable flow
- ✅ Simple JWT generation = easy to debug
- ✅ No complex state management

### Reliability:
- ✅ Callable functions = automatic retries
- ✅ Transactional updates = no race conditions
- ✅ FCM token cleanup = no notification failures
- ✅ Proper error handling with HttpsError

### Performance:
- ✅ Region optimization (europe-west1)
- ✅ Max instances = 20 (auto-scaling)
- ✅ Short-lived JWT tokens (5 minutes)
- ✅ Minimal Firestore reads

## Next Steps 🚀

1. **Wait for deployment to complete**
2. **Update Flutter app** to use the new service class
3. **Remove old Jitsi service** (jitsi_call_service.dart)
4. **Test calls** with the new implementation
5. **Fix ProGuard** if still crashing (see previous doc)

## VPS Configuration Required ⚙️

Your Jitsi server at `call.zealmessenger.chat` must have:

### `/etc/prosody/conf.avail/call.zealmessenger.chat.cfg.lua`
```lua
VirtualHost "call.zealmessenger.chat"
    authentication = "token"
    app_id = "zealmessenger"
    app_secret = "2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0"
    allow_empty_token = false
```

### `/etc/jitsi/meet/call.zealmessenger.chat-config.js`
```javascript
var config = {
    hosts: {
        domain: 'call.zealmessenger.chat',
        muc: 'conference.call.zealmessenger.chat'
    },
    bosh: '//call.zealmessenger.chat/http-bind',
    websocket: 'wss://call.zealmessenger.chat/xmpp-websocket',
    
    enableUserRolesBasedOnToken: true,
    
    // Other settings...
};
```

## Troubleshooting 🔍

### If JWT fails:
- Check app_id matches: `zealmessenger`
- Check app_secret matches on VPS
- Check token hasn't expired (5 min TTL)
- Decode JWT at https://jwt.io to verify claims

### If call doesn't connect:
- Check VPS is accessible: `curl https://call.zealmessenger.chat`
- Check WebRTC ports open: UDP 10000-20000
- Check FCM notifications are being sent
- Check logcat for errors

### If ProGuard crashes:
- See `JITSI_CRASH_ROOT_CAUSE_AND_FIX.md`
- Ensure comprehensive ProGuard rules are applied
- Or disable ProGuard temporarily: `isMinifyEnabled = false`

## Summary

This implementation follows **best practices** for Jitsi + Firebase:
- Uses callable functions (not triggers)
- Proper secret management
- Simple and secure JWT generation
- Clean separation of concerns
- Easy to debug and maintain

The previous implementation was overcomplicated and conflicted with itself. This new version is clean, secure, and follows the official Jitsi recommendations.
