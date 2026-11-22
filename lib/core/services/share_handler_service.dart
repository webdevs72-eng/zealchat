import 'package:flutter/services.dart';
import '../utils/logger.dart';

/// Service to handle shared content from other apps
class ShareHandlerService {
  static const MethodChannel _channel = MethodChannel('share_handler');
  
  static bool _isInitialized = false;
  static List<String>? _pendingUris;
  static String? _pendingType;

  /// Initialize the share handler
  static Future<void> initialize() async {
    if (_isInitialized) return;
    
    print('🔗 [ShareHandler] Initializing ShareHandlerService...');
    appLogger.i('🔗 [ShareHandler] Initializing ShareHandlerService...');
    
    _channel.setMethodCallHandler((call) async {
      print('🔗 [ShareHandler] ✅ Received method call: ${call.method}');
      appLogger.i('🔗 [ShareHandler] Received method call: ${call.method}');
      
      if (call.method == 'handleSharedContent') {
        final uris = List<String>.from(call.arguments['uris'] as List);
        final contentType = call.arguments['contentType'] as String;
        
        print('🔗 [ShareHandler] 📦 Shared content received:');
        print('🔗 [ShareHandler]   Type: $contentType');
        print('🔗 [ShareHandler]   URIs: $uris');
        appLogger.i('🔗 [ShareHandler] Shared content received:');
        appLogger.i('🔗 [ShareHandler]   Type: $contentType');
        appLogger.i('🔗 [ShareHandler]   URIs: $uris');
        
        // Store pending share data
        _pendingUris = uris;
        _pendingType = contentType;
        
        // The navigation will be handled when the app is ready
        print('🔗 [ShareHandler] ✅ Share data stored, waiting for navigation');
        appLogger.i('🔗 [ShareHandler] Share data stored, waiting for navigation');
      }
    });
    
    _isInitialized = true;
    print('🔗 [ShareHandler] ✅ ShareHandlerService initialized and ready');
    appLogger.i('🔗 [ShareHandler] ShareHandlerService initialized and ready');
    
    // Check if there's already pending share data from cold start
    try {
      print('🔗 [ShareHandler] Checking for initial share intent...');
      final result = await _channel.invokeMethod('getInitialShare');
      if (result != null && result is Map) {
        final uris = List<String>.from(result['uris'] as List);
        final contentType = result['contentType'] as String;
        
        print('🔗 [ShareHandler] 🎯 Found initial share intent!');
        print('🔗 [ShareHandler]   Type: $contentType');
        print('🔗 [ShareHandler]   URIs: $uris');
        
        _pendingUris = uris;
        _pendingType = contentType;
      } else {
        print('🔗 [ShareHandler] ℹ️ No initial share intent found');
      }
    } catch (e) {
      print('🔗 [ShareHandler] ⚠️ Error checking initial share: $e');
      appLogger.w('Error checking initial share: $e');
    }
  }

  /// Get pending share data without clearing it
  static Map<String, dynamic>? getPendingShare() {
    if (_pendingUris != null && _pendingType != null) {
      return {
        'uris': _pendingUris!,
        'contentType': _pendingType!,
      };
    }
    return null;
  }

  /// Clear pending share data
  static void clearPendingShare() {
    _pendingUris = null;
    _pendingType = null;
  }
}
