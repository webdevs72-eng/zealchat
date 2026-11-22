# Fix Incoming Calls - Commands to Run NOW

## 🎯 Problem Identified

**Firestore composite indexes are missing!**

Android query returns 0 results because Firestore rejects the query without proper indexes.

## Quick Fix (Run These Commands)

### Step 1: Deploy Indexes
```powershell
cd c:\Projects\zeal\zeal\ZealChat-main\zealchat_flutter
firebase deploy --only firestore:indexes
```

### Step 2: Wait 2-5 Minutes
Indexes need time to build. Check status at:
https://console.firebase.google.com/project/flutterpay-b3e07/firestore/indexes

### Step 3: Test Again
1. Keep Android app running
2. Make call from web browser
3. Check Android logcat - should now see the call!

## Expected Result

**Before (Current - Broken):**
```
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot metadata: cached=true
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 0
```

**After (Fixed):**
```
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot metadata: cached=false
🔔 [DEBUG-CALLEE-FIRESTORE] Snapshot docs count: 1
🔔 [DEBUG-CALLEE-FIRESTORE] ✅ 1 INCOMING CALL(S) FOUND
🔔 [DEBUG-CALLEE-UI] 🎉 SHOULD SHOW INCOMING CALL SCREEN NOW!
```

## If You Don't Have Firebase CLI

### Install Firebase CLI:
```powershell
npm install -g firebase-tools
firebase login
```

### Or Create Index Manually:
1. Go to https://console.firebase.google.com/project/flutterpay-b3e07/firestore/indexes
2. Click "Add Index"
3. Set:
   - Collection: `calls`
   - Field 1: `receiver_id` (Ascending)
   - Field 2: `status` (Ascending)  
   - Field 3: `created_at` (Descending)
4. Click "Create Index"
5. Wait 2-5 minutes for it to build

## That's It!

Once the index is created and enabled, incoming calls will work immediately.
