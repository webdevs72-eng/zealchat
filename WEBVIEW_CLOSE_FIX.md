# Webview Close Fix

## Issue
After successful payment, the success page redirected back to the app but instead of closing the webview, it reopened the entire Flutter app inside the webview.

## Root Cause
The success/cancelled HTML pages had buttons that navigated to `window.location.href = '/'`, which loaded the app's home page inside the webview instead of closing it.

## Solution Implemented

### 1. Updated HTML Pages (`payment_success.html` & `payment_cancelled.html`)
**Changes:**
- Removed navigation to `/` 
- Added multiple fallback methods to close the window:
  1. `window.close()` - Standard method
  2. `window.opener.focus()` + `window.close()` - If opened as popup
  3. `window.history.back()` - If can't close, go back
  4. Show "You can close this window" message - Last resort
- Added JavaScript messages to communicate with webview
- Auto-close countdown now properly handles failure cases

### 2. Updated Mobile Webview (`checkout_webview_mobile.dart`)
**Changes:**
- Added `JavaScriptChannel` named `FlutterClose` to receive messages from web pages
- Injected JavaScript to override `window.close()` to notify Flutter
- Injected JavaScript to intercept `postMessage` calls
- Updated URL detection to recognize new success/cancelled pages
- Removed 2-second delay on success - now closes immediately
- Added better error handling

### 3. Deployment
- ✅ HTML pages deployed to Firebase Hosting
- ⚠️ **You need to rebuild your app** for Flutter changes to take effect

## How It Works Now

### Success Flow:
1. StroWallet redirects to: `https://flutterpay-b3e07.web.app/payment_success.html?reference=...`
2. Mobile webview detects URL contains `payment_success.html`
3. Webview immediately closes and shows success toast
4. User returns to wallet screen

### If User Clicks "Return to App":
1. JavaScript calls `window.close()`
2. Injected JS intercepts and calls `FlutterClose.postMessage('close')`
3. Flutter receives message and closes webview
4. Success toast shown

### Auto-Close (5 seconds):
1. Countdown reaches 0
2. Attempts `window.close()`
3. If successful: webview closes
4. If fails: Shows "You can close this window" message

## Testing After Rebuild

### Test Cases:
1. **Normal Flow:**
   - Make deposit
   - Complete payment
   - Should auto-close after success page loads
   - ✅ Webview closes, back to app

2. **Manual Close:**
   - Make deposit
   - On success page, click "Return to App"
   - ✅ Webview closes immediately

3. **Auto-Close:**
   - Make deposit
   - Wait on success page (don't click)
   - ✅ Webview closes after 5 seconds

4. **Cancel Payment:**
   - Make deposit
   - Cancel on StroWallet page
   - ✅ Cancelled page shows, then closes

## Files Modified

1. `web/payment_success.html`
   - Fixed return button behavior
   - Added JavaScript channel communication
   - Better auto-close handling

2. `web/payment_cancelled.html`
   - Fixed return/retry button behavior
   - Added JavaScript channel communication
   - Better auto-close handling

3. `lib/features/wallet/screens/checkout_webview_mobile.dart`
   - Added JavaScriptChannel for close messages
   - Injected JavaScript to override window.close()
   - Updated URL detection patterns
   - Removed success delay

## Next Steps

1. **Rebuild your app:**
   ```bash
   # For Android
   flutter build apk --release
   
   # For Web
   flutter build web
   ```

2. **Test the new flow:**
   - Install new APK (if Android)
   - Make a test deposit
   - Verify webview closes properly

3. **Expected Behavior:**
   - ✅ Success page shows briefly
   - ✅ Webview auto-closes
   - ✅ Back to wallet screen
   - ✅ Success toast appears
   - ✅ Balance updated

## Fallback Safety

If for any reason the webview can't close:
- User sees message: "You can close this window and return to the app"
- User can manually close the webview using back button
- Payment still processes correctly (webhook handles it)
