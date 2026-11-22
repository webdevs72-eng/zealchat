import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'dart:io';
import '../services/video_cache_service.dart';

/// Video player widget for playing video messages
class VideoPlayerWidget extends StatefulWidget {
  final String videoUrl;
  final double? width;
  final double? height;
  final bool autoPlay;
  final bool showControls;

  const VideoPlayerWidget({
    super.key,
    required this.videoUrl,
    this.width,
    this.height,
    this.autoPlay = false,
    this.showControls = true,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  bool _isInitialized = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      print('🎬 [VideoPlayer] Initializing video player for: ${widget.videoUrl}');
      
      // Check if video is cached
      final cacheService = VideoCacheService();
      final cachedPath = await cacheService.getCachedVideoPath(widget.videoUrl);
      
      if (cachedPath != null) {
        // Play from cache
        print('🎬 [VideoPlayer] Playing from CACHE: $cachedPath');
        _videoPlayerController = VideoPlayerController.file(File(cachedPath));
      } else {
        // Play from network and cache in background
        print('🎬 [VideoPlayer] Playing from NETWORK (will cache): ${widget.videoUrl}');
        _videoPlayerController = VideoPlayerController.networkUrl(
          Uri.parse(widget.videoUrl),
        );
        
        // Cache video in background for next time
        _cacheVideoInBackground();
      }

      await _videoPlayerController.initialize();
      
      print('🎬 [VideoPlayer] Video initialized successfully');
      print('   Duration: ${_videoPlayerController.value.duration}');
      print('   Size: ${_videoPlayerController.value.size}');

      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController,
        autoPlay: widget.autoPlay,
        looping: false,
        showControls: widget.showControls,
        aspectRatio: _videoPlayerController.value.aspectRatio,
        placeholder: Container(
          color: Colors.black,
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
        errorBuilder: (context, errorMessage) {
          print('❌ [VideoPlayer] Error: $errorMessage');
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 48),
                const SizedBox(height: 8),
                Text(
                  'Error loading video',
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 4),
                Text(
                  errorMessage,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        },
      );

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
      
      print('🎬 [VideoPlayer] ✅ Video player ready');
    } catch (e) {
      print('❌ [VideoPlayer] Failed to initialize: $e');
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    }
  }

  /// Cache video in background for offline viewing
  Future<void> _cacheVideoInBackground() async {
    try {
      print('💾 [VideoPlayer] Starting background caching...');
      final cacheService = VideoCacheService();
      await cacheService.cacheVideo(
        widget.videoUrl,
        onProgress: (progress) {
          print('💾 [VideoPlayer] Cache progress: ${(progress * 100).toStringAsFixed(1)}%');
        },
      );
      print('💾 [VideoPlayer] ✅ Background caching completed');
    } catch (e) {
      print('⚠️ [VideoPlayer] Background caching failed (non-critical): $e');
      // Don't show error to user - this is background operation
    }
  }

  @override
  void dispose() {
    print('🎬 [VideoPlayer] Disposing video player');
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Container(
        width: widget.width ?? 200,
        height: widget.height ?? 150,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 48),
              const SizedBox(height: 8),
              const Text(
                'Error loading video',
                style: TextStyle(color: Colors.white),
              ),
              const SizedBox(height: 4),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(
                  _errorMessage!,
                  style: const TextStyle(color: Colors.white70, fontSize: 12),
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized || _chewieController == null) {
      return Container(
        width: widget.width ?? 200,
        height: widget.height ?? 150,
        decoration: BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: widget.width,
        height: widget.height,
        child: Chewie(controller: _chewieController!),
      ),
    );
  }
}

/// Full-screen video player
class FullScreenVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final String? title;

  const FullScreenVideoPlayer({
    super.key,
    required this.videoUrl,
    this.title,
  });

  @override
  State<FullScreenVideoPlayer> createState() => _FullScreenVideoPlayerState();
}

class _FullScreenVideoPlayerState extends State<FullScreenVideoPlayer> {
  late VideoPlayerController _videoPlayerController;
  ChewieController? _chewieController;
  bool _isInitialized = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    try {
      print('🎬 [FullScreenVideo] Initializing player for: ${widget.videoUrl}');
      
      // Check if video is cached
      final cacheService = VideoCacheService();
      final cachedPath = await cacheService.getCachedVideoPath(widget.videoUrl);
      
      if (cachedPath != null) {
        // Play from cache
        print('🎬 [FullScreenVideo] Playing from CACHE: $cachedPath');
        _videoPlayerController = VideoPlayerController.file(File(cachedPath));
      } else {
        // Play from network and cache in background
        print('🎬 [FullScreenVideo] Playing from NETWORK (will cache): ${widget.videoUrl}');
        _videoPlayerController = VideoPlayerController.networkUrl(
          Uri.parse(widget.videoUrl),
        );
        
        // Cache video in background for next time
        _cacheVideoInBackground();
      }

      await _videoPlayerController.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _videoPlayerController,
        autoPlay: true,
        looping: false,
        showControls: true,
        aspectRatio: _videoPlayerController.value.aspectRatio,
        allowFullScreen: false, // Already full screen
        allowMuting: true,
        allowPlaybackSpeedChanging: true,
        placeholder: Container(
          color: Colors.black,
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
        errorBuilder: (context, errorMessage) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, color: Colors.white, size: 64),
                const SizedBox(height: 16),
                const Text(
                  'Error loading video',
                  style: TextStyle(color: Colors.white, fontSize: 18),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Text(
                    errorMessage,
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (mounted) {
        setState(() {
          _isInitialized = true;
        });
      }
      
      print('🎬 [FullScreenVideo] ✅ Player ready');
    } catch (e) {
      print('❌ [FullScreenVideo] Failed to initialize: $e');
      if (mounted) {
        setState(() {
          _errorMessage = e.toString();
        });
      }
    }
  }

  /// Cache video in background for offline viewing
  Future<void> _cacheVideoInBackground() async {
    try {
      print('💾 [FullScreenVideo] Starting background caching...');
      final cacheService = VideoCacheService();
      await cacheService.cacheVideo(
        widget.videoUrl,
        onProgress: (progress) {
          print('💾 [FullScreenVideo] Cache progress: ${(progress * 100).toStringAsFixed(1)}%');
        },
      );
      print('💾 [FullScreenVideo] ✅ Background caching completed');
    } catch (e) {
      print('⚠️ [FullScreenVideo] Background caching failed (non-critical): $e');
      // Don't show error to user - this is background operation
    }
  }

  @override
  void dispose() {
    print('🎬 [FullScreenVideo] Disposing player');
    _videoPlayerController.dispose();
    _chewieController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(
          widget.title ?? 'Video',
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: _errorMessage != null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.white, size: 64),
                  const SizedBox(height: 16),
                  const Text(
                    'Error loading video',
                    style: TextStyle(color: Colors.white, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 32),
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Go Back'),
                  ),
                ],
              )
            : !_isInitialized || _chewieController == null
                ? const CircularProgressIndicator(color: Colors.white)
                : Chewie(controller: _chewieController!),
      ),
    );
  }
}

/// Helper function to show full-screen video
void showFullScreenVideo(
  BuildContext context, {
  required String videoUrl,
  String? title,
}) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (context) => FullScreenVideoPlayer(
        videoUrl: videoUrl,
        title: title,
      ),
    ),
  );
}
