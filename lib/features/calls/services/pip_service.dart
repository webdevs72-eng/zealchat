import 'dart:io';
import 'package:flutter/services.dart';

/// Service to handle Picture-in-Picture mode (Android only)
/// This is the proper way video call apps like WhatsApp handle minimize
class PipService {
  static const _channel = MethodChannel('com.zealchat/pip');
  static Function(bool)? _onPipModeChanged;

  /// Initialize PiP service and set up listeners
  static Future<void> initialize({Function(bool)? onPipModeChanged}) async {
    _onPipModeChanged = onPipModeChanged;
    
    // Listen for PiP mode changes from native
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onPipModeChanged') {
        final isInPipMode = call.arguments['isInPipMode'] as bool;
        print('📺 [PiP Flutter] Mode changed: $isInPipMode');
        _onPipModeChanged?.call(isInPipMode);
      }
    });
    
    print('✅ [PiP Flutter] Service initialized');
  }

  /// Tell native that we're in the call screen (enables auto-PiP)
  static Future<void> setInCallScreen(bool inCall) async {
    if (!Platform.isAndroid) return;
    
    try {
      await _channel.invokeMethod('setInCallScreen', inCall);
      print('📺 [PiP Flutter] setInCallScreen: $inCall');
    } catch (e) {
      print('❌ [PiP Flutter] Error setting call screen state: $e');
    }
  }

  /// Enter Picture-in-Picture mode
  static Future<bool> enterPipMode() async {
    if (!Platform.isAndroid) {
      print('ℹ️ [PiP Flutter] PiP only supported on Android');
      return false;
    }

    try {
      print('📺 [PiP Flutter] Requesting PiP mode');
      final result = await _channel.invokeMethod('enterPipMode');
      print('✅ [PiP Flutter] Enter PiP result: $result');
      return result == true;
    } catch (e) {
      print('❌ [PiP Flutter] Error entering PiP: $e');
      return false;
    }
  }
  
  /// Clean up
  static void dispose() {
    _channel.setMethodCallHandler(null);
    _onPipModeChanged = null;
  }
}
