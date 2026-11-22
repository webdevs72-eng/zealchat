import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/livekit_call_service.dart';
import '../models/call_model.dart';
import 'livekit_call_screen.dart';

class IncomingCallScreen extends ConsumerStatefulWidget {
  final String callId;
  final String callerName;
  final String? callerAvatar;
  final String callType; // 'audio' or 'video'

  const IncomingCallScreen({
    super.key,
    required this.callId,
    required this.callerName,
    this.callerAvatar,
    required this.callType,
  });

  @override
  ConsumerState<IncomingCallScreen> createState() => _IncomingCallScreenState();
}

class _IncomingCallScreenState extends ConsumerState<IncomingCallScreen>
    with SingleTickerProviderStateMixin {
  final LiveKitCallService _callService = LiveKitCallService();
  late AnimationController _pulseController;
  bool _isProcessing = false;
  StreamSubscription<DocumentSnapshot>? _callStatusSubscription;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);
    
    // Listen to call status changes
    _listenToCallStatus();
  }

  void _listenToCallStatus() {
    _callStatusSubscription = FirebaseFirestore.instance
        .collection('calls')
        .doc(widget.callId)
        .snapshots()
        .listen((snapshot) {
      if (!mounted) return;
      
      if (!snapshot.exists) {
        // Call was deleted - dismiss screen
        print('📞 [IncomingCall] Call deleted, dismissing...');
        Navigator.of(context).pop();
        return;
      }

      final data = snapshot.data();
      final status = data?['status'] as String?;

      print('📞 [IncomingCall] Call status: $status');

      // If call ended, canceled, or missed while ringing, dismiss screen
      if (status == 'ended' || status == 'canceled' || status == 'missed') {
        print('🔚 [IncomingCall] Call $status, dismissing screen');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(status == 'canceled' ? 'Call canceled' : 'Call ended'),
              duration: const Duration(seconds: 2),
            ),
          );
          Navigator.of(context).pop();
        }
      }
    });
  }

  @override
  void dispose() {
    _callStatusSubscription?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _acceptCall() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      // Join the call via Cloud Function
      final result = await _callService.joinCall(widget.callId);

      if (!mounted) return;

      // Navigate to call screen
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (context) => LiveKitCallScreen(
            callId: widget.callId,
            token: result['token'],
            roomName: result['roomName'],
            isVideoCall: widget.callType == 'video',
            isInitiator: false,
            contactName: widget.callerName, // Pass the caller name to call screen
            contactAvatar: widget.callerAvatar, // Pass the caller avatar
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to accept call: $e')),
        );
      }
    }
  }

  Future<void> _rejectCall() async {
    if (_isProcessing) return;

    setState(() {
      _isProcessing = true;
    });

    try {
      await _callService.rejectCall(widget.callId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to reject call: $e')),
        );
      }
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
              const SizedBox(height: 60),

              // Call type indicator
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isVideoCall ? Icons.videocam : Icons.phone,
                      color: Colors.white,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isVideoCall ? 'Video Call' : 'Voice Call',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Caller avatar with pulse animation
              AnimatedBuilder(
                animation: _pulseController,
                builder: (context, child) {
                  return Container(
                    width: 150 + (_pulseController.value * 20),
                    height: 150 + (_pulseController.value * 20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: Colors.white.withOpacity(0.5),
                        width: 3,
                      ),
                    ),
                    child: child,
                  );
                },
                child: CircleAvatar(
                  radius: 75,
                  backgroundColor: Colors.white24,
                  backgroundImage: widget.callerAvatar != null
                      ? NetworkImage(widget.callerAvatar!)
                      : null,
                  child: widget.callerAvatar == null
                      ? Text(
                          widget.callerName.isNotEmpty
                              ? widget.callerName[0].toUpperCase()
                              : '?',
                          style: const TextStyle(
                            fontSize: 48,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
              ),

              const SizedBox(height: 32),

              // Caller name
              Text(
                widget.callerName,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 8),

              // "Incoming call" text
              Text(
                'Incoming ${isVideoCall ? 'video' : 'voice'} call...',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 16,
                ),
              ),

              const Spacer(),

              // Call actions
              if (_isProcessing)
                const CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                )
              else
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      // Reject button
                      _buildCallActionButton(
                        icon: Icons.call_end,
                        label: 'Decline',
                        backgroundColor: Colors.red,
                        onPressed: _rejectCall,
                      ),

                      // Accept button
                      _buildCallActionButton(
                        icon: isVideoCall ? Icons.videocam : Icons.phone,
                        label: 'Accept',
                        backgroundColor: Colors.green,
                        onPressed: _acceptCall,
                      ),
                    ],
                  ),
                ),

              const SizedBox(height: 60),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCallActionButton({
    required IconData icon,
    required String label,
    required Color backgroundColor,
    required VoidCallback onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: backgroundColor,
          shape: const CircleBorder(),
          elevation: 8,
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Container(
              padding: const EdgeInsets.all(24),
              child: Icon(
                icon,
                color: Colors.white,
                size: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
