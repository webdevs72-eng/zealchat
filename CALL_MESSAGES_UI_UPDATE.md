# Call System Messages UI Implementation

## Overview
Updated the chat screen UI to properly display call system messages created by the cloud function.

## Changes Made

### 1. Added Call Message Display in Chat Screen
**File:** `lib/features/chats/screens/chat_screens.dart`

**Changes:**
- Added handling for `msg.type == 'call'` in message bubble rendering
- Created new `_CallMessageBubble` widget to display call messages

### 2. Call Message Bubble Widget

The `_CallMessageBubble` widget displays call messages with:
- **Call icon:** Phone icon for voice calls, video camera icon for video calls
- **Call text:** Displays the message content (e.g., "Voice call • 5m 23s")
- **Styling:** Subtle gray background, different from regular message bubbles
- **Dark mode support:** Adapts colors based on theme

### Message Display Examples

```dart
// Answered voice call
"Voice call • 2m 15s"  // Shows phone icon + text

// Answered video call  
"Video call • 1h 23m 45s"  // Shows video icon + text

// Missed call
"Voice call missed"  // Shows phone icon + text

// Declined call
"Video call declined"  // Shows video icon + text
```

### Visual Design

```
┌─────────────────────────────┐
│  📞 Voice call • 5m 23s     │  ← Light gray background
└─────────────────────────────┘

┌─────────────────────────────┐
│  📹 Video call missed       │  ← Light gray background
└─────────────────────────────┘
```

## Integration with Cloud Function

The cloud function (`onCallStatusChange`) creates messages with:
```typescript
{
  type: "call",
  text: "Voice call • 5m 23s",
  senderId: "...",
  senderName: "...",
  timestamp: Timestamp,
  metadata: {
    callId: "...",
    callType: "audio",
    duration: "5m 23s",
    status: "ended",
    participants: 2
  }
}
```

The Flutter app reads these messages and displays them using the `_CallMessageBubble` widget.

## Message Model Support

The `Message` model already had support for call messages with:
- `type: 'call'`
- `callType: 'voice' | 'video'`
- `callStatus: 'missed' | 'declined' | 'answered' | 'no_answer'`
- `callDuration: int` (seconds)

However, for simplicity, the cloud function just sets the `content` field with a formatted string, and the UI displays it directly.

## User Experience

When a call ends:
1. ✅ Cloud function automatically creates a system message
2. ✅ Message appears in chat conversation 
3. ✅ Shows call type (voice/video) with icon
4. ✅ Shows call duration or status (missed/declined)
5. ✅ Blends naturally with chat flow
6. ✅ Works in both light and dark mode

## Future Enhancements

Possible improvements:
- Make call messages tappable to show call details
- Add ability to call back directly from the message
- Show participant names in group calls
- Add call quality indicators
- Different styling for missed vs. completed calls

## Testing

To test:
1. Make a call between two users
2. Accept and talk for some time, then hang up
3. Check the chat - should show: "Voice call • Xm Ys"
4. Or decline/miss a call - should show: "Voice call missed/declined"

## Files Modified

1. ✅ `lib/features/chats/screens/chat_screens.dart`
   - Added `_CallMessageBubble` widget
   - Added rendering logic for `type == 'call'`

## Status

✅ **COMPLETE** - Call system messages now display properly in chat conversations!
