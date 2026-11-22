# Auth Persistence Fix for Android 17 (Google Pixel 8 Pro)

## Problem
App loses authentication state after:
- Screen lock/unlock
- App restart
- Background for a period
- User must clear app data to login again

**Root Cause**: Android 17 (SDK 37) has aggressive privacy policies that clear app storage, including Firebase Auth's EncryptedSharedPreferences, especially on Google Pixel devices.

---

## Fixes Applied

### 1. **Android Build Configuration**
**File**: `android/app/build.gradle.kts`
- Updated `compileSdk` from 34 → **35**
- Updated `targetSdk` from 34 → **35**
- This declares compatibility with Android 14+ privacy policies

### 2. **Data Backup Rules** (CRITICAL)
**Files Created**:
- `android/app/src/main/res/xml/backup_rules.xml`
- `android/app/src/main/res/xml/data_extraction_rules.xml`

These files tell Android to preserve:
- SharedPreferences (contains Firebase Auth tokens)
- App databases
- Internal files

Without these, Android 17 wipes auth data on screen lock.

### 3. **AndroidManifest.xml Updates**
Added to `<application>` tag:
```xml
android:fullBackupContent="@xml/backup_rules"
android:dataExtractionRules="@xml/data_extraction_rules"
android:enableOnBackInvokedCallback="true"
android:supportsRtl="true"
```

Added to `<activity>` tag:
```xml
android:alwaysRetainTaskState="true"
android:stateNotNeeded="false"
android:excludeFromRecents="false"
```

### 4. **Enhanced Splash Screen Logic**
**File**: `lib/features/authentication/screens/splash_screen.dart`
- Synchronous token refresh on startup
- Immediate navigation (no waiting for services)
- Better error handling with fallback navigation
- Automatic cleanup of stale auth state

### 5. **Improved Lifecycle Handling**
**File**: `lib/main.dart`
- Added 500ms debounce for rapid state changes (lock/unlock)
- Timeouts on all auth operations (prevents hanging)
- Automatic cleanup of invalid sessions
- Better logging

### 6. **Router Guard Improvements**
**File**: `lib/app/router.dart`
- Prevents infinite redirect loops
- Splash screen always allowed
- Clearer redirect logic

### 7. **Debug Tools Created**
**Files**:
- `lib/core/utils/auth_debug_helper.dart` - Generates comprehensive debug reports
- `lib/features/authentication/screens/debug_auth_screen.dart` - UI to view reports

---

## How to Test

### Step 1: Build and Install
```bash
# Clean build
flutter clean
flutter pub get

# Build release APK
flutter build apk --release

# Install on Pixel 8 Pro
adb install build/app/outputs/flutter-apk/app-release.apk
```

### Step 2: Test Scenarios

#### Test 1: Screen Lock/Unlock
1. Login to the app
2. Lock the phone (power button)
3. Wait 10 seconds
4. Unlock the phone
5. **Expected**: App should still be logged in, no splash screen

#### Test 2: App Restart
1. Login to the app
2. Close the app completely (swipe away from recents)
3. Reopen the app
4. **Expected**: Navigate directly to chats (no login)

#### Test 3: Rapid Lock/Unlock
1. Login to the app
2. Quickly lock and unlock phone 5 times
3. **Expected**: App stays stable, no crashes, still logged in

#### Test 4: Background for Extended Period
1. Login to the app
2. Put app in background (home button)
3. Wait 5 minutes
4. Reopen the app
5. **Expected**: Still logged in

### Step 3: Generate Debug Report

If issues persist, generate a debug report:

1. **Option A: Add to Login Screen**
   Add a debug button to `lib/features/authentication/screens/login_screen.dart`:
   ```dart
   // Add at bottom of login screen
   TextButton(
     onPressed: () {
       Navigator.push(
         context,
         MaterialPageRoute(builder: (_) => const DebugAuthScreen()),
       );
     },
     child: const Text('Debug Auth'),
   )
   ```

2. **Option B: Run via Dev Tools**
   ```dart
   // Add to any screen's debug button:
   import 'package:your_app/core/utils/auth_debug_helper.dart';
   
   ElevatedButton(
     onPressed: () async {
       final report = await AuthDebugHelper.generateDebugReport();
       print(report);
     },
     child: const Text('Generate Auth Report'),
   )
   ```

### Step 4: Monitor Logs

Run this in terminal while testing:
```bash
adb logcat | Select-String "ZealChat|SplashScreen|AUTH-REFRESH|LIFECYCLE|DEBUG ROUTER|FirebaseAuth"
```

Look for:
- ✅ Successful token refreshes
- ❌ Auth state mismatches
- ⚠️ Stale session cleanups

---

## What Each Fix Does

### Backup Rules
- **Before**: Android 17 wipes SharedPreferences on screen lock
- **After**: SharedPreferences are preserved across lock/unlock

### SDK Version Update
- **Before**: App compiled for SDK 34, device runs SDK 37 (incompatible policies)
- **After**: App targets SDK 35, compatible with Android 14+ privacy policies

### Lifecycle Handling
- **Before**: No recovery when Firebase Auth is cleared
- **After**: Detects cleared auth, cleans stale state, forces re-login

### Splash Screen
- **Before**: Gets stuck waiting for auth resolution
- **After**: Hard timeout forces navigation, prevents infinite loading

---

## Expected Behavior After Fix

### ✅ Working
- Login once, stay logged in indefinitely
- Screen lock/unlock preserves session
- App restart goes directly to chats
- No more "stuck on splash screen"
- No need to clear app data

### ❌ Still Requires Login If
- User explicitly logs out
- Over 30 days since last login (security feature)
- User clears app data manually
- Firebase token actually expires (rare, usually 1 hour auto-refresh)

---

## If Issues Persist

### Check 1: Verify Backup Rules Are Included
```bash
# Check if backup_rules.xml is in APK
unzip -l build/app/outputs/flutter-apk/app-release.apk | grep backup_rules
```

Should show: `res/xml/backup_rules.xml`

### Check 2: Check Android Auto-Backup Settings
On device:
1. Settings → System → Backup
2. Enable "Back up to Google Drive"
3. Restart app

### Check 3: Disable Battery Optimization (Already Done?)
On device:
1. Settings → Battery → Battery Optimization
2. Find ZealChat
3. Select "Don't optimize"

### Check 4: Generate Debug Report
Use the debug screen to see exact auth state and identify where it's failing.

---

## Technical Details

### Why This Happens on Pixel 8 Pro
- Google Pixels enforce privacy policies more strictly
- Android 17 (beta/developer preview) has new storage scoping
- Apps targeting old SDK versions get storage revoked aggressively
- Firebase Auth uses EncryptedSharedPreferences which is affected

### Why Not Happening on Infinix
- Infinix phones may run older Android versions
- Or have modified Android that's less strict
- Or targetSdk 34 is acceptable on their Android 14 implementation

### Firebase Auth Storage
Firebase Auth stores tokens in:
1. **Memory** (lost on app kill)
2. **EncryptedSharedPreferences** (can be wiped by Android 17)
3. **Keystore** (should persist but Android 17 can revoke access)

Our fix ensures #2 and #3 are preserved via backup rules.

---

## Files Modified/Created

### Modified
- `android/app/build.gradle.kts` - SDK versions
- `android/app/src/main/AndroidManifest.xml` - Backup rules, activity flags
- `android/app/src/main/kotlin/com/zealchat/com/MainActivity.kt` - Logging
- `lib/main.dart` - Lifecycle observer with debounce
- `lib/app/router.dart` - Redirect logic
- `lib/features/authentication/screens/splash_screen.dart` - Robust navigation

### Created
- `android/app/src/main/res/xml/backup_rules.xml` - **CRITICAL**
- `android/app/src/main/res/xml/data_extraction_rules.xml` - **CRITICAL**
- `lib/core/utils/auth_debug_helper.dart` - Debug reporting
- `lib/features/authentication/screens/debug_auth_screen.dart` - Debug UI
- `AUTH_FIX_ANDROID17.md` - This documentation

---

## Next Steps

1. **Build and install** the updated APK
2. **Test all scenarios** listed above
3. **Generate debug report** if issues persist
4. **Share debug report** with developer for further investigation

If auth STILL doesn't persist after these fixes, the issue is likely:
- Google Play Services configuration on device
- Firebase project settings (need to enable persistence)
- Keystore/credential manager policy on Android 17 beta

---

## Success Criteria

✅ **FIXED** when:
- Login once, close app, reopen → Goes to chats (no login)
- Lock phone, unlock → App stays on same screen
- No more splash screen loops
- No need to clear app data

📝 **Still investigating** if:
- Still requires re-login after lock
- Splash screen still gets stuck
- Auth state shows NULL in debug report after login

---

## Contact

If issues persist after applying all fixes, share:
1. Debug report output (from DebugAuthScreen)
2. Logcat output during lock/unlock
3. Exact steps to reproduce

This will help identify Android 17 beta-specific issues that may need workarounds.
