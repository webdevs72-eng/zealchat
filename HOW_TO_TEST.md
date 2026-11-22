# How to Test FCM After Granting IAM Permission

## Option 1: Web Test Page (Easiest - No App Needed)

1. **Open the test file:**
   - Double-click: `test_fcm_simple.html`
   - This will open in your default browser

2. **Click the button:**
   - Click "Send Test FCM Notification"

3. **Wait for result (5-10 seconds):**
   - ✅ **Success** = Green box = IAM permission working! Check your device for notification
   - ❌ **Failed** = Red box = IAM permission not working yet (see troubleshooting below)

---

## Option 2: Test from Your Flutter App

1. **Open your app** (on emulator or physical device)

2. **Navigate to FCM Test Screen:**
   - If you haven't added it to your navigation, you'll need to temporarily add it
   - Or use the Admin → Announcements screen

3. **Send test notification:**
   - Click "Send Test FCM Notification"
   - OR create a new announcement with "Send Notification" enabled

4. **Check your device:**
   - Notification should appear within 5 seconds
   - Check notification tray (pull down from top)

---

## Option 3: Check Cloud Functions Logs

```bash
# From your project directory
firebase functions:log --only sendFCMTopicNotification
```

**Look for:**
- ✅ `Successfully sent topic FCM: projects/flutterpay-b3e07/messages/...`
- ❌ `Permission denied` or `mismatched-credential`

---

## Option 4: Check Firestore Directly

1. **Go to Firebase Console:**
   https://console.firebase.google.com/project/flutterpay-b3e07/firestore

2. **Open collection:** `fcm_topic_notifications`

3. **Check latest document:**
   - **status: "sent"** ✅ = Working!
   - **status: "failed"** ❌ = Check error field
   - **status: "pending"** ⏳ = Still processing or Cloud Function not triggering

---

## What Success Looks Like

### In Web Test Page:
```
✅ SUCCESS! FCM Permission Working!

Status: sent
Message ID: projects/flutterpay-b3e07/messages/0:17261...
Sent at: [timestamp]

🔔 Check your device for the notification!
```

### In Cloud Functions Logs:
```
📨 Sending FCM notification to topic: announcements
✅ Successfully sent topic FCM: projects/flutterpay-b3e07/messages/...
```

### In Firestore:
```json
{
  "status": "sent",
  "message_id": "projects/flutterpay-b3e07/messages/0:1726147...",
  "sent_at": "September 12, 2026 at 12:34:56 PM",
  "topic": "announcements",
  "title": "🧪 FCM Permission Test",
  "body": "Test at ..."
}
```

### On Your Device:
```
🔔 Notification appears in notification tray
Title: 🧪 FCM Permission Test
Body: Test at [time]. If you receive this, IAM permission is working!
```

---

## Troubleshooting

### ❌ Test shows "FAILED - Permission Still Missing"

**Cause 1: IAM changes not propagated yet**
- **Solution:** Wait 3-5 more minutes and test again
- IAM changes can take up to 5 minutes to fully propagate

**Cause 2: Wrong service account**
- **Solution:** Verify you granted permission to the correct account
- Must be: `flutterpay-b3e07@appspot.gserviceaccount.com`
- NOT: `firebase-adminsdk-xxxxx@...`

**Cause 3: Wrong role**
- **Solution:** Verify you added the correct role
- Must be: **Firebase Cloud Messaging API Admin**
- Role ID: `roles/firebasemessaging.admin`

**Cause 4: Role not saved**
- **Solution:** Go back to IAM console and verify the role is listed
- Check: https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07

---

### ⏳ Status stuck on "pending"

**Cause: Cloud Function not triggering**
- Check Cloud Functions are deployed: `firebase functions:list`
- Check Cloud Functions logs for errors: `firebase functions:log`
- Verify FCM API is enabled: https://console.cloud.google.com/apis/library/fcm.googleapis.com?project=flutterpay-b3e07

---

### 🔔 No notification on device

Even if Cloud Function succeeds, you might not see notification if:

**Issue 1: Not subscribed to topic**
- Users must subscribe to `announcements` topic
- This usually happens on app login
- Check your app's FCM initialization code

**Issue 2: Notifications disabled**
- Check device notification settings
- Ensure your app has notification permission

**Issue 3: App not registered with FCM**
- User must have opened the app at least once
- App must have generated FCM token
- Check Firestore users collection for `fcm_token` field

---

## Quick Verification Checklist

After granting IAM permission:

- [ ] Waited at least 2 minutes
- [ ] Opened `test_fcm_simple.html` in browser
- [ ] Clicked "Send Test FCM Notification"
- [ ] Saw ✅ SUCCESS message
- [ ] Checked Cloud Functions logs (optional)
- [ ] Checked Firestore document status = "sent"
- [ ] Confirmed notification received on device

---

## Expected Timeline

| Time | What Happens |
|------|--------------|
| T+0s | IAM role granted in console |
| T+30s | Role visible in IAM console |
| T+1-2min | IAM changes propagated to Cloud Functions |
| T+2min | Test notification sent |
| T+2min | Cloud Function triggered |
| T+2-5s | FCM message sent |
| T+3-10s | Notification received on device |

**Total: ~2-3 minutes from granting permission to receiving notification**

---

## Need Help?

If after 5 minutes and following all troubleshooting steps FCM still doesn't work:

1. **Screenshot the error** from web test page or Cloud Functions logs
2. **Verify IAM permission** is actually listed in console
3. **Check Cloud Functions logs** for any NEW error messages
4. **Share the error message** for further troubleshooting

---

## Success!

Once you see the ✅ SUCCESS message, your FCM system is fully operational and will work for:
- Announcements
- Chat messages
- Voice/video call notifications
- Merchant system notifications
- Order notifications
- Any other FCM use case

No further configuration needed! 🎉
