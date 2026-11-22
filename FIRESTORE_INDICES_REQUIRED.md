# Required Firestore Indices

This document lists all Firestore composite indices required for the ZealChat app to function properly.

## ⚠️ Important
If you see errors about missing indices in the console, click the provided link to create them automatically in Firebase Console.

## Call History Indices

### Index 1: Calls by Caller ID
**Collection**: `calls`
**Fields**:
- `caller_id` (Ascending)
- `created_at` (Descending)

**Query**: Used to fetch call history for calls made by the user

### Index 2: Calls by Receiver ID  
**Collection**: `calls`
**Fields**:
- `receiver_id` (Ascending)
- `created_at` (Descending)

**Query**: Used to fetch call history for calls received by the user

### Index 3: Incoming Calls (Ringing)
**Collection**: `calls`
**Fields**:
- `receiver_id` (Ascending)
- `status` (Ascending)
- `created_at` (Descending)

**Query**: Used to listen for incoming ringing calls in real-time

### Index 4: Old Ringing Calls Cleanup
**Collection**: `calls`
**Fields**:
- `receiver_id` (Ascending)
- `status` (Ascending)
- `created_at` (Ascending)

**Query**: Used to find and expire old ringing calls (>2 minutes)

## Messages Indices

### Index 5: Messages by Conversation
**Collection**: `conversations/{conversationId}/messages`
**Fields**:
- `created_at` (Ascending)

**Query**: Used to fetch messages in a conversation

### Index 6: Unread Messages Count
**Collection**: `conversations/{conversationId}/messages`
**Fields**:
- `created_at` (Ascending)
- `sender_id` (Ascending)

**Query**: Used to count unread messages in a conversation

## How to Create Indices

### Method 1: Automatic (Recommended)
1. Run the app and navigate to features that require indices
2. Check the console logs for index creation links
3. Click the provided link - it will take you directly to Firebase Console
4. Click "Create Index" button
5. Wait 2-5 minutes for the index to build

### Method 2: Manual
1. Go to Firebase Console → Firestore Database → Indexes
2. Click "Create Index"
3. Select the collection
4. Add fields with the specified sort orders
5. Click "Create"
6. Wait for the index to build

## Current Implementation

The app includes error handling for missing indices:
- Call history will show empty screen if indices are missing
- Console will display a clear, formatted error message with the creation link
- No UI errors are shown to users - just empty states

## Testing

After creating indices:
1. Wait 2-5 minutes for indices to become active
2. Restart the app or refresh the screen
3. Verify the features work correctly:
   - Call history screen shows past calls
   - Incoming calls ring properly
   - Messages load correctly

## Notes

- Indices are created per Firebase project
- Development and production projects need separate indices
- Index creation is one-time per project
- Once created, indices update automatically as data changes
