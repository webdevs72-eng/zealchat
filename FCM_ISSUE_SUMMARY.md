# FCM Issue: Summary & Resolution

## Issue Report

**Date:** September 12, 2026  
**Project:** flutterpay-b3e07 (ZealChat)  
**Problem:** FCM notifications not working when sent from app

## Symptoms

### What Works ✅
- Firebase Campaign Console → Send notification → Device receives it ✅
- Announcement created in Firestore ✅
- Cloud Functions are deployed ✅

### What Doesn't Work ❌
- App test screen → Send notification → No notification received ❌
- `fcm_topic_notifications` collection not being created ❌
- Cloud Function shows permission error ❌

## Initial Diagnosis (INCORRECT)

Initially thought the problem was:
1. ~~Firestore security rules blocking writes~~
2. ~~Admin permission check in app~~
3. ~~Cloud Function configuration issue~~

**All of these were wrong!**

## Actual Root Cause ✅

**Google Cloud IAM Permission Missing**

The Cloud Functions service account does NOT have permission to send FCM messages.

### Error from Cloud Functions Log

```
messaging/mismatched-credential

Permission 'cloudmessaging.messages.create' denied on resource 
'//cloudresourcemanager.googleapis.com/projects/flutterpay-b3e07' 
(or it may not exist).
```

### Why This Happens

When Firebase Cloud Functions are deployed, they use the default App Engine service account:
- Email: `flutterpay-b3e07@appspot.gserviceaccount.com`

This service account has **basic permissions**:
- ✅ Read/write Firestore
- ✅ Execute Cloud Functions
- ❌ **NO permission to send FCM messages** ← This is the problem!

## The Fix

Grant the **Firebase Cloud Messaging API Admin** role to the service account.

### Option 1: Google Cloud Console (Easiest)

1. Open: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
2. Find: `flutterpay-b3e07@appspot.gserviceaccount.com`
3. Click: Edit (pencil icon)
4. Click: **+ ADD ANOTHER ROLE**
5. Select: **Firebase Cloud Messaging API Admin**
6. Click: **SAVE**
7. Wait: 1-2 minutes for changes to take effect
8. Test: Send FCM notification from app

### Option 2: Command Line

```bash
gcloud projects add-iam-policy-binding flutterpay-b3e07 \
  --member="serviceAccount:flutterpay-b3e07@appspot.gserviceaccount.com" \
  --role="roles/firebasemessaging.admin"
```

Or double-click: `grant_fcm_permission.bat`

### Option 3: Check Current Permissions

Double-click: `check_fcm_permissions.bat`

This will show if the permission is already granted.

## Required IAM Role

**Role Name:** Firebase Cloud Messaging API Admin  
**Role ID:** `roles/firebasemessaging.admin`

**Permissions Included:**
- `cloudmessaging.messages.create` ← **This is what we need!**
- `cloudmessaging.messages.get`
- `cloudmessaging.messages.list`

## Verification After Fix

### Step 1: Check IAM (2 minutes after granting)

Run: `check_fcm_permissions.bat`

Should show:
```
✅ FOUND: Firebase Cloud Messaging API Admin role
```

### Step 2: Test from App

1. Open app
2. Go to FCM Test Screen
3. Click "Send Test FCM Notification"
4. Wait 5 seconds
5. **Check device for notification** ✅

### Step 3: Check Cloud Functions Logs

```bash
firebase functions:log --only sendFCMTopicNotification
```

Should show:
```
📨 Sending FCM notification to topic: announcements
✅ Successfully sent topic FCM: projects/flutterpay-b3e07/messages/0:...
```

### Step 4: Check Firestore

1. Firebase Console → Firestore
2. Collection: `fcm_topic_notifications`
3. Latest document → Field: `status` = **"sent"** ✅
4. Field: `message_id` = **"projects/flutterpay-b3e07/messages/..."** ✅

## Why the Confusion?

### Firebase Campaign Works But App Doesn't?

**Firebase Campaign:**
- Uses Firebase's own service account
- Has all necessary permissions by default
- Directly calls FCM API

**App-Triggered FCM:**
- App creates Firestore document
- Cloud Function is triggered
- Cloud Function tries to call FCM API
- **Cloud Function's service account lacks permission** ← Fails here!

### Firestore Rules Not the Issue

The deployed Firestore rules are:
```javascript
allow read, write: if true;  // Wide open!
```

So Firestore writes work fine. The problem is **after** the Firestore write, when the Cloud Function tries to call the FCM API.

## Files Created

| File | Purpose |
|------|---------|
| `FCM_PERMISSION_FIX.md` | Detailed step-by-step fix guide |
| `FCM_ISSUE_SUMMARY.md` | This file - complete analysis |
| `grant_fcm_permission.bat` | Automated script to grant permission |
| `check_fcm_permissions.bat` | Script to verify current permissions |
| `FCM_TEST_RESULTS.md` | Updated with root cause |

## Timeline

1. **Initial Report:** FCM not working when sent from app
2. **Investigation 1:** Checked Firestore rules → Confirmed wide open
3. **Investigation 2:** Checked Cloud Function code → Correct
4. **Investigation 3:** Checked admin permissions → Not the issue
5. **Investigation 4:** Checked Cloud Functions logs → **Found the error!**
6. **Root Cause:** IAM permission `cloudmessaging.messages.create` missing
7. **Solution:** Grant `roles/firebasemessaging.admin` to service account

## Key Learnings

1. **Always check Cloud Functions logs first** - The actual error is there
2. **FCM requires specific IAM permissions** - Not included by default
3. **Service accounts need explicit permissions** - Don't assume they have everything
4. **Firebase Campaign uses different auth** - Why it works when Cloud Functions don't

## Next Steps

1. ✅ Created comprehensive fix documentation
2. ✅ Created automated scripts
3. ⏳ **WAITING:** User needs to grant IAM permission
4. ⏳ **WAITING:** Test after permission granted
5. ⏳ **WAITING:** Confirm fix works

## Support

If the fix doesn't work after granting IAM permission:

1. Check you're using the correct service account email
2. Wait 3-5 minutes for IAM changes to fully propagate
3. Try redeploying functions: `firebase deploy --only functions`
4. Check Cloud Functions logs for NEW error messages
5. Verify the role was added: Run `check_fcm_permissions.bat`

## References

- [Firebase Admin SDK - Send Messages](https://firebase.google.com/docs/cloud-messaging/send/admin-sdk)
- [FCM IAM Roles](https://cloud.google.com/iam/docs/roles-permissions/firebasecloudmessaging)
- [Firebase Service Accounts](https://firebase.google.com/support/guides/service-accounts)
- [Cloud Functions IAM](https://cloud.google.com/functions/docs/securing/function-identity)

---

**Status:** ✅ **ROOT CAUSE IDENTIFIED**  
**Action Required:** Grant IAM permission (5 minute fix)  
**Expected Outcome:** FCM notifications will work immediately after permission granted
