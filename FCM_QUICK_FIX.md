# FCM Quick Fix (30 seconds)

## The Problem
FCM notifications don't work when sent from your app.

## The Cause
Cloud Functions service account lacks FCM permission.

## The Fix (Choose One)

### Option A: Google Cloud Console (Recommended)

**1. Click this link:**
https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07

**2. Find this service account:**
```
flutterpay-b3e07@appspot.gserviceaccount.com
```
(Look for "App Engine default service account")

**3. Click the pencil icon (Edit)**

**4. Click "+ ADD ANOTHER ROLE"**

**5. Type and select:**
```
Firebase Cloud Messaging API Admin
```

**6. Click "SAVE"**

**7. Wait 2 minutes**

**8. Test your app** ✅

---

### Option B: Command Line (If you have gcloud)

**1. Open terminal/command prompt**

**2. Run this command:**
```bash
gcloud projects add-iam-policy-binding flutterpay-b3e07 \
  --member="serviceAccount:flutterpay-b3e07@appspot.gserviceaccount.com" \
  --role="roles/firebasemessaging.admin"
```

**3. Wait 2 minutes**

**4. Test your app** ✅

---

### Option C: Batch Script (Windows)

**1. Double-click:**
```
grant_fcm_permission.bat
```

**2. Follow the prompts**

**3. Wait 2 minutes**

**4. Test your app** ✅

---

## Verify It Worked

### Test 1: Send Notification
1. Open your app
2. Go to FCM Test Screen  
3. Click "Send Test FCM Notification"
4. Check your device - you should see the notification! 🔔

### Test 2: Check Logs
```bash
firebase functions:log --only sendFCMTopicNotification
```

Look for:
```
✅ Successfully sent topic FCM
```

### Test 3: Check Firestore
1. Firebase Console → Firestore
2. Collection: `fcm_topic_notifications`
3. Latest document → `status` field should be **"sent"** ✅

---

## That's It!

No code changes needed. Just add the IAM permission and FCM will work.

**Time to fix:** ~5 minutes  
**Difficulty:** Easy 🟢

---

## Still Not Working?

1. **Wait longer** - IAM changes can take up to 5 minutes to propagate
2. **Check service account** - Make sure you edited the correct one
3. **Redeploy functions** - Run `firebase deploy --only functions`
4. **Check logs** - Look for different error messages
5. **Verify permission** - Run `check_fcm_permissions.bat`

---

## Why This Happened

Cloud Functions use a service account that doesn't have FCM permissions by default. You need to add them manually.

**That's all!** Simple fix for a simple problem. 🎉
