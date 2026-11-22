# Firebase Login Troubleshooting

## Current Issue
Login failing with error: **"Requests from this Android client application com.zealchat.com are blocked."**

## Error Analysis
- SHA-1 key has been added to Firebase ✓
- APK is built with new keystore ✓
- Firebase is initialized correctly ✓
- Firebase Auth is attempting to sign in but being blocked at API level

## Things to Check in Firebase Console

### 1. Email/Password Authentication - CRITICAL
**Path:** Firebase Console → Authentication → Sign-in method tab
- [ ] Is **Email/Password** shown as **ENABLED** (green toggle)?
- [ ] If disabled, click it and enable it

### 2. API Restrictions on API Keys
**Path:** Firebase Console → Project Settings → Service accounts tab → API keys
- [ ] Click on your **Web API Key** (or Android specific key if available)
- [ ] Check **API Restrictions** section
- [ ] Verify it's NOT restricting which APIs can be called
- [ ] Ensure **Authentication API** is not blocked for this package

### 3. Firestore Security Rules (if using)
**Path:** Firebase Console → Firestore Database → Rules tab
- [ ] Rules should allow `auth != null` for basic authenticated access
- [ ] Example safe rule:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /{document=**} {
      allow read, write: if request.auth != null;
    }
  }
}
```

### 4. Firebase Console - Project Overview
- [ ] Verify the correct **Project ID** (`flutterpay-b3e07`)
- [ ] Verify the Android app `com.zealchat.com` is listed under your project

### 5. Test in Firebase Console
- [ ] Go to **Authentication** tab
- [ ] Try to **manually create a test user** with:
  - Email: `pomosoro@gmail.com`
  - Password: (any password)
- [ ] If you can create it in Console but the app can't sign in, it's an API/permission issue

## Current Device Info
- Package: `com.zealchat.com`
- SHA-1: `D1:3E:71:3A:B3:E6:89:67:C2:CD:2B:0F:4E:AF:CD:3E:90:E8:16:8C`
- SHA-256: `CA:0F:1E:FE:C8:A2:A3:1D:14:6E:31:7B:7F:22:71:81:3D:86:48:D0:53:EF:52:6E:68:6B:E5:A6:B3:15:AA:93`
- Test Email: `pomosoro@gmail.com`

## Log Evidence
```
E RecaptchaCallWrapper: Initial task failed for action RecaptchaAction(action=signInWithPassword)
with exception - An internal error has occurred. [ Requests from this Android client 
application com.zealchat.com are blocked. ]
```

## Next Steps
1. Check Email/Password authentication is ENABLED
2. Verify API restrictions aren't blocking the request
3. Try creating the test user in Firebase Console manually
4. Report back which check reveals the issue
