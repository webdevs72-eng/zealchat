# 🔄 Image Picker Migration Guide

## 📋 Why This Change?

When `image_picker` opens on Android, it triggers lifecycle events (`ON_PAUSE`, `ON_STOP`) that make the app think it's being backgrounded. On devices with low memory or aggressive battery optimization, this causes Android to kill and restart the activity.

**Result:** App restarts when picking images, especially on:
- Older Android devices (< Android 14)
- Devices with low RAM
- Devices with aggressive battery optimization (Xiaomi MIUI, Samsung, etc.)

## ✅ Solution

Use `SafeImagePicker` instead of `ImagePicker` directly. It automatically tracks picker state so lifecycle observers ignore false background events.

---

## 📝 Migration Steps

### Step 1: Replace Import

**Before:**
```dart
import 'package:image_picker/image_picker.dart';
```

**After:**
```dart
import 'package:image_picker/image_picker.dart';  // Keep for types
import '../../../core/utils/safe_image_picker.dart';  // Add this
```

### Step 2: Replace ImagePicker() with SafeImagePicker()

**Before:**
```dart
Future<void> _pickImage() async {
  try {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    
    // ... handle image
  } catch (e) {
    // ... handle error
  }
}
```

**After:**
```dart
Future<void> _pickImage() async {
  try {
    final picker = SafeImagePicker();  // ← Changed
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    
    // ... handle image
  } catch (e) {
    // ... handle error
  }
}
```

---

## 📦 Files That Need Updates

### Priority 1: High Usage (Update First)

1. **`lib/features/chats/screens/chat_screens.dart`**
   - `_pickImage()` - Line ~351
   - `_pickVideo()` - Line ~377
   - **Impact:** Chat image/video sending

2. **`lib/features/status/screens/status_screens.dart`**
   - `_pickMediaStatus()` - Line ~237
   - **Impact:** Status creation (stories)

3. **`lib/features/onboarding/screens/kyc_photo_screen.dart`**
   - `_pickImage()` - Line ~22
   - **Impact:** KYC verification (critical flow)

### Priority 2: Profile & Products

4. **`lib/features/profile/screens/edit_profile_screen.dart`**
   - `_pickImage()` - Line ~251
   - **Impact:** Profile photo update

5. **`lib/features/products/screens/product_form_screen.dart`**
   - `_pickImage()` - Line ~99 (pickMultiImage)
   - **Impact:** Product listing creation

### Priority 3: Merchant Features

6. **`lib/features/merchants/screens/merchant_application_screen.dart`**
   - Inline `pickImage()` - Line ~51
   - **Impact:** Merchant application

7. **`lib/features/merchants/screens/merchant_store_management_screen.dart`**
   - `_pickImage()` - Line ~49
   - **Impact:** Store management

---

## 🎯 Specific Update Examples

### Example 1: Chat Screen (Simple pickImage)

**File:** `lib/features/chats/screens/chat_screens.dart`

**Before:**
```dart
Future<void> _pickImage(String uid) async {
  try {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final file = File(image.path);
    // ... rest of code
  } catch (e) {
    // ... error handling
  }
}
```

**After:**
```dart
Future<void> _pickImage(String uid) async {
  try {
    final picker = SafeImagePicker();  // ← Only change needed
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;

    final file = File(image.path);
    // ... rest of code
  } catch (e) {
    // ... error handling
  }
}
```

**Don't forget import:**
```dart
import '../../../core/utils/safe_image_picker.dart';
```

---

### Example 2: Product Form (pickMultiImage)

**File:** `lib/features/products/screens/product_form_screen.dart`

**Before:**
```dart
Future<void> _pickImage() async {
  final picker = ImagePicker();
  final pickedFiles = await picker.pickMultiImage();
  setState(() {
    _selectedImages.addAll(pickedFiles);
  });
}
```

**After:**
```dart
Future<void> _pickImage() async {
  final picker = SafeImagePicker();  // ← Only change needed
  final pickedFiles = await picker.pickMultiImage();
  setState(() {
    _selectedImages.addAll(pickedFiles);
  });
}
```

---

### Example 3: Status Screen (with source selection)

**File:** `lib/features/status/screens/status_screens.dart`

**Before:**
```dart
Future<void> _pickMediaStatus(BuildContext context, WidgetRef ref) async {
  final picker = ImagePicker();
  
  final source = await showModalBottomSheet<ImageSource>(/* ... */);
  if (source == null) return;
  
  final media = await picker.pickMedia();
  if (media == null) return;
  
  // ... handle media
}
```

**After:**
```dart
Future<void> _pickMediaStatus(BuildContext context, WidgetRef ref) async {
  final picker = SafeImagePicker();  // ← Only change needed
  
  final source = await showModalBottomSheet<ImageSource>(/* ... */);
  if (source == null) return;
  
  final media = await picker.pickMedia();
  if (media == null) return;
  
  // ... handle media
}
```

---

### Example 4: KYC Screen (with specific options)

**File:** `lib/features/onboarding/screens/kyc_photo_screen.dart`

**Before:**
```dart
final ImagePicker _picker = ImagePicker();

Future<void> _pickImage(ImageSource source) async {
  try {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    
    if (pickedFile == null) return;
    // ... handle image
  } catch (e) {
    // ... error
  }
}
```

**After:**
```dart
final SafeImagePicker _picker = SafeImagePicker();  // ← Changed type

Future<void> _pickImage(ImageSource source) async {
  try {
    final pickedFile = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      maxHeight: 1024,
      imageQuality: 85,
    );
    
    if (pickedFile == null) return;
    // ... handle image
  } catch (e) {
    // ... error
  }
}
```

---

### Example 5: Inline Picker (Merchant Application)

**File:** `lib/features/merchants/screens/merchant_application_screen.dart`

**Before:**
```dart
Future<XFile?> _pickDocument() async {
  try {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    return pickedFile;
  } catch (e) {
    return null;
  }
}
```

**After:**
```dart
Future<XFile?> _pickDocument() async {
  try {
    final picker = SafeImagePicker();  // ← Only change
    final pickedFile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 90,
    );
    return pickedFile;
  } catch (e) {
    return null;
  }
}
```

---

## ✅ What SafeImagePicker Does Automatically

1. **Before opening picker:**
   ```dart
   LifecycleService.setImagePickerActive(true);
   ```

2. **Open native picker:**
   ```dart
   await _picker.pickImage(...);
   ```

3. **After picker closes (even on error):**
   ```dart
   LifecycleService.setImagePickerActive(false);
   ```

4. **Lifecycle observers check:**
   ```dart
   if (LifecycleService.isNativePickerActive) {
     // Ignore this lifecycle event - it's just the picker opening
     return;
   }
   ```

---

## 🧪 Testing After Migration

### Test 1: Basic Image Selection
1. Open chat
2. Tap attach → Select image
3. Select an image
4. ✅ **Expected:** Image attached, app doesn't restart

### Test 2: Cancel Picker
1. Open status
2. Tap camera icon
3. Press back/cancel
4. ✅ **Expected:** Returns to app, no restart

### Test 3: Screen Lock During Picker
1. Open profile
2. Tap edit photo → Select from gallery
3. **Lock device while picker is open**
4. Unlock and select image
5. ✅ **Expected:** Image uploaded, app doesn't logout

### Test 4: Low Memory Scenario
1. Open multiple heavy apps first (Chrome, YouTube, Maps)
2. Open ZealChat
3. Go to products → Add product → Add images
4. ✅ **Expected:** Multi-image picker works, app doesn't restart

---

## 🔧 Troubleshooting

### Issue: "SafeImagePicker not found"
**Fix:** Check import path is correct for your file location
```dart
// If in lib/features/chats/screens/
import '../../../core/utils/safe_image_picker.dart';

// If in lib/features/profile/screens/
import '../../../core/utils/safe_image_picker.dart';
```

### Issue: Still seeing restarts
**Check:**
1. Did you update ALL picker calls?
2. Search codebase: `ImagePicker()` should only appear in imports and types
3. Check logs for `[SafeImagePicker]` - should see "Opening" and "closed" logs

### Issue: Lifecycle events still firing
**This is normal!** The events still fire, but they're now ignored:
```
📱 [LIFECYCLE] App state changed to: AppLifecycleState.paused
📱 [LIFECYCLE] Ignoring event - native picker active (image/file/camera)
```

---

## 📊 Impact Summary

**Files to Update:** 7
**Lines to Change:** ~7 (one per file)
**Complexity:** Low (find-and-replace)
**Testing Time:** 15-20 minutes

**Benefits:**
- ✅ App no longer restarts when picking images
- ✅ No false logout when using image picker
- ✅ Better UX on low-memory devices
- ✅ Fixes screen lock + picker crash

---

## 🎯 Quick Search & Replace

**Search for:**
```dart
final picker = ImagePicker();
```

**Replace with:**
```dart
final picker = SafeImagePicker();
```

**And search for:**
```dart
final ImagePicker _picker = ImagePicker();
```

**Replace with:**
```dart
final SafeImagePicker _picker = SafeImagePicker();
```

**Then add import where missing:**
```dart
import '../../../core/utils/safe_image_picker.dart';
```

---

**Migration complete! Test thoroughly and verify logs show picker tracking. 🚀**
