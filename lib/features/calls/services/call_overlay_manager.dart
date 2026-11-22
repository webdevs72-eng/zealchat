import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../widgets/minimized_call_widget.dart';
import '../providers/active_call_provider.dart';

/// Manages the minimized call overlay globally at app level
class CallOverlayManager {
  static final CallOverlayManager _instance = CallOverlayManager._internal();
  factory CallOverlayManager() => _instance;
  CallOverlayManager._internal();

  OverlayEntry? _overlayEntry;
  WidgetRef? _ref;

  /// Initialize with WidgetRef to access providers
  void initialize(WidgetRef ref) {
    _ref = ref;
  }

  /// Show minimized call widget at app-level overlay
  void showMinimized({
    required BuildContext context,
    required VoidCallback onMaximize,
    required VoidCallback onEndCall,
  }) {
    print('📲 [CallOverlayManager] showMinimized() called');
    
    if (_overlayEntry != null) {
      print('⚠️ [CallOverlayManager] Removing existing overlay before creating new one');
      removeMinimized();
    }

    _overlayEntry = OverlayEntry(
      builder: (overlayContext) => Consumer(
        builder: (context, ref, child) {
          final callState = ref.watch(activeCallProvider);
          
          // Only auto-remove if call actually ended, not if just maximized
          if (!callState.hasActiveCall) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              removeMinimized();
            });
            return const SizedBox.shrink();
          }

          // If not minimized, hide but keep entry (will be manually removed)
          if (!callState.isMinimized) {
            return const SizedBox.shrink();
          }

          final duration = _formatDuration(callState.durationSeconds);

          return Positioned(
            top: 50,
            left: 16,
            child: SafeArea(
              child: MinimizedCallWidget(
                contactName: callState.contactName ?? 'Unknown',
                callDuration: duration,
                isVideoCall: callState.isVideoCall,
                onTap: onMaximize,
                onEndCall: onEndCall,
              ),
            ),
          );
        },
      ),
    );

    // Insert at app-level overlay
    Overlay.of(context, rootOverlay: true).insert(_overlayEntry!);
    print('✅ [CallOverlayManager] Overlay inserted at app level');
  }

  /// Remove minimized call widget
  void removeMinimized() {
    print('🗑️ [CallOverlayManager] Removing overlay');
    _overlayEntry?.remove();
    _overlayEntry?.dispose();
    _overlayEntry = null;
  }

  String _formatDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
  }
}
