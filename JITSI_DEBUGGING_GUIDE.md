# Jitsi Call Debugging Guide

## Comprehensive Logging Added

I've added extensive logging throughout the entire Jitsi call flow. Here's what to look for:

### 1. **Call Initiation** (jitsi_call_service.dart)
```
🎬 Initiating audio/video call from [name] to [count] recipient(s)
✅ Call document created: [callId] (room: [roomId])
✅ Call initiated successfully: [callId]
```

### 2. **Accepting Incoming Call** (jitsi_incoming_call_screen.dart)
```
========== ACCEPT CALL FLOW STARTED ==========
✅ [Jitsi] Accepting call: [callId]
   Call data:
      callId: ...
      roomId: ...
      type: ...
      initiatorName: ...
      current user ID: ...
   
   Step 1: Accepting call in Firestore...
   ✅ Call accepted in Firestore
   
   Step 2: Fetching updated call data with JWT token...
   ✅ Updated call data retrieved
      Call status: ...
      Participants count: ...
   
   Step 3: Extracting JWT token for current user...
      My participant data exists: true/false
      My participant status: ...
      JWT token exists: true/false
      JWT token length: ...
      JWT token (first 100 chars): eyJ...
      
✅ JWT token ready
========== PROCEEDING TO NAVIGATION ==========
```

### 3. **Joining Conference** (jitsi_active_call_screen.dart)
```
========== JOIN CONFERENCE FLOW STARTED ==========
🎬 [Jitsi] Joining conference...
   Parameters received:
      callId: ...
      roomId: ...
      displayName: ...
      avatarUrl: ...
      isVideoCall: true/false
      recipientId: ...
      recipientName: ...
      jwtToken length: ...
      jwtToken (first 100 chars): eyJ...
      
   Calling JitsiCallService.joinConference()...
   joinConference() returned: true/false
   
   UI state updated:
      _isJoining: false
      _hasJoined: true
      _isVideoMuted: ...
      
✅ [Jitsi] Conference join initiated: new join/rejoined existing
========== JOIN CONFERENCE FLOW COMPLETED ==========
```

### 4. **Jitsi SDK Join** (jitsi_call_service.dart - joinConference)
```
🚪 Joining Jitsi conference...
   Room ID: ...
   Display Name: ...
   Video: true/false
   
📋 Configuring Jitsi options...
   room: ...
   token length: ...
   token (first 50 chars): eyJ...
   displayName: ...
   
✅ Options configured successfully

📡 Calling jitsiMeet.join()...
✅ Successfully initiated Jitsi join
```

### 5. **Conference Events**
```
✅ ZealChat call connected: [url]
🔄 Joining conference: [url]
👤 Participant joined: [name] ([participantId])
👋 Participant left: [participantId]
🎤 Audio muted/unmuted
📹 Video muted/unmuted
🔚 ZealChat call ended: [error/normal]
🚪 Ready to close conference
```

### 6. **Ending Call** (jitsi_call_service.dart)
```
🔚 ========== END CALL STARTED ==========
   User [userId] ending call [callId]
   
   Step 1: Leaving Jitsi conference...
   ✅ Jitsi conference left successfully
   
   Step 2: Fetching call document from Firestore...
   Call document exists: true/false
   Call type: 1-on-1/group
   Total participants: ...
   
   🔚 Ending entire 1-on-1 call for all participants
   ✅ Firestore updated successfully
   
   Step 3: Writing to RTDB...
   ✅ RTDB event written
   
✅ ========== END CALL COMPLETED ==========
```

## How to Debug

### Step 1: Clear Logcat
```bash
adb logcat -c
```

### Step 2: Start Capturing Logs
```bash
adb logcat | grep -i "flutter\|jitsi"
```

### Step 3: Make a Call

Open the app and make/receive a call. Watch for:

1. **ACCEPT CALL FLOW** logs - shows JWT token being retrieved
2. **JOIN CONFERENCE FLOW** logs - shows parameters passed to Jitsi
3. **Jitsi SDK** logs - shows actual join attempt
4. Any **ERROR** logs with stack traces

## Key Things to Check

### 1. JWT Token Format
Look for the "JWT token (first 100 chars)" log. It should start with:
```
eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJjb250ZXh0...
```

**Decode it** at [jwt.io](https://jwt.io) and verify:
- `aud`: "jitsi"
- `iss`: "zealchat"
- `sub`: "call.zealmessenger.chat"
- `room`: matches roomId
- `exp`: not expired
- `context.user`: has name, email, id

### 2. Room ID
Should look like:
```
zealchat_[callId]_[timestamp]
```

### 3. Server URL
Should be:
```
https://call.zealmessenger.chat
```

### 4. Common Errors

**"JWT token not available after retry"**
- Firebase Function didn't generate token
- Check Firebase Functions logs: `firebase functions:log`

**"java.lang.NullPointerException"**
- SDK Context initialization failed
- This is a known bug in v10.2.0
- Solution: Restart app and retry

**"MalformedURLException: no protocol"**
- serverURL not set correctly
- Check jitsi_call_service.dart line ~175

**"Invalid JWT"**
- Token signature doesn't match
- Verify JITSI_APP_SECRET in Firebase Functions matches Jitsi server

## Firebase Functions Logs

Check if JWT tokens are being generated:

```bash
firebase functions:log --only generateJitsiTokens
```

Look for:
```
🔐 [Jitsi] Generating JWT tokens for call: [callId]
   🔑 Generating token for: [userName] (host/guest)
✅ [Jitsi] Generated [count] JWT tokens for call [callId]
```

## Next Steps After Testing

1. **Capture full logcat** from when you accept call until the error
2. **Share the logs** focusing on these sections:
   - ACCEPT CALL FLOW
   - JOIN CONFERENCE FLOW  
   - Any FATAL/ERROR lines
   - Jitsi SDK logs

3. **Check Firebase Console**:
   - Go to Firestore → calls → [your-call-id]
   - Verify `participants.[yourUserId].authToken` exists
   - Copy the token and decode it at jwt.io

4. **Test Firebase Function directly**:
   ```javascript
   // In Firebase Console
   const callId = "test_call_123";
   admin.firestore().collection('calls').doc(callId).set({
     roomId: 'test_room',
     sdkType: 'jitsi',
     participants: {
       'YOUR_USER_ID': {
         status: 'ringing',
         role: 'host'
       }
     }
   });
   ```
   
   Then check if `authToken` is added to the participant.

## Expected Log Sequence (Success)

```
========== ACCEPT CALL FLOW STARTED ==========
✅ Call accepted in Firestore
✅ Updated call data retrieved
JWT token exists: true
JWT token length: 500+
========== PROCEEDING TO NAVIGATION ==========

========== JOIN CONFERENCE FLOW STARTED ==========
jwtToken length: 500+
jwtToken (first 100 chars): eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...
Calling JitsiCallService.joinConference()...

🚪 Joining Jitsi conference...
📋 Configuring Jitsi options...
token length: 500+
✅ Options configured successfully
📡 Calling jitsiMeet.join()...
✅ Successfully initiated Jitsi join

🔄 Joining conference: https://call.zealmessenger.chat/...
✅ ZealChat call connected: https://call.zealmessenger.chat/...
========== JOIN CONFERENCE FLOW COMPLETED ==========
```

## Files Modified with Logging

1. `lib/features/calls/services/jitsi_call_service.dart`
   - initiateCall()
   - joinConference()
   - leaveConference()
   - endCall()
   - All event handlers

2. `lib/features/calls/screens/jitsi_incoming_call_screen.dart`
   - _acceptCall()
   - _navigateToActiveCall()

3. `lib/features/calls/screens/jitsi_active_call_screen.dart`
   - _joinConference()

## Logging Symbols

- 🎬 = Action started
- ✅ = Success
- ❌ = Error
- ⚠️ = Warning
- 📞 = Call-related
- 🔐 = Security/JWT
- 🚪 = Join/Leave
- 🔚 = End
- 📋 = Configuration
- 📡 = Network operation
- 👤 = Participant
- 🎤 = Audio
- 📹 = Video

All logs follow the pattern:
```
[Symbol] [Component] Message
   Detail 1: value
   Detail 2: value
```

This makes it easy to grep and follow the flow.
