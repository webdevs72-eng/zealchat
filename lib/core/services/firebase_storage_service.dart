import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import '../utils/logger.dart';

/// Firebase Storage Service for managing file uploads and downloads
///
/// Replaces R2StorageService with native Firebase Storage integration.
/// Much simpler API - no AWS Signature V4 required!
class FirebaseStorageService {
  static final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Initialize Firebase Storage Service
  static Future<void> initialize() async {
    try {
      appLogger.i('Firebase Storage initialized successfully');
    } catch (e) {
      appLogger.e('Failed to initialize Firebase Storage', error: e);
      rethrow;
    }
  }

  /// Upload file from bytes with automatic retry
  static Future<String> uploadBytes({
    required Uint8List bytes,
    required String remoteFilePath,
    String? contentType,
    int maxRetries = 2,
  }) async {
    Exception? lastError;

    for (int attempt = 1; attempt <= maxRetries; attempt++) {
      try {
        appLogger.i(
          '📤 [STORAGE] Uploading bytes: $remoteFilePath (${bytes.length} bytes) - Attempt $attempt/$maxRetries',
        );
        appLogger.d('📤 [STORAGE] Bucket: ${_storage.bucket}');
        appLogger.d(
          '📤 [STORAGE] Content-Type: ${contentType ?? _getContentType(remoteFilePath)}',
        );

        // Get reference to file location
        final ref = _storage.ref().child(remoteFilePath);
        appLogger.d('📤 [STORAGE] Ref created: ${ref.fullPath}');

        // Set metadata
        final metadata = SettableMetadata(
          contentType: contentType ?? _getContentType(remoteFilePath),
          cacheControl: 'max-age=31536000', // Cache for 1 year
          customMetadata: {'uploadedAt': DateTime.now().toIso8601String()},
        );

        // Upload the file
        final uploadTask = ref.putData(bytes, metadata);
        appLogger.d('📤 [STORAGE] Upload task started');

        // Monitor upload progress
        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          final progress =
              (snapshot.bytesTransferred / snapshot.totalBytes) * 100;
          appLogger.d(
            '📤 [STORAGE] Upload progress: ${progress.toStringAsFixed(1)}% (${snapshot.bytesTransferred}/${snapshot.totalBytes} bytes)',
          );
          appLogger.d('📤 [STORAGE] Task state: ${snapshot.state}');
        });

        // Wait for completion
        appLogger.d('📤 [STORAGE] Waiting for upload completion...');
        final taskSnapshot = await uploadTask;
        appLogger.i(
          '📤 [STORAGE] Upload completed: ${taskSnapshot.ref.fullPath}, bytes: ${taskSnapshot.totalBytes}',
        );

        // Get download URL
        appLogger.d('📤 [STORAGE] Getting download URL...');
        final downloadUrl = await ref.getDownloadURL();

        appLogger.i('✅ [STORAGE] Bytes uploaded successfully: $downloadUrl');
        return downloadUrl;
      } catch (e, stackTrace) {
        lastError = e is Exception ? e : Exception(e.toString());
        appLogger.e(
          '❌ [STORAGE] Upload attempt $attempt failed: $remoteFilePath',
          error: e,
          stackTrace: stackTrace,
        );
        appLogger.e('❌ [STORAGE] Error type: ${e.runtimeType}');
        appLogger.e('❌ [STORAGE] Error message: ${e.toString()}');

        if (e is FirebaseException) {
          appLogger.e('❌ [STORAGE] FirebaseException code: ${e.code}');
          appLogger.e('❌ [STORAGE] FirebaseException message: ${e.message}');
        }

        if (attempt < maxRetries) {
          // Wait before retrying (exponential backoff)
          final delayMs = 500 * attempt;
          appLogger.i('🔄 [STORAGE] Retrying in ${delayMs}ms...');
          await Future.delayed(Duration(milliseconds: delayMs));
        }
      }
    }

    // All retries failed
    appLogger.e('💥 [STORAGE] All upload attempts failed for: $remoteFilePath');
    throw lastError ?? Exception('Upload failed after $maxRetries attempts');
  }

  /// Upload a file from disk
  static Future<String> uploadFile({
    required String filePath,
    required String remoteFilePath,
    String? contentType,
    int maxRetries = 2,
    Function(double progress)? onProgress, // Add progress callback
  }) async {
    try {
      final file = File(filePath);
      if (!file.existsSync()) {
        throw FileSystemException('File not found', filePath);
      }

      final fileSize = await file.length();
      appLogger.i(
        '📤 [STORAGE] Uploading file: $filePath → $remoteFilePath (${fileSize} bytes)',
      );
      appLogger.d('📤 [STORAGE] Bucket: ${_storage.bucket}');
      appLogger.d(
        '📤 [STORAGE] Content-Type: ${contentType ?? _getContentType(filePath)}',
      );

      // If progress callback provided, use putFile with task monitoring
      if (onProgress != null) {
        final ref = _storage.ref().child(remoteFilePath);
        appLogger.d('📤 [STORAGE] Ref created: ${ref.fullPath}');

        final metadata = SettableMetadata(
          contentType: contentType ?? _getContentType(filePath),
        );

        final uploadTask = ref.putFile(file, metadata);
        appLogger.d('📤 [STORAGE] Upload task started (with progress)');

        // Listen to progress
        uploadTask.snapshotEvents.listen((taskSnapshot) {
          final progress =
              taskSnapshot.bytesTransferred / taskSnapshot.totalBytes;
          onProgress(progress);
          appLogger.d(
            '📤 [STORAGE] Upload progress: ${(progress * 100).toStringAsFixed(1)}%',
          );
        });

        final snapshot = await uploadTask;
        appLogger.i(
          '📤 [STORAGE] Upload completed: ${snapshot.ref.fullPath}, bytes: ${snapshot.totalBytes}',
        );

        final url = await snapshot.ref.getDownloadURL();

        appLogger.i(
          '✅ [STORAGE] File uploaded successfully with progress tracking: $url',
        );
        return url;
      } else {
        // Use original method without progress tracking
        final bytes = await file.readAsBytes();
        appLogger.d('📤 [STORAGE] Read file bytes: ${bytes.length} bytes');

        return await uploadBytes(
          bytes: bytes,
          remoteFilePath: remoteFilePath,
          contentType: contentType ?? _getContentType(filePath),
          maxRetries: maxRetries,
        );
      }
    } catch (e, stackTrace) {
      appLogger.e(
        '❌ [STORAGE] Failed to upload file: $remoteFilePath',
        error: e,
        stackTrace: stackTrace,
      );
      appLogger.e('❌ [STORAGE] Error type: ${e.runtimeType}');
      if (e is FirebaseException) {
        appLogger.e(
          '❌ [STORAGE] FirebaseException code: ${e.code}, message: ${e.message}',
        );
      }
      rethrow;
    }
  }

  /// Download a file from Firebase Storage
  static Future<File> downloadFile({
    required String remoteFilePath,
    required String savePath,
  }) async {
    try {
      appLogger.i('Downloading file: $remoteFilePath');

      final file = File(savePath);
      await file.parent.create(recursive: true);

      final ref = _storage.ref().child(remoteFilePath);
      await ref.writeToFile(file);

      appLogger.i('File downloaded successfully: $savePath');
      return file;
    } catch (e) {
      appLogger.e('Failed to download file: $remoteFilePath', error: e);
      rethrow;
    }
  }

  /// Delete a file from Firebase Storage
  static Future<void> deleteFile({required String remoteFilePath}) async {
    try {
      appLogger.i('Deleting file: $remoteFilePath');

      final ref = _storage.ref().child(remoteFilePath);
      await ref.delete();

      appLogger.i('File deleted successfully: $remoteFilePath');
    } catch (e) {
      appLogger.e('Failed to delete file: $remoteFilePath', error: e);
      rethrow;
    }
  }

  /// Delete multiple files from Firebase Storage
  static Future<void> deleteFiles({
    required List<String> remoteFilePaths,
  }) async {
    try {
      appLogger.i('Deleting ${remoteFilePaths.length} files');

      await Future.wait(
        remoteFilePaths.map((path) => deleteFile(remoteFilePath: path)),
        eagerError: false,
      );

      appLogger.i('Successfully deleted ${remoteFilePaths.length} files');
    } catch (e) {
      appLogger.e('Failed to delete some files', error: e);
      rethrow;
    }
  }

  /// Get the download URL for a file
  static Future<String> getFileUrl(String remoteFilePath) async {
    try {
      final ref = _storage.ref().child(remoteFilePath);
      return await ref.getDownloadURL();
    } catch (e) {
      appLogger.e('Failed to get file URL: $remoteFilePath', error: e);
      rethrow;
    }
  }

  /// Generate a unique file path for storage
  static String generateFilePath({
    required String directory,
    required String userId,
    required String extension,
  }) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    return '$directory/$userId/${timestamp}_${userId.substring(0, 8)}.${extension.toLowerCase()}';
  }

  /// Generate a simple file path (for single file per user like avatar)
  static String generateSimpleFilePath({
    required String directory,
    required String userId,
    required String extension,
  }) {
    return '$directory/$userId.${extension.toLowerCase()}';
  }

  /// Get content type based on file extension
  static String _getContentType(String filePath) {
    final ext = filePath.split('.').last.toLowerCase();
    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'svg': 'image/svg+xml',
      'bmp': 'image/bmp',
      'pdf': 'application/pdf',
      'txt': 'text/plain',
      'json': 'application/json',
      'mp4': 'video/mp4',
      'mov': 'video/quicktime',
      'avi': 'video/x-msvideo',
      'webm': 'video/webm',
      'mp3': 'audio/mpeg',
      'm4a': 'audio/mp4',
      'wav': 'audio/wav',
      'ogg': 'audio/ogg',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xls': 'application/vnd.ms-excel',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'zip': 'application/zip',
      'rar': 'application/x-rar-compressed',
    };
    return mimeTypes[ext] ?? 'application/octet-stream';
  }

  /// Check if file exists in Firebase Storage
  static Future<bool> fileExists(String remoteFilePath) async {
    try {
      final ref = _storage.ref().child(remoteFilePath);
      await ref.getMetadata();
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Get file metadata
  static Future<FullMetadata> getFileMetadata(String remoteFilePath) async {
    try {
      final ref = _storage.ref().child(remoteFilePath);
      return await ref.getMetadata();
    } catch (e) {
      appLogger.e('Failed to get file metadata: $remoteFilePath', error: e);
      rethrow;
    }
  }
}
