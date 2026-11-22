# Contact Name Implementation for HMS Calls

## ✅ Flutter Changes Completed

### 1. Call Initiation (Caller Side)
- **File:** `lib/features/chats/screens/chat_screens.dart`
- **Changes:**
  - Fetches caller's phone number from Firestore
  - Looks up contact name from device contacts using `ContactsService`
  - Falls back to phone number if not in contacts
  - Passes `initiatorPhone` to call service

### 2. Call Storage
- **Files:** 
  - `lib/features/calls/services/hms_call_service.dart`
  - `lib/features/calls/services/call_service.dart`
- **Changes:**
  - Added `initiatorPhone` parameter to `initiateCall()` method
  - Stores `initiatorPhone` field in Firestore `calls` document

### 3. Incoming Call Display (Receiver Side)
- **Files:**
  - `lib/main.dart` (background handler)
  - `lib/core/services/fcm_service.dart` (foreground handler)
- **Changes:**
  - Looks up caller's phone number in receiver's device contacts
  - Uses contact name if found, otherwise shows phone number
  - Applied to both foreground and background call notifications

### 4. Crash Fixes
- **File:** `lib/features/calls/screens/hms_active_call_screen.dart`
- **Changes:**
  - Added `mounted` checks before all `setState()` calls
  - Prevents null check operator errors when widget is disposed

---

## 🔴 Cloud Function Changes Required

The cloud function that sends FCM notifications needs to be updated to include the caller's phone number in the payload.

### Location
Cloud function that triggers on `onCreate` of `calls` collection (likely named `createHMSMeeting` or similar)

### Required Changes

**Current FCM payload:**
```javascript
{
  type: 'call',
  callId: callId,
  callerName: callData.initiatorName,
  callerId: callData.initiatorId,
  callerAvatar: callData.initiatorAvatar,
  callType: callData.type,
  meetingId: roomId,
  authToken: recipientToken
}
```

**Updated FCM payload (add `callerPhone`):**
```javascript
{
  type: 'call',
  callId: callId,
  callerName: callData.initiatorName,
  callerId: callData.initiatorId,
  callerAvatar: callData.initiatorAvatar,
  callerPhone: callData.initiatorPhone, // ⭐ ADD THIS LINE
  callType: callData.type,
  meetingId: roomId,
  authToken: recipientToken
}
```

### Implementation Steps

1. **Read the `initiatorPhone` field from the call document:**
   ```javascript
   const callData = snapshot.data();
   const initiatorPhone = callData.initiatorPhone; // Get phone number
   ```

2. **Include it in the FCM notification data:**
   ```javascript
   const message = {
     token: recipientFcmToken,
     data: {
       type: 'call',
       callId: callId,
       callerName: callData.initiatorName,
       callerId: callData.initiatorId,
       callerAvatar: callData.initiatorAvatar || '',
       callerPhone: initiatorPhone || '', // ⭐ ADD THIS
       callType: callData.type,
       meetingId: roomId,
       authToken: recipientToken,
     },
     // ... rest of notification config
   };
   ```

3. **Deploy the updated cloud function:**
   ```bash
   firebase deploy --only functions:createHMSMeeting
   ```

---

## How It Works

### Call Flow

1. **User A initiates call to User B**
   - App fetches User A's phone number from Firestore
   - App looks up User A's contact name in User A's device contacts
   - App stores: `initiatorPhone`, `initiatorName` (contact name or phone number)

2. **Cloud function creates HMS room**
   - Reads `initiatorPhone` from Firestore
   - Sends FCM notification to User B with `callerPhone` field

3. **User B receives call notification**
   - App receives FCM with `callerPhone`
   - App looks up `callerPhone` in **User B's device contacts**
   - If found: shows contact name
   - If not found: shows phone number
   - Result: User B sees the name they saved for User A

### Fallback Behavior

- If `initiatorPhone` is null/empty → shows `initiatorName` from Firestore
- If contact not found → shows phone number
- If phone number not available → shows profile name

---

## Testing

### Test Cases

1. **Both users have each other in contacts:**
   - ✅ Should show contact names on both sides

2. **Caller has receiver in contacts, receiver doesn't:**
   - ✅ Caller sees receiver's contact name
   - ✅ Receiver sees caller's phone number

3. **Neither user has the other in contacts:**
   - ✅ Both see phone numbers

4. **Phone number not available:**
   - ✅ Falls back to Firestore profile name

### How to Test

1. Make sure both devices have contacts permission granted
2. Add each other's phone numbers to device contacts
3. Initiate a call
4. Check incoming call notification shows correct name

---

## Current Status

- ✅ **Flutter app updated** - all changes deployed
- ⏳ **Cloud function pending** - needs `callerPhone` field in FCM payload
- ✅ **Video working** - HMS dashboard configured to allow video publishing
- ✅ **Crashes fixed** - mounted checks added

---

## Notes

- **WhatsApp-style behavior:** Uses device contacts, not app profile names
- **Privacy:** Phone numbers are stored in Firestore but only used for contact lookup
- **Backward compatibility:** If `callerPhone` missing, falls back to `callerName`
