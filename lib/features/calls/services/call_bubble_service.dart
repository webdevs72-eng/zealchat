import 'package:system_alert_window/system_alert_window.dart';
import 'package:flutter/material.dart';

/// Service to show WhatsApp-style floating bubble when call is minimized
class CallBubbleService {
  static bool _isShowing = false;
  
  /// Check if overlay permission is granted
  static Future<bool> checkPermission() async {
    final result = await SystemAlertWindow.checkPermissions;
    return result == true;
  }
  
  /// Request overlay permission
  static Future<bool> requestPermission() async {
    final hasPermission = await checkPermission();
    if (hasPermission) return true;
    
    await SystemAlertWindow.requestPermissions;
    return await checkPermission();
  }
  
  /// Show floating bubble for active call
  static Future<void> showBubble({
    required String recipientName,
    required bool isVideoCall,
  }) async {
    print('🔵 ========== SHOW BUBBLE ==========');
    print('🔵 [CallBubbleService.showBubble] Parameters:');
    print('   recipientName: $recipientName');
    print('   isVideoCall: $isVideoCall');
    print('   _isShowing: $_isShowing');
    
    if (_isShowing) {
      print('⚠️ [Bubble] Already showing, skipping');
      return;
    }
    
    final hasPermission = await checkPermission();
    if (!hasPermission) {
      print('❌ [Bubble] No overlay permission');
      final granted = await requestPermission();
      if (!granted) {
        print('❌ [Bubble] Permission denied');
        return;
      }
    }
    
    print('📍 [Bubble] Showing floating bubble for: $recipientName');
    
    await SystemAlertWindow.showSystemWindow(
      height: 100,
      width: 100,
      gravity: SystemWindowGravity.TOP,
      notificationTitle: "Call ongoing",
      notificationBody: "Tap to return to $recipientName",
    );
    
    _isShowing = true;
    print('✅ [Bubble] Floating bubble displayed');
  }
  
  /// Hide floating bubble
  static Future<void> hideBubble() async {
    if (!_isShowing) return;
    
    print('🚫 [Bubble] Hiding floating bubble');
    await SystemAlertWindow.closeSystemWindow();
    _isShowing = false;
    print('✅ [Bubble] Bubble hidden');
  }
  
  /// Check if bubble is currently showing
  static bool get isShowing => _isShowing;
}
