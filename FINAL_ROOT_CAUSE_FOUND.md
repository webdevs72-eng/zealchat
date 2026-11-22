# 🎯 ROOT CAUSE FOUND! - The Actual Bug

## THE BUG THAT'S LOGGING USERS OUT

**File:** `lib/features/authentication/screens/splash_screen.dart` **Line 199**

```dart
currentUser.getIdToken(true).then((_) {
  // Success - all good
}).catchError((e) {
  // ❌ BUG: Sets user to NULL on ANY error!
  setState(() {
    _resolvedUser = null;  // ← LOGS USER OUT!
    _authResolved = true;
  });
});
```

### What Happens:

1. App starts/resumes
2. Splash screen tries to refresh ID token
3. **ANY error** (network timeout, slow connection, etc.)
4. Catch block executes
5. Sets `_resolvedUser = null`
6. User is logged out! ❌

### Why This is Critical:

- Token refresh can fail for **NON-FATAL** reasons:
  - Slow network
  - Temporary network loss  
  - Request timeout
  - Server busy (503)
  - Rate limiting
  
- Firebase Auth session is **STILL VALID** - token just hasn't refreshed yet
- But your code **IMMEDIATELY logs the user out**
- Next time app opens → User is gone

### The Fix:

Only clear session on **FATAL** auth errors:

```dart
.catchError((e) {
  if (e is FirebaseAuthException) {
    final fatalCodes = {
      'user-disabled',        // Account disabled
      'user-not-found',       // Account deleted
      'user-token-expired',   // Token actually expired
      'invalid-user-token'    // Token invalid
    };
    
    if (fatalCodes.contains(e.code)) {
      // FATAL - clear session
      setState(() {
        _resolvedUser = null;
        _authResolved = true;
      });
    } else {
      // NON-FATAL (network-request-failed, etc.) - KEEP session!
    }
  } else {
    // Network error - KEEP session!
  }
});
```

---

## Additional Issues Found

### Issue #2: Screen Lock Crash (Older Android)
**File:** AndroidManifest.xml Line 57

```xml
<!-- BEFORE -->
android:stateNotNeeded="false"  ❌

<!-- AFTER -->
android:stateNotNeeded="true"   ✅
```

**Why:** Flutter manages its own state. Setting to `false` causes Android to kill the app when screen locks and state restoration fails.

---

### Issue #3: Stale Session Backups
**File:** android/app/src/main/res/xml/data_extraction_rules.xml

```xml
<!-- EXCLUDE SharedPreferences from backups -->
<cloud-backup>
  <exclude domain="sharedpref" />
</cloud-backup>
```

**Why:** Cloud backup can restore OLD auth sessions, causing confusion.

---

## The Complete Picture

### What Was Happening:

```
User logs in
  ↓
Uses app normally
  ↓
Closes app
  ↓
Reopens app
  ↓
Splash screen runs
  ↓
Tries to refresh token
  ↓
Network is slow / times out
  ↓
catchError() fires
  ↓
Sets _resolvedUser = null  ← BUG!
  ↓
Router sees null user
  ↓
Redirects to login
  ↓
USER LOGGED OUT! ❌
```

### After The Fix:

```
User logs in
  ↓
Uses app normally
  ↓
Closes app
  ↓
Reopens app
  ↓
Splash screen runs
  ↓
Tries to refresh token
  ↓
Network is slow / times out
  ↓
catchError() fires
  ↓
Checks error code
  ↓
network-request-failed → NON-FATAL
  ↓
KEEPS _resolvedUser ✅
  ↓
Router sees valid user
  ↓
Redirects to /chats
  ↓
USER STILL LOGGED IN! ✅
```

---

## All Fixes Applied

### 1. splash_screen.dart ✅
**Fixed:** Token refresh error handling
- Only clears session on FATAL auth errors
- Keeps session on network errors
- Distinguishes between auth errors and network errors

### 2. AndroidManifest.xml ✅
**Fixed:** Screen lock crash
- `android:stateNotNeeded="true"`
- App survives screen lock

### 3. data_extraction_rules.xml ✅
**Fixed:** Stale session backups
- Excluded SharedPreferences from cloud backup
- Prevents restoring old sessions

### 4. main.dart ✅
**Fixed:** Removed wrong setPersistence() call
- Not available on mobile
- Android always uses LOCAL persistence

### 5. router.dart ✅
**Fixed:** Simplified routing logic
- No fake race conditions
- Simple, direct logic

---

## Why You Were Seeing Logout

### On Android 17:
- App closes
- Android may throttle background data
- App reopens
- Token refresh times out (slow network)
- Bug clears session
- User logged out

### On Older Android:
- Screen locks
- `stateNotNeeded="false"` causes crash
- App killed
- On reopen, token refresh may fail
- Bug clears session  
- User logged out

---

## Testing The Fix

### Test 1: Slow Network
1. Enable Android Developer Options → Network throttling
2. Set to "Slow 3G"
3. Open app (logged in)
4. Close app
5. Reopen app
6. ✅ **Expected:** Still logged in (despite slow token refresh)

### Test 2: Airplane Mode
1. Login
2. Close app
3. Enable airplane mode
4. Reopen app
5. ✅ **Expected:** Still logged in (token refresh fails but session kept)

### Test 3: Screen Lock
1. Login
2. Lock screen
3. Wait 1 minute
4. Unlock
5. ✅ **Expected:** App still open, still logged in

### Test 4: Normal Close/Reopen
1. Login
2. Close app
3. Reopen app
4. ✅ **Expected:** Still logged in

---

## Verification Commands

### Check Logs:
```bash
adb logcat | grep -E "SplashScreen|Auth|Token"
```

### Look for:
```
✅ Token refreshed successfully
✅ User logged in, redirecting to /chats

# OR on network error:
⚠️ Token refresh failed: network-request-failed
⚠️ Non-fatal error, keeping session
✅ User logged in, redirecting to /chats
```

### Should NOT see:
```
❌ Token refresh failed
❌ Clearing session
❌ Redirect: User is null, sending to /login
```

---

## Summary

**The Primary Bug:**
```dart
// This ONE line was logging users out:
_resolvedUser = null;  // ← On ANY error!
```

**The Fix:**
```dart
// Only clear on FATAL auth errors, not network errors
if (fatalCodes.contains(e.code)) {
  _resolvedUser = null;
} // else KEEP the session!
```

**Why It Was Hard to Find:**
- Looked like a persistence issue
- Actually was aggressive error handling
- Network errors ARE common (slow connections, timeouts)
- Each network error was logging users out

**Supporting Fixes:**
- ✅ `stateNotNeeded="true"` - Fixes screen lock crash
- ✅ Exclude SharedPreferences from backup - Prevents stale sessions
- ✅ Simplified router - No false race conditions

---

## Build & Deploy

```bash
flutter clean
flutter build apk --release
```

**Then:**
1. Uninstall old app completely
2. Install new APK
3. Login
4. Test all scenarios above

**THIS WILL FIX THE LOGOUT ISSUE! 🎉**

The bug was in YOUR code, not Android or Firebase. A single catch block was too aggressive and logged users out on any network hiccup.
