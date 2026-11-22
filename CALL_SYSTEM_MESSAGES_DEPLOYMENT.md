# Call System Messages Cloud Function

## Overview
Automatically creates system messages in chat conversations when calls end, documenting call events for users.

## Implementation

### Cloud Function: `onCallStatusChange`
- **Location:** `functions/src/calls/callSystemMessages.ts`
- **Trigger:** Firestore document update on `calls/{callId}`
- **Action:** Creates a system message in the conversation when a call ends

### What It Does

When a call status changes from any state to "ended", the function:

1. **Retrieves call information:**
   - Call type (audio/video)
   - Initiator name
   - Call duration
   - Participants and their statuses

2. **Determines call outcome:**
   - **Answered call:** Shows duration (e.g., "Voice call • 5m 23s")
   - **Missed call:** "Voice call missed"
   - **Declined call:** "Voice call declined"

3. **Creates system message:**
   - Adds message to `conversations/{conversationId}/messages` collection
   - Updates conversation's `lastMessage` field
   - Includes metadata (callId, participants count, duration, etc.)

### Message Format Examples

```
Voice call • 2m 15s           # Answered audio call
Video call • 1h 23m 45s       # Answered video call (with hours)
Voice call missed             # Missed call
Video call declined           # Declined call
```

### Data Structure

**System Message:**
```typescript
{
  type: "call",
  text: "Voice call • 5m 23s",
  senderId: "user123",
  senderName: "John Doe",
  timestamp: Timestamp,
  metadata: {
    callId: "abc123",
    callType: "audio",
    duration: "5m 23s",
    status: "ended",
    participants: 2
  }
}
```

### Deployment

**Status:** ✅ **DEPLOYED**

**Command used:**
```bash
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase deploy --only functions:onCallStatusChange
```

**Deployed to:** `flutterpay-b3e07` project
**Region:** `us-central1`
**Runtime:** Node.js 22

### Testing

To test the function:

1. Make a call between two users
2. End the call (either accept then hang up, or decline/miss)
3. Check the chat conversation - a system message should appear documenting the call

### Monitoring

View function logs:
```bash
firebase functions:log --only onCallStatusChange
```

Or check Firebase Console:
https://console.firebase.google.com/project/flutterpay-b3e07/functions

### Flutter Integration

The Flutter app doesn't need any code changes. The cloud function automatically creates messages when calls end. The chat UI will display these system messages like any other message.

### Message Display in Chat

System messages can be styled differently in the chat UI by checking:
```dart
message.type == "call"
```

You can display them with:
- Different background color
- Icon indicating call type (phone/video)
- Read-only (no reply/reaction options)

## Files Modified

1. **Created:** `functions/src/calls/callSystemMessages.ts` - Cloud function implementation
2. **Modified:** `functions/src/index.ts` - Added export for new function

## Notes

- Function only triggers on `status` change to "ended"
- Uses Firestore transaction to ensure atomicity
- Handles both audio and video calls
- Supports duration formatting (seconds, minutes, hours)
- Works for both 1-on-1 and group calls
- No client-side code changes needed - fully automatic

## Future Enhancements

Possible improvements:
- Add call quality indicators
- Include participant names in group calls
- Add icons/emojis to call messages
- Track missed call count in conversation metadata
