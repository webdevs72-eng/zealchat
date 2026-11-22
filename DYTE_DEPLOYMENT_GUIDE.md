# Dyte Call System - Deployment Guide

## 📋 Prerequisites

Before deploying, ensure you have:

1. ✅ **Dyte Account**: Sign up at [https://dyte.io](https://dyte.io)
2. ✅ **Dyte API Credentials**: Get Organization ID and API Key from Dyte Dashboard
3. ✅ **Firebase Project**: With Cloud Functions enabled
4. ✅ **Node.js**: v16 or higher installed
5. ✅ **Firebase CLI**: Installed globally (`npm install -g firebase-tools`)

---

## 🔑 Step 1: Configure Dyte Credentials

### A. Create Dyte Account & Get Credentials

1. Go to [https://dev.dyte.io](https://dev.dyte.io)
2. Sign up or log in
3. Navigate to **API Keys** section
4. Copy your:
   - **Organization ID** (e.g., `abc123-def456-ghi789`)
   - **API Key** (e.g., `dyte_api_key_xxxxxxxxxxxxx`)

### B. Store Credentials in Firestore

Add your Dyte credentials to Firestore:

**Collection:** `app_settings`  
**Document:** `dyte`  

```json
{
  "org_id": "your-organization-id",
  "api_key": "your-api-key",
  "enabled": true
}
```

**Using Firebase Console:**
1. Open Firebase Console → Firestore Database
2. Create collection `app_settings` if it doesn't exist
3. Create document with ID `dyte`
4. Add the fields above

**Using Firebase CLI:**
```bash
firebase firestore:set app_settings/dyte '{
  "org_id": "your-organization-id",
  "api_key": "your-api-key",
  "enabled": true
}'
```

---

## 🎯 Step 2: Create Dyte Presets

Presets define participant permissions (audio/video, screen share, etc.).

### Required Presets:

1. **`group_call_host`** - For call initiators
   - Can enable/disable audio/video
   - Can screen share
   - Can record (optional)
   - Can end call for all

2. **`group_call_participant`** - For regular participants
   - Can enable/disable audio/video
   - Can screen share
   - Cannot end call for others

3. **`audio_conference_participant`** - For audio-only calls
   - Audio only (no video)
   - Can mute/unmute
   - Cannot enable video

### Creating Presets:

1. Log in to Dyte Dashboard
2. Navigate to **Presets** section
3. Click **Create Preset**
4. Configure permissions for each preset
5. **Important:** Use exact names above (case-sensitive)

**Example Preset Configuration (JSON):**

```json
{
  "name": "group_call_host",
  "audio": {
    "canProduceAudio": true,
    "canConsumeAudio": true
  },
  "video": {
    "canProduceVideo": true,
    "canConsumeVideo": true
  },
  "screenShare": {
    "canProduceScreenshare": true,
    "canConsumeScreenshare": true
  },
  "chat": {
    "canSendTextMessage": true,
    "canReceiveTextMessage": true
  },
  "plugins": {
    "canStart": true,
    "canClose": true
  },
  "permissions": {
    "kickParticipant": true,
    "pinParticipant": true,
    "canRecord": false
  }
}
```

---

## 🚀 Step 3: Deploy Cloud Functions

### A. Install Dependencies

```bash
cd functions
npm install
```

### B. Build Functions

```bash
npm run build
```

### C. Deploy All Functions

```bash
firebase deploy --only functions
```

**Or deploy specific call functions:**

```bash
firebase deploy --only functions:createDyteMeetingV2,functions:addParticipantToMeeting,functions:handleCallEvents,functions:checkMissedCalls
```

### D. Verify Deployment

Check Firebase Console → Functions to ensure all deployed successfully:

- ✅ `createDyteMeetingV2` - Firestore onCreate trigger
- ✅ `addParticipantToMeeting` - Firestore onUpdate trigger
- ✅ `handleCallEvents` - RTDB onWrite trigger
- ✅ `checkMissedCalls` - Scheduled (every 1 minute)

---

## 🔐 Step 4: Update Firestore Security Rules

Add rules for the `calls` collection:

```javascript
match /calls/{callId} {
  // Allow authenticated users to create calls
  allow create: if isAuthenticated() && 
    request.resource.data.initiatorId == request.auth.uid;
  
  // Allow reading if user is a participant
  allow read: if isAuthenticated() && 
    request.auth.uid in resource.data.participants.keys();
  
  // Allow updating own participant status
  allow update: if isAuthenticated() && 
    request.auth.uid in resource.data.participants.keys() &&
    // Only allow updating participants map and timestamps
    request.resource.data.diff(resource.data).affectedKeys()
      .hasOnly(['participants', 'updatedAt', 'status', 'startedAt', 'endedAt']);
  
  // Prevent deletion
  allow delete: if false;
}
```

**Helper function (add at top of rules):**

```javascript
function isAuthenticated() {
  return request.auth != null;
}
```

**Deploy rules:**

```bash
firebase deploy --only firestore:rules
```

---

## 🗄️ Step 5: Update RTDB Security Rules

Add rules for `call_events` and `user_presence`:

```json
{
  "rules": {
    "call_events": {
      "$callId": {
        ".read": "auth != null",
        ".write": "auth != null"
      }
    },
    "user_presence": {
      "$userId": {
        ".read": "auth != null",
        ".write": "auth != null && auth.uid == $userId"
      }
    }
  }
}
```

**Deploy RTDB rules:**

```bash
firebase deploy --only database:rules
```

---

## 📱 Step 6: Flutter App Setup

### A. Install Dependencies

```bash
flutter pub get
```

### B. Add Ringtone Asset (Optional)

1. Create file: `assets/audio/ringtone.mp3`
2. Add your custom ringtone or use system default

### C. Run the App

```bash
flutter run
```

---

## 🧪 Step 7: Test the System

### Test Checklist:

#### ✅ **Test 1: Foreground Call**
1. Open app on two devices (Device A & Device B)
2. From Device A, tap call button in chat
3. Device B should show native call UI (CallKit/ConnectionService)
4. Accept call on Device B
5. Both should join Dyte meeting

#### ✅ **Test 2: Background Call**
1. On Device B, press home button (app in background)
2. From Device A, initiate call
3. Device B should show native call UI
4. Accept call → app should come to foreground

#### ✅ **Test 3: Terminated Call**
1. On Device B, force close app (swipe away from app switcher)
2. From Device A, initiate call
3. Device B should **still** show native call UI
4. Accept call → app should launch and join call

#### ✅ **Test 4: Decline Call**
1. Initiate call from Device A
2. Decline on Device B
3. Device A should see "Call declined"

#### ✅ **Test 5: Missed Call**
1. Initiate call from Device A
2. Don't answer on Device B for 60 seconds
3. Call should timeout
4. Device B should get "Missed call" notification

---

## 🐛 Troubleshooting

### Issue: "Dyte not configured" error

**Solution:** Verify Dyte credentials in Firestore `app_settings/dyte`

```bash
# Check credentials
firebase firestore:get app_settings/dyte
```

### Issue: No auth token for participants

**Solution:** Verify Dyte presets exist with exact names:
- `group_call_host`
- `group_call_participant`
- `audio_conference_participant`

### Issue: Calls not ringing when app is terminated

**Solution:**
1. Ensure FCM background handler is registered **before** `runApp()`
2. Check FCM notification payload includes `type: "call"`
3. Verify Android permissions are added (see Step 10)
4. For iOS, ensure VoIP push is configured (see Step 11)

### Issue: "Firebase messaging background handler not called"

**Solution:**
- Android: Check `AndroidManifest.xml` has all required permissions
- iOS: Check Background Modes are enabled in Xcode

### Issue: Cloud Function timeout errors

**Solution:** Increase function timeout:

```typescript
export const createDyteMeetingV2 = functions
  .runWith({ timeoutSeconds: 120 })
  .firestore.document("calls/{callId}")
  .onCreate(async (snap, context) => {
    // ...
  });
```

### View Cloud Function Logs

```bash
# View all logs
firebase functions:log

# View specific function
firebase functions:log --only createDyteMeetingV2

# Real-time logs
firebase functions:log --only createDyteMeetingV2 --follow
```

---

## 📊 Monitoring & Analytics

### View Call Stats in Firestore

```javascript
// Get all active calls
db.collection('calls')
  .where('status', '==', 'active')
  .get();

// Get call history for a user
db.collection('calls')
  .where('participants.<userId>', '!=', null)
  .orderBy('createdAt', 'desc')
  .limit(50)
  .get();
```

### Dyte Dashboard Analytics

1. Log in to Dyte Dashboard
2. Navigate to **Analytics** section
3. View:
   - Total meetings created
   - Active participants
   - Call duration statistics
   - Quality metrics

---

## 🔄 Updating the System

### Update Cloud Functions

```bash
cd functions
npm run build
firebase deploy --only functions
```

### Update Flutter App

```bash
flutter pub get
flutter run
```

---

## ⚙️ Advanced Configuration

### Custom Call Timeout

Edit `checkMissedCalls` function:

```typescript
const timeout = 90000; // 90 seconds instead of 60
```

### Custom Dyte Region

Edit `createDyteMeetingV2` function:

```typescript
{
  title: `ZealChat ${callData.type || "audio"} call`,
  preferred_region: "us-east-1", // Change region
  record_on_start: false,
}
```

### Enable Call Recording

1. Update Dyte preset `group_call_host`:
   ```json
   {
     "permissions": {
       "canRecord": true
     }
   }
   ```

2. Update `createDyteMeetingV2`:
   ```typescript
   {
     record_on_start: true
   }
   ```

---

## 📚 Resources

- [Dyte Documentation](https://docs.dyte.io)
- [Dyte Flutter SDK](https://docs.dyte.io/flutter/quickstart)
- [Dyte REST API](https://docs.dyte.io/api)
- [Flutter CallKit Incoming](https://pub.dev/packages/flutter_callkit_incoming)
- [Firebase Cloud Messaging](https://firebase.google.com/docs/cloud-messaging)

---

## ✅ Deployment Checklist

Before going to production, ensure:

- [ ] Dyte credentials stored securely in Firestore
- [ ] All 3 Dyte presets created
- [ ] Cloud Functions deployed successfully
- [ ] Firestore security rules updated
- [ ] RTDB security rules updated
- [ ] Android permissions configured (see next steps)
- [ ] iOS VoIP setup complete (see next steps)
- [ ] Tested in foreground, background, and terminated states
- [ ] Tested on both Android and iOS
- [ ] Call quality verified on real devices
- [ ] Error handling tested (decline, timeout, network issues)

---

**✨ Your Dyte call system is now ready for deployment!**

**Next Steps:**
1. Configure Android native setup (permissions, ConnectionService)
2. Configure iOS native setup (VoIP, CallKit, Background Modes)
3. Test thoroughly on physical devices
4. Monitor Cloud Function logs for errors
5. Gather user feedback and iterate

---

*For support, refer to the architecture document: `DYTE_CALL_SYSTEM_ARCHITECTURE.md`*
