# Test FCM Incoming Call Notification

## Issue Identified
The web caller isn't sending FCM notifications to the Android device. The logs show no incoming FCM messages.

## Quick Test: Send Manual FCM Notification

### Step 1: Get Device FCM Token
Run on Android device logcat or in app:
```dart
// Check FCMService.initialize() logs for token
```

Or force print it in your app.

### Step 2: Send Test Notification via Firebase Console

1. Go to Firebase Console → Cloud Messaging → Send your first message
2. Notification:
   - Title: "Test Call"
   - Text: "Incoming call test"
3. Target: Single device
4. FCM token: [paste your device token]
5. Additional options → Custom data:
   ```
   type: incoming_call
   call_id: test-call-123
   caller_id: test-user
   caller_name: Test Caller
   call_type: voice
   ```
6. Send now

### Step 3: Check Result
- ✅ Should see native full-screen incoming call UI
- ✅ Check logcat for: `flutter_callkit_incoming call UI displayed`

---

## Root Cause Analysis

Looking at the web console logs, I see:
- ❌ No FCM send logs
- ❌ getUserMedia error (camera/mic not accessible)

**The web caller is NOT sending FCM notifications!**

### What's Missing:
Your web caller needs to:
1. Call Firebase Cloud Functions or backend API
2. Backend sends FCM high-priority data message
3. Android device receives FCM → shows native call UI

### Check Your Web Caller Code:
Look for where it initiates the call. It should do something like:

```javascript
// When user clicks "Call" button
async function initiateCall(calleeId) {
  // 1. Create call document in Firestore
  const callRef = await firestore.collection('calls').add({
    callerId: currentUserId,
    calleeId: calleeId,
    status: 'ringing',
    // ... other data
  });
  
  // 2. CRITICAL: Send FCM notification
  await sendFCMNotification(calleeId, {
    type: 'incoming_call',
    call_id: callRef.id,
    caller_id: currentUserId,
    caller_name: 'John Doe',
    call_type: 'voice'
  });
  
  // 3. Connect to LiveKit
  // ...
}
```

---

## Solution

### Option 1: Cloud Functions (Recommended)
Create a Firebase Cloud Function that automatically sends FCM when a call document is created:

```javascript
// functions/index.js
exports.onCallCreated = functions.firestore
  .document('calls/{callId}')
  .onCreate(async (snapshot, context) => {
    const call = snapshot.data();
    
    if (call.status === 'ringing') {
      // Get callee's FCM token
      const userDoc = await admin.firestore()
        .collection('users')
        .doc(call.calleeId)
        .get();
      
      const fcmToken = userDoc.data()?.fcmToken;
      
      if (fcmToken) {
        // Send FCM notification
        await admin.messaging().send({
          token: fcmToken,
          data: {
            type: 'incoming_call',
            call_id: context.params.callId,
            caller_id: call.callerId,
            caller_name: call.callerName || 'Unknown',
            caller_avatar: call.callerAvatar || '',
            call_type: call.type || 'voice'
          },
          android: {
            priority: 'high',
          },
          apns: {
            headers: {
              'apns-priority': '10',
            },
          },
        });
      }
    }
  });
```

### Option 2: Backend API
If you have a backend server, create an endpoint:

```javascript
// POST /api/calls/initiate
app.post('/api/calls/initiate', async (req, res) => {
  const { calleeId, callerId, callerName, callType } = req.body;
  
  // 1. Create call in Firestore
  const callRef = await db.collection('calls').add({
    callerId,
    calleeId,
    callerName,
    type: callType,
    status: 'ringing',
    createdAt: admin.firestore.FieldValue.serverTimestamp()
  });
  
  // 2. Get callee's FCM token
  const user = await db.collection('users').doc(calleeId).get();
  const fcmToken = user.data()?.fcmToken;
  
  // 3. Send FCM notification
  if (fcmToken) {
    await admin.messaging().send({
      token: fcmToken,
      data: {
        type: 'incoming_call',
        call_id: callRef.id,
        caller_id: callerId,
        caller_name: callerName,
        call_type: callType
      },
      android: { priority: 'high' }
    });
  }
  
  res.json({ callId: callRef.id });
});
```

---

## Verification Steps

1. **Add logging to web caller:**
   ```javascript
   console.log('📤 Sending FCM notification to:', calleeId);
   const result = await sendFCM(...);
   console.log('✅ FCM sent:', result);
   ```

2. **Check Android logcat after triggering call:**
   ```powershell
   adb logcat -s FirebaseMessaging:D flutter:I
   ```
   
   Should see:
   ```
   D FirebaseMessaging: Received message with data payload
   I flutter: 📨 FCM background message received
   I flutter: ✅ flutter_callkit_incoming call UI displayed
   ```

3. **If no FCM message appears:**
   - FCM is not being sent from web/backend
   - Check web console for errors
   - Verify backend/Cloud Functions are deployed
   - Check Firebase Functions logs

---

## Current Status

❌ **FCM notifications are NOT being sent**  
✅ Android app is ready to receive them  
✅ flutter_callkit_incoming is properly configured  

**Next Step:** Fix the web caller to actually send FCM notifications when initiating calls!
