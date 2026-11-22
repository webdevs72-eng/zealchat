# Status Tab Fixes

## Issues Fixed

### 1. Platform Restarts When Taking Camera Picture
**Problem:** When user clicks camera button → takes picture → proceeds, the entire app restarts

**Root Cause:** When image_picker opens the camera, Android fires `onPause()` and `onStop()` lifecycle events. The lifecycle observer was treating this as "app backgrounded" and triggering unnecessary operations that could cause activity recreation on low-memory devices.

**Solution:**
- Added `LifecycleService.setImagePickerActive(true)` before opening image picker
- Added `LifecycleService.setImagePickerActive(false)` after picker closes
- Wrapped picker call in try/catch to ensure flag is reset even on error
- The lifecycle observer in `main.dart` already checks this flag and ignores events when picker is active

**Files Modified:**
- `lib/features/status/screens/status_screens.dart` - Added lifecycle flags around `picker.pickImage()`

### 2. View Count Buggy (Not Counting or Double Counting)
**Problem:** Status view counts were not being tracked properly

**Root Cause:** The `StatusRepository` methods (`recordView`, `getStatusViews`, `getStatusViewCount`) were empty placeholders that did nothing. The `StatusViewService` was implemented with proper atomic increment logic, but wasn't being called.

**Solution:**
- Connected `StatusRepository` to `StatusViewService`
- Injected `StatusViewService` into repository via provider
- The service uses Firebase RTDB with:
  - Atomic `ServerValue.increment(1)` to prevent race conditions
  - `hasViewed` check before incrementing to prevent double-counting
  - Per-viewer tracking under `status_views/{statusId}/viewers/{userId}`

**Files Modified:**
- `lib/features/status/repositories/status_repository.dart` - Implemented view tracking methods
- `lib/features/status/providers/status_providers.dart` - Added `statusViewServiceProvider` and injected into repository

## Technical Details

### View Counting Architecture
```
RTDB Structure:
status_views/
  {statusId}/
    view_count: 5  (atomic counter)
    viewers/
      {userId1}/
        user_id: "..."
        name: "John"
        avatar: "..."
        viewed_at: 1234567890
      {userId2}/
        ...
```

**Atomic Increment Logic:**
1. Check if viewer exists: `status_views/{statusId}/viewers/{userId}`
2. If new viewer: 
   - Write viewer data
   - Increment counter: `ServerValue.increment(1)`
3. If existing viewer:
   - Update viewer data only (timestamp)
   - Do NOT increment counter

This prevents:
- Race conditions (two simultaneous views incrementing twice)
- Double counting (same user viewing multiple times)

### Lifecycle Service
The `LifecycleService` tracks when native pickers (image/file/camera) are active to prevent false lifecycle events:

```dart
// Before opening picker
LifecycleService.setImagePickerActive(true);

// Open picker
final file = await picker.pickImage(...);

// After picker closes
LifecycleService.setImagePickerActive(false);
```

The `AuthLifecycleObserver` in `main.dart` checks this flag:
```dart
if (LifecycleService.isNativePickerActive) {
  // Ignore lifecycle event - it's just the picker opening
  return;
}
```

## Testing

**Camera Restart Test:**
1. Go to Status tab
2. Tap camera FAB
3. Select "Camera"
4. Take a picture
5. Proceed
6. ✅ App should stay on preview screen, not restart

**View Count Test:**
1. User A posts a status
2. User B views it
3. ✅ View count should increment to 1
4. User B views again
5. ✅ View count should stay at 1 (not double count)
6. User C views it
7. ✅ View count should increment to 2

**Viewer List Test:**
1. Post a status
2. Have multiple users view it
3. Tap view count
4. ✅ Should show list of viewers with names and avatars

## Additional Fixes Applied

### AndroidManifest.xml
- Removed `android:showWhenLocked="true"` and `android:turnScreenOn="true"` - these deprecated attributes can cause activity lifecycle issues on Android 14+

### MainActivity Back Button
- Fixed `SystemNavigator.pop()` being called automatically when minimizing from non-root screens
- Now only exits when user is at root screen AND confirms exit dialog
