import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:audioplayers/audioplayers.dart';
import '../services/livekit_call_service.dart';
import 'livekit_call_screen.dart';

/// Ringing Screen for Caller
/// 
/// Shows while waiting for callee to accept/reject the call.
/// Plays ringing sound and listens for call status changes.
class RingingScreen extends StatefulWidget {
  final String callId; // Will be empty initially if using onCreateCall
  final String calleeName;
  final String? calleeAvatar;
  final String callType; // 'audio' or 'video'
  final Future<Map<String, dynamic>> Function()? onCreateCall; // Optional: create call on init

  const RingingScreen({
    super.key,
    required this.callId,
    required this.calleeName,
    this.calleeAvatar,
    required this.callType,
    this.onCreateCall,
  });

  @override
  State<RingingScreen> createState() => _RingingScreenState();
}

class _RingingScreenState extends State<RingingScreen>
    with SingleTickerProviderStateMixin {
  final LiveKitCallService _callService = LiveKitCallService();
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  late AnimationController _pulseController;
  StreamSubscription<DocumentSnapshot>? _callSubscription;
  bool _isEnding = false;
  String? _actualCallId; // The real call ID after creation
  bool _isCreatingCall = false;

  @override
  void initState() {
    super.initState();
    
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _startRingingSound();
    
    // If callId is provided, listen immediately
    if (widget.callId.isNotEmpty) {
      _actualCallId = widget.callId;
      _listenToCallStatus();
    }
    // Otherwise, create call first
    else if (widget.onCreateCall != null) {
      _createCallAndListen();
    }
  }
  
  /// Create call and then start listening
  Future<void> _createCallAndListen() async {
    if (_isCreatingCall) return;
    
    setState(() => _isCreatingCall = true);
    
    try {
      print('🔧 [RingingScreen] Creating call...');
      final result = await widget.onCreateCall!();
      
      if (!mounted) return;
      
      _actualCallId = result['callId'];
      print('✅ [RingingScreen] Call created: $_actualCallId');
      
      setState(() => _isCreatingCall = false);
      
      // Now start listening to call status
      _listenToCallStatus();
    } catch (e) {
      print('❌ [RingingScreen] Error creating call: $e');
      if (mounted) {
        _endCall('Failed to start call');
      }
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _audioPlayer.dispose();
    _callSubscription?.cancel();
    super.dispose();
  }

  /// Start playing ringing sound
  Future<void> _startRingingSound() async {
    try {
      print('🔊 [RingingScreen] Starting ringback tone...');
      
      // Use a simple looping beep using BytesSource (generated tone)
      // Since we can't access system sounds directly, we'll play silence
      // but set a repeating timer to make beep sounds
      
      // Alternative: Use a web URL for a ringback tone sound
      try {
        // Try playing from a public ringback tone URL
        const ringbackUrl = 'https://assets.mixkit.co/active_storage/sfx/2869/2869-preview.mp3';
        await _audioPlayer.play(UrlSource(ringbackUrl));
        await _audioPlayer.setReleaseMode(ReleaseMode.loop);
        await _audioPlayer.setVolume(0.7);
        print('✅ [RingingScreen] Ringback tone playing from URL');
      } catch (e) {
        print('⚠️ [RingingScreen] Could not play from URL: $e');
        // If URL fails, continue without sound
      }
      
    } catch (e) {
      print('❌ [RingingScreen] Error playing ringing sound: $e');
      // Continue without sound - call will still work
    }
  }

  /// Listen to call status changes in Firestore
  void _listenToCallStatus() {
    if (_actualCallId == null) {
      print('⚠️ [RingingScreen] Cannot listen: callId is null');
      return;
    }
    
    print('👂 [RingingScreen] Starting to listen to call: $_actualCallId');
    
    _callSubscription = FirebaseFirestore.instance
        .collection('calls')
        .doc(_actualCallId!)
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      
      if (!snapshot.exists) {
        // Call was deleted
        _endCall('Call ended');
        return;
      }

      final data = snapshot.data()!;
      final status = data['status'] as String?;

      print('📞 [RingingScreen] Call status changed: $status');

      switch (status) {
        case 'accepted':
          _handleCallAccepted();
          break;
        case 'rejected':
          _endCall('Call declined');
          break;
        case 'ended':
          _endCall('Call ended');
          break;
        case 'missed':
          _endCall('No answer');
          break;
        default:
          // Still ringing
          break;
      }
    });
  }

  /// Handle when callee accepts the call
  Future<void> _handleCallAccepted() async {
    if (_isEnding) return;
    
    print('✅ [RingingScreen] Call accepted, connecting...');
    await _audioPlayer.stop();

    if (!mounted) return;

    try {
      // Join the call to get token
      final result = await _callService.joinCall(_actualCallId!);

      if (!mounted) return;

      // Navigate to LiveKit call screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => LiveKitCallScreen(
            callId: _actualCallId!,
            token: result['token'],
            roomName: result['roomName'],
            isVideoCall: widget.callType == 'video',
            isInitiator: true,
            contactName: widget.calleeName,
            contactAvatar: widget.calleeAvatar,
          ),
        ),
      );
    } catch (e) {
      print('❌ Error joining call: $e');
      _endCall('Failed to connect');
    }
  }

  /// End call and go back
  Future<void> _endCall(String reason) async {
    if (_isEnding) return;
    _isEnding = true;

    print('🔚 [RingingScreen] Ending call: $reason');
    await _audioPlayer.stop();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(reason),
          backgroundColor: Colors.orange,
        ),
      );
      Navigator.of(context).pop();
    }
  }

  /// Cancel call (user pressed cancel button)
  Future<void> _cancelCall() async {
    if (_isEnding) return;
    
    try {
      if (_actualCallId != null) {
        await _callService.endCall(_actualCallId!);
      }
      _endCall('Call cancelled');
    } catch (e) {
      print('❌ Error cancelling call: $e');
      _endCall('Call cancelled');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isVideoCall = widget.callType == 'video';

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Theme.of(context).primaryColor,
              Theme.of(context).primaryColor.withOpacity(0.7),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Avatar with pulse animation
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Transform.scale(
                    scale: 1.0 + (_pulseController.value * 0.1),
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.white.withOpacity(0.3),
                            blurRadius: 20 + (_pulseController.value * 20),
                            spreadRadius: 5 + (_pulseController.value * 10),
                          ),
                        ],
                      ),
                      child: widget.calleeAvatar != null
                          ? ClipOval(
                              child: Image.network(
                                widget.calleeAvatar!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return const Icon(
                                    Icons.person,
                                    size: 60,
                                    color: Colors.grey,
                                  );
                                },
                              ),
                            )
                          : const Icon(
                              Icons.person,
                              size: 60,
                              color: Colors.grey,
                            ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 40),

              // Callee name
              Text(
                widget.calleeName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              // Call type and status
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    isVideoCall ? Icons.videocam : Icons.phone,
                    color: Colors.white70,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _isCreatingCall ? 'Connecting...' : 'Calling...',
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),

              const Spacer(flex: 3),

              // Cancel button
              Container(
                margin: const EdgeInsets.only(bottom: 60),
                child: Column(
                  children: [
                    InkWell(
                      onTap: _cancelCall,
                      borderRadius: BorderRadius.circular(40),
                      child: Container(
                        width: 70,
                        height: 70,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.red,
                        ),
                        child: const Icon(
                          Icons.call_end,
                          color: Colors.white,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Cancel',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
