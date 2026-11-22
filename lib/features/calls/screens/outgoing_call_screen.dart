import 'dart:async';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:audioplayers/audioplayers.dart';
import '../models/call_model.dart';
import '../services/call_service.dart';
import '../services/jitsi_call_handler.dart';
import '../utils/call_overlay_helper.dart';

/// Outgoing call screen
/// Displays when initiating a call, waiting for recipient to answer
class OutgoingCallScreen extends StatefulWidget {
  final String callId;
  final String? recipientName;
  final String? recipientPhone;

  const OutgoingCallScreen({
    super.key,
    required this.callId,
    this.recipientName,
    this.recipientPhone,
  });

  @override
  State<OutgoingCallScreen> createState() => _OutgoingCallScreenState();
}

class _OutgoingCallScreenState extends State<OutgoingCallScreen> {
  final CallService _callService = CallService();
  final Logger _logger = Logger();
  final AudioPlayer _ringbackPlayer = AudioPlayer();
  
  StreamSubscription<CallModel?>? _callSubscription;
  CallModel? _call;
  bool _isCallAnswered = false;
  bool _isRingbackPlaying = false;
  Timer? _callTimeout;

  @override
  void initState() {
    super.initState();
    _listenToCallUpdates();
    _startCallTimeout();
  }

  void _startCallTimeout() {
    // Auto-cancel call after 60 seconds if not answered
    _callTimeout = Timer(const Duration(seconds: 60), () {
      if (!_isCallAnswered && mounted) {
        _logger.i('⏰ Call timeout reached (60s), ending call');
        _cancelCall();
      }
    });
  }

  void _listenToCallUpdates() {
    _callSubscription = _callService.watchCall(widget.callId).listen((call) {
      if (!mounted) return;
      
      setState(() {
        _call = call;
      });

      if (call == null) {
        _logger.w('⚠️ Call not found: ${widget.callId}');
        _handleCallEnded('Call not found');
        return;
      }

      _logger.i('📞 Call status: ${call.status}');

      // Play ringback tone when status is 'ringing'
      if (call.status == 'ringing' && !_isRingbackPlaying) {
        _playRingbackTone();
      }

      // Check if call was answered
      if (call.status == 'active' && !_isCallAnswered) {
        _isCallAnswered = true;
        _navigateToActiveCall(call);
      }
      
      // Check if call was rejected
      else if (call.status == 'rejected') {
        _handleCallEnded('Call declined');
      }
      
      // Check if call was missed
      else if (call.status == 'missed') {
        _handleCallEnded('No answer');
      }
      
      // Check if all recipients declined
      else if (call.allDeclined) {
        _handleCallEnded('Call declined');
      }
    });
  }

  Future<void> _navigateToActiveCall(CallModel call) async {
    _logger.i('========== CALLER: NAVIGATE TO ACTIVE CALL ==========');
    _logger.i('✅ Call answered! Waiting for JWT tokens...');
    _logger.i('   callId: ${call.callId}');
    _logger.i('   status: ${call.status}');

    // Cancel timeout since call was answered
    _callTimeout?.cancel();
    
    // Stop ringback tone
    await _stopRingbackTone();

    // Get auth token for current user
    var myParticipant = call.participants[_callService.currentUserId];
    _logger.i('   My participant exists: ${myParticipant != null}');
    _logger.i('   My authToken exists: ${myParticipant?.authToken != null}');
    
    if (myParticipant?.authToken == null) {
      _logger.w('⚠️ JWT token not available yet for caller, waiting...');
      
      // Wait for Firebase Function to generate JWT token
      await Future.delayed(const Duration(seconds: 2));
      
      // Fetch call again
      final retryCall = await _callService.getCall(widget.callId);
      if (retryCall == null) {
        _logger.e('❌ Call not found on retry');
        _handleCallEnded('Failed to join call');
        return;
      }
      
      final retryParticipant = retryCall.participants[_callService.currentUserId];
      _logger.i('   Retry - Participant exists: ${retryParticipant != null}');
      _logger.i('   Retry - JWT exists: ${retryParticipant?.authToken != null}');
      
      if (retryParticipant?.authToken == null) {
        _logger.e('❌ JWT token still not available after retry');
        _logger.e('   Check Firebase Functions logs for token generation errors');
        _handleCallEnded('Failed to get call token');
        return;
      }
      
      // Use retried values
      myParticipant = retryParticipant;
      _logger.i('   ✅ JWT token retrieved on retry');
      _logger.i('      JWT length: ${myParticipant!.authToken!.length}');
      _logger.i('      JWT (first 100 chars): ${myParticipant.authToken!.substring(0, myParticipant.authToken!.length > 100 ? 100 : myParticipant.authToken!.length)}');
    } else {
      _logger.i('   ✅ JWT token already available');
      _logger.i('      JWT length: ${myParticipant!.authToken!.length}');
      _logger.i('      JWT (first 100 chars): ${myParticipant.authToken!.substring(0, myParticipant.authToken!.length > 100 ? 100 : myParticipant.authToken!.length)}');
    }

    // Get current user's display name
    final userName = FirebaseAuth.instance.currentUser?.displayName ?? 
                     FirebaseAuth.instance.currentUser?.email?.split('@')[0] ?? 
                     'User';
    
    // Get recipient info (the person being called)
    final recipientId = call.recipientIds.isNotEmpty ? call.recipientIds.first : null;
    final recipientName = widget.recipientName; // Use the name passed to this screen
    final recipientPhone = widget.recipientPhone; // Use the phone passed to this screen
    
    _logger.i('   Caller info:');
    _logger.i('      userName: $userName');
    _logger.i('      recipientId: $recipientId');
    _logger.i('      recipientName: $recipientName');
    _logger.i('      recipientPhone: $recipientPhone');
    
    // Close outgoing screen
    Navigator.of(context).pop();
    
    _logger.i('========== SHOWING CALL OVERLAY FOR CALLER ==========');
    
    // Show call as overlay
    CallOverlayHelper.showCallOverlay(
      context: context,
      callId: call.callId,
      roomId: call.meetingId,
      authToken: myParticipant!.authToken!,
      callType: call.type,
      userName: userName,
      recipientId: recipientId,
      recipientName: recipientName,
      recipientPhone: recipientPhone,
    );
    
    _logger.i('========== CALLER: NAVIGATION COMPLETE ==========');
  }

  void _handleCallEnded(String reason) {
    _logger.i('🔚 Call ended: $reason');

    // Cancel timeout
    _callTimeout?.cancel();
    
    // Stop ringback tone
    _stopRingbackTone();

    if (!mounted) return;

    // Show snackbar
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(reason),
        duration: const Duration(seconds: 2),
      ),
    );

    // Navigate back
    Navigator.of(context).pop();
  }

  Future<void> _cancelCall() async {
    try {
      _logger.i('🚫 Cancelling outgoing call');

      await _callService.endCall(widget.callId);
      await JitsiCallHandler().endCall(widget.callId);
      
      // Stop ringback tone
      await _stopRingbackTone();

      if (mounted) {
        Navigator.of(context).pop();
      }

    } catch (e, stackTrace) {
      _logger.e('❌ Error cancelling call', error: e, stackTrace: stackTrace);
      
      if (mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  /// Play ringback tone (the "ring ring" sound caller hears while waiting)
  Future<void> _playRingbackTone() async {
    try {
      _logger.i('🔊 Playing ringback tone');
      
      // Use system ringback tone or notification sound as fallback
      // On Android, we can use RawResourceAudioSource with a system sound
      // For now, we'll use AssetSource with a fallback to silence
      try {
        // Try to play ringback tone from assets if available
        await _ringbackPlayer.setSource(AssetSource('audio/ringback.mp3'));
      } catch (e) {
        _logger.w('⚠️ Ringback tone asset not found, using system notification sound');
        // Fallback: use system notification sound URI
        // This will play the default notification sound in a loop
        await _ringbackPlayer.setSource(UrlSource('content://settings/system/notification_sound'));
      }
      
      await _ringbackPlayer.setReleaseMode(ReleaseMode.loop);
      await _ringbackPlayer.setVolume(0.7);
      await _ringbackPlayer.resume();
      
      _isRingbackPlaying = true;
      _logger.i('✅ Ringback tone playing');
      
    } catch (e, stackTrace) {
      _logger.e('❌ Error playing ringback tone', error: e, stackTrace: stackTrace);
    }
  }

  /// Stop ringback tone
  Future<void> _stopRingbackTone() async {
    try {
      if (_isRingbackPlaying) {
        await _ringbackPlayer.stop();
        _isRingbackPlaying = false;
        _logger.i('🔇 Ringback tone stopped');
      }
    } catch (e, stackTrace) {
      _logger.e('❌ Error stopping ringback tone', error: e, stackTrace: stackTrace);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_call == null) {
      return Scaffold(
        backgroundColor: const Color(0xFF1a1a1a),
        body: Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        ),
      );
    }

    final recipientIds = _call!.recipientIds;
    final isGroupCall = recipientIds.length > 1;

    return Scaffold(
      backgroundColor: const Color(0xFF1a1a1a),
      body: SafeArea(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 60),
            
            // Call type indicator
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _call!.type == 'video' ? Icons.videocam : Icons.call,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _call!.type == 'video' ? 'Video Call' : 'Voice Call',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const Spacer(),

            // Recipient avatar
            Center(
              child: _call!.initiatorAvatar != null
                ? CircleAvatar(
                    radius: 60,
                    backgroundImage: CachedNetworkImageProvider(_call!.initiatorAvatar!),
                  )
                : CircleAvatar(
                    radius: 60,
                    backgroundColor: Colors.blue,
                    child: Text(
                      _call!.initiatorName[0].toUpperCase(),
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
            ),

            const SizedBox(height: 24),

            // Recipient name
            Center(
              child: Text(
                isGroupCall 
                    ? '${recipientIds.length} participants'
                    : widget.recipientName ?? _call!.initiatorName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 12),

            // Call status
            Center(
              child: Text(
                'Calling...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.7),
                  fontSize: 16,
                ),
              ),
            ),

            const Spacer(),

            // Cancel button
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _cancelCall,
                    child: Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.call_end,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cancel',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 60),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _callTimeout?.cancel();
    _stopRingbackTone();
    _ringbackPlayer.dispose();
    _callSubscription?.cancel();
    super.dispose();
  }
}
