import 'dart:async';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:just_audio/just_audio.dart';
import 'package:logger/logger.dart';
import 'package:permission_handler/permission_handler.dart';
import 'call_service.dart';

/// Handles incoming calls in all app states (foreground, background, terminated)
class CallHandler {
  static final CallHandler _instance = CallHandler._();
  factory CallHandler() => _instance;
  CallHandler._();

  final CallService _callService = CallService();
  final AudioPlayer _ringtonePlayer = AudioPlayer();
  final Logger _logger = Logger();
  
  StreamSubscription<CallEvent?>? _callEventSubscription;
  bool _isInitialized = false;

  /// Initialize call handling
  Future<void> initialize() async {
    if (_isInitialized) {
      _logger.w('⚠️ CallHandler already initialized');
      return;
    }

    _logger.i('🎬 Initializing CallHandler');

    // Request permissions
    await _requestPermissions();

    // Listen to CallKit events
    _callEventSubscription = FlutterCallkitIncoming.onEvent.listen((CallEvent? event) async {
      if (event == null) return;

      _logger.i('📞 CallKit event received: ${event.event}');

      switch (event.event) {
        case Event.actionCallIncoming:
          await _handleCallIncoming(event);
          break;
        case Event.actionCallStart:
          await _handleCallStart(event);
          break;
        case Event.actionCallAccept:
          await _handleCallAccepted(event);
          break;
        case Event.actionCallDecline:
          await _handleCallDeclined(event);
          break;
        case Event.actionCallEnded:
          await _handleCallEnded(event);
          break;
        case Event.actionCallTimeout:
          await _handleCallTimeout(event);
          break;
        case Event.actionCallCallback:
          await _handleCallCallback(event);
          break;
        default:
          _logger.i('ℹ️ Unhandled event: ${event.event}');
      }
    });

    _isInitialized = true;
    _logger.i('✅ CallHandler initialized successfully');
  }

  /// Dispose resources
  Future<void> dispose() async {
    _logger.i('🗑️ Disposing CallHandler');
    await _callEventSubscription?.cancel();
    await _ringtonePlayer.dispose();
    _isInitialized = false;
  }

  /// Show incoming call UI (works in all app states)
  Future<void> showIncomingCall({
    required String callId,
    required String callerName,
    required String callType, // 'audio' or 'video'
    required String callerId,
    String? callerAvatar,
    required String meetingId,
    required String authToken,
  }) async {
    try {
      _logger.i('📲 Showing incoming call: $callId from $callerName');

      final params = CallKitParams(
        id: callId,
        nameCaller: callerName,
        appName: 'ZealChat',
        avatar: callerAvatar,
        handle: callerId,
        type: callType == 'video' ? 1 : 0, // 0 = audio, 1 = video
        duration: 60000, // 60 seconds timeout
        textAccept: 'Accept',
        textDecline: 'Decline',
        missedCallNotification: const NotificationParams(
          showNotification: true,
          isShowCallback: true,
          subtitle: 'Missed call',
          callbackText: 'Call back',
        ),
        extra: <String, dynamic>{
          'meetingId': meetingId,
          'authToken': authToken,
          'callerId': callerId,
          'callType': callType,
        },
        headers: <String, dynamic>{
          'platform': 'flutter',
        },
        android: AndroidParams(
          isCustomNotification: true,
          isShowLogo: false,
          ringtonePath: 'system_ringtone_default',
          backgroundColor: '#0955fa',
          backgroundUrl: 'https://i.pravatar.cc/500',
          actionColor: '#4CAF50',
          textColor: '#ffffff',
          incomingCallNotificationChannelName: 'Incoming Call',
          missedCallNotificationChannelName: 'Missed Call',
          isShowCallID: false,
        ),
        ios: IOSParams(
          iconName: 'CallKitLogo',
          handleType: 'generic',
          supportsVideo: callType == 'video',
          maximumCallGroups: 1,
          maximumCallsPerCallGroup: 1,
          audioSessionMode: 'default',
          audioSessionActive: true,
          audioSessionPreferredSampleRate: 44100.0,
          audioSessionPreferredIOBufferDuration: 0.005,
          supportsDTMF: false,
          supportsHolding: false,
          supportsGrouping: false,
          supportsUngrouping: false,
          ringtonePath: 'system_ringtone_default',
        ),
      );

      await FlutterCallkitIncoming.showCallkitIncoming(params);
      
      _logger.i('✅ Incoming call UI shown');

      // Play ringtone if in foreground
      await _playRingtone();

    } catch (e, stackTrace) {
      _logger.e('❌ Error showing incoming call', error: e, stackTrace: stackTrace);
    }
  }

  /// Show outgoing call UI
  Future<void> showOutgoingCall({
    required String callId,
    required String recipientName,
    required String callType,
    String? recipientAvatar,
  }) async {
    try {
      _logger.i('📤 Showing outgoing call: $callId to $recipientName');

      final params = CallKitParams(
        id: callId,
        nameCaller: recipientName,
        appName: 'ZealChat',
        avatar: recipientAvatar,
        type: callType == 'video' ? 1 : 0,
        duration: 60000,
        extra: <String, dynamic>{
          'callType': callType,
        },
        android: AndroidParams(
          isCustomNotification: true,
          isShowLogo: false,
          ringtonePath: 'system_ringtone_default',
          backgroundColor: '#0955fa',
          actionColor: '#4CAF50',
        ),
        ios: IOSParams(
          iconName: 'CallKitLogo',
          handleType: 'generic',
          supportsVideo: callType == 'video',
        ),
      );

      await FlutterCallkitIncoming.showCallkitIncoming(params);
      _logger.i('✅ Outgoing call UI shown');

    } catch (e, stackTrace) {
      _logger.e('❌ Error showing outgoing call', error: e, stackTrace: stackTrace);
    }
  }

  /// End call UI
  Future<void> endCall(String callId) async {
    try {
      _logger.i('🔚 Ending call UI: $callId');
      
      await FlutterCallkitIncoming.endCall(callId);
      await _stopRingtone();
      
      _logger.i('✅ Call UI ended');

    } catch (e, stackTrace) {
      _logger.e('❌ Error ending call UI', error: e, stackTrace: stackTrace);
    }
  }

  /// End all active calls
  Future<void> endAllCalls() async {
    try {
      _logger.i('🔚 Ending all calls');
      
      await FlutterCallkitIncoming.endAllCalls();
      await _stopRingtone();
      
      _logger.i('✅ All calls ended');

    } catch (e, stackTrace) {
      _logger.e('❌ Error ending all calls', error: e, stackTrace: stackTrace);
    }
  }

  /// Get all active calls
  Future<List<CallEvent>> getActiveCalls() async {
    try {
      final calls = await FlutterCallkitIncoming.activeCalls();
      _logger.i('📋 Active calls: ${calls.length}');
      return calls;
    } catch (e) {
      _logger.e('❌ Error getting active calls', error: e);
      return [];
    }
  }

  /// Handle incoming call event
  Future<void> _handleCallIncoming(CallEvent event) async {
    _logger.i('📥 Incoming call: ${event.body}');
    // This is triggered when the call is first displayed
    // We can use this to update UI or analytics
  }

  /// Handle call start event
  Future<void> _handleCallStart(CallEvent event) async {
    _logger.i('▶️ Call started: ${event.body}');
  }

  /// Handle call accepted
  Future<void> _handleCallAccepted(CallEvent event) async {
    final callId = event.body['id'] as String?;
    if (callId == null) {
      _logger.w('⚠️ Call accepted but no callId found');
      return;
    }

    final extra = event.body['extra'] as Map<String, dynamic>?;
    final meetingId = extra?['meetingId'] as String?;
    // authToken and callType available for navigation if needed
    // final authToken = extra?['authToken'] as String?;
    // final callType = extra?['callType'] as String?;

    _logger.i('✅ Call accepted: $callId');

    // Stop ringtone
    await _stopRingtone();

    // Update call status in Firestore
    await _callService.acceptCall(callId);

    // Update presence
    await _callService.updatePresence(inCall: true, currentCallId: callId);

    // Navigate to call screen
    // This will be handled by the app's navigation logic
    // We'll emit an event or use a navigation service
    _logger.i('🎬 Ready to navigate to call screen with meetingId: $meetingId');

    // You can use a global navigation key or stream to handle navigation
    // For now, we just log it
  }

  /// Handle call declined
  Future<void> _handleCallDeclined(CallEvent event) async {
    final callId = event.body['id'] as String?;
    if (callId == null) {
      _logger.w('⚠️ Call declined but no callId found');
      return;
    }

    _logger.i('❌ Call declined: $callId');

    await _stopRingtone();
    await _callService.declineCall(callId, reason: 'rejected');
    await _callService.updatePresence(inCall: false);
  }

  /// Handle call ended
  Future<void> _handleCallEnded(CallEvent event) async {
    final callId = event.body['id'] as String?;
    if (callId == null) {
      _logger.w('⚠️ Call ended but no callId found');
      return;
    }

    _logger.i('🔚 Call ended: $callId');

    await _stopRingtone();
    await _callService.endCall(callId);
    await _callService.updatePresence(inCall: false);
  }

  /// Handle call timeout
  Future<void> _handleCallTimeout(CallEvent event) async {
    final callId = event.body['id'] as String?;
    if (callId == null) {
      _logger.w('⚠️ Call timeout but no callId found');
      return;
    }

    _logger.i('⏰ Call timeout: $callId');

    await _stopRingtone();
    await _callService.markCallAsMissed(callId);
    await _callService.updatePresence(inCall: false);
  }

  /// Handle call callback (call back from missed call notification)
  Future<void> _handleCallCallback(CallEvent event) async {
    final callId = event.body['id'] as String?;
    _logger.i('🔄 Call callback: $callId');
    
    // User tapped "Call back" on missed call notification
    // You can initiate a new call here
  }

  /// Play ringtone
  Future<void> _playRingtone() async {
    try {
      // Try to play custom ringtone from assets
      try {
        await _ringtonePlayer.setAsset('assets/audio/ringtone.mp3');
      } catch (e) {
        // If custom ringtone not found, use a fallback or skip
        _logger.w('⚠️ Custom ringtone not found, using system ringtone');
        return;
      }

      await _ringtonePlayer.setLoopMode(LoopMode.one);
      await _ringtonePlayer.setVolume(1.0);
      await _ringtonePlayer.play();
      
      _logger.i('🔊 Ringtone playing');
    } catch (e, stackTrace) {
      _logger.e('❌ Error playing ringtone', error: e, stackTrace: stackTrace);
    }
  }

  /// Stop ringtone
  Future<void> _stopRingtone() async {
    try {
      if (_ringtonePlayer.playing) {
        await _ringtonePlayer.stop();
        _logger.i('🔇 Ringtone stopped');
      }
    } catch (e, stackTrace) {
      _logger.e('❌ Error stopping ringtone', error: e, stackTrace: stackTrace);
    }
  }

  /// Request necessary permissions
  Future<void> _requestPermissions() async {
    _logger.i('🔐 Requesting permissions');

    try {
      // Microphone permission (required for audio calls)
      final micStatus = await Permission.microphone.request();
      _logger.i('🎤 Microphone permission: $micStatus');

      // Camera permission (required for video calls)
      final cameraStatus = await Permission.camera.request();
      _logger.i('📹 Camera permission: $cameraStatus');

      // Notification permission (required for incoming calls)
      final notificationStatus = await Permission.notification.request();
      _logger.i('🔔 Notification permission: $notificationStatus');

      // Phone permission (for CallKit on Android)
      if (await Permission.phone.isDenied) {
        final phoneStatus = await Permission.phone.request();
        _logger.i('📞 Phone permission: $phoneStatus');
      }

    } catch (e, stackTrace) {
      _logger.e('❌ Error requesting permissions', error: e, stackTrace: stackTrace);
    }
  }

  /// Check if app has all required permissions
  Future<bool> hasRequiredPermissions() async {
    final micStatus = await Permission.microphone.isGranted;
    final notificationStatus = await Permission.notification.isGranted;
    
    return micStatus && notificationStatus;
  }

  /// Check if app has camera permission (for video calls)
  Future<bool> hasCameraPermission() async {
    return await Permission.camera.isGranted;
  }
}
