import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:open_file/open_file.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:mime/mime.dart';
import '../../../core/utils/logger.dart';

/// Service for handling file downloads and opening with external apps
class FileHandlerService {
  static final FileHandlerService instance = FileHandlerService._();
  FileHandlerService._();

  /// Download and open file with external app
  Future<String> downloadAndOpenFile({
    required String url,
    required String fileName,
    Function(double progress)? onProgress,
  }) async {
    try {
      appLogger.i('📥 Downloading file: $fileName from $url');
      
      // Get cache directory for temporary storage
      final Directory cacheDir = await getTemporaryDirectory();
      final String filePath = '${cacheDir.path}/$fileName';
      
      // Check if file already exists in cache
      final File file = File(filePath);
      if (await file.exists()) {
        appLogger.i('✅ File already cached: $filePath');
        await _openFile(filePath, fileName);
        return filePath;
      }
      
      // Download file with progress tracking
      final request = http.Request('GET', Uri.parse(url));
      final response = await request.send();
      
      if (response.statusCode != 200) {
        throw Exception('Failed to download file: ${response.statusCode}');
      }
      
      final int totalBytes = response.contentLength ?? 0;
      int receivedBytes = 0;
      final List<int> bytes = [];
      
      await for (final chunk in response.stream) {
        bytes.addAll(chunk);
        receivedBytes += chunk.length;
        
        if (totalBytes > 0 && onProgress != null) {
          final progress = receivedBytes / totalBytes;
          onProgress(progress);
        }
      }
      
      // Save file
      await file.writeAsBytes(bytes);
      appLogger.i('✅ File downloaded: $filePath (${bytes.length} bytes)');
      
      // Open file with external app
      await _openFile(filePath, fileName);
      
      return filePath;
    } catch (e, stack) {
      appLogger.e('❌ Failed to download/open file: $e\n$stack');
      rethrow;
    }
  }

  /// Open file with default external app
  Future<void> _openFile(String filePath, String fileName) async {
    try {
      appLogger.i('📂 Opening file: $filePath');
      
      final result = await OpenFile.open(filePath);
      
      if (result.type == ResultType.done) {
        appLogger.i('✅ File opened successfully');
      } else if (result.type == ResultType.noAppToOpen) {
        appLogger.w('⚠️ No app to open file type: ${result.message}');
        throw Exception('No app available to open this file type');
      } else if (result.type == ResultType.fileNotFound) {
        appLogger.e('❌ File not found: ${result.message}');
        throw Exception('File not found');
      } else if (result.type == ResultType.permissionDenied) {
        appLogger.e('❌ Permission denied: ${result.message}');
        throw Exception('Permission denied to open file');
      } else {
        appLogger.e('❌ Error opening file: ${result.message}');
        throw Exception(result.message);
      }
    } catch (e, stack) {
      appLogger.e('❌ Failed to open file: $e\n$stack');
      rethrow;
    }
  }

  /// Share file using native share sheet
  Future<void> shareFile(String filePath, String fileName) async {
    try {
      appLogger.i('📤 Sharing file: $filePath');
      
      final XFile xFile = XFile(filePath);
      await Share.shareXFiles(
        [xFile],
        subject: fileName,
        text: 'Shared from ZealChat',
      );
      
      appLogger.i('✅ File shared successfully');
    } catch (e, stack) {
      appLogger.e('❌ Failed to share file: $e\n$stack');
      rethrow;
    }
  }

  /// Get file icon based on extension
  IconData getFileIcon(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    
    switch (extension) {
      // Documents
      case 'pdf':
        return Icons.picture_as_pdf;
      case 'doc':
      case 'docx':
        return Icons.description;
      case 'txt':
        return Icons.text_snippet;
      case 'rtf':
        return Icons.article;
      
      // Spreadsheets
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Icons.table_chart;
      
      // Presentations
      case 'ppt':
      case 'pptx':
        return Icons.slideshow;
      
      // Archives
      case 'zip':
      case 'rar':
      case '7z':
      case 'tar':
      case 'gz':
        return Icons.folder_zip;
      
      // Images
      case 'jpg':
      case 'jpeg':
      case 'png':
      case 'gif':
      case 'bmp':
      case 'webp':
        return Icons.image;
      
      // Videos
      case 'mp4':
      case 'avi':
      case 'mkv':
      case 'mov':
      case 'wmv':
        return Icons.video_file;
      
      // Audio
      case 'mp3':
      case 'wav':
      case 'flac':
      case 'm4a':
      case 'aac':
        return Icons.audio_file;
      
      // Code
      case 'dart':
      case 'java':
      case 'py':
      case 'js':
      case 'ts':
      case 'cpp':
      case 'c':
      case 'html':
      case 'css':
      case 'json':
      case 'xml':
        return Icons.code;
      
      // APK
      case 'apk':
        return Icons.android;
      
      default:
        return Icons.insert_drive_file;
    }
  }

  /// Get file color based on extension
  Color getFileColor(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    
    switch (extension) {
      case 'pdf':
        return Colors.red;
      case 'doc':
      case 'docx':
        return Colors.blue;
      case 'xls':
      case 'xlsx':
      case 'csv':
        return Colors.green;
      case 'ppt':
      case 'pptx':
        return Colors.orange;
      case 'zip':
      case 'rar':
      case '7z':
        return Colors.amber;
      case 'mp3':
      case 'wav':
      case 'flac':
        return Colors.purple;
      case 'mp4':
      case 'avi':
      case 'mkv':
        return Colors.pink;
      case 'apk':
        return Colors.green;
      default:
        return Colors.grey;
    }
  }

  /// Get human-readable file size
  String getFileSize(int bytes) {
    if (bytes < 1024) {
      return '$bytes B';
    } else if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    } else if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    } else {
      return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
    }
  }

  /// Check if file type can be previewed in-app
  bool canPreviewInApp(String fileName) {
    final extension = fileName.split('.').last.toLowerCase();
    final mimeType = lookupMimeType(fileName);
    
    // Images can be previewed
    if (mimeType?.startsWith('image/') == true) {
      return true;
    }
    
    // Videos can be previewed
    if (mimeType?.startsWith('video/') == true) {
      return true;
    }
    
    // Text files can be previewed
    if (mimeType?.startsWith('text/') == true) {
      return true;
    }
    
    return false;
  }

  /// Clear cached files older than specified days
  Future<void> clearOldCache({int olderThanDays = 7}) async {
    try {
      final Directory cacheDir = await getTemporaryDirectory();
      final List<FileSystemEntity> files = cacheDir.listSync();
      final DateTime cutoffDate = DateTime.now().subtract(Duration(days: olderThanDays));
      
      int deletedCount = 0;
      for (final file in files) {
        if (file is File) {
          final stat = await file.stat();
          if (stat.modified.isBefore(cutoffDate)) {
            await file.delete();
            deletedCount++;
          }
        }
      }
      
      appLogger.i('🧹 Cleared $deletedCount old cached files');
    } catch (e, stack) {
      appLogger.e('❌ Failed to clear cache: $e\n$stack');
    }
  }
}
