# FCM Flow Diagram

## How FCM Works in Your App

### Working Flow (Firebase Campaign)

```
┌─────────────────────┐
│ Firebase Console    │
│ (Campaign Manager)  │
└──────────┬──────────┘
           │
           │ Uses Firebase's own service account
           │ ✅ Has all permissions
           ▼
┌─────────────────────┐
│   FCM API           │
│  (Google Cloud)     │
└──────────┬──────────┘
           │
           │ Message sent successfully ✅
           ▼
┌─────────────────────┐
│   Your Device       │
│  Receives Notification │
└─────────────────────┘

✅ THIS WORKS - Firebase has permission
```

### Broken Flow (App-Triggered)

```
┌─────────────────────┐
│   Your Flutter App  │
│  (Announcement)     │
└──────────┬──────────┘
           │
           │ 1. Create announcement
           ▼
┌─────────────────────┐
│   Firestore         │
│  fcm_topic_notifications │
└──────────┬──────────┘
           │
           │ 2. Document created ✅
           │ 3. Triggers Cloud Function
           ▼
┌─────────────────────┐
│  Cloud Function     │
│ sendFCMTopicNotification │
│                     │
│ Service Account:    │
│ flutterpay-b3e07@   │
│ appspot.gserviceaccount.com │
└──────────┬──────────┘
           │
           │ 4. Try to send FCM
           │ ❌ PERMISSION DENIED
           ▼
┌─────────────────────┐
│   FCM API           │
│  (Google Cloud)     │
│                     │
│ Error:              │
│ cloudmessaging.     │
│ messages.create     │
│ PERMISSION DENIED   │
└─────────────────────┘

❌ THIS FAILS - Service account lacks permission
```

### Fixed Flow (After Granting Permission)

```
┌─────────────────────┐
│   Your Flutter App  │
│  (Announcement)     │
└──────────┬──────────┘
           │
           │ 1. Create announcement
           ▼
┌─────────────────────┐
│   Firestore         │
│  fcm_topic_notifications │
└──────────┬──────────┘
           │
           │ 2. Document created ✅
           │ 3. Triggers Cloud Function
           ▼
┌─────────────────────┐
│  Cloud Function     │
│ sendFCMTopicNotification │
│                     │
│ Service Account:    │
│ flutterpay-b3e07@   │
│ appspot.gserviceaccount.com │
│                     │
│ ✅ NOW HAS:         │
│ Firebase Cloud      │
│ Messaging API Admin │
└──────────┬──────────┘
           │
           │ 4. Send FCM ✅
           ▼
┌─────────────────────┐
│   FCM API           │
│  (Google Cloud)     │
└──────────┬──────────┘
           │
           │ Message sent successfully ✅
           ▼
┌─────────────────────┐
│   Your Device       │
│  Receives Notification │
└─────────────────────┘

✅ NOW WORKS - Service account has permission
```

## IAM Permission Hierarchy

```
Google Cloud Project: flutterpay-b3e07
│
├─ Service Accounts
│  │
│  ├─ flutterpay-b3e07@appspot.gserviceaccount.com
│  │  │ (App Engine default service account)
│  │  │ (Used by Cloud Functions)
│  │  │
│  │  ├─ Current Roles (Before Fix):
│  │  │  ✅ Editor (basic permissions)
│  │  │  ✅ Cloud Functions Developer
│  │  │  ✅ Firestore User
│  │  │  ❌ NO FCM permission
│  │  │
│  │  └─ Required Role (To Fix):
│  │     ✅ Firebase Cloud Messaging API Admin
│  │        └─ Includes:
│  │           ✅ cloudmessaging.messages.create
│  │           ✅ cloudmessaging.messages.get
│  │           ✅ cloudmessaging.messages.list
│  │
│  └─ firebase-adminsdk-xxxxx@flutterpay-b3e07.iam.gserviceaccount.com
│     (Firebase service account - has all permissions)
│     (Used by Firebase Console)
│
└─ APIs Enabled
   ✅ Cloud Functions API
   ✅ Cloud Firestore API
   ✅ Firebase Cloud Messaging API
```

## The Fix Visualized

### Before Fix

```
Service Account: flutterpay-b3e07@appspot.gserviceaccount.com

Permissions:
[✅] Firestore read/write
[✅] Cloud Functions execute
[❌] FCM send          ← MISSING!

Result: Cloud Function FAILS at FCM step
```

### After Fix

```
Service Account: flutterpay-b3e07@appspot.gserviceaccount.com

Permissions:
[✅] Firestore read/write
[✅] Cloud Functions execute
[✅] FCM send          ← ADDED!

Result: Cloud Function SUCCESS at all steps
```

## Error Location

```
App → Firestore → Cloud Function → [❌ FAILS HERE] → FCM API → Device
                                   │
                                   └─ Error:
                                      messaging/mismatched-credential
                                      Permission denied:
                                      cloudmessaging.messages.create
```

## What Each Component Needs

| Component | Needs | Has | Status |
|-----------|-------|-----|--------|
| App | Firestore write permission | ✅ Yes | ✅ Works |
| Firestore | Security rules allowing write | ✅ Yes (allow write: if true) | ✅ Works |
| Cloud Function | Trigger on Firestore create | ✅ Yes | ✅ Works |
| Cloud Function | FCM send permission | ❌ NO | ❌ **FAILS** |
| FCM API | Valid credentials | ✅ Yes (but permission denied) | ❌ **FAILS** |
| Device | FCM token | ✅ Yes | ✅ Ready |

The **ONLY** missing piece is the FCM send permission!

## Flow with Error Codes

```
1. App creates document
   → Status: 200 OK ✅

2. Firestore stores document
   → Status: 200 OK ✅

3. Cloud Function triggered
   → Status: 200 OK ✅

4. Cloud Function initializes
   → Status: 200 OK ✅

5. Cloud Function calls admin.messaging().send()
   → Status: 403 FORBIDDEN ❌
   → Error: messaging/mismatched-credential
   → Message: Permission 'cloudmessaging.messages.create' denied

6. Device waiting...
   → Status: No notification received ❌
```

## Quick Reference

### Service Account Email
```
flutterpay-b3e07@appspot.gserviceaccount.com
```

### Required Role
```
Firebase Cloud Messaging API Admin
(roles/firebasemessaging.admin)
```

### Permission Needed
```
cloudmessaging.messages.create
```

### Where to Fix
```
https://console.cloud.google.com/iam-admin/iam?project=flutterpay-b3e07
```

### How to Fix
```
1. Find service account
2. Edit → Add Role
3. Select "Firebase Cloud Messaging API Admin"
4. Save
5. Wait 1-2 minutes
6. Test ✅
```

## Time to Fix

- **Find service account:** 30 seconds
- **Add role:** 30 seconds
- **Save:** 10 seconds
- **Wait for propagation:** 1-2 minutes
- **Test:** 1 minute

**Total:** ~5 minutes ⚡

## Success Indicators

After fixing, you'll see:

```
Cloud Functions Log:
📨 Sending FCM notification to topic: announcements
✅ Successfully sent topic FCM: projects/flutterpay-b3e07/messages/0:1726147296...

Firestore fcm_topic_notifications:
status: "sent" ✅
message_id: "projects/flutterpay-b3e07/messages/..." ✅
sent_at: <timestamp> ✅

Device:
🔔 Notification received! ✅
```

---

This visual guide should make it crystal clear where the problem is and how to fix it!
