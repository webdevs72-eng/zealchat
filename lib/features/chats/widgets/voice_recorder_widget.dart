import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/utils/logger.dart';

/// Voice Recorder Widget
/// 
/// A widget for recording voice notes with visual feedback.
/// Shows recording status, duration, and provides cancel/send options.
class VoiceRecorderWidget extends StatefulWidget {
  final Function(String audioPath) onSend;
  final VoidCallback onCancel;

  const VoiceRecorderWidget({
    super.key,
    required this.onSend,
    required this.onCancel,
  });

  @override
  State<VoiceRecorderWidget> createState() => _VoiceRecorderWidgetState();
}

class _VoiceRecorderWidgetState extends State<VoiceRecorderWidget>
    with SingleTickerProviderStateMixin {
  final AudioRecorder _recorder = AudioRecorder();
  
  bool _isRecording = false;
  bool _isPaused = false;
  int _recordDurationSeconds = 0;
  Timer? _durationTimer;
  String? _audioPath;
  
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    
    // Setup pulse animation for recording indicator
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.2).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    _startRecording();
  }

  @override
  void dispose() {
    _durationTimer?.cancel();
    _pulseController.dispose();
    _recorder.dispose();
    super.dispose();
  }

  /// Start recording
  Future<void> _startRecording() async {
    try {
      // Check permission
      if (await _recorder.hasPermission()) {
        // Get temporary directory
        final directory = await getApplicationDocumentsDirectory();
        final filePath = '${directory.path}/voice_note_${DateTime.now().millisecondsSinceEpoch}.m4a';
        
        await _recorder.start(
          const RecordConfig(
            encoder: AudioEncoder.aacLc,
            bitRate: 128000,
            sampleRate: 44100,
          ),
          path: filePath,
        );

        setState(() {
          _isRecording = true;
          _audioPath = filePath;
        });

        _startDurationTimer();
        
        appLogger.i('🎤 Voice recording started: $filePath');
      } else {
        appLogger.e('Microphone permission not granted');
        _showError('Microphone permission required');
        widget.onCancel();
      }
    } catch (e) {
      appLogger.e('Failed to start recording', error: e);
      _showError('Failed to start recording');
      widget.onCancel();
    }
  }

  /// Stop recording
  Future<void> _stopRecording() async {
    try {
      final path = await _recorder.stop();
      
      setState(() {
        _isRecording = false;
        _audioPath = path;
      });
      
      _durationTimer?.cancel();
      
      appLogger.i('🎤 Voice recording stopped: $path');
      
      if (path != null && path.isNotEmpty) {
        widget.onSend(path);
      }
    } catch (e) {
      appLogger.e('Failed to stop recording', error: e);
      _showError('Failed to save recording');
    }
  }

  /// Pause recording
  Future<void> _pauseRecording() async {
    try {
      await _recorder.pause();
      setState(() => _isPaused = true);
      _durationTimer?.cancel();
      appLogger.i('🎤 Voice recording paused');
    } catch (e) {
      appLogger.e('Failed to pause recording', error: e);
    }
  }

  /// Resume recording
  Future<void> _resumeRecording() async {
    try {
      await _recorder.resume();
      setState(() => _isPaused = false);
      _startDurationTimer();
      appLogger.i('🎤 Voice recording resumed');
    } catch (e) {
      appLogger.e('Failed to resume recording', error: e);
    }
  }

  /// Cancel recording
  Future<void> _cancelRecording() async {
    try {
      await _recorder.stop();
      _durationTimer?.cancel();
      
      // Delete the audio file
      if (_audioPath != null) {
        final file = File(_audioPath!);
        if (await file.exists()) {
          await file.delete();
          appLogger.i('🎤 Voice recording cancelled and deleted');
        }
      }
      
      widget.onCancel();
    } catch (e) {
      appLogger.e('Failed to cancel recording', error: e);
      widget.onCancel();
    }
  }

  /// Start duration timer
  void _startDurationTimer() {
    _durationTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() => _recordDurationSeconds++);
        
        // Auto-stop at 5 minutes
        if (_recordDurationSeconds >= 300) {
          _stopRecording();
        }
      }
    });
  }

  /// Format duration
  String _formatDuration(int seconds) {
    final minutes = seconds ~/ 60;
    final secs = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  /// Show error
  void _showError(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message), backgroundColor: Colors.red),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Title
            Row(
              children: [
                const Icon(Icons.mic, color: Colors.red, size: 24),
                const SizedBox(width: 8),
                Text(
                  _isPaused ? 'Recording Paused' : 'Recording Voice Note',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                // Cancel button
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: _cancelRecording,
                  tooltip: 'Cancel',
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Recording visualizer
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Animated recording indicator
                if (_isRecording && !_isPaused)
                  AnimatedBuilder(
                    animation: _pulseAnimation,
                    builder: (context, child) {
                      return Transform.scale(
                        scale: _pulseAnimation.value,
                        child: Container(
                          width: 12,
                          height: 12,
                          decoration: const BoxDecoration(
                            color: Colors.red,
                            shape: BoxShape.circle,
                          ),
                        ),
                      );
                    },
                  ),
                
                if (_isPaused)
                  Container(
                    width: 12,
                    height: 12,
                    decoration: const BoxDecoration(
                      color: Colors.orange,
                      shape: BoxShape.circle,
                    ),
                  ),
                
                const SizedBox(width: 12),
                
                // Duration
                Text(
                  _formatDuration(_recordDurationSeconds),
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                
                const SizedBox(width: 12),
                
                // Max duration indicator
                Text(
                  '/ 5:00',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            // Progress bar
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: _recordDurationSeconds / 300, // 5 minutes max
                minHeight: 4,
                backgroundColor: theme.colorScheme.surfaceContainerHighest,
                valueColor: AlwaysStoppedAnimation<Color>(
                  _isPaused ? Colors.orange : Colors.red,
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Controls
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                // Delete button
                _buildControlButton(
                  icon: Icons.delete_outline,
                  label: 'Delete',
                  color: Colors.red,
                  onPressed: _cancelRecording,
                ),
                
                // Pause/Resume button
                _buildControlButton(
                  icon: _isPaused ? Icons.play_arrow : Icons.pause,
                  label: _isPaused ? 'Resume' : 'Pause',
                  color: Colors.orange,
                  onPressed: _isPaused ? _resumeRecording : _pauseRecording,
                ),
                
                // Send button
                _buildControlButton(
                  icon: Icons.send,
                  label: 'Send',
                  color: Colors.green,
                  onPressed: _recordDurationSeconds > 0 ? _stopRecording : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    required String label,
    required Color color,
    VoidCallback? onPressed,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: onPressed != null ? color.withValues(alpha: 0.1) : Colors.grey.withValues(alpha: 0.1),
          shape: const CircleBorder(),
          child: InkWell(
            onTap: onPressed,
            customBorder: const CircleBorder(),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Icon(
                icon,
                color: onPressed != null ? color : Colors.grey,
                size: 28,
              ),
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: onPressed != null ? color : Colors.grey,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }
}
