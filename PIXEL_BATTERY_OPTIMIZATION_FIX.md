# Google Pixel Login State Persistence Fix

## Problem
On some Google Pixel devices, users are logged out every time they reopen the app, even though login works fine on other devices.

## Root Cause
Google Pixel devices have aggressive battery optimization and data management that can clear app data or prevent background services from maintaining auth state.

## Solution for Users

### 1. Disable Battery Optimization for ZealChat
1. Open **Settings** → **Apps** → **ZealChat**
2. Tap **Battery** → **Battery optimization**
3. Select **All apps** from the dropdown
4. Find **ZealChat** and select **Don't optimize**

### 2. Allow Background Data
1. Open **Settings** → **Apps** → **ZealChat**
2. Tap **Mobile data & Wi-Fi**
3. Enable both:
   - **Background data**
   - **Unrestricted data usage**

### 3. Disable Data Saver (if enabled)
1. Open **Settings** → **Network & internet** → **Data Saver**
2. Turn OFF **Use Data Saver**
   - OR add ZealChat to **Unrestricted data** exceptions

### 4. Disable Adaptive Battery (optional)
1. Open **Settings** → **Battery** → **Adaptive Battery**
2. Turn OFF if the issue persists

### 5. Prevent App Standby
1. Open **Settings** → **Apps** → **ZealChat**
2. Tap **Battery**
3. Ensure **Background restriction** is set to **Unrestricted**

## Technical Details

### What We've Implemented
1. **Token Refresh on App Resume**: The app now automatically refreshes Firebase Auth tokens when the app comes to foreground
2. **Explicit Auth State Persistence**: Firebase Auth persistence is explicitly configured for both web and mobile
3. **Lifecycle Observer**: Added `AuthLifecycleObserver` that monitors app state changes and refreshes auth

### Code Changes Made
- `lib/main.dart`: Added `AuthLifecycleObserver` to refresh tokens on app resume
- `lib/core/config/firebase_config.dart`: Enhanced auth persistence configuration
- Auth state is now force-refreshed using `user.getIdToken(true)` when app resumes

### For Developers
If you're still experiencing issues after the above steps:

1. **Check Logcat** for auth-related messages:
   ```bash
   adb logcat -s "flutter:I" | grep -i "AUTH-REFRESH\|auth"
   ```

2. **Verify Firebase Auth Token**:
   ```dart
   final user = FirebaseAuth.instance.currentUser;
   final token = await user?.getIdToken();
   print('Token: $token');
   ```

3. **Check SharedPreferences** (Firebase uses this internally):
   - Ensure your app has storage permissions
   - Verify SharedPreferences aren't being cleared

## Testing
After applying these settings:
1. Login to the app
2. Completely close the app (swipe away from recent apps)
3. Reopen the app
4. You should remain logged in

If the issue persists after all these steps, please provide:
- Device model and Android version
- Logcat output filtered for "AUTH-REFRESH"
- Whether the device has custom ROM or security software installed
