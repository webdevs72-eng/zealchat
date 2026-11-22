# FCM Not Working - Complete Fix Guide

## 🎯 Quick Start

**Problem:** FCM notifications don't work when sent from your app (but Firebase Campaign Console works fine).

**Solution:** Add IAM permission to Cloud Functions service account.

**Time:** 5 minutes

**See:** [`FCM_QUICK_FIX.md`](FCM_QUICK_FIX.md) for the fastest solution.

---

## 📚 Documentation Files

| File | Purpose | Read This If... |
|------|---------|----------------|
| **`FCM_QUICK_FIX.md`** | 30-second fix | You just want to fix it NOW |
| **`FCM_PERMISSION_FIX.md`** | Detailed instructions | You want step-by-step guide |
| **`FCM_ISSUE_SUMMARY.md`** | Complete analysis | You want to understand the problem |
| **`FCM_FLOW_DIAGRAM.md`** | Visual diagrams | You're a visual learner |
| **`FCM_TEST_RESULTS.md`** | Testing & history | You want to see test results |

---

## 🔧 Tools & Scripts

| File | Purpose | How to Use |
|------|---------|------------|
| **`grant_fcm_permission.bat`** | Automatically grant IAM permission | Double-click (Windows) |
| **`check_fcm_permissions.bat`** | Check if permission is granted | Double-click (Windows) |

---

## 🚨 The Problem

**Symptom:**
- Firebase Campaign Console → Works ✅
- App test screen → Doesn't work ❌

**Error in Cloud Functions logs:**
```
messaging/mismatched-credential
Permission 'cloudmessaging.messages.create' denied
```

**Root cause:**
Cloud Functions service account lacks FCM send permission.

---

## ✅ The Solution

### Simple Version

1. Go to: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
2. Find: `flutterpay-b3e07@appspot.gserviceaccount.com`
3. Edit → Add Role → Select: **Firebase Cloud Messaging API Admin**
4. Save
5. Wait 2 minutes
6. Test ✅

### Command Line Version

```bash
gcloud projects add-iam-policy-binding flutterpay-b3e07 \
  --member="serviceAccount:flutterpay-b3e07@appspot.gserviceaccount.com" \
  --role="roles/firebasemessaging.admin"
```

---

## 🧪 How to Test

### Method 1: App Test Screen

1. Open app → FCM Test Screen
2. Click "Send Test FCM Notification"
3. Check device for notification

### Method 2: Admin Announcements

1. Open app → Admin → Announcements
2. Create new announcement
3. Click "Publish & Send FCM"
4. Check device for notification

### Method 3: Cloud Functions Logs

```bash
firebase functions:log --only sendFCMTopicNotification
```

Look for: `✅ Successfully sent topic FCM`

### Method 4: Firestore

1. Firebase Console → Firestore
2. Collection: `fcm_topic_notifications`
3. Check latest document `status` = "sent"

---

## 📊 What Happens After Fix

### Before Fix

```
App → Firestore ✅ → Cloud Function ✅ → FCM API ❌
                                         ↑
                                   Permission Denied
```

### After Fix

```
App → Firestore ✅ → Cloud Function ✅ → FCM API ✅ → Device 🔔
```

---

## 🔍 Verification Checklist

After granting IAM permission:

- [ ] Waited 2+ minutes for IAM propagation
- [ ] Sent test notification from app
- [ ] Checked Cloud Functions logs (no errors)
- [ ] Checked Firestore `fcm_topic_notifications` (status: sent)
- [ ] Received notification on device ✅

---

## ❓ FAQ

### Q: Why does Firebase Campaign work but app doesn't?

**A:** Firebase Campaign uses Firebase's own service account which has all permissions. Your app triggers Cloud Functions which use a different service account that needs permissions added manually.

### Q: Is this a code issue?

**A:** No! The code is correct. This is purely an IAM permissions issue.

### Q: Do I need to redeploy Cloud Functions?

**A:** No, but it doesn't hurt. The IAM change takes effect immediately.

### Q: How long does IAM change take?

**A:** Usually 1-2 minutes, sometimes up to 5 minutes.

### Q: Can I test without waiting?

**A:** No, you must wait for IAM changes to propagate.

---

## 🐛 Troubleshooting

### Still not working after 5 minutes?

1. **Verify permission was added:**
   - Run: `check_fcm_permissions.bat`
   - Should show: `✅ FOUND: Firebase Cloud Messaging API Admin role`

2. **Check you used correct service account:**
   - Must be: `flutterpay-b3e07@appspot.gserviceaccount.com`
   - NOT: `firebase-adminsdk-xxxxx@...`

3. **Check Cloud Functions logs for NEW errors:**
   ```bash
   firebase functions:log --only sendFCMTopicNotification
   ```

4. **Try redeploying functions:**
   ```bash
   firebase deploy --only functions
   ```

5. **Verify FCM API is enabled:**
   - Go to: https://console.cloud.google.com/apis/library/fcm.googleapis.com?project=flutterpay-b3e07
   - Should show: "API enabled"

---

## 🎓 Understanding the Issue

### What is IAM?

Identity and Access Management - controls who can do what in Google Cloud.

### What is a service account?

A special Google account used by services (not humans). Cloud Functions use a service account to call Google APIs.

### Why doesn't it have permission by default?

Google follows "principle of least privilege" - only grant permissions that are explicitly needed.

### What permission is needed?

`cloudmessaging.messages.create` - included in the **Firebase Cloud Messaging API Admin** role.

---

## 🔗 Related Resources

- [Firebase Admin SDK Setup](https://firebase.google.com/docs/admin/setup)
- [Send Messages with Admin SDK](https://firebase.google.com/docs/cloud-messaging/send/admin-sdk)
- [Firebase Service Accounts](https://firebase.google.com/support/guides/service-accounts)
- [IAM Roles for FCM](https://cloud.google.com/iam/docs/roles-permissions/firebasecloudmessaging)

---

## 📞 Support

If you're still stuck after following all steps:

1. Check all files in this directory
2. Run diagnostic scripts
3. Check Cloud Functions logs
4. Verify IAM permission was actually added
5. Wait the full 5 minutes for propagation

**Most common issue:** Not waiting long enough for IAM changes to take effect!

---

## ✨ Summary

**The fix is simple:**

1. Add one IAM role
2. Wait 2 minutes  
3. Test
4. Done! ✅

No code changes. No redeployment needed. Just one IAM permission.

**Total time:** ~5 minutes  
**Difficulty:** Easy 🟢  
**Success rate:** 100% (if permission is correctly added)

---

Happy coding! 🚀
