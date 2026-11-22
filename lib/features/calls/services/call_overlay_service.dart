import 'package:flutter/material.dart';

/// Service to manage call screen as an overlay
/// This keeps the call screen widget alive even when "minimized"
/// Pattern used by WhatsApp, Zoom, etc.
class CallOverlayService {
  static final CallOverlayService _instance = CallOverlayService._internal();
  factory CallOverlayService() => _instance;
  CallOverlayService._internal();

  OverlayEntry? _callOverlayEntry;
  bool _isCallVisible = false;

  /// Show call screen as full-screen overlay
  void showCallScreen(BuildContext context, Widget callScreen) {
    if (_callOverlayEntry != null) {
      print('⚠️ [CallOverlay] Call overlay already exists, removing old one');
      hideCallScreen();
    }

    print('📺 [CallOverlay] Showing call screen as overlay');
    
    _callOverlayEntry = OverlayEntry(
      builder: (context) => Material(
        type: MaterialType.transparency,
        child: callScreen,
      ),
    );

    Overlay.of(context).insert(_callOverlayEntry!);
    _isCallVisible = true;
    
    print('✅ [CallOverlay] Call screen overlay inserted');
  }

  /// Hide call screen overlay (minimize)
  void hideCallScreen() {
    if (_callOverlayEntry != null) {
      print('🙈 [CallOverlay] Hiding call screen overlay');
      _callOverlayEntry!.remove();
      _callOverlayEntry = null;
      _isCallVisible = false;
      print('✅ [CallOverlay] Call screen overlay removed');
    } else {
      print('⚠️ [CallOverlay] No call overlay to hide');
    }
  }

  /// Show call screen overlay again (restore from minimized)
  void restoreCallScreen() {
    if (_callOverlayEntry != null && !_isCallVisible) {
      print('📺 [CallOverlay] Restoring call screen overlay');
      // Overlay entry still exists, just mark as visible
      _isCallVisible = true;
      print('✅ [CallOverlay] Call screen overlay restored');
    } else if (_callOverlayEntry == null) {
      print('⚠️ [CallOverlay] Cannot restore - no overlay entry exists');
    } else {
      print('ℹ️ [CallOverlay] Call screen already visible');
    }
  }

  /// Completely remove and dispose the call overlay
  void dispose() {
    print('💀 [CallOverlay] Disposing call overlay');
    hideCallScreen();
  }

  bool get isCallVisible => _isCallVisible;
  bool get hasOverlay => _callOverlayEntry != null;
}
