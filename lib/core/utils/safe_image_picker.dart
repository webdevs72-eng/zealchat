import 'package:image_picker/image_picker.dart';
import '../services/lifecycle_service.dart';
import 'logger.dart';

/// Safe wrapper around ImagePicker that properly manages lifecycle events
/// 
/// When ImagePicker opens, Android fires ON_PAUSE/ON_STOP events that can
/// cause the app to restart on low-memory devices. This wrapper tracks
/// picker state so lifecycle observers can ignore these false events.
class SafeImagePicker {
  final ImagePicker _picker = ImagePicker();

  /// Pick a single image from gallery or camera
  /// 
  /// Automatically tracks lifecycle state to prevent app restart
  Future<XFile?> pickImage({
    required ImageSource source,
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
  }) async {
    appLogger.d('🖼️ [SafeImagePicker] Opening image picker (source: $source)');
    LifecycleService.setImagePickerActive(true);
    
    try {
      final result = await _picker.pickImage(
        source: source,
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
        preferredCameraDevice: preferredCameraDevice,
      );
      
      appLogger.d('🖼️ [SafeImagePicker] Image picker closed (selected: ${result != null})');
      return result;
    } catch (e) {
      appLogger.e('🖼️ [SafeImagePicker] Error: $e');
      rethrow;
    } finally {
      // CRITICAL: Always reset state, even on error
      LifecycleService.setImagePickerActive(false);
    }
  }

  /// Pick multiple images from gallery
  /// 
  /// Automatically tracks lifecycle state to prevent app restart
  Future<List<XFile>> pickMultiImage({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    appLogger.d('🖼️ [SafeImagePicker] Opening multi-image picker');
    LifecycleService.setImagePickerActive(true);
    
    try {
      final result = await _picker.pickMultiImage(
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );
      
      appLogger.d('🖼️ [SafeImagePicker] Multi-image picker closed (count: ${result.length})');
      return result;
    } catch (e) {
      appLogger.e('🖼️ [SafeImagePicker] Error: $e');
      rethrow;
    } finally {
      // CRITICAL: Always reset state, even on error
      LifecycleService.setImagePickerActive(false);
    }
  }

  /// Pick a video from gallery or camera
  /// 
  /// Automatically tracks lifecycle state to prevent app restart
  Future<XFile?> pickVideo({
    required ImageSource source,
    CameraDevice preferredCameraDevice = CameraDevice.rear,
    Duration? maxDuration,
  }) async {
    appLogger.d('🎥 [SafeImagePicker] Opening video picker (source: $source)');
    LifecycleService.setImagePickerActive(true);
    
    try {
      final result = await _picker.pickVideo(
        source: source,
        preferredCameraDevice: preferredCameraDevice,
        maxDuration: maxDuration,
      );
      
      appLogger.d('🎥 [SafeImagePicker] Video picker closed (selected: ${result != null})');
      return result;
    } catch (e) {
      appLogger.e('🎥 [SafeImagePicker] Error: $e');
      rethrow;
    } finally {
      // CRITICAL: Always reset state, even on error
      LifecycleService.setImagePickerActive(false);
    }
  }

  /// Pick media (image or video) from gallery
  /// 
  /// Automatically tracks lifecycle state to prevent app restart
  Future<XFile?> pickMedia({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    appLogger.d('📸 [SafeImagePicker] Opening media picker');
    LifecycleService.setImagePickerActive(true);
    
    try {
      final result = await _picker.pickMedia(
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );
      
      appLogger.d('📸 [SafeImagePicker] Media picker closed (selected: ${result != null})');
      return result;
    } catch (e) {
      appLogger.e('📸 [SafeImagePicker] Error: $e');
      rethrow;
    } finally {
      // CRITICAL: Always reset state, even on error
      LifecycleService.setImagePickerActive(false);
    }
  }

  /// Pick multiple media (images or videos) from gallery
  /// 
  /// Automatically tracks lifecycle state to prevent app restart
  Future<List<XFile>> pickMultipleMedia({
    double? maxWidth,
    double? maxHeight,
    int? imageQuality,
  }) async {
    appLogger.d('📸 [SafeImagePicker] Opening multi-media picker');
    LifecycleService.setImagePickerActive(true);
    
    try {
      final result = await _picker.pickMultipleMedia(
        maxWidth: maxWidth,
        maxHeight: maxHeight,
        imageQuality: imageQuality,
      );
      
      appLogger.d('📸 [SafeImagePicker] Multi-media picker closed (count: ${result.length})');
      return result;
    } catch (e) {
      appLogger.e('📸 [SafeImagePicker] Error: $e');
      rethrow;
    } finally {
      // CRITICAL: Always reset state, even on error
      LifecycleService.setImagePickerActive(false);
    }
  }
}
