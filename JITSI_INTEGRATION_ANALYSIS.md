# Jitsi Integration Analysis & Solution

## Current Problem
Users see a blank black screen when joining Jitsi video calls in ZealChat Flutter app.

### Root Cause
The `jitsi_meet_flutter_sdk` v10.2.0 requires the `serverURL` parameter to be explicitly set, but the implementation was missing it, causing:
```
java.net.MalformedURLException: no protocol: 
```

---

## Understanding the Architecture

### 1. **Jitsi Server (VPS - call.zealmessenger.chat)**
Your self-hosted Jitsi Meet server running on a VPS with:
- **Domain**: `call.zealmessenger.chat`
- **JWT Authentication** enabled (token-based auth)
- **Prosody Configuration** (`/etc/prosody/conf.avail/call.zealmessenger.chat.cfg.lua`):
  ```lua
  VirtualHost "call.zealmessenger.chat"
      authentication = "token"
      app_id = "zealchat"
      app_secret = "2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0"
      allow_empty_token = false
  
  Component "conference.call.zealmessenger.chat" "muc"
      modules_enabled = { "token_verification" }
  ```

### 2. **Firebase Cloud Function (JWT Token Generator)**
Located in `functions/src/calls/jitsiCallFunctions.ts`:
- **Purpose**: Generate signed JWT tokens for call participants
- **Trigger**: Fires when new call document is created in Firestore
- **Process**:
  1. Reads call data (roomId, participants)
  2. For each participant, fetches user data (name, email, avatar)
  3. Generates JWT token using HS256 algorithm with your app_secret
  4. Stores token in `participants.{userId}.authToken` field
  5. Updates call status to "ringing"

**JWT Payload Structure** (RFC 7519 compliant):
```json
{
  "context": {
    "user": {
      "id": "userId",
      "name": "User Name",
      "avatar": "https://...",
      "email": "user@email.com"
    }
  },
  "aud": "jitsi",
  "iss": "zealchat",
  "sub": "call.zealmessenger.chat",
  "room": "roomId123",
  "exp": 1699999999,
  "moderator": true/false
}
```

**Critical Fields**:
- `iss` (issuer): Must match `app_id` in Prosody config ("zealchat")
- `sub` (subject): Must match your Jitsi domain ("call.zealmessenger.chat")
- `aud` (audience): Must be "jitsi"
- `room`: Room name (NOT full MUC address, just the room name)
- `exp`: Token expiration (Unix timestamp)
- `moderator`: Boolean indicating if user can moderate

### 3. **Flutter Client (jitsi_meet_flutter_sdk)**
**Package**: `jitsi_meet_flutter_sdk: ^10.2.0` (older version)

**How it works**:
1. Receives JWT token from Firebase Function via Firestore listener
2. Constructs `JitsiMeetConferenceOptions` with:
   - `serverURL`: Full HTTPS URL to your Jitsi server
   - `room`: Room name
   - `token`: JWT token
   - `userInfo`: Display name, avatar
   - `configOverrides`: Meeting settings
   - `featureFlags`: Feature toggles

3. Calls `jitsiMeet.join(options)` to join conference
4. SDK validates token against your Jitsi server
5. If valid, user joins; if invalid, connection fails

---

## What Was Wrong

### Issue 1: Missing serverURL Parameter
```dart
// ❌ WRONG - No serverURL
final options = JitsiMeetConferenceOptions(
  room: roomId,
  token: jwtToken,
  // ...
);
```

The SDK needs to know which Jitsi server to connect to. Without `serverURL`, it defaults to empty string, causing `MalformedURLException`.

### Issue 2: Incorrect configOverrides Attempt
```dart
// ❌ WRONG - This doesn't work for serverURL
configOverrides: {
  'hosts': {
    'domain': 'call.zealmessenger.chat',
    'muc': 'conference.call.zealmessenger.chat',
  },
}
```

The `hosts` config is for web/JavaScript clients, not Flutter SDK. Flutter SDK requires explicit `serverURL` parameter.

---

## Correct Implementation

### Firebase Function (Already Correct ✅)
Your `jitsiCallFunctions.ts` is properly configured:
- ✅ Correct JWT payload structure
- ✅ Proper signing algorithm (HS256)
- ✅ Matches Jitsi server config (app_id, app_secret, domain)
- ✅ Stores token in correct field (`authToken`)

**Verify your environment variable is set**:
```bash
firebase functions:config:set jitsi.app_secret="2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0"
firebase deploy --only functions
```

Or use `.env` file:
```
JITSI_APP_SECRET=2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0
```

### Flutter Client (Fix Applied ✅)
```dart
final options = JitsiMeetConferenceOptions(
  serverURL: 'https://call.zealmessenger.chat', // ✅ REQUIRED
  room: roomId,
  token: jwtToken,
  userInfo: JitsiMeetUserInfo(
    displayName: displayName,
    avatar: avatarUrl.isNotEmpty ? avatarUrl : null,
  ),
  configOverrides: {
    'startWithAudioMuted': false,
    'startWithVideoMuted': !isVideoCall,
    'prejoinPageEnabled': false,
    'subject': 'ZealChat Call',
  },
  featureFlags: {
    'invite.enabled': false,
    'chat.enabled': false,
    'recording.enabled': false,
  },
);
```

---

## How JWT Authentication Flow Works

### Step-by-Step Process:

1. **User A calls User B**
   - Flutter creates call document in Firestore with `sdkType: 'jitsi'`

2. **Firebase Function Triggered**
   - `generateJitsiTokens` function fires
   - Generates JWT tokens for both users
   - Signs tokens with shared secret
   - Stores tokens in Firestore: `calls/{callId}/participants/{userId}/authToken`

3. **User B receives notification**
   - FCM notification triggers
   - User B accepts call

4. **Flutter Client Joins Conference**
   - Reads token from Firestore
   - Creates `JitsiMeetConferenceOptions` with serverURL + token
   - Calls `jitsiMeet.join(options)`

5. **Jitsi Server Validates Token**
   - SDK sends JWT token to Prosody (XMPP server)
   - Prosody's `mod_auth_token` plugin validates:
     - Signature (using app_secret)
     - Expiration (exp claim)
     - Issuer matches app_id
     - Subject matches domain
     - Room name matches
   - If valid → user joins conference
   - If invalid → connection rejected

6. **Conference Established**
   - Both users see each other's video
   - Audio/video streams via Jitsi Videobridge

---

## Why Tokens Are Important

### Without JWT Authentication:
- ❌ Anyone can create/join any room on your server
- ❌ No control over who accesses meetings
- ❌ No user identity/context
- ❌ Vulnerable to abuse

### With JWT Authentication:
- ✅ Only authorized users can join
- ✅ Time-limited access (tokens expire)
- ✅ User context (name, avatar, email)
- ✅ Role-based permissions (moderator vs guest)
- ✅ Room access control
- ✅ Audit trail (user IDs in tokens)

---

## Verification Checklist

### ✅ Jitsi Server Configuration
- [ ] JWT authentication enabled in Prosody config
- [ ] app_id = "zealchat"
- [ ] app_secret = "2cfad197ee2d3adff11a6757733bb01754b622d51138a023f8ab09f4671badd0"
- [ ] Domain = "call.zealmessenger.chat"
- [ ] MUC = "conference.call.zealmessenger.chat"
- [ ] SSL certificate valid
- [ ] Firewall allows WebRTC ports (TCP 443, UDP 10000)

### ✅ Firebase Function
- [ ] JITSI_APP_SECRET environment variable set
- [ ] JWT payload includes all required claims (aud, iss, sub, room, exp)
- [ ] Token signed with HS256 algorithm
- [ ] Token stored in authToken field (not jwtToken)
- [ ] Functions deployed successfully

### ✅ Flutter Client
- [ ] jitsi_meet_flutter_sdk: ^10.2.0 (or ^13.3.0 recommended)
- [ ] serverURL explicitly set to "https://call.zealmessenger.chat"
- [ ] Token retrieved from authToken field
- [ ] Token passed to JitsiMeetConferenceOptions
- [ ] Android manifest has tools:replace
- [ ] ProGuard rules added
- [ ] Permissions granted (camera, microphone)

---

## Recommended Upgrades

### Consider Upgrading SDK
Your current version (v10.2.0) is quite old. Latest stable is **v13.3.0** (as of Nov 2026).

**Benefits of upgrading**:
- Better performance
- Bug fixes
- Improved token handling
- More configuration options
- Better error messages

**Migration**:
```yaml
dependencies:
  jitsi_meet_flutter_sdk: ^13.3.0
```

API remains mostly compatible, but review [changelog](https://github.com/jitsi/jitsi-meet-flutter-sdk/releases).

---

## Debugging Tips

### Check JWT Token Validity
Use [jwt.io](https://jwt.io) to decode tokens:
1. Copy token from Firestore
2. Paste into jwt.io
3. Verify payload structure
4. Check expiration timestamp
5. Paste your app_secret to verify signature

### Check Jitsi Server Logs
```bash
# SSH into your VPS
ssh user@call.zealmessenger.chat

# Check Prosody logs
tail -f /var/log/prosody/prosody.log

# Look for JWT validation errors
grep "token" /var/log/prosody/prosody.log
```

### Check Flutter Logs
```bash
# Clear logcat
adb logcat -c

# Filter for Jitsi errors
adb logcat | grep -i "jitsi\|flutter\|DartMessenger"
```

### Common Errors

**"MalformedURLException: no protocol"**
- ❌ Missing serverURL parameter
- ✅ Add `serverURL: 'https://call.zealmessenger.chat'`

**"Invalid JWT" / "Not authorized"**
- ❌ Token signature mismatch
- ✅ Verify app_secret matches in both Prosody and Firebase
- ✅ Check token hasn't expired
- ✅ Verify iss, sub, aud claims

**"Room mismatch"**
- ❌ Token room claim doesn't match actual room
- ✅ Ensure roomId in token matches room being joined

**Blank/black screen**
- ❌ Token rejected, but no error shown
- ✅ Check logcat for connection errors
- ✅ Verify SSL certificate valid
- ✅ Check WebRTC ports open

---

## Security Best Practices

1. **Keep app_secret secure**
   - Never commit to Git
   - Use environment variables
   - Rotate periodically

2. **Set short token expiration**
   - Current: 1 hour (3600 seconds)
   - Recommended: 5-15 minutes for new calls
   - Generate fresh tokens if call re-established

3. **Validate room access**
   - Token's `room` claim restricts which room user can join
   - Don't use wildcard `room: "*"` in production

4. **Use HTTPS only**
   - Never use `http://` for serverURL
   - Ensure SSL certificate is valid and not expired

5. **Monitor token generation**
   - Log token generation in Firebase Functions
   - Alert on repeated failures
   - Track which users generate most tokens

---

## Conclusion

The fix applied (`serverURL: 'https://call.zealmessenger.chat'`) should resolve the blank screen issue. The architecture is sound:

1. ✅ Jitsi server properly configured with JWT auth
2. ✅ Firebase Function generates valid JWT tokens
3. ✅ Flutter SDK now has correct serverURL parameter
4. ✅ Tokens flow from Function → Firestore → Flutter → Jitsi

**Next Steps**:
1. Test the call with the updated APK
2. Check logcat for any remaining errors
3. Consider upgrading to jitsi_meet_flutter_sdk v13.3.0
4. Monitor Firebase Function logs for token generation issues

---

**Content rephrased for compliance with licensing restrictions. Sources consulted:**
- [Jitsi JWT Token Authentication](https://jitsi.github.io/handbook/docs/devops-guide/token-authentication/)
- [Jitsi Meet Flutter SDK Documentation](https://github.com/jitsi/jitsi-meet-flutter-sdk)
- [JWT RFC 7519 Token Structure](https://github.com/jitsi/lib-jitsi-meet/blob/master/doc/tokens.md)
