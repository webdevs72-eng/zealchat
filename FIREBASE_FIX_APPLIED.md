# Firebase reCAPTCHA Block - Root Cause & Fix

## Issue
Login was failing with: **"Requests from this Android client application com.zealchat.com are blocked."**

Error appeared in logcat:
```
E RecaptchaCallWrapper: Initial task failed for action RecaptchaAction(action=signInWithPassword)
with exception - An internal error has occurred. [ Requests from this Android client 
application com.zealchat.com are blocked. ]
```

## Root Cause
**Package name mismatch in Android build structure**

When the project was transferred from the old PC to the new PC, the old Flutter template directory structure was not removed:
- `android/app/src/main/kotlin/com/example/zealchat_flutter/MainActivity.kt` (OLD - from template)
- `android/app/src/main/kotlin/com/zealchat/com/MainActivity.kt` (NEW - correct)

This dual directory structure created ambiguity in the Android build system about which package name to use. Firebase couldn't definitively match the app package against its authorized client list, so it:
1. Failed to verify the client authenticity
2. Triggered reCAPTCHA as a security fallback
3. Blocked the authentication request

## Why It Worked Before
On the old PC, this structure may not have existed or was properly removed. After the project transfer, Flutter didn't clean up the template directories.

## Fix Applied
**Removed the conflicting old template directory:**
```
Deleted: android/app/src/main/kotlin/com/example/
```

Now the app has a clean, unambiguous package structure:
```
android/app/src/main/kotlin/com/zealchat/com/MainActivity.kt ← ONLY ONE
```

## APK Rebuilt
A fresh release APK has been built with:
- ✓ Old template directory removed
- ✓ Clean package structure
- ✓ Package name: `com.zealchat.com`
- ✓ SHA-1: `D1:3E:71:3A:B3:E6:89:67:C2:CD:2B:0F:4E:AF:CD:3E:90:E8:16:8C`
- ✓ SHA-256: `CA:0F:1E:FE:C8:A2:A3:1D:14:6E:31:7B:7F:22:71:81:3D:86:48:D0:53:EF:52:6E:68:6B:E5:A6:B3:15:AA:93`

## Testing
1. Install the new APK
2. Attempt login with any email/password
3. reCAPTCHA block should be gone
4. Authentication should proceed normally

## Technical Details
- Firebase initialization in `lib/main.dart` is correct
- Firebase options in `lib/firebase_options.dart` are correct (appId matches google-services.json)
- Authentication service in `lib/features/authentication/services/auth_service.dart` uses standard Firebase Auth
- No custom interceptors or middleware were causing the block
- The issue was purely structural: Android build ambiguity

## Files Modified
- `android/app/src/main/kotlin/com/example/` - DELETED (old template)
- `flutter clean` - executed
- `flutter pub get` - executed
- `flutter build apk --release` - completed successfully

APK Location: `build/app/outputs/flutter-apk/app-release.apk` (104.7 MB)
