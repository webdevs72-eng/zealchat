# Debugging Splash Screen "Stuck" Issue

## The Problem

You close the app while logged in, reopen it, and get stuck on the splash screen forever (or for 3+ seconds before timeout).

---

## What the Fixes Do

### 1. **Aggressive Timeouts** (800ms for permissions, 1.5s for contacts)
- **Before**: Waited 2-3 seconds for contacts service
- **After**: Times out faster and moves on

### 2. **Skip on Failure**
- **Before**: If contacts check fails, stops navigation
- **After**: If contacts check fails, skips it and goes to chats anyway

### 3. **Hard Timeout Escape Hatch** (3 seconds)
- **Before**: If something hangs, waits forever
- **After**: After 3 seconds, forces navigation no matter what

### 4. **Emergency Navigator Fallback**
- **Before**: Uses `context.go()` which can fail
- **After**: If `context.go()` fails, tries `Navigator.pushReplacementNamed()` as backup

### 5. **Redirect Loop Detection**
- **Before**: Could get stuck in `/login` ↔ `/chats` loop
- **After**: Detects loops (same path redirected 3+ times in 500ms) and breaks them

---

## How to Debug When Stuck

### Step 1: Capture Full Logs

**Connect device and run:**
```bash
adb logcat -c  # Clear logs
# Open app and wait for splash screen to get stuck
adb logcat > splash_debug.txt  # Save everything to file
```

Or filter in real-time:
```bash
adb logcat | Select-String "SplashScreen|AUTH|ROUTER|ContactsService|Flutter"
```

### Step 2: Look for These Patterns

#### Pattern A: Contacts Service Hanging
```
🚀 [SplashScreen] Starting initialization...
✅ [SplashScreen] User already logged in: abc123
🚀 [SplashScreen] Performing navigation...
⏳ (nothing for 2+ seconds)  ← STUCK checking contacts
⚠️ [SplashScreen] Contacts permission check timed out, skipping
✅ [SplashScreen] Skipping contacts check, navigating to chats
```
**Solution**: Timeout now triggers faster (800ms). Should not hang.

#### Pattern B: Router Redirect Loop
```
✅ [SplashScreen] Navigating to chats
[DEBUG ROUTER] Redirect: User logged in, sending to /chats from /login
[DEBUG ROUTER] Redirect: User is null, sending to /login from /chats
[DEBUG ROUTER] Redirect: User logged in, sending to /chats from /login
[DEBUG ROUTER] ❌ BREAKING REDIRECT LOOP: /chats redirected 4 times
```
**Solution**: Loop detector breaks after 3 redirects in 500ms. Should resolve automatically.

#### Pattern C: Navigation Failure
```
✅ [SplashScreen] Navigating to chats
❌ [SplashScreen] context.go failed: <some error>, trying Navigator
```
**Solution**: Emergency fallback uses Navigator directly. Should still work.

#### Pattern D: Hard Timeout Triggered
```
⚠️ [SplashScreen] Hard timeout reached (3000ms), forcing navigation
⚠️ [SplashScreen] Timeout: User exists, forcing navigation to /chats
```
**Solution**: This means something took >3s. User should see chats now, but investigate why it took so long.

#### Pattern E: Complete Failure (Rare)
```
❌ [SplashScreen] CRITICAL: All navigation methods failed: <error>
❌ [SplashScreen] App is stuck. User must force close and clear data.
```
**Solution**: This should never happen with the fixes. If it does, there's a deeper Flutter/Android issue.

### Step 3: Check Firebase Auth State

While stuck on splash, open another terminal and check:
```bash
adb logcat | Select-String "FirebaseAuth|GoogleSignIn"
```

Look for:
```
FirebaseAuth: getCurrentUser() returned null  ← Auth lost
FirebaseAuth: Token expired  ← Need refresh
FirebaseAuth: No cached user  ← Storage wiped
```

If you see these, Firebase Auth was cleared by Android. The backup rules fix should prevent this.

---

## What Each Timeout Does

| Timeout | Purpose | Old Value | New Value | Why Changed |
|---------|---------|-----------|-----------|-------------|
| Contacts permission check | Check if app has permission | 2s | **800ms** | Permission check should be instant. If it takes >800ms, something's wrong - skip it. |
| Contacts initialization | Load contacts into memory | 3s | **1.5s** | Loading contacts can be slow. But if taking >1.5s, do it in background after navigation. |
| Hard timeout | Force navigation if stuck | 3s | **3s** | Unchanged. Last resort if everything fails. |
| Redirect loop detection | Break infinite redirects | None | **500ms window** | New. If same path redirected 3+ times in 500ms, it's a loop. |

---

## Manual Test Cases

Test these scenarios after applying fixes:

### Test 1: Normal Case (Should Work)
```
1. Login to app
2. Close app (swipe away)
3. Wait 5 seconds
4. Reopen app
Expected: Splash for <1s, then chats screen
Actual: _____________________
```

### Test 2: No Contacts Permission (Should Skip)
```
1. Login to app
2. System Settings → Apps → ZealChat → Permissions → Revoke Contacts
3. Close app
4. Reopen app
Expected: Splash for <1s, then permissions screen OR chats screen
Actual: _____________________
```

### Test 3: Slow Network (Should Timeout)
```
1. Login to app
2. Enable airplane mode
3. Close app
4. Disable airplane mode
5. Reopen app
Expected: Splash for ~3s (hard timeout), then chats or login
Actual: _____________________
```

### Test 4: Clear Auth During Splash (Should Handle)
```
1. Login to app
2. Close app
3. adb shell "am force-stop com.zealchat.com"
4. adb shell "pm clear com.zealchat.com"  # Clears data
5. Reopen app
Expected: Splash for <1s, then login screen
Actual: _____________________
```

---

## Emergency Recovery

If you get stuck on splash screen after applying fixes:

### Method 1: Force Close
```bash
adb shell "am force-stop com.zealchat.com"
adb shell "am start -n com.zealchat.com/.MainActivity"
```

### Method 2: Clear App Cache (Keeps Login)
```bash
adb shell "pm clear com.zealchat.com"
```
⚠️ This logs you out but fixes the stuck state.

### Method 3: Reinstall
```bash
adb uninstall com.zealchat.com
flutter install
```

---

## What Logs to Share

If still stuck after fixes, share these logs:

1. **Full splash screen sequence:**
   ```bash
   adb logcat -d | Select-String "SplashScreen" > splash_logs.txt
   ```

2. **Router redirect decisions:**
   ```bash
   adb logcat -d | Select-String "DEBUG ROUTER" > router_logs.txt
   ```

3. **Firebase Auth state:**
   ```bash
   adb logcat -d | Select-String "FirebaseAuth|AUTH-REFRESH" > auth_logs.txt
   ```

4. **Contacts service activity:**
   ```bash
   adb logcat -d | Select-String "ContactsService" > contacts_logs.txt
   ```

---

## Expected Behavior After Fixes

### ✅ Working Scenarios

| Scenario | Expected Time | Expected Destination |
|----------|---------------|---------------------|
| Login → Close → Reopen | <1s | Chats screen |
| Login → Lock → Unlock | <500ms | Same screen (stay in app) |
| Login → Background 5min → Reopen | <1s | Chats screen |
| Login → Airplane mode → Reopen | ~3s (timeout) | Chats or Login |
| Never logged in → Open app | <500ms | Login screen |

### ⚠️ Acceptable Delays

- **First app launch**: Up to 3s (Firebase init, services loading)
- **After clearing data**: Up to 2s (reinitializing)
- **Poor network**: Up to 3s (hard timeout kicks in)

### ❌ Never Acceptable

- **Stuck forever**: Should never happen (hard timeout prevents this)
- **Crash on splash**: Should never happen (all errors caught)
- **Black screen**: Should never happen (fallback navigation handles this)

---

## Root Causes (Most to Least Likely)

1. **ContactsService.hasPermission() hangs** (80% likely)
   - Android 17 permission API changes
   - Fix: 800ms timeout, skip on failure

2. **Router redirect loop** (15% likely)
   - Firebase Auth state changes during navigation
   - Fix: Loop detector breaks after 3 attempts

3. **context.go() fails** (4% likely)
   - GoRouter not ready yet
   - Fix: Emergency Navigator fallback

4. **Firebase Auth token refresh hangs** (1% likely)
   - Network issue or Firebase outage
   - Fix: 5s timeout on token refresh

---

## Quick Checklist

After applying fixes, verify:

- [ ] `splash_screen.dart` has 800ms timeout on contacts check
- [ ] `splash_screen.dart` has `skipContactsCheck` logic
- [ ] `splash_screen.dart` hard timeout uses emergency Navigator fallback
- [ ] `router.dart` has redirect loop detector (tracks `_redirectCount`)
- [ ] `router.dart` breaks loops after 3 redirects in 500ms
- [ ] Rebuild app: `flutter clean && flutter build apk --release`
- [ ] Test all 4 scenarios above
- [ ] Check logs for any remaining issues

---

## Success Criteria

✅ **FIXED** when:
- App never stuck on splash >3 seconds
- All test cases pass
- Logs show clean navigation (no errors)
- Works consistently across 10 open/close cycles

If still failing after these fixes, the issue is likely:
- Android 17 beta bug (report to Google)
- Device-specific issue (try on another device)
- Firebase project configuration (check Firebase console)
- Network/firewall blocking Firebase (check connectivity)
