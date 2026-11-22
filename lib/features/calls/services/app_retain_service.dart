import 'package:flutter/services.dart';
import 'dart:io';

/// Service to move app to background without destroying Flutter Activity
/// Based on: https://medium.com/stuart-engineering/keep-flutter-running-background-on-android-6ffc85be0234
class AppRetainService {
  static const _channel = MethodChannel('com.zealchat/app_retain');

  /// Move app to background (Android only)
  /// On iOS, this does nothing as iOS doesn't allow programmatic backgrounding
  static Future<void> moveToBackground() async {
    if (Platform.isAndroid) {
      try {
        await _channel.invokeMethod('sendToBackground');
        print('✅ [AppRetain] Successfully moved app to background');
      } catch (e) {
        print('❌ [AppRetain] Error moving to background: $e');
      }
    } else {
      print('ℹ️ [AppRetain] iOS does not support programmatic backgrounding');
    }
  }
}
