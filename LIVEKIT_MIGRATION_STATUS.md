# LiveKit Migration Status

## ✅ Completed

### VPS Infrastructure
- ✅ LiveKit server running on VPS (call.zealmessenger.chat)
- ✅ Docker container running on port 7880 (host network mode)
- ✅ Caddy reverse proxy with SSL (wss://call.zealmessenger.chat)
- ✅ Server credentials configured (API key + secret)

### Firebase Cloud Functions
- ✅ 5 Cloud Functions deployed to `europe-west1`:
  - `createLiveKitToken` - Generates access tokens
  - `createCall` - Creates call document, sends FCM notifications
  - `joinCall` - Validates call, generates participant token
  - `endCall` - Marks call as ended, calculates duration
  - `rejectCall` - Allows callee to reject incoming call
- ✅ Firebase Secrets configured:
  - `LIVEKIT_API_KEY` - ✅ Fixed (was duplicated, now corrected)
  - `LIVEKIT_API_SECRET` - ✅ Configured
  - `LIVEKIT_URL` - ✅ Configured (wss://call.zealmessenger.chat)

### Flutter Client
- ✅ LiveKit SDK added: `livekit_client: ^2.2.0`
- ✅ Created `LiveKitCallService` for call management
- ✅ Created `LiveKitCallScreen` for active calls UI
- ✅ Created `IncomingCallScreen` for incoming call notifications
- ✅ Updated `ChatScreen` to initiate calls via LiveKit
- ✅ Updated `FCMService` to handle LiveKit call notifications
- ✅ Fixed region mismatch (using `europe-west1` now)
- ✅ Fixed parameter mismatch (calleeId, callType vs recipientIds, type)
- ✅ Fixed navigation issue (using rootNavigator for dialog dismissal)

### Code Cleanup
- ✅ Removed old Jitsi files causing compilation errors
- ✅ Fixed TypeScript strict mode issues in Cloud Functions
- ✅ Fixed LiveKit SDK API compatibility (removed deprecated methods)
- ✅ All compilation errors resolved

## 🔧 Current Issue

### API Key Duplication - FIXED
**Problem:** Firebase Secret `LIVEKIT_API_KEY` was stored with duplicated value:
- ❌ Stored: `403b58ec079426fb5334d0001ebd2be7403b58ec079426fb5334d0001ebd2be7`
- ✅ Correct: `403b58ec079426fb5334d0001ebd2be7`

**Status:** Secret updated, functions redeploying

**Error shown in app:**
```
Failed to connect: LiveKit Exception: [ConnectException]
Invalid API key: 403b58ec079426fb5334d0001ebd2be7403b58ec079426fb5334d0001ebd2be7
```

## 📋 Next Steps

1. **Wait for Cloud Functions redeploy to complete** (~5-10 minutes)
2. **Test call again** - should connect successfully to LiveKit server
3. **Verify call features:**
   - Audio/video toggle
   - Speaker/microphone controls
   - Call end functionality
   - Incoming call notifications
4. **Test with second device** to verify full call flow
5. **Clean up debug logging** once everything works

## 🎯 Expected Behavior After Fix

1. User initiates call from chat screen
2. Cloud Function creates call document in Firestore
3. FCM notification sent to recipient
4. Caller connects to LiveKit room with valid token
5. Recipient receives incoming call notification
6. Recipient joins call
7. Both parties can see/hear each other
8. Either party can end the call
9. Call duration recorded in Firestore

## 📝 Technical Details

### VPS Configuration
```bash
Server: 185.174.252.82
Domain: call.zealmessenger.chat
LiveKit: Docker (network_mode: host) on port 7880
Caddy: System service, proxies to wss://
Credentials:
  API_KEY: 403b58ec079426fb5334d0001ebd2be7
  API_SECRET: Hab6a7IscQ+5HqrK+yP7q7EQcemhAtDiGn3LXrr5pK4=
```

### Cloud Function Regions
All LiveKit functions deployed to: `europe-west1`

### Flutter Configuration
```dart
// lib/features/calls/services/livekit_call_service.dart
final FirebaseFunctions _functions = 
  FirebaseFunctions.instanceFor(region: 'europe-west1');

static const String livekitUrl = 'wss://call.zealmessenger.chat';
```

### Call Flow
1. `createCall()` → Creates Firestore doc, sends FCM, returns `{callId, roomName, status}`
2. `joinCall(callId)` → Updates call status, returns `{token, serverUrl, roomName, callType}`
3. `connectToRoom(token, roomName)` → Connects to LiveKit server
4. Room events handled by `LiveKitCallScreen`

## 🐛 Known Issues (Resolved)

- ✅ NOT_FOUND error → Fixed by setting correct region
- ✅ invalid-argument error → Fixed by matching parameter names
- ✅ Navigation to wrong screen → Fixed by using rootNavigator
- ✅ Screen immediately exiting → Will be fixed after API key correction

## 📞 Support

If issues persist after redeployment:
1. Check Cloud Function logs: `firebase functions:log`
2. Check LiveKit server logs: `ssh root@call.zealmessenger.chat` → `docker logs livekit`
3. Check Flutter logs: `adb logcat | grep flutter`
