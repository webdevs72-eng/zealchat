# FCM Permission Error Fix

## Problem

Cloud Function error when sending FCM notifications:
```
messaging/mismatched-credential
Permission 'cloudmessaging.messages.create' denied on resource '//cloudresourcemanager.googleapis.com/projects/flutterpay-b3e07'
```

## Root Cause

The Cloud Function's service account **does not have the required IAM permission** to send FCM messages.

This is **NOT** a Firestore security rules issue - it's a **Google Cloud IAM permissions issue**.

## Solution

You need to grant the **Firebase Cloud Messaging API Admin** role to your Cloud Functions service account.

### Step 1: Find Your Service Account Email

Your Cloud Functions service account email is:
```
flutterpay-b3e07@appspot.gserviceaccount.com
```

Format: `{project-id}@appspot.gserviceaccount.com`

### Step 2: Grant FCM Permission in Google Cloud Console

1. Go to [Google Cloud Console](https://console.cloud.google.com)

2. Select your project: **flutterpay-b3e07**

3. Navigate to **IAM & Admin** → **IAM**
   - URL: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07

4. Find the service account:
   - Look for: `flutterpay-b3e07@appspot.gserviceaccount.com`
   - It should have the name: "App Engine default service account" or similar

5. Click the **Edit** (pencil icon) button for that service account

6. Click **+ ADD ANOTHER ROLE**

7. Search for and select: **Firebase Cloud Messaging API Admin**
   - Role name: `roles/firebasem

essaging.admin`
   - This role includes: `cloudmessaging.messages.create` permission

8. Click **SAVE**

### Step 3: Verify the Fix

Wait 1-2 minutes for IAM changes to propagate, then:

1. Open your app
2. Go to FCM Test Screen
3. Send a test notification
4. Check Cloud Functions logs:
   ```bash
   firebase functions:log --only sendFCMTopicNotification
   ```

You should see:
```
✅ Successfully sent topic FCM: projects/flutterpay-b3e07/messages/...
```

---

## Alternative: Using Firebase Console

1. Go to [Firebase Console](https://console.firebase.google.com)

2. Select your project

3. Go to **Project Settings** (gear icon) → **Service Accounts**

4. You'll see your service account email

5. Click **Manage permissions** in Google Cloud Console

6. Follow steps 5-8 above

---

## Why This Happens

When you deploy Cloud Functions, Firebase creates a default service account:
- `{project-id}@appspot.gserviceaccount.com`

By default, this service account has:
- ✅ Firestore read/write access
- ✅ Cloud Functions execution
- ❌ **NO FCM sending permission** (must be added manually)

The FCM API requires the specific `cloudmessaging.messages.create` permission which is included in the **Firebase Cloud Messaging API Admin** role.

---

## Required IAM Role

**Role:** Firebase Cloud Messaging API Admin  
**ID:** `roles/firebasemessaging.admin`

**Permissions included:**
- `cloudmessaging.messages.create` ← **This is what we need**
- `cloudmessaging.messages.get`
- `cloudmessaging.messages.list`

---

## Verification Commands

### Check Current IAM Roles
```bash
gcloud projects get-iam-policy flutterpay-b3e07 \
  --flatten="bindings[].members" \
  --filter="bindings.members:flutterpay-b3e07@appspot.gserviceaccount.com"
```

### Grant Permission via CLI (Alternative Method)
```bash
gcloud projects add-iam-policy-binding flutterpay-b3e07 \
  --member="serviceAccount:flutterpay-b3e07@appspot.gserviceaccount.com" \
  --role="roles/firebasemessaging.admin"
```

---

## Testing After Fix

### Test 1: Send from App
1. Open app → FCM Test Screen
2. Click "Send Test FCM Notification"
3. Wait 5 seconds
4. **Check device for notification** ✅

### Test 2: Check Cloud Function Logs
```bash
firebase functions:log --only sendFCMTopicNotification
```

Expected output:
```
📨 Sending FCM notification to topic: announcements
✅ Successfully sent topic FCM: projects/flutterpay-b3e07/messages/0:1726147296441234%...
```

### Test 3: Check Firestore
1. Open Firebase Console → Firestore
2. Go to `fcm_topic_notifications` collection
3. Find latest document
4. Check `status` field = **"sent"** ✅
5. Check `message_id` field has value ✅

---

## Common Issues

### Issue: Still getting permission error after adding role

**Solution:**
- Wait 2-3 minutes for IAM changes to propagate
- Try redeploying functions: `firebase deploy --only functions`
- Clear any cached credentials

### Issue: Can't find the service account in IAM

**Solution:**
- Make sure you're in the correct project
- The service account might be listed as "App Engine default service account"
- Look for email ending in `@appspot.gserviceaccount.com`

### Issue: Permission denied when trying to grant role

**Solution:**
- You need **Owner** or **Project IAM Admin** role on the project
- Ask project owner to grant the permission
- Or ask them to make you an Owner

---

## Summary

**The fix is simple:**

1. Go to Google Cloud Console → IAM
2. Find service account: `flutterpay-b3e07@appspot.gserviceaccount.com`
3. Add role: **Firebase Cloud Messaging API Admin**
4. Wait 1-2 minutes
5. Test again ✅

**This is the ONLY fix needed** - no code changes required!

---

## References

- [Firebase Admin SDK Setup](https://firebase.google.com/docs/admin/setup)
- [Send Messages with Admin SDK](https://firebase.google.com/docs/cloud-messaging/send/admin-sdk)
- [Firebase Service Accounts](https://firebase.google.com/support/guides/service-accounts)
- [IAM Roles for FCM](https://cloud.google.com/iam/docs/roles-permissions/firebasecloudmessaging)
