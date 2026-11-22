import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:go_router/go_router.dart';
import '../services/livekit_call_service.dart';
import '../services/call_overlay_manager.dart';
import '../providers/active_call_provider.dart';
import '../models/call_model.dart';

class LiveKitCallScreen extends ConsumerStatefulWidget {
  final String callId;
  final String token;
  final String roomName;
  final bool isVideoCall;
  final bool isInitiator;
  final String? contactName; // Name to display on call screen
  final String? contactAvatar; // Avatar URL

  const LiveKitCallScreen({
    super.key,
    required this.callId,
    required this.token,
    required this.roomName,
    required this.isVideoCall,
    this.isInitiator = false,
    this.contactName,
    this.contactAvatar,
  });

  @override
  ConsumerState<LiveKitCallScreen> createState() => _LiveKitCallScreenState();
}

class _LiveKitCallScreenState extends ConsumerState<LiveKitCallScreen> {
  final LiveKitCallService _callService = LiveKitCallService();
  final CallOverlayManager _overlayManager = CallOverlayManager();
  Room? _room;
  bool _isConnecting = true;
  late bool _isCameraOn; // Will be initialized based on call type
  bool _isMicOn = true;
  bool _isSpeakerOn = true;
  bool _isScreenSharing = false; // Screen share state
  EventsListener<RoomEvent>? _eventsListener;

  // Participants
  List<ParticipantTrack> _participantTracks = [];
  
  @override
  void initState() {
    super.initState();
    
    // Initialize camera state based on call type
    _isCameraOn = widget.isVideoCall;
    
    print('🎥 [LiveKitCallScreen] initState called');
    print('🎥 callId: ${widget.callId}');
    print('🎥 roomName: ${widget.roomName}');
    print('🎥 token length: ${widget.token.length}');
    print('🎥 isVideoCall: ${widget.isVideoCall}');
    print('🎥 _isCameraOn initialized to: $_isCameraOn');
    
    // Initialize overlay manager
    _overlayManager.initialize(ref);
    print('✅ [initState] Overlay manager initialized');
    
    // Listen for call state changes (e.g., other participant ended call)
    ref.listenManual(activeCallProvider, (previous, next) {
      print('📡 [LiveKitCallScreen] Provider state changed');
      print('📡 Previous hasActiveCall: ${previous?.hasActiveCall}');
      print('📡 Next hasActiveCall: ${next.hasActiveCall}');
      
      // If call ended from provider (other participant left or room disconnected)
      if (previous?.hasActiveCall == true && !next.hasActiveCall) {
        print('📞 [LiveKitCallScreen] Call ended by provider - navigating away');
        if (mounted && context.mounted) {
          // Remove overlay first
          _overlayManager.removeMinimized();
          
          // Show snackbar to inform user
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Call ended'),
              backgroundColor: Colors.orange,
              duration: Duration(seconds: 2),
            ),
          );
          
          // Navigate away - try multiple strategies
          try {
            // First, try to pop
            if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            } else {
              // If can't pop, go to chats
              context.go('/chats');
            }
          } catch (e) {
            print('❌ [LiveKitCallScreen] Navigation error: $e');
            // Last resort: force go to chats
            context.go('/chats');
          }
        }
      }
    });
    
    // Check if this is an existing call being restored (from minimize)
    final callState = ref.read(activeCallProvider);
    print('📊 [initState] Checking existing call...');
    print('📊 [initState] callState.hasActiveCall: ${callState.hasActiveCall}');
    print('📊 [initState] callState.callId: ${callState.callId}');
    print('📊 [initState] widget.callId: ${widget.callId}');
    print('📊 [initState] callState.room != null: ${callState.room != null}');
    
    if (callState.hasActiveCall && callState.callId == widget.callId && callState.room != null) {
      print('🔄 [LiveKitCallScreen] Restoring existing call from minimized state');
      // Use existing room from provider
      _room = callState.room;
      _isConnecting = false;
      print('✅ [initState] Room reused from provider');
      
      // Setup listeners for UI updates
      if (_room != null) {
        print('🎧 [initState] Setting up room listeners...');
        _setupRoomListeners(_room!);
        print('📊 [initState] Updating participant tracks...');
        _updateParticipantTracks();
        print('✅ [initState] Existing call restored successfully');
      }
    } else {
      print('🆕 [LiveKitCallScreen] Starting new call connection');
      print('📊 [initState] Reason: hasActiveCall=${callState.hasActiveCall}, callIdMatch=${callState.callId == widget.callId}, roomExists=${callState.room != null}');
      // New call - connect to room
      try {
        _connectToRoom();
      } catch (e, stackTrace) {
        print('❌ [LiveKitCallScreen] Error in initState: $e');
        print('Stack trace: $stackTrace');
      }
    }
  }

  Future<void> _connectToRoom() async {
    print('🔗 [LiveKitCallScreen] _connectToRoom started');
    try {
      print('🔗 Creating room connection...');
      print('🔗 Token: ${widget.token.substring(0, 20)}...');
      print('🔗 Room name: ${widget.roomName}');
      print('🔗 Enable video: ${widget.isVideoCall && _isCameraOn}');
      print('🔗 Enable audio: $_isMicOn');
      
      final room = await _callService.connectToRoom(
        token: widget.token,
        roomName: widget.roomName,
        enableVideo: widget.isVideoCall && _isCameraOn,
        enableAudio: _isMicOn,
      );

      print('✅ [LiveKitCallScreen] Connected to room successfully');
      
      // Check if widget is still mounted before using ref
      if (!mounted) {
        print('⚠️ [LiveKitCallScreen] Widget disposed, cleaning up room');
        await room.disconnect();
        await room.dispose();
        return;
      }
      
      // Register call with global provider
      ref.read(activeCallProvider.notifier).initializeCall(
        room: room,
        callId: widget.callId,
        token: widget.token,
        roomName: widget.roomName,
        contactName: widget.contactName ?? 'Unknown',
        contactAvatar: widget.contactAvatar,
        isVideoCall: widget.isVideoCall,
        isInitiator: widget.isInitiator,
      );
      
      if (!mounted) return;
      
      setState(() {
        _room = room;
        _isConnecting = false;
      });
      
      // Listen to room events (only for UI updates, provider handles disconnect)
      _setupRoomListeners(room);

      // Update participant tracks
      _updateParticipantTracks();
    } catch (e, stackTrace) {
      print('❌ [LiveKitCallScreen] Error connecting to room: $e');
      print('Stack trace: $stackTrace');
      
      // Connection failed - end call for both parties
      try {
        await _callService.endCall(widget.callId);
        print('✅ [LiveKitCallScreen] Call ended due to connection error');
      } catch (endError) {
        print('❌ [LiveKitCallScreen] Error ending call: $endError');
      }
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Connection failed. Call ended.'),
            backgroundColor: Colors.red,
          ),
        );
        // Check if we can pop back or need to navigate to home
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          context.go('/chats');
        }
      }
    }
  }
  
  String _formatCallDuration(int seconds) {
    final hours = seconds ~/ 3600;
    final minutes = (seconds % 3600) ~/ 60;
    final secs = seconds % 60;
    
    if (hours > 0) {
      return '${hours.toString().padLeft(2, '0')}:${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    } else {
      return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
    }
  }

  int get _callDurationSeconds {
    return ref.watch(activeCallProvider).durationSeconds;
  }

  void _setupRoomListeners(Room room) {
    _eventsListener = room.createListener();

    _eventsListener!
      ..on<RoomDisconnectedEvent>((event) {
        print('🔌 [LiveKitCallScreen] Room disconnected');
        // Provider will handle cleanup, just update UI
        if (mounted) {
          _overlayManager.removeMinimized();
          Navigator.of(context).pop();
        }
      })
      ..on<ParticipantConnectedEvent>((event) {
        print('👤 [LiveKitCallScreen] Participant connected: ${event.participant.identity}');
        _updateParticipantTracks();
      })
      ..on<ParticipantDisconnectedEvent>((event) {
        print('👤 [LiveKitCallScreen] Participant disconnected: ${event.participant.identity}');
        _updateParticipantTracks();
        // Provider will handle ending call if needed
        _handleParticipantDisconnected();
        
        _updateParticipantTracks();
      })
      ..on<TrackPublishedEvent>((event) {
        print('📹 [LiveKitCallScreen] Track published: ${event.publication.source}');
        _updateParticipantTracks();
      })
      ..on<TrackUnpublishedEvent>((event) {
        print('📹 [LiveKitCallScreen] Track unpublished: ${event.publication.source}');
        _updateParticipantTracks();
      })
      ..on<TrackSubscribedEvent>((event) {
        print('📹 [LiveKitCallScreen] Track subscribed: ${event.track.source}, Participant: ${event.participant.identity}');
        _updateParticipantTracks();
      })
      ..on<TrackUnsubscribedEvent>((event) {
        print('📹 [LiveKitCallScreen] Track unsubscribed: ${event.track.source}');
        _updateParticipantTracks();
      })
      ..on<LocalTrackPublishedEvent>((event) {
        print('📹 [LiveKitCallScreen] Local track published: ${event.publication.source}');
        _updateParticipantTracks();
      })
      ..on<LocalTrackUnpublishedEvent>((event) {
        print('📹 [LiveKitCallScreen] Local track unpublished: ${event.publication.source}');
        _updateParticipantTracks();
      });
  }

  /// Handle participant disconnected - end call for P2P calls
  void _handleParticipantDisconnected() async {
    // Check if this is a P2P call (only 2 participants total: local + 1 remote)
    final totalParticipants = 1 + (_room?.remoteParticipants.length ?? 0);
    
    print('👥 [LiveKitCallScreen] Total participants after disconnect: $totalParticipants');
    
    // If only local participant remains (totalParticipants == 1), end the call
    if (totalParticipants <= 1) {
      print('📞 [LiveKitCallScreen] P2P call - other participant left, ending call');
      
      // The provider will handle the actual cleanup and navigation
      // Just end the call via service
      try {
        await _callService.endCall(widget.callId);
        print('✅ [LiveKitCallScreen] Call ended due to participant disconnect');
      } catch (e) {
        print('❌ [LiveKitCallScreen] Error ending call: $e');
      }
    }
  }

  void _updateParticipantTracks() {
    if (_room == null) return;
    if (!mounted) {
      print('⚠️ [LiveKitCallScreen] Widget disposed - skipping track update');
      return;
    }

    setState(() {
      _participantTracks = [
        // Add local participant tracks (only add camera if NOT screen sharing)
        if (!_isScreenSharing)
          ..._room!.localParticipant!.videoTrackPublications
              .where((pub) => pub.source == TrackSource.camera)
              .map((pub) => ParticipantTrack(
                    participant: _room!.localParticipant!,
                    videoTrack: pub.track as VideoTrack?,
                    publication: pub as TrackPublication,
                  )),
        // Add screen share track if exists
        ..._room!.localParticipant!.videoTrackPublications
            .where((pub) => pub.source == TrackSource.screenShareVideo)
            .map((pub) => ParticipantTrack(
                  participant: _room!.localParticipant!,
                  videoTrack: pub.track as VideoTrack?,
                  publication: pub as TrackPublication,
                )),
        // Add remote participants tracks
        for (var participant in _room!.remoteParticipants.values)
          ...participant.videoTrackPublications
              .map((pub) => ParticipantTrack(
                    participant: participant,
                    videoTrack: pub.track as VideoTrack?,
                    publication: pub as TrackPublication,
                  )),
      ].where((track) => track.videoTrack != null).toList();
    });
  }

  Future<void> _toggleCamera() async {
    await _callService.toggleCamera();
    setState(() {
      _isCameraOn = !_isCameraOn;
    });
    
    // Update participant tracks to show/hide video feed
    _updateParticipantTracks();
  }

  Future<void> _toggleMicrophone() async {
    await _callService.toggleMicrophone();
    setState(() {
      _isMicOn = !_isMicOn;
    });
  }

  Future<void> _toggleSpeaker() async {
    try {
      await _callService.toggleSpeaker();
      
      setState(() {
        _isSpeakerOn = !_isSpeakerOn;
      });
    } catch (e) {
      print('❌ Error toggling speaker: $e');
    }
  }

  Future<void> _switchCamera() async {
    await _callService.switchCamera();
  }

  Future<void> _toggleScreenShare() async {
    print('🖥️ [LiveKitCallScreen] _toggleScreenShare called');
    try {
      if (_room == null) {
        print('❌ [LiveKitCallScreen] No room to toggle screen share');
        return;
      }

      if (_isScreenSharing) {
        // Stop screen sharing
        print('🛑 [LiveKitCallScreen] Stopping screen share...');
        await _room!.localParticipant?.setScreenShareEnabled(false);
        
        // Re-enable camera if it was on before
        if (_isCameraOn) {
          print('📹 [LiveKitCallScreen] Re-enabling camera after screen share...');
          await _room!.localParticipant?.setCameraEnabled(true);
        }
        
        setState(() {
          _isScreenSharing = false;
        });
        print('✅ [LiveKitCallScreen] Screen share stopped');
      } else {
        // Start screen sharing
        print('▶️ [LiveKitCallScreen] Starting screen share...');
        
        // Disable camera (WhatsApp behavior - screen replaces camera)
        if (_isCameraOn) {
          print('📹 [LiveKitCallScreen] Disabling camera for screen share...');
          await _room!.localParticipant?.setCameraEnabled(false);
        }
        
        // Enable screen sharing
        await _room!.localParticipant?.setScreenShareEnabled(true);
        
        setState(() {
          _isScreenSharing = true;
        });
        print('✅ [LiveKitCallScreen] Screen share started, camera disabled');
      }
      
      // Update participant tracks to reflect screen share
      _updateParticipantTracks();
    } catch (e, stackTrace) {
      print('❌ [LiveKitCallScreen] Error toggling screen share: $e');
      print('Stack trace: $stackTrace');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to start screen sharing: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
      
      setState(() {
        _isScreenSharing = false;
      });
    }
  }

  Future<void> _endCall() async {
    print('📞 [LiveKitCallScreen] _endCall called');
    
    // End call in provider (this disconnects the room)
    final container = ProviderScope.containerOf(context);
    container.read(activeCallProvider.notifier).endCall();
    
    // Remove overlay
    _overlayManager.removeMinimized();
    
    // Navigate back immediately (don't wait for Firestore)
    if (mounted && context.mounted) {
      try {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          context.go('/chats');
        }
      } catch (e) {
        print('❌ [LiveKitCallScreen] Navigation error: $e');
        context.go('/chats');
      }
    }
    
    // Update Firestore in background (after navigation)
    try {
      await _callService.endCall(widget.callId);
      print('✅ [LiveKitCallScreen] Call ended in Firestore');
    } catch (e) {
      print('❌ [LiveKitCallScreen] Error updating Firestore: $e');
    }
  }

  Future<void> _endCallOld() async {
    try {
      await _callService.endCall(widget.callId);
      if (mounted) {
        // Check if we can pop back to a previous screen
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          // No navigation stack (app opened from terminated state)
          // Navigate to home screen using go_router
          context.go('/chats');
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to end call: $e')),
        );
      }
    }
  }

  void _minimizeCall() {
    print('⬇️ [LiveKitCallScreen] _minimizeCall() called');
    print('📊 [Minimize] mounted: $mounted');
    print('📊 [Minimize] context.mounted: ${context.mounted}');
    
    // Capture provider container and navigator before popping
    final container = ProviderScope.containerOf(context);
    final navigatorKey = Navigator.of(context);
    print('✅ [Minimize] Container and Navigator captured');
    print('✅ [Minimize] Navigator: ${navigatorKey.hashCode}, Container: ${container.hashCode}');
    
    // Update provider state to minimized
    container.read(activeCallProvider.notifier).minimize();
    print('✅ [Minimize] Provider state updated to minimized');

    print('📱 [LiveKitCallScreen] Showing minimized overlay');
    
    _overlayManager.showMinimized(
      context: context,
      onMaximize: () {
        print('⬆️ [Overlay] Overlay tapped - maximizing');
        print('📊 [Overlay] Calling _maximizeCallFromOverlay');
        _maximizeCallFromOverlay(navigatorKey, container);
      },
      onEndCall: () {
        print('📞 [Overlay] End call from overlay');
        // End call via provider
        container.read(activeCallProvider.notifier).endCall();
        _overlayManager.removeMinimized();
      },
    );
    
    print('🔙 [LiveKitCallScreen] Popping call screen to show content below');
    // Pop the call screen so user can navigate
    if (mounted) {
      Navigator.of(context).pop();
      print('✅ [Minimize] Call screen popped from navigation');
    }
    
    print('✅ [LiveKitCallScreen] Call minimized (screen popped, overlay shown, call continues via provider)');
  }

  void _maximizeCallFromOverlay(NavigatorState navigator, ProviderContainer container) {
    print('⬆️ [LiveKitCallScreen] _maximizeCallFromOverlay() called');
    print('📊 [Maximize] Navigator: ${navigator.hashCode}, Container: ${container.hashCode}');
    
    try {
      // Get call state before removing overlay
      final callState = container.read(activeCallProvider);
      print('📊 [Maximize] Call state - hasActiveCall: ${callState.hasActiveCall}');
      print('📊 [Maximize] Call state - callId: ${callState.callId}');
      print('📊 [Maximize] Call state - room: ${callState.room != null}');
      
      if (!callState.hasActiveCall) {
        print('❌ [Maximize] No active call to maximize');
        return;
      }

      // Update provider state to maximized BEFORE removing overlay
      // This allows the overlay to hide itself cleanly
      container.read(activeCallProvider.notifier).maximize();
      print('✅ [Maximize] Provider state updated to maximized (overlay will hide)');
      
      // Small delay to let the overlay react to state change
      Future.delayed(Duration(milliseconds: 50), () {
        // Remove overlay
        _overlayManager.removeMinimized();
        print('✅ [Maximize] Overlay removed');
        
        // Navigate back to call screen with existing call data using captured navigator
        print('🚀 [Maximize] Pushing new LiveKitCallScreen...');
        print('📊 [Maximize] callId: ${callState.callId}');
        print('📊 [Maximize] roomName: ${callState.roomName}');
        print('📊 [Maximize] token length: ${callState.token?.length}');
        
        navigator.push(
          MaterialPageRoute(
            builder: (context) {
              print('🏗️ [Maximize] Building new LiveKitCallScreen widget');
              return LiveKitCallScreen(
                callId: callState.callId!,
                token: callState.token!,
                roomName: callState.roomName!,
                isVideoCall: callState.isVideoCall,
                isInitiator: callState.isInitiator,
                contactName: callState.contactName,
                contactAvatar: callState.contactAvatar,
              );
            },
          ),
        ).then((_) {
          print('✅ [Maximize] Navigation completed');
        }).catchError((error) {
          print('❌ [Maximize] Navigation error: $error');
        });
        print('✅ [Maximize] Push initiated successfully');
      });
    } catch (e, stackTrace) {
      print('❌ [Maximize] Error in _maximizeCallFromOverlay: $e');
      print('Stack trace: $stackTrace');
    }
    
    print('✅ [LiveKitCallScreen] _maximizeCallFromOverlay completed');
  }

  @override
  void dispose() {
    print('🗑️ [LiveKitCallScreen] dispose() called');
    _eventsListener?.dispose();
    
    // IMPORTANT: Cannot use ref.read() after dispose!
    // Instead, store the isMinimized state before navigating away
    // The provider handles call cleanup via its own listener
    print('⬇️ [LiveKitCallScreen] Disposed - provider handles call state');
    
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    print('🎥 [LiveKitCallScreen] build() called - _isConnecting: $_isConnecting');
    
    if (_isConnecting) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const CircularProgressIndicator(color: Colors.white),
              const SizedBox(height: 16),
              Text(
                'Connecting...',
                style: TextStyle(color: Colors.white, fontSize: 18),
              ),
            ],
          ),
        ),
      );
    }

    return WillPopScope(
      onWillPop: () async {
        print('🔙 [LiveKitCallScreen] WillPopScope - back button pressed');
        print('🎯 [LiveKitCallScreen] Intercepting back button - minimizing call instead');
        _minimizeCall();
        return false; // Prevent the pop
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            children: [
            // Video grid (show when camera is on OR it's a video call with tracks)
            if (_isCameraOn && _participantTracks.isNotEmpty)
              _buildVideoGrid()
            else
              _buildAudioCallUI(),

            // Top bar with call info
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: _buildTopBar(),
            ),

            // Bottom controls
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: _buildControls(),
            ),
          ],
        ),
      ),
      ),
    );
  }

  Widget _buildVideoGrid() {
    print('🎬 [_buildVideoGrid] Called with ${_participantTracks.length} tracks');
    
    if (_participantTracks.isEmpty) {
      return Center(
        child: Text(
          'Waiting for participants...',
          style: TextStyle(color: Colors.white, fontSize: 18),
        ),
      );
    }

    // Log track details for debugging
    for (var track in _participantTracks) {
      print('📹 Track: ${track.participant.identity} (${track.participant is LocalParticipant ? "LOCAL" : "REMOTE"}), Source: ${track.publication.source}, HasVideo: ${track.videoTrack != null}');
    }

    // Check if anyone is screen sharing
    final screenShareTrack = _participantTracks.firstWhere(
      (track) => track.publication.source == TrackSource.screenShareVideo,
      orElse: () => ParticipantTrack(
        participant: _room!.localParticipant!,
        videoTrack: null,
        publication: _room!.localParticipant!.videoTrackPublications.first,
      ),
    );

    // If someone is screen sharing, show screen share full screen
    if (screenShareTrack.videoTrack != null) {
      print('🖥️ [_buildVideoGrid] Screen share detected from ${screenShareTrack.participant.identity}');
      
      // Find other participant's camera track (not the screen sharer)
      ParticipantTrack? otherParticipantCamera;
      for (var track in _participantTracks) {
        if (track.publication.source == TrackSource.camera &&
            track.participant.sid != screenShareTrack.participant.sid) {
          otherParticipantCamera = track;
          break;
        }
      }

      return Stack(
        children: [
          // Screen share - full screen (what the other person sees)
          Positioned.fill(
            child: Container(
              color: Colors.black,
              child: VideoTrackRenderer(
                screenShareTrack.videoTrack!,
              ),
            ),
          ),
          
          // Other participant's camera - small floating view
          if (otherParticipantCamera?.videoTrack != null)
            Positioned(
              bottom: 120, // Above action buttons
              right: 16,
              child: Container(
                width: 120,
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: VideoTrackRenderer(
                  otherParticipantCamera!.videoTrack!,
                ),
              ),
            ),
          
          // Screen share indicator
          Positioned(
            top: 80,
            left: 16,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.screen_share, color: Colors.green, size: 16),
                  SizedBox(width: 6),
                  Text(
                    screenShareTrack.participant is LocalParticipant
                        ? 'You are sharing your screen'
                        : '${screenShareTrack.participant.name ?? widget.contactName ?? 'Unknown'} is sharing',
                    style: TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // WhatsApp-style layout: Full screen remote + small floating self-view
    if (_participantTracks.length >= 2) {
      // Find local and remote tracks (camera only)
      ParticipantTrack? localTrack;
      ParticipantTrack? remoteTrack;
      
      // Separate local and remote tracks
      for (var track in _participantTracks) {
        if (track.publication.source == TrackSource.camera) {
          if (track.participant is LocalParticipant) {
            localTrack = track;
          } else {
            remoteTrack = track;
          }
        }
      }
      
      // If we found both local and remote camera tracks, display them
      if (localTrack != null && remoteTrack != null) {
        return Stack(
          children: [
            // Remote participant - full screen
            Positioned.fill(
              child: VideoTrackRenderer(
                remoteTrack.videoTrack!,
              ),
            ),
            
            // Local participant - small floating view (bottom right, above controls)
            Positioned(
              bottom: 120, // Above action buttons
              right: 16,
              child: Container(
                width: 120,
                height: 160,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.3),
                      blurRadius: 8,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: VideoTrackRenderer(
                  localTrack.videoTrack!,
                ),
              ),
            ),
          ],
        );
      }
      
      // Fallback: If we only have one camera track, show it full screen
      final cameraTrack = _participantTracks.firstWhere(
        (track) => track.publication.source == TrackSource.camera,
        orElse: () => _participantTracks.first,
      );
      
      if (cameraTrack.videoTrack != null) {
        return Center(
          child: VideoTrackRenderer(
            cameraTrack.videoTrack!,
          ),
        );
      }
    } else if (_participantTracks.length == 1) {
      // Single participant - full screen
      return VideoTrackRenderer(
        _participantTracks[0].videoTrack!,
      );
    }

    return Center(
      child: Text(
        'Waiting for participants...',
        style: TextStyle(color: Colors.white, fontSize: 18),
      ),
    );
  }

  Widget _buildAudioCallUI() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.person, size: 100, color: Colors.white70),
          SizedBox(height: 24),
          Text(
            widget.contactName ?? widget.roomName,
            style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            _formatCallDuration(_callDurationSeconds),
            style: TextStyle(color: Colors.white70, fontSize: 18, fontWeight: FontWeight.w500),
          ),
          SizedBox(height: 4),
          Text(
            'Audio Call',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
        ],
      ),
    );
  }

  Widget _buildTopBar() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black54, Colors.transparent],
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Minimize button
              IconButton(
                icon: Icon(Icons.keyboard_arrow_down, color: Colors.white),
                onPressed: _minimizeCall,
                tooltip: 'Minimize',
              ),
              SizedBox(width: 8),
              Icon(Icons.lock, color: Colors.white70, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'End-to-end encrypted',
                  style: TextStyle(color: Colors.white70, fontSize: 14),
                ),
              ),
              StreamBuilder<CallModel?>(
                stream: _callService.watchCall(widget.callId),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) return SizedBox.shrink();
                  
                  final call = snapshot.data!;
                  // participants is Map<String, CallParticipant>
                  final activeCount = call.participants.values
                      .where((p) => p.status == 'accepted')
                      .length;

                  return Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.people, color: Colors.white, size: 16),
                        SizedBox(width: 4),
                        Text(
                          '$activeCount',
                          style: TextStyle(color: Colors.white, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
          SizedBox(height: 8),
          Text(
            _formatCallDuration(_callDurationSeconds),
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: [Colors.black87, Colors.transparent],
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Toggle microphone
          _buildControlButton(
            icon: _isMicOn ? Icons.mic : Icons.mic_off,
            label: 'Mic',
            onPressed: _toggleMicrophone,
            isActive: _isMicOn,
          ),

          // Toggle camera (always show - allows upgrading audio call to video)
          _buildControlButton(
            icon: _isCameraOn ? Icons.videocam : Icons.videocam_off,
            label: widget.isVideoCall ? 'Camera' : 'Video',
            onPressed: _toggleCamera,
            isActive: _isCameraOn,
          ),

          // Screen share (only when camera is on or during video calls)
          if (widget.isVideoCall || _isCameraOn)
            _buildControlButton(
              icon: _isScreenSharing ? Icons.stop_screen_share : Icons.screen_share,
              label: 'Share',
              onPressed: _toggleScreenShare,
              isActive: _isScreenSharing,
            ),

          // Switch camera (only when camera is on and not screen sharing)
          if (_isCameraOn && !_isScreenSharing)
            _buildControlButton(
              icon: Icons.flip_camera_ios,
              label: 'Flip',
              onPressed: _switchCamera,
              isActive: true,
            ),

          // Toggle speaker
          _buildControlButton(
            icon: _isSpeakerOn ? Icons.volume_up : Icons.volume_off,
            label: 'Speaker',
            onPressed: _toggleSpeaker,
            isActive: _isSpeakerOn,
          ),

          // End call
          _buildControlButton(
            icon: Icons.call_end,
            label: 'End',
            onPressed: _endCall,
            isActive: false,
            backgroundColor: Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
    required bool isActive,
    Color? backgroundColor,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: backgroundColor ?? (isActive ? Colors.white : Colors.white24),
          shape: CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: CircleBorder(),
            child: Container(
              padding: EdgeInsets.all(16),
              child: Icon(
                icon,
                color: backgroundColor != null || isActive ? Colors.black : Colors.white,
                size: 28,
              ),
            ),
          ),
        ),
        SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(color: Colors.white70, fontSize: 12),
        ),
      ],
    );
  }
}

class ParticipantTrack {
  final Participant participant;
  final VideoTrack? videoTrack;
  final TrackPublication publication;

  ParticipantTrack({
    required this.participant,
    required this.videoTrack,
    required this.publication,
  });
}
