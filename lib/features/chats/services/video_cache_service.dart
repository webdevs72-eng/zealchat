import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:http/http.dart' as http;
import 'package:crypto/crypto.dart';
import 'dart:convert';

/// Service to cache videos locally for offline viewing
class VideoCacheService {
  static final VideoCacheService _instance = VideoCacheService._();
  factory VideoCacheService() => _instance;
  VideoCacheService._();

  Directory? _cacheDir;

  /// Initialize cache directory
  Future<void> initialize() async {
    try {
      final appDir = await getApplicationDocumentsDirectory();
      _cacheDir = Directory('${appDir.path}/video_cache');
      
      if (!await _cacheDir!.exists()) {
        await _cacheDir!.create(recursive: true);
        print('📁 [VideoCache] Created cache directory: ${_cacheDir!.path}');
      }
      
      print('📁 [VideoCache] Initialized at: ${_cacheDir!.path}');
    } catch (e) {
      print('❌ [VideoCache] Failed to initialize: $e');
    }
  }

  /// Get cached video file path if exists, otherwise return null
  Future<String?> getCachedVideoPath(String videoUrl) async {
    try {
      if (_cacheDir == null) await initialize();
      
      final fileName = _getFileNameFromUrl(videoUrl);
      final file = File('${_cacheDir!.path}/$fileName');
      
      if (await file.exists()) {
        print('✅ [VideoCache] Cache HIT for: $fileName');
        return file.path;
      }
      
      print('❌ [VideoCache] Cache MISS for: $fileName');
      return null;
    } catch (e) {
      print('❌ [VideoCache] Error checking cache: $e');
      return null;
    }
  }

  /// Download and cache video from URL
  Future<String?> cacheVideo(String videoUrl, {Function(double)? onProgress}) async {
    try {
      print('⬇️ [VideoCache] ========== CACHING VIDEO ==========');
      print('⬇️ [VideoCache] URL: $videoUrl');
      
      if (_cacheDir == null) await initialize();
      
      final fileName = _getFileNameFromUrl(videoUrl);
      final file = File('${_cacheDir!.path}/$fileName');
      
      // Check if already cached
      if (await file.exists()) {
        print('✅ [VideoCache] Video already cached: $fileName');
        return file.path;
      }
      
      print('⬇️ [VideoCache] Downloading video...');
      
      // Download with progress tracking
      final request = http.Request('GET', Uri.parse(videoUrl));
      final response = await request.send();
      
      if (response.statusCode != 200) {
        print('❌ [VideoCache] Download failed: ${response.statusCode}');
        return null;
      }
      
      final contentLength = response.contentLength ?? 0;
      print('⬇️ [VideoCache] Content length: ${contentLength} bytes (${(contentLength / 1024 / 1024).toStringAsFixed(2)} MB)');
      
      var downloaded = 0;
      final sink = file.openWrite();
      
      await response.stream.map((chunk) {
        downloaded += chunk.length;
        
        if (contentLength > 0 && onProgress != null) {
          final progress = downloaded / contentLength;
          onProgress(progress);
        }
        
        if (downloaded % (1024 * 1024) == 0 || downloaded == contentLength) {
          print('⬇️ [VideoCache] Downloaded: ${(downloaded / 1024 / 1024).toStringAsFixed(2)} MB / ${(contentLength / 1024 / 1024).toStringAsFixed(2)} MB');
        }
        
        return chunk;
      }).pipe(sink);
      
      await sink.close();
      
      print('✅ [VideoCache] Video cached successfully: $fileName');
      print('✅ [VideoCache] File size: ${(await file.length() / 1024 / 1024).toStringAsFixed(2)} MB');
      print('✅ [VideoCache] Path: ${file.path}');
      print('⬇️ [VideoCache] ==========================================');
      
      return file.path;
    } catch (e, stackTrace) {
      print('❌ [VideoCache] ========== CACHING FAILED ==========');
      print('❌ [VideoCache] Error: $e');
      print('❌ [VideoCache] Stack trace: $stackTrace');
      return null;
    }
  }

  /// Check if video is cached
  Future<bool> isCached(String videoUrl) async {
    final path = await getCachedVideoPath(videoUrl);
    return path != null;
  }

  /// Get cache size in bytes
  Future<int> getCacheSize() async {
    try {
      if (_cacheDir == null) await initialize();
      
      var totalSize = 0;
      final files = _cacheDir!.listSync();
      
      for (var file in files) {
        if (file is File) {
          totalSize += await file.length();
        }
      }
      
      print('📊 [VideoCache] Total cache size: ${(totalSize / 1024 / 1024).toStringAsFixed(2)} MB');
      return totalSize;
    } catch (e) {
      print('❌ [VideoCache] Error getting cache size: $e');
      return 0;
    }
  }

  /// Clear entire video cache
  Future<void> clearCache() async {
    try {
      print('🗑️ [VideoCache] Clearing video cache...');
      
      if (_cacheDir == null) await initialize();
      
      if (await _cacheDir!.exists()) {
        await _cacheDir!.delete(recursive: true);
        await _cacheDir!.create(recursive: true);
        print('✅ [VideoCache] Cache cleared successfully');
      }
    } catch (e) {
      print('❌ [VideoCache] Error clearing cache: $e');
    }
  }

  /// Delete specific cached video
  Future<void> deleteCachedVideo(String videoUrl) async {
    try {
      if (_cacheDir == null) await initialize();
      
      final fileName = _getFileNameFromUrl(videoUrl);
      final file = File('${_cacheDir!.path}/$fileName');
      
      if (await file.exists()) {
        await file.delete();
        print('🗑️ [VideoCache] Deleted cached video: $fileName');
      }
    } catch (e) {
      print('❌ [VideoCache] Error deleting cached video: $e');
    }
  }

  /// Generate safe filename from URL using hash
  String _getFileNameFromUrl(String url) {
    // Create a hash of the URL to use as filename
    final hash = md5.convert(utf8.encode(url)).toString();
    
    // Try to get extension from URL
    final uri = Uri.tryParse(url);
    var extension = '.mp4'; // Default
    
    if (uri != null) {
      final path = uri.path.toLowerCase();
      if (path.endsWith('.mp4')) extension = '.mp4';
      else if (path.endsWith('.mov')) extension = '.mov';
      else if (path.endsWith('.avi')) extension = '.avi';
      else if (path.endsWith('.mkv')) extension = '.mkv';
      else if (path.endsWith('.webm')) extension = '.webm';
    }
    
    return 'video_$hash$extension';
  }

  /// Get list of all cached videos
  Future<List<String>> getCachedVideos() async {
    try {
      if (_cacheDir == null) await initialize();
      
      final files = _cacheDir!.listSync();
      return files
          .where((file) => file is File)
          .map((file) => file.path)
          .toList();
    } catch (e) {
      print('❌ [VideoCache] Error listing cached videos: $e');
      return [];
    }
  }
}
