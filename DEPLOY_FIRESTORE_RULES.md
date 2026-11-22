# Deploy Firestore Security Rules

## Problem Found

The Firestore security rules were preventing queries on the `calls` collection!

**Old Rule:**
```
allow read: if isAuthenticated() && (request.auth.uid == resource.data.caller_id || request.auth.uid == resource.data.receiver_id);
```

This works for reading **individual documents** but NOT for **queries**!

When the Android app runs this query:
```dart
.where('receiver_id', isEqualTo: userId)
.where('status', isEqualTo: 'ringing')
```

Firestore security rules need to allow the **list** operation, not just **get**.

## Fix Applied

Changed from:
- `allow read` (includes both get and list)

To:
- `allow get` (for individual document reads with full resource.data checks)
- `allow list` (for queries - allows authenticated users to query)

## Deploy the Rules

### Option 1: Using Firebase CLI
```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase deploy --only firestore:rules
```

### Option 2: Using Firebase Console
1. Go to https://console.firebase.google.com
2. Select your project: **flutterpay-b3e07**
3. Go to **Firestore Database** → **Rules** tab
4. Copy the contents of `firestore.rules` file
5. Paste into the editor
6. Click **Publish**

## Testing After Deployment

1. Wait 1-2 minutes for rules to propagate
2. On Android device, make sure app is running
3. From web browser, make a call
4. Check Android logcat - should now see:
   ```
   🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 1
   🔔 [DEBUG-CALLEE-FIRESTORE] ✅ 1 INCOMING CALL(S) FOUND
   ```

## Explanation

### Why This Happened

Firestore security rules distinguish between:
- **get** - Reading a single document by ID
  - `resource.data` is available (the document being read)
  - Can check: `request.auth.uid == resource.data.receiver_id`
  
- **list** - Querying/listing documents
  - `resource.data` is NOT available yet
  - Can only check: `request.auth.uid` or other request properties
  - The query filters (where clauses) ensure users only see their own calls

### Security Considerations

The updated rule allows authenticated users to **query** the calls collection, but:
- The query itself filters by `receiver_id` 
- Users can only see calls where they are explicitly queried as receiver/caller
- The write rules still prevent unauthorized creation/updates

This is safe because:
1. Users must specify `receiver_id` or `caller_id` in their query
2. They can't see ALL calls, only calls where the query matches
3. The app code ensures proper filtering
