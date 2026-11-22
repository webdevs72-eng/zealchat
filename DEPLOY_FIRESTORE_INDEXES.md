# Deploy Firestore Indexes - FIX FOR INCOMING CALLS

## 🎯 ROOT CAUSE FOUND!

The incoming calls query is failing because **Firestore indexes are missing!**

### Evidence from Android Logs:
```
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot metadata: cached=true, pending=false
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 0
```

The snapshot is coming from **cache only** and returns 0 documents even though the call exists in Firestore!

### The Query Requires an Index:
```dart
.where('receiver_id', isEqualTo: userId)
.where('status', isEqualTo: 'ringing')
.orderBy('created_at', descending: true)
```

This combination requires a composite index: `receiver_id + status + created_at`

### Why It Worked on Web But Not Android:
- Web browser might have the document in cache from previous operations
- Android is trying to query but Firestore rejects the query without an index
- The query falls back to cache (which is empty)

## Deploy the Indexes

### Step 1: Deploy via Firebase CLI

```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase deploy --only firestore:indexes
```

### Step 2: Wait for Index Creation
After deploying, indexes take **2-5 minutes** to build. You'll see output like:
```
✔  firestore: deployed indexes in firestore.indexes.json successfully
```

### Step 3: Check Index Status
Go to Firebase Console:
1. https://console.firebase.google.com
2. Select project: **flutterpay-b3e07**
3. Go to **Firestore Database** → **Indexes** tab
4. Wait until all indexes show status: **Enabled** (green checkmark)

## Indexes Added

### Index 1: Incoming Calls Query
- **Collection**: calls
- **Fields**:
  - receiver_id (Ascending)
  - status (Ascending)
  - created_at (Descending)

### Index 2: Caller's Calls Query
- **Collection**: calls
- **Fields**:
  - caller_id (Ascending)
  - status (Ascending)
  - created_at (Descending)

### Index 3: Call History (Caller)
- **Collection**: calls
- **Fields**:
  - caller_id (Ascending)
  - created_at (Descending)

### Index 4: Call History (Receiver)
- **Collection**: calls
- **Fields**:
  - receiver_id (Ascending)
  - created_at (Descending)

## Testing After Deployment

1. **Wait 2-5 minutes** for indexes to build
2. Check index status in Firebase Console (should be green "Enabled")
3. On Android device, restart the app or navigate away and back
4. From web browser, make a call
5. Check Android logcat:

### Expected Output (Success):
```
🔔 [DEBUG-CALLEE-FIRESTORE] Firestore snapshot received
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot metadata: cached=false, pending=false
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 1
🔔 [DEBUG-CALLEE-FIRESTORE] ✅ 1 INCOMING CALL(S) FOUND
🔔 [DEBUG-CALLEE-UI] 🎉 SHOULD SHOW INCOMING CALL SCREEN NOW!
```

Notice: `cached=false` means it's reading from the live server!

## Alternative: Create Index Manually via Firebase Console

If you don't have Firebase CLI:

1. Make a call from web to Android (it will fail)
2. Check Android logcat for error message with URL
3. Or go to Firebase Console → Firestore → Indexes
4. Click "Add Index"
5. Add these fields:
   - Collection ID: `calls`
   - Field: `receiver_id` (Ascending)
   - Field: `status` (Ascending)
   - Field: `created_at` (Descending)
6. Click "Create"
7. Repeat for other indexes

## Why This Happened

Firestore requires composite indexes when you:
1. Use multiple `.where()` clauses
2. Combine `.where()` with `.orderBy()` on different fields

Single-field queries work without indexes, but complex queries need explicit indexes for performance and security.

The `firestore.indexes.json` file was empty, so no indexes were created when the project was initially deployed.
