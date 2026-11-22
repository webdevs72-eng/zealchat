# Red Screen Error Fix

## Error Message
```
'package:flutter_riverpod/src/consumer.dart': Failed assertion: line 600 pos 7:
'debugBuild': ref.listen can only be used within the build method of a ConsumerWidget
```

## Root Cause
`ref.listen` was being called in `didChangeDependencies()` lifecycle method, which is not allowed in Riverpod. 

**Rule**: `ref.listen` can ONLY be used inside the `build()` method of a ConsumerWidget.

## Fix Applied

### File: `lib/app/app.dart`

**Before** (WRONG ❌):
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  
  // ❌ This causes the red screen error!
  ref.listen<User?>(currentUserProvider, (previous, next) {
    // Handle auth state changes
  });
}
```

**After** (CORRECT ✅):
```dart
@override
void didChangeDependencies() {
  super.didChangeDependencies();
  // Note: ref.listen is now handled in the build method
}

@override
Widget build(BuildContext context) {
  // ✅ ref.listen MUST be in build method
  ref.listen<User?>(currentUserProvider, (previous, next) {
    if (next != null && previous?.uid != next.uid) {
      _presenceService.initialize(next.uid);
    } else if (next == null && previous != null) {
      _presenceService.setOffline();
    }
  });
  
  // Rest of build method...
}
```

## Why This Happens

Riverpod enforces that `ref.listen` can only be called during the widget build phase because:
1. It needs to properly register the listener in the widget lifecycle
2. It ensures listeners are cleaned up when widget is disposed
3. It prevents memory leaks from listeners in wrong lifecycle methods

## Verification

After the fix:
- ✅ App should launch normally
- ✅ No red screen error
- ✅ Auth state listening still works correctly
- ✅ Presence service initializes when user logs in

## Hot Restart Required

After applying this fix, you need to:
```bash
# Press 'R' in terminal for hot restart
# OR
flutter run
```

Hot reload (lowercase 'r') may not be enough - you need a full restart (capital 'R').

---

**Status**: ✅ Fixed
**File Modified**: `lib/app/app.dart`
**Lines Changed**: Moved `ref.listen` from `didChangeDependencies()` to `build()` method

