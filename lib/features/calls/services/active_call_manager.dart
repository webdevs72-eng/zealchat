import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart';
import '../widgets/minimized_call_widget.dart';

/// Singleton to manage active call state across app navigation
/// Keeps call alive even when LiveKitCallScreen is disposed
class ActiveCallManager {
  static final ActiveCallManager _instance = ActiveCallManager._internal();
  factory ActiveCallManager() => _instance;
  ActiveCallManager._internal();

  // Active call state
  Room? _activeRoom;
  String? _activeCallId;
  String? _contactName;
  String? _contactAvatar;
  bool _isVideoCall = false;
  bool _isMinimized = false;
  EventsListener<RoomEvent>? _roomListener;
  
  // Overlay for minimized call
  OverlayEntry? _overlayEntry;
  
  // Callbacks
  VoidCallback? _onMaximizeCallback;
  VoidCallback? _onEndCallCallback;

  bool get hasActiveCall => _activeRoom != null;
  bool get isMinimized => _isMinimized;
  Room? get activeRoom => _activeRoom;
  String? get activeCallId => _activeCallId;

  /// Initialize active call
  void initializeCall({
    required Room room,
    required String callId,
    required String contactName,
    String? contactAvatar,
    required bool isVideoCall,
    required VoidCallback onEndCall,
  }) {
    print('📞 [ActiveCallManager] Initializing active call: $callId');
    _activeRoom = room;
    _activeCallId = callId;
    _contactName = contactName;
    _contactAvatar = contactAvatar;
    _isVideoCall = isVideoCall;
    _onEndCallCallback = onEndCall;
    _isMinimized = false;
    
    // Listen for participant disconnect to end call
    _setupRoomListener();
  }

  void _setupRoomListener() {
    _roomListener = _activeRoom?.createListener();
    _roomListener?.on<ParticipantDisconnectedEvent>((event) {
      print('👤 [ActiveCallManager] Participant disconnected: ${event.participant.identity}');
      
      final totalParticipants = 1 + (_activeRoom?.remoteParticipants.length ?? 0);
      print('👥 [ActiveCallManager] Total participants: $totalParticipants');
      
      // For P2P calls, end when other participant leaves
      if (totalParticipants <= 1) {
        print('📞 [ActiveCallManager] Ending call - other participant left');
        endCall();
      }
    });
    
    _roomListener?.on<RoomDisconnectedEvent>((event) {
      print('🔌 [ActiveCallManager] Room disconnected');
      endCall();
    });
  }

  /// Minimize the call
  void minimizeCall({
    required BuildContext context,
    required String callDuration,
    required VoidCallback onMaximize,
  }) {
    if (!hasActiveCall) {
      print('⚠️ [ActiveCallManager] Cannot minimize - no active call');
      return;
    }

    print('⬇️ [ActiveCallManager] Minimizing call: $_activeCallId');
    _isMinimized = true;
    _onMaximizeCallback = onMaximize;

    // Show overlay
    _showOverlay(context, callDuration);
  }

  void _showOverlay(BuildContext context, String callDuration) {
    // Remove existing overlay if any
    _overlayEntry?.remove();
    _overlayEntry = null;

    _overlayEntry = OverlayEntry(
      builder: (context) => Positioned(
        top: 50,
        left: 16,
        right: 16,
        child: SafeArea(
          child: MinimizedCallWidget(
            contactName: _contactName ?? 'Unknown',
            callDuration: callDuration,
            isVideoCall: _isVideoCall,
            onTap: () {
              print('⬆️ [ActiveCallManager] Overlay tapped - maximizing call');
              maximizeCall();
            },
            onEndCall: () {
              print('📞 [ActiveCallManager] End call from overlay');
              endCall();
            },
          ),
        ),
      ),
    );

    Overlay.of(context).insert(_overlayEntry!);
    print('✅ [ActiveCallManager] Overlay inserted');
  }

  /// Maximize the call
  void maximizeCall() {
    if (!hasActiveCall) {
      print('⚠️ [ActiveCallManager] Cannot maximize - no active call');
      return;
    }

    print('⬆️ [ActiveCallManager] Maximizing call: $_activeCallId');
    _isMinimized = false;
    
    // Remove overlay
    _overlayEntry?.remove();
    _overlayEntry = null;

    // Call the callback to navigate back
    _onMaximizeCallback?.call();
  }

  /// End the active call
  void endCall() {
    print('📞 [ActiveCallManager] Ending active call: $_activeCallId');
    
    // Disconnect room
    _activeRoom?.disconnect();
    _roomListener?.dispose();
    
    // Remove overlay
    _overlayEntry?.remove();
    _overlayEntry = null;
    
    // Call end callback
    _onEndCallCallback?.call();
    
    // Clear state
    _activeRoom = null;
    _activeCallId = null;
    _contactName = null;
    _contactAvatar = null;
    _isVideoCall = false;
    _isMinimized = false;
    _roomListener = null;
    _onMaximizeCallback = null;
    _onEndCallCallback = null;
    
    print('✅ [ActiveCallManager] Call ended and cleaned up');
  }

  /// Update call duration in overlay
  void updateCallDuration(BuildContext context, String duration) {
    if (_isMinimized && _overlayEntry != null) {
      // Rebuild overlay with new duration
      _overlayEntry?.remove();
      _showOverlay(context, duration);
    }
  }

  /// Clear everything (for app disposal)
  void dispose() {
    _overlayEntry?.remove();
    _activeRoom?.disconnect();
    _roomListener?.dispose();
    _activeRoom = null;
    _activeCallId = null;
    _overlayEntry = null;
  }
}
