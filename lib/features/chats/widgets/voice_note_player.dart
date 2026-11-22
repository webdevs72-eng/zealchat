import 'dart:async';
import 'package:flutter/material.dart';
import 'package:audioplayers/audioplayers.dart';
import '../../../core/utils/logger.dart';

/// Voice Note Player Widget
/// 
/// A widget for playing voice notes with playback controls.
/// Shows play/pause button, progress slider, and duration.
class VoiceNotePlayer extends StatefulWidget {
  final String audioUrl;
  final int? durationSeconds; // Optional: if known from message metadata
  final Color? primaryColor;
  final Color? backgroundColor;

  const VoiceNotePlayer({
    super.key,
    required this.audioUrl,
    this.durationSeconds,
    this.primaryColor,
    this.backgroundColor,
  });

  @override
  State<VoiceNotePlayer> createState() => _VoiceNotePlayerState();
}

class _VoiceNotePlayerState extends State<VoiceNotePlayer> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  
  bool _isPlaying = false;
  bool _isLoading = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription? _positionSubscription;
  StreamSubscription? _durationSubscription;
  StreamSubscription? _stateSubscription;
  
  double _playbackSpeed = 1.0;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  @override
  void dispose() {
    _positionSubscription?.cancel();
    _durationSubscription?.cancel();
    _stateSubscription?.cancel();
    _audioPlayer.dispose();
    super.dispose();
  }

  /// Initialize audio player
  void _initializePlayer() {
    // Listen to position changes
    _positionSubscription = _audioPlayer.onPositionChanged.listen((position) {
      if (mounted) {
        setState(() => _position = position);
      }
    });

    // Listen to duration changes
    _durationSubscription = _audioPlayer.onDurationChanged.listen((duration) {
      if (mounted) {
        setState(() => _duration = duration);
      }
    });

    // Listen to player state changes
    _stateSubscription = _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) {
        setState(() {
          _isPlaying = state == PlayerState.playing;
          _isLoading = state == PlayerState.playing && _position == Duration.zero;
        });

        // Reset to beginning when completed
        if (state == PlayerState.completed) {
          _audioPlayer.seek(Duration.zero);
          _audioPlayer.pause();
        }
      }
    });

    // Set initial duration if provided
    if (widget.durationSeconds != null) {
      _duration = Duration(seconds: widget.durationSeconds!);
    }
  }

  /// Play audio
  Future<void> _play() async {
    try {
      setState(() => _isLoading = true);
      
      if (_position >= _duration && _duration > Duration.zero) {
        // Reset to beginning if at end
        await _audioPlayer.seek(Duration.zero);
      }
      
      await _audioPlayer.play(UrlSource(widget.audioUrl));
      await _audioPlayer.setPlaybackRate(_playbackSpeed);
      
      appLogger.i('🔊 Playing voice note: ${widget.audioUrl}');
    } catch (e) {
      appLogger.e('Failed to play voice note', error: e);
      _showError('Failed to play audio');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  /// Pause audio
  Future<void> _pause() async {
    try {
      await _audioPlayer.pause();
      appLogger.i('⏸️ Paused voice note');
    } catch (e) {
      appLogger.e('Failed to pause voice note', error: e);
    }
  }

  /// Seek to position
  Future<void> _seek(Duration position) async {
    try {
      await _audioPlayer.seek(position);
    } catch (e) {
      appLogger.e('Failed to seek voice note', error: e);
    }
  }

  /// Toggle playback speed
  void _togglePlaybackSpeed() {
    setState(() {
      if (_playbackSpeed == 1.0) {
        _playbackSpeed = 1.5;
      } else if (_playbackSpeed == 1.5) {
        _playbackSpeed = 2.0;
      } else {
        _playbackSpeed = 1.0;
      }
    });

    if (_isPlaying) {
      _audioPlayer.setPlaybackRate(_playbackSpeed);
    }

    appLogger.i('🔊 Playback speed: ${_playbackSpeed}x');
  }

  /// Format duration
  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds.remainder(60);
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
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
    final primaryColor = widget.primaryColor ?? theme.colorScheme.primary;
    final backgroundColor = widget.backgroundColor ?? theme.colorScheme.surfaceContainerHighest;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Play/Pause button
          Material(
            color: primaryColor,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: _isLoading ? null : (_isPlaying ? _pause : _play),
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: _isLoading
                    ? SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            theme.colorScheme.onPrimary,
                          ),
                        ),
                      )
                    : Icon(
                        _isPlaying ? Icons.pause : Icons.play_arrow,
                        color: theme.colorScheme.onPrimary,
                        size: 20,
                      ),
              ),
            ),
          ),

          const SizedBox(width: 8),

          // Waveform/Progress slider
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Slider
                SliderTheme(
                  data: SliderThemeData(
                    trackHeight: 3,
                    thumbShape: const RoundSliderThumbShape(
                      enabledThumbRadius: 6,
                    ),
                    overlayShape: const RoundSliderOverlayShape(
                      overlayRadius: 12,
                    ),
                    activeTrackColor: primaryColor,
                    inactiveTrackColor: primaryColor.withOpacity(0.3),
                    thumbColor: primaryColor,
                    overlayColor: primaryColor.withOpacity(0.2),
                  ),
                  child: Slider(
                    value: _duration > Duration.zero
                        ? _position.inMilliseconds.toDouble() /
                            _duration.inMilliseconds.toDouble()
                        : 0.0,
                    min: 0.0,
                    max: 1.0,
                    onChanged: (value) {
                      final position = _duration * value;
                      _seek(position);
                    },
                  ),
                ),

                // Time display
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        _formatDuration(_position),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 11,
                        ),
                      ),
                      Text(
                        _formatDuration(_duration),
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurface.withOpacity(0.7),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 4),

          // Playback speed button
          Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: _togglePlaybackSpeed,
              customBorder: const CircleBorder(),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                  '${_playbackSpeed}x',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: primaryColor,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(width: 4),
        ],
      ),
    );
  }
}
