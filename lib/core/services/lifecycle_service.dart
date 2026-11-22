/// Lifecycle State Tracking Service
/// 
/// Tracks app state to prevent false lifecycle events when using native pickers
/// (image_picker, file_picker, camera, etc.)
/// 
/// Problem: When image_picker opens, Android fires ON_PAUSE/ON_STOP events
/// causing lifecycle observers to think app is backgrounded, triggering
/// unnecessary token refreshes, presence updates, and on low-memory devices,
/// activity recreation (app restart).
/// 
/// Solution: Track when native pickers are active and ignore lifecycle events
/// during that time.
class LifecycleService {
  static bool _isImagePickerActive = false;
  static bool _isFilePickerActive = false;
  static bool _isCameraActive = false;
  
  /// Set when image picker (gallery/camera) is opening
  static void setImagePickerActive(bool active) {
    _isImagePickerActive = active;
  }
  
  /// Set when file picker is opening
  static void setFilePickerActive(bool active) {
    _isFilePickerActive = active;
  }
  
  /// Set when camera is opening
  static void setCameraActive(bool active) {
    _isCameraActive = active;
  }
  
  /// Check if ANY native picker is currently active
  static bool get isNativePickerActive =>
      _isImagePickerActive || _isFilePickerActive || _isCameraActive;
  
  /// Check if specifically image picker is active
  static bool get isImagePickerActive => _isImagePickerActive;
  
  /// Check if specifically file picker is active
  static bool get isFilePickerActive => _isFilePickerActive;
  
  /// Check if specifically camera is active
  static bool get isCameraActive => _isCameraActive;
  
  /// Reset all picker states (call on app resume if needed)
  static void resetAllPickerStates() {
    _isImagePickerActive = false;
    _isFilePickerActive = false;
    _isCameraActive = false;
  }
}
