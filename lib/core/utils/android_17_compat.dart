/// Android 17 (API 37) Compatibility Helper
/// 
/// Provides utilities to check Android version and handle Android 17+ specific requirements
/// including:
/// - Background Audio Hardening (requires Telecom API)
/// - ACCESS_LOCAL_NETWORK permission
/// - Enhanced notification permissions
/// - OTP SMS protection
library;

import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'logger.dart';

class Android17Compat {
  static final Android17Compat _instance = Android17Compat._();
  factory Android17Compat() => _instance;
  Android17Compat._();
  
  int? _cachedSdkInt;
  
  /// Get Android SDK version
  Future<int> getAndroidSdkVersion() async {
    if (_cachedSdkInt != null) return _cachedSdkInt!;
    
    if (!Platform.isAndroid) return 0;
    
    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      _cachedSdkInt = androidInfo.version.sdkInt;
      return _cachedSdkInt!;
    } catch (e) {
      appLogger.e('Error getting Android SDK version: $e');
      return 0;
    }
  }
  
  /// Check if running on Android 13+ (API 33+) - POST_NOTIFICATIONS required
  Future<bool> isAndroid13Plus() async {
    return await getAndroidSdkVersion() >= 33;
  }
  
  /// Check if running on Android 14+ (API 34+) - FGS types required
  Future<bool> isAndroid14Plus() async {
    return await getAndroidSdkVersion() >= 34;
  }
  
  /// Check if running on Android 17+ (API 37+) - Background audio hardening
  Future<bool> isAndroid17Plus() async {
    return await getAndroidSdkVersion() >= 37;
  }
  
  /// Check if notification permission is granted (Android 13+)
  Future<bool> hasNotificationPermission() async {
    if (!await isAndroid13Plus()) {
      return true; // Not required before Android 13
    }
    
    return await Permission.notification.isGranted;
  }
  
  /// Request notification permission (Android 13+)
  Future<bool> requestNotificationPermission() async {
    if (!await isAndroid13Plus()) {
      return true; // Not required before Android 13
    }
    
    final status = await Permission.notification.request();
    
    if (status.isGranted) {
      appLogger.i('✅ POST_NOTIFICATIONS permission granted');
      return true;
    } else if (status.isDenied) {
      appLogger.w('⚠️ POST_NOTIFICATIONS permission denied');
      return false;
    } else if (status.isPermanentlyDenied) {
      appLogger.w('⚠️ POST_NOTIFICATIONS permission permanently denied');
      return false;
    }
    
    return false;
  }
  
  /// Check if local network permission is granted (Android 17+)
  Future<bool> hasLocalNetworkPermission() async {
    if (!await isAndroid17Plus()) {
      return true; // Not required before Android 17
    }
    
    // ACCESS_LOCAL_NETWORK is part of NEARBY_DEVICES group
    return await Permission.nearbyWifiDevices.isGranted;
  }
  
  /// Request local network permission (Android 17+)
  Future<bool> requestLocalNetworkPermission() async {
    if (!await isAndroid17Plus()) {
      return true; // Not required before Android 17
    }
    
    appLogger.i('🌐 Requesting ACCESS_LOCAL_NETWORK permission (Android 17+)');
    
    final status = await Permission.nearbyWifiDevices.request();
    
    if (status.isGranted) {
      appLogger.i('✅ Local network permission granted');
      return true;
    } else {
      appLogger.w('⚠️ Local network permission denied - WebRTC may fail');
      return false;
    }
  }
  
  /// Check if app needs to use Telecom API (Android 17+ with background calls)
  Future<bool> requiresTelecomAPI() async {
    return await isAndroid17Plus();
  }
  
  /// Get Android version display string
  Future<String> getAndroidVersionString() async {
    if (!Platform.isAndroid) return 'Not Android';
    
    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;
      final release = androidInfo.version.release;
      
      return 'Android $release (API $sdkInt)';
    } catch (e) {
      return 'Unknown';
    }
  }
  
  /// Log current Android compatibility status
  Future<void> logCompatibilityStatus() async {
    if (!Platform.isAndroid) {
      appLogger.i('📱 Platform: iOS/Other');
      return;
    }
    
    final versionString = await getAndroidVersionString();
    final hasNotif = await hasNotificationPermission();
    final hasLocalNet = await hasLocalNetworkPermission();
    final needsTelecom = await requiresTelecomAPI();
    
    appLogger.i('📱 Android Compatibility Status:');
    appLogger.i('   Version: $versionString');
    appLogger.i('   POST_NOTIFICATIONS: ${hasNotif ? "✅" : "❌"}');
    appLogger.i('   ACCESS_LOCAL_NETWORK: ${hasLocalNet ? "✅" : "❌"}');
    appLogger.i('   Requires Telecom API: ${needsTelecom ? "⚠️ YES" : "✅ NO"}');
  }
}
