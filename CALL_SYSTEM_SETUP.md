# Call System Setup Complete ✅

## What Was Fixed

### 1. ✅ UI Alignment Fixed
Both call screens now have properly centered UI elements:
- **Outgoing Call Screen** (`lib/features/calls/screens/outgoing_call_screen.dart`)
  - Added `mainAxisAlignment: MainAxisAlignment.center` and `crossAxisAlignment: CrossAxisAlignment.center`
  - Wrapped all UI elements (avatar, name, call type, buttons) in `Center` widgets
  
- **Incoming Call Screen** (`lib/features/calls/screens/incoming_call_screen.dart`)
  - Added `mainAxisAlignment: MainAxisAlignment.center` and `crossAxisAlignment: CrossAxisAlignment.center`
  - Centered all UI elements
  - Fixed button spacing (60px between Accept/Decline buttons)

### 2. ✅ Cloud Functions Deployed
All Dyte call functions are now live:

**Functions Deployed:**
1. `createDyteMeeting` - Firestore onCreate trigger that creates Dyte meeting when call is initiated
2. `addParticipantToMeeting` - Firestore onUpdate trigger that adds participants and generates auth tokens
3. `handleCallEvents` - RTDB trigger that handles call events (accepted, declined, ended)
4. `checkMissedCalls` - Scheduled function (runs every minute) to mark missed calls

**What Each Function Does:**

#### `createDyteMeeting`
- **Trigger:** When `/calls/{callId}` document is created
- **Action:** 
  - Fetches Dyte API credentials from Firestore (`app_settings/dyte`)
  - Creates a Dyte meeting via REST API
  - Updates call document with `meetingId`
  - Changes status from `initiating` → `ringing`

#### `addParticipantToMeeting`
- **Trigger:** When `/calls/{callId}` document is updated with `meetingId`
- **Action:**
  - Adds all participants to the Dyte meeting
  - Generates auth tokens for each participant
  - Stores tokens in Firestore (`participants.{userId}.authToken`)
  - **Sends FCM notifications to recipients** 📲

#### `handleCallEvents`
- **Trigger:** When events are written to `/call_events/{callId}/{eventId}` in RTDB
- **Action:**
  - `accepted` → Updates participant status, sets call to `active`
  - `declined` → Updates participant status, marks call as `rejected` if all declined
  - `ended` → Updates participant left time, calculates duration

#### `checkMissedCalls`
- **Trigger:** Scheduled every 1 minute
- **Action:**
  - Finds calls with status `ringing` for >60 seconds
  - Updates participants to `missed` status
  - Sends missed call notifications

## 🚨 IMPORTANT: Set Dyte API Credentials

For the call system to work, you **MUST** configure Dyte API credentials in Firestore:

### Step 1: Get Dyte Credentials
1. Go to https://dev.dyte.io/dashboard
2. Create an account or log in
3. Create a new organization (or use existing)
4. Copy your:
   - **Organization ID** (e.g., `a1b2c3d4-e5f6-7890-ab12-cd34ef567890`)
   - **API Key** (e.g., `dytexxx...`)

### Step 2: Add to Firestore
Go to Firebase Console → Firestore Database → Create document:

**Collection:** `app_settings`  
**Document ID:** `dyte`

**Fields:**
```
org_id: YOUR_ORGANIZATION_ID
api_key: YOUR_API_KEY
```

**Example:**
```javascript
{
  "org_id": "a1b2c3d4-e5f6-7890-ab12-cd34ef567890",
  "api_key": "dytexxx..."
}
```

### Step 3: Or Add Via Admin UI (Already Created!)
The admin settings screen already has Dyte configuration fields:
- `lib/features/admin/screens/admin_settings_screen.dart`
- Save the credentials there, and it will create the Firestore document

## How The Call Flow Works Now

### User A Initiates Call:
1. **User A** presses call button
2. `CallService.initiateCall()` creates call document in Firestore with status `initiating`
3. **Cloud Function `createDyteMeeting`** triggers:
   - Fetches Dyte credentials
   - Creates Dyte meeting
   - Updates document with `meetingId` and status `ringing`

4. **Cloud Function `addParticipantToMeeting`** triggers:
   - Adds User A and User B to Dyte meeting
   - Generates auth tokens
   - **Sends high-priority FCM notification to User B** 📲

5. User A sees `OutgoingCallScreen` showing "Calling..."

### User B Receives Call:
6. **User B's device receives FCM notification** (even if app is closed!)
7. `CallHandler` processes notification:
   - Shows native CallKit UI (or flutter_callkit_incoming)
   - Rings phone, vibrates, plays ringtone
8. User B sees:
   - Native incoming call UI (if app closed/background)
   - OR `IncomingCallScreen` (if app open)

### User B Accepts:
9. User B presses Accept
10. `CallService.acceptCall()` updates Firestore + writes to RTDB
11. **Cloud Function `handleCallEvents`** processes `accepted` event
12. Both users navigate to `ActiveCallScreen` with Dyte SDK

### Call Ends:
13. Either user presses End Call
14. `CallService.endCall()` writes to RTDB
15. **Cloud Function `handleCallEvents`** processes `ended` event
16. Call duration calculated, document updated

## Why User B Wasn't Receiving Calls Before

**Problem:** The Cloud Functions weren't deployed!
- No `createDyteMeeting` → No meetingId generated
- No `addParticipantToMeeting` → No auth tokens, **no FCM notifications sent**
- User B's device never received the notification payload

**Solution:** ✅ Deployed all 4 functions

## Testing Checklist

### Before Testing:
- [ ] Dyte API credentials added to Firestore (`app_settings/dyte`)
- [ ] Both User A and User B have FCM tokens registered
- [ ] Both users granted microphone/camera permissions

### Test Scenario:
1. **User A** initiates call to **User B**
2. **User A** should see:
   - ✅ Outgoing call screen (centered UI)
   - ✅ "Calling..." status
3. **User B** should see (within 2-3 seconds):
   - ✅ Incoming call notification (native UI)
   - ✅ Phone rings/vibrates
   - ✅ Incoming call screen (centered UI)
4. **User B** accepts call
5. Both users should see:
   - ✅ Active call screen with Dyte video/audio
   - ✅ Ability to mute, toggle camera, end call

### Debugging If Still Not Working:

#### Check Cloud Function Logs:
```bash
firebase functions:log --only createDyteMeeting,addParticipantToMeeting
```

Look for:
- ✅ "Creating Dyte meeting for call: {callId}"
- ✅ "Dyte meeting created: {meetingId}"
- ✅ "Adding participants to meeting: {meetingId}"
- ✅ "Call notification sent to {userId}"

#### Check Firestore:
Open `/calls/{callId}` document and verify:
- `meetingId` is populated (not empty string)
- `status` changed from `initiating` → `ringing`
- `participants.{userId}.authToken` exists for both users

#### Check User FCM Tokens:
Open `/users/{userId}` document and verify:
- `fcm_token` or `fcmToken` field exists and is not null

#### Check RTDB:
Open `/call_events/{callId}` and verify events are being written:
- `ringing` event when call starts
- `accepted` event when User B accepts
- `ended` event when call ends

## Runtime Upgrade

**Note:** Functions are now running on **Node.js 22** runtime (upgraded from Node.js 20 which was decommissioned).

---

## Summary

✅ **UI Alignment Fixed** - All elements centered  
✅ **Cloud Functions Deployed** - 4 functions live  
✅ **FCM Notifications** - High-priority data payload  
✅ **Runtime Updated** - Node.js 22  

**Next Step:** Add Dyte API credentials to Firestore, then test the complete call flow!
