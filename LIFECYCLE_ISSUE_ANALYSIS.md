# 🔄 App Lifecycle Issue - Complete Analysis

## 📋 Problem Summary

### Older Android (SDK < 34)
- **Symptom:** App closes when screen is locked
- **Root Cause:** System kills activity due to low memory + improper lifecycle configuration

### Newer Android (SDK 34+, Android 14-17)
- **Symptom:** App restarts when minimized or after using image_picker
- **Root Cause:** Activity recreation due to configuration changes + memory pressure

---

## 🔍 Root Causes Identified

### 1. Image Picker Triggers Lifecycle Events ✅ VERIFIED
**Research Source:** [Flutter Issue #91851](https://github.com/flutter/flutter/issues/91851)

When `image_picker` opens camera/gallery:
1. Android fires `ON_PAUSE` and `ON_STOP` events
2. On low-memory devices, Android kills the activity
3. When returning, activity is recreated (app restarts)

**Your app uses image_picker in:**
- `status_screens.dart` (Status creation)
- `edit_profile_screen.dart` (Profile photo)
- `product_form_screen.dart` (Product images)
- `kyc_photo_screen.dart` (KYC verification)
- `merchant_application_screen.dart` (Merchant docs)
- `merchant_store_management_screen.dart` (Store images)
- `chat_screens.dart` (Send images/videos)

### 2. AndroidManifest Configuration Issues

**Current Configuration (PROBLEMATIC):**
```xml
<activity
    android:name=".MainActivity"
    android:launchMode="singleTask"          ← OK
    android:excludeFromRecents="false"       ← OK
    android:stateNotNeeded="true"            ← PROBLEMATIC!
    android:alwaysRetainTaskState="true"     ← OK
    android:noHistory="false"                ← OK
    android:configChanges="orientation|..."  ← Missing critical flags
/>
```

**Problems:**

#### A. `android:stateNotNeeded="true"` 
- **Means:** "This activity doesn't need to save state"
- **Result:** Android feels free to kill and restart without state preservation
- **Fix:** Should be `"false"` for Flutter apps

#### B. `android:configChanges` Missing Critical Flags
**Current:**
```xml
android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
```

**Missing for Android 14+:**
- `screenLayout` ← Already present ✅
- `uiMode` ← Already present ✅
- `locale` ← Already present ✅

**Actually complete! But formatted poorly.**

#### C. Application-level Configuration
```xml
<application
    android:persistent="true"          ← PROBLEMATIC!
    android:largeHeap="true"          ← OK
    android:allowBackup="true"        ← Conflicts with dataExtractionRules
/>
```

**`android:persistent="true"` Problem:**
- Only works for system apps (signed with platform key)
- For regular apps, it does NOTHING and may cause issues
- **Should be REMOVED**

### 3. Multiple WidgetsBindingObservers Conflict

**You have 3 lifecycle observers:**

1. **`main.dart` - AuthLifecycleObserver**
   - Refreshes auth token on resume
   - Logs lifecycle changes

2. **`app.dart` - _ZealChatAppState**
   - Updates user presence (online/offline)
   - Manages PresenceService

3. **`notification_stream_watcher.dart` - NotificationStreamWatcher**
   - Tracks foreground/background state

**Problem:**
- Multiple observers responding to same events
- Potential race conditions
- Unnecessary token refreshes triggering image_picker's lifecycle

---

## ✅ Comprehensive Fix

### Fix 1: Update AndroidManifest.xml

**Changes:**
1. Remove `android:persistent="true"` from `<application>`
2. Change `android:stateNotNeeded="true"` to `"false"`
3. Add Android 14+ specific handling

### Fix 2: Handle image_picker Lifecycle Properly

**Strategy:** Ignore lifecycle events when image_picker is active

**Implementation:**
- Add flag to track when picker is open
- Ignore `paused`/`inactive` events during picker operation
- Only process genuine background events

### Fix 3: Consolidate Lifecycle Observers

**Strategy:** Keep only ONE central lifecycle observer

**Keep:** `app.dart` observer (has all needed logic)
**Modify:** `main.dart` observer (make it ignore image_picker events)
**Keep:** notification watcher (independent purpose)

---

## 📝 Implementation Plan

### Step 1: AndroidManifest Changes ✅ HIGH PRIORITY

```xml
<application
    android:label="ZealChat"
    android:name="${applicationName}"
    android:icon="@mipmap/ic_launcher"
    android:allowBackup="false"              ← Changed from true
    android:fullBackupContent="@xml/backup_rules"
    android:dataExtractionRules="@xml/data_extraction_rules"
    <!-- REMOVED: android:persistent="true" -->
    android:largeHeap="true"
    android:enableOnBackInvokedCallback="true"
    android:supportsRtl="true"
    android:hasFragileUserData="true"
    android:requestLegacyExternalStorage="true">
    
    <activity
        android:name=".MainActivity"
        android:exported="true"
        android:launchMode="singleTask"
        android:theme="@style/LaunchTheme"
        android:configChanges="orientation|keyboardHidden|keyboard|screenSize|smallestScreenSize|locale|layoutDirection|fontScale|screenLayout|density|uiMode"
        android:hardwareAccelerated="true"
        android:windowSoftInputMode="adjustResize"
        android:showWhenLocked="true"
        android:turnScreenOn="true"
        android:excludeFromRecents="false"
        android:stateNotNeeded="false"         ← Changed from true
        android:alwaysRetainTaskState="true"
        android:noHistory="false">
```

### Step 2: Add image_picker State Tracking

Create a global service to track image picker state:

```dart
// lib/core/services/lifecycle_service.dart
class LifecycleService {
  static bool _isImagePickerActive = false;
  
  static void setImagePickerActive(bool active) {
    _isImagePickerActive = active;
  }
  
  static bool get isImagePickerActive => _isImagePickerActive;
}
```

### Step 3: Wrap All image_picker Calls

Modify all image picker usage:

```dart
Future<void> _pickImage() async {
  LifecycleService.setImagePickerActive(true);
  try {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    // ... handle image
  } finally {
    LifecycleService.setImagePickerActive(false);
  }
}
```

### Step 4: Update Lifecycle Observers

Modify `main.dart` AuthLifecycleObserver:

```dart
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  appLogger.i('📱 [LIFECYCLE] App state changed to: $state');
  
  // CRITICAL: Ignore lifecycle events when image picker is active
  if (LifecycleService.isImagePickerActive) {
    appLogger.d('📱 [LIFECYCLE] Ignoring event - image picker active');
    return;
  }
  
  if (state == AppLifecycleState.resumed) {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(const Duration(milliseconds: 500), () {
      _refreshAuthState();
    });
  }
  // ... rest of logic
}
```

### Step 5: MainActivity.kt Enhancement (Android 14+ Specific)

Add state saving override:

```kotlin
override fun onSaveInstanceState(outState: Bundle) {
    super.onSaveInstanceState(outState)
    android.util.Log.d(TAG, "onSaveInstanceState() called - preserving state")
    // Force state preservation
    outState.putBoolean("__FLUTTER_STATE_PRESERVED__", true)
}

override fun onRestoreInstanceState(savedInstanceState: Bundle) {
    super.onRestoreInstanceState(savedInstanceState)
    android.util.Log.d(TAG, "onRestoreInstanceState() called - state restored")
}
```

---

## 🧪 Testing Plan

### Test Case 1: Screen Lock (Older Android)
1. Open app
2. Navigate to any screen
3. Lock device
4. Wait 30 seconds
5. Unlock device
6. ✅ **Expected:** App still open on same screen

### Test Case 2: Minimize (Newer Android)
1. Open app
2. Navigate to chat screen
3. Press Home button
4. Wait 1 minute
5. Reopen app from recents
6. ✅ **Expected:** App resumes on chat screen (NOT restart)

### Test Case 3: Image Picker (Critical)
1. Open app
2. Go to chat
3. Tap attach → Select image from gallery
4. Select an image
5. ✅ **Expected:** Returns to chat with image attached (NOT restart)

### Test Case 4: Image Picker + Screen Lock
1. Open app
2. Go to Status
3. Tap camera icon
4. While picker open, lock screen
5. Unlock and select image
6. ✅ **Expected:** Image uploaded successfully (NOT logout)

### Test Case 5: Low Memory Scenario
1. Open multiple heavy apps (Chrome, YouTube, Maps)
2. Open ZealChat
3. Navigate to chat
4. Press Home
5. Use other apps for 5 minutes
6. Return to ZealChat from recents
7. ✅ **Expected:** Resumes (may reload, but NOT restart from splash)

---

## 🎯 Expected Outcomes

After fixes:

### Older Android (SDK < 34)
- ✅ App survives screen lock
- ✅ App survives minimize
- ✅ Auth persists across lifecycle events
- ✅ Image picker doesn't cause crashes

### Newer Android (SDK 34-37, Android 14-17)
- ✅ App doesn't restart on minimize
- ✅ Image picker works without restart
- ✅ State preserved during config changes
- ✅ Auth persists properly

---

## 📚 References

1. [Flutter Issue #91851 - image_picker lifecycle](https://github.com/flutter/flutter/issues/91851)
2. [Flutter Issue #72301510 - app restarts on minimize](https://stackoverflow.com/questions/72301510/)
3. [Android Activity Lifecycle](https://developer.android.com/guide/components/activities/activity-lifecycle)
4. [Flutter Android configuration best practices](https://docs.flutter.dev/)
5. [Stack Overflow - launchMode singleTask alwaysRetainTaskState](https://stackoverflow.com/a/13230324)

---

## ⚠️ Key Takeaways

1. **`stateNotNeeded="true"` is WRONG for Flutter apps**
   - Flutter manages its own state
   - Setting to `true` tells Android it can kill freely
   - Should ALWAYS be `false`

2. **`android:persistent="true"` does nothing for regular apps**
   - Only works for system apps
   - Should be removed

3. **image_picker triggers legitimate lifecycle events**
   - Not a bug - Android design
   - Must be handled in app code
   - Track picker state and ignore false lifecycle events

4. **Multiple lifecycle observers can conflict**
   - Keep observers minimal and coordinated
   - Use flags to prevent duplicate handling
   - Centralize lifecycle logic where possible

---

**Ready to implement! 🚀**
