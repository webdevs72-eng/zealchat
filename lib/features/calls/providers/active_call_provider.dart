import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:flutter/material.dart';
import 'dart:async';

/// Global state for active call that persists across navigation
class ActiveCallState {
  final Room? room;
  final String? callId;
  final String? token;
  final String? roomName;
  final String? contactName;
  final String? contactAvatar;
  final bool isVideoCall;
  final bool isInitiator;
  final bool isMinimized;
  final int durationSeconds;

  const ActiveCallState({
    this.room,
    this.callId,
    this.token,
    this.roomName,
    this.contactName,
    this.contactAvatar,
    this.isVideoCall = false,
    this.isInitiator = false,
    this.isMinimized = false,
    this.durationSeconds = 0,
  });

  bool get hasActiveCall => room != null && callId != null;

  ActiveCallState copyWith({
    Room? room,
    String? callId,
    String? token,
    String? roomName,
    String? contactName,
    String? contactAvatar,
    bool? isVideoCall,
    bool? isInitiator,
    bool? isMinimized,
    int? durationSeconds,
    bool clearRoom = false,
    bool clearCallId = false,
  }) {
    return ActiveCallState(
      room: clearRoom ? null : (room ?? this.room),
      callId: clearCallId ? null : (callId ?? this.callId),
      token: token ?? this.token,
      roomName: roomName ?? this.roomName,
      contactName: contactName ?? this.contactName,
      contactAvatar: contactAvatar ?? this.contactAvatar,
      isVideoCall: isVideoCall ?? this.isVideoCall,
      isInitiator: isInitiator ?? this.isInitiator,
      isMinimized: isMinimized ?? this.isMinimized,
      durationSeconds: durationSeconds ?? this.durationSeconds,
    );
  }
}

/// Notifier to manage active call state
class ActiveCallNotifier extends StateNotifier<ActiveCallState> {
  ActiveCallNotifier() : super(const ActiveCallState());

  EventsListener<RoomEvent>? _roomListener;
  Timer? _durationTimer;
  DateTime? _callStartTime;

  /// Initialize a new call
  void initializeCall({
    required Room room,
    required String callId,
    required String token,
    required String roomName,
    required String contactName,
    String? contactAvatar,
    required bool isVideoCall,
    required bool isInitiator,
  }) {
    print('📞 [ActiveCallProvider] Initializing call: $callId');
    
    state = ActiveCallState(
      room: room,
      callId: callId,
      token: token,
      roomName: roomName,
      contactName: contactName,
      contactAvatar: contactAvatar,
      isVideoCall: isVideoCall,
      isInitiator: isInitiator,
      isMinimized: false,
      durationSeconds: 0,
    );

    _setupRoomListener(room);
    _startDurationTimer();
  }

  void _startDurationTimer() {
    _durationTimer?.cancel();
    _callStartTime = DateTime.now();
    
    _durationTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      
      final seconds = DateTime.now().difference(_callStartTime!).inSeconds;
      state = state.copyWith(durationSeconds: seconds);
    });
    
    print('⏱️ [ActiveCallProvider] Duration timer started');
  }

  void _setupRoomListener(Room room) {
    _roomListener?.dispose();
    _roomListener = room.createListener();

    _roomListener?.on<ParticipantDisconnectedEvent>((event) {
      print('👤 [ActiveCallProvider] Participant disconnected: ${event.participant.identity}');
      
      final totalParticipants = 1 + (room.remoteParticipants.length);
      print('👥 [ActiveCallProvider] Total participants: $totalParticipants');
      
      // For P2P calls, end when other participant leaves
      if (totalParticipants <= 1) {
        print('📞 [ActiveCallProvider] Ending call - other participant left');
        endCall();
      }
    });

    _roomListener?.on<RoomDisconnectedEvent>((event) {
      print('🔌 [ActiveCallProvider] Room disconnected');
      endCall();
    });
  }

  /// Minimize the call
  void minimize() {
    if (!state.hasActiveCall) return;
    print('⬇️ [ActiveCallProvider] Minimizing call');
    state = state.copyWith(isMinimized: true);
  }

  /// Maximize the call
  void maximize() {
    if (!state.hasActiveCall) return;
    print('⬆️ [ActiveCallProvider] Maximizing call');
    state = state.copyWith(isMinimized: false);
  }

  /// End the call
  void endCall() {
    print('📞 [ActiveCallProvider] Ending call: ${state.callId}');
    
    _durationTimer?.cancel();
    _durationTimer = null;
    _callStartTime = null;
    
    state.room?.disconnect();
    _roomListener?.dispose();
    _roomListener = null;
    
    state = const ActiveCallState();
    print('✅ [ActiveCallProvider] Call ended');
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _roomListener?.dispose();
    state.room?.disconnect();
    super.dispose();
  }
}

/// Provider for active call state
final activeCallProvider = StateNotifierProvider<ActiveCallNotifier, ActiveCallState>((ref) {
  return ActiveCallNotifier();
});
