# Google Pixel Auth Persistence Fix - Technical Implementation

## Problem Statement
On Google Pixel devices with battery optimization already disabled, users are still being logged out when reopening the app. This indicates Firebase Auth's internal persistence mechanism (SharedPreferences) is being cleared by Android's system maintenance.

## Root Cause Analysis
1. **Android System Cleanup**: Some Android versions (especially on Pixel devices) perform aggressive app data cleanup during system maintenance
2. **Firebase Auth Limitation**: Firebase Auth stores tokens in SharedPreferences, which can be cleared by Android even with battery optimization disabled
3. **No Fallback**: If Firebase Auth loses its session, there's no secondary verification mechanism

## Solution Implemented

### 1. Custom Auth Persistence Layer (`auth_persistence_service.dart`)
Created a dedicated service that:
- **Tracks auth state** independently of Firebase Auth
- **Stores last authenticated user ID** and timestamp in SharedPreferences
- **Verifies auth state** on app resume
- **Detects mismatches** between Firebase Auth and local state
- **Provides diagnostics** when auth is lost unexpectedly

### 2. Lifecycle Integration
**Modified Files:**
- `lib/main.dart`: Enhanced `AuthLifecycleObserver` to:
  - Refresh Firebase Auth tokens on app resume
  - Verify persistence state matches Firebase state
  - Attempt restore if mismatch detected
  - Log detailed diagnostics for debugging

### 3. Auth State Saving
**Modified Files:**
- `lib/features/authentication/screens/passcode_login_screen.dart`
- `lib/features/authentication/screens/register_screen.dart`
- Both now call `AuthPersistenceService.saveAuthState(user)` after successful auth

### 4. Auth State Restoration
**Modified Files:**
- `lib/features/authentication/screens/splash_screen.dart`: 
  - Calls `AuthPersistenceService.attemptRestore()` on startup
  - Checks for recent auth sessions
  - Logs warnings when local state and Firebase state mismatch

### 5. Sign Out Integration
**Modified Files:**
- `lib/features/authentication/services/auth_service.dart`:
  - Calls `AuthPersistenceService.clearAuthState()` during sign out
  - Ensures local state is cleaned up

## How It Works

### Login Flow
```
1. User enters credentials
2. Firebase Auth signs in
3. AuthPersistenceService saves: userId, timestamp, method
4. User can now close app
```

### App Resume Flow
```
1. App resumes (AuthLifecycleObserver triggered)
2. Check Firebase Auth currentUser
3. If exists:
   - Refresh token with getIdToken(true)
   - Verify matches local state
4. If null but local state exists:
   - Log warning (auth was lost)
   - Attempt restore (currently logs diagnostics)
```

### Splash Screen Flow
```
1. App starts
2. Call AuthPersistenceService.attemptRestore()
3. Check Firebase Auth currentUser
4. If null but hasRecentAuthSession():
   - Log warning about persistence issue
   - User needs to re-login
5. Navigate accordingly
```

## Diagnostic Logging

Look for these log patterns to diagnose issues:

### Success Patterns
```
✅ [AUTH-PERSIST] Saved auth state for user: {uid}
✅ [AUTH-PERSIST] Auth state verified
✅ [AUTH-REFRESH] Token refreshed successfully
```

### Warning Patterns (Indicates the bug is occurring)
```
⚠️ [AUTH-PERSIST] Mismatch: Firebase logged out but local state says logged in
⚠️ [AUTH-REFRESH] Firebase Auth is null but local state indicates recent auth
⚠️ [SplashScreen] Local state indicates recent auth but Firebase Auth is null
```

### Error Patterns
```
❌ [AUTH-PERSIST] Failed to save auth state
❌ [AUTH-REFRESH] Failed to refresh token
```

## Testing Instructions

### For Your Friend (Google Pixel User)

1. **Install new build** with these changes
2. **Login to the app**
3. **Check logs** immediately after login:
   ```bash
   adb logcat -s "flutter:I" | grep "AUTH-PERSIST"
   ```
   Should see: `✅ [AUTH-PERSIST] Saved auth state for user: {uid}`

4. **Close app completely** (swipe away from recent apps)
5. **Wait 1-2 minutes**
6. **Reopen app**
7. **Check logs** on app open:
   ```bash
   adb logcat -s "flutter:I" | grep "AUTH-"
   ```

### Expected Outcomes

**Scenario A: Auth Persists (Fixed)**
```
✅ [AUTH-PERSIST] Firebase Auth already has user: {uid}
✅ [AUTH-PERSIST] Token refreshed successfully
✅ [SplashScreen] User already logged in: {uid}
→ User goes to chats screen
```

**Scenario B: Auth Lost (Bug Still Occurring)**
```
⚠️ [AUTH-PERSIST] Firebase Auth lost but local state exists for user: {uid}
⚠️ [AUTH-PERSIST] User needs to re-login
→ User goes to login screen
→ THIS TELLS US: Firebase Auth's internal storage is being cleared
```

## Next Steps If Issue Persists

If Scenario B occurs, it means Android is clearing Firebase Auth's SharedPreferences even with battery optimization disabled. Additional solutions:

### Option 1: Encrypted Shared Preferences
Use `flutter_secure_storage` instead of SharedPreferences for additional protection.

### Option 2: Automatic Re-authentication
Store encrypted credentials and automatically re-authenticate when Firebase Auth is lost (requires additional security measures).

### Option 3: Device-Specific Workaround
Detect Google Pixel devices and use alternative authentication flow (e.g., biometric with stored token).

## Files Created/Modified

### New Files
- `lib/core/services/auth_persistence_service.dart` (NEW)

### Modified Files
- `lib/main.dart`
- `lib/features/authentication/screens/passcode_login_screen.dart`
- `lib/features/authentication/screens/register_screen.dart`
- `lib/features/authentication/screens/splash_screen.dart`
- `lib/features/authentication/services/auth_service.dart`

## Monitoring

After deploying, monitor these metrics:
1. **Auth State Mismatches**: Count of "Mismatch" warnings in logs
2. **Forced Re-logins**: Track how often users need to re-login on Pixel devices
3. **Token Refresh Failures**: Count of refresh failures

This will help determine if the issue is:
- Completely fixed (no mismatches)
- Partially fixed (fewer mismatches)
- Unresolved (same frequency of mismatches)
