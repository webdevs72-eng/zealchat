import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:logger/logger.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import '../models/call_model.dart';

/// Service for managing LiveKit video/audio calls
/// Integrates with Firebase Cloud Functions for token generation
class LiveKitCallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Logger _logger = Logger();

  // LiveKit server URL (your VPS)
  static const String livekitUrl = 'wss://call.zealmessenger.chat';

  // Current room and participant
  Room? _currentRoom;
  LocalParticipant? get localParticipant => _currentRoom?.localParticipant;
  Room? get currentRoom => _currentRoom;
  
  // Speaker state tracking
  bool _isSpeakerOn = true; // Default to speaker on during calls

  /// Get current user ID
  String get currentUserId => _auth.currentUser!.uid;

  /// Create a new call and get access token
  Future<Map<String, dynamic>> createCall({
    required String conversationId,
    required List<String> recipientIds,
    required String type, // 'audio' or 'video'
    required String initiatorName,
    String? initiatorAvatar,
  }) async {
    print('🎬 [LiveKitCallService.createCall] ENTERED METHOD');
    print('🎬 Parameters: type=$type, recipientIds=$recipientIds, initiatorName=$initiatorName');
    
    try {
      _logger.i('🎬 Creating LiveKit $type call from $initiatorName to ${recipientIds.length} recipient(s)');
      print('🎬 Logger message sent');

      // Determine if group call or P2P
      final bool isGroupCall = recipientIds.length > 1;
      
      // Prepare request parameters
      final Map<String, dynamic> requestData = {
        'callType': type, // Changed from 'type' to 'callType'
      };

      if (isGroupCall) {
        // Group call
        requestData['isGroupCall'] = true;
        requestData['groupId'] = conversationId;
        requestData['groupName'] = initiatorName; // You may want to fetch actual group name
      } else {
        // P2P call
        requestData['calleeId'] = recipientIds.first;
      }

      // Call Firebase Cloud Function to create call
      print('🔧 About to call createCall Cloud Function');
      final result = await _functions.httpsCallable('createCall').call(requestData).timeout(
        Duration(seconds: 30),
        onTimeout: () {
          print('❌ createCall timed out after 30 seconds');
          throw Exception('Cloud Function createCall timed out');
        },
      );

      print('🔧 createCall response received');
      final data = result.data as Map<String, dynamic>;
      print('🔧 Response data: $data');
      
      final callId = data['callId'] as String;
      final roomName = data['roomName'] as String;

      _logger.i('✅ Call created successfully');
      _logger.i('   Call ID: $callId');
      _logger.i('   Room: $roomName');

      // Return call details WITHOUT joining yet
      // Caller will join when callee accepts (via RingingScreen)
      return {
        'callId': callId,
        'roomName': roomName,
        'status': 'ringing',
      };
    } catch (e, stackTrace) {
      _logger.e('❌ Error creating call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Join an existing call
  Future<Map<String, dynamic>> joinCall(String callId) async {
    try {
      _logger.i('📞 Joining call: $callId');

      // Call Firebase Cloud Function to join call
      final result = await _functions.httpsCallable('joinCall').call({
        'callId': callId,
      });

      final data = result.data as Map<String, dynamic>;
      final token = data['token'] as String;
      final roomName = data['roomName'] as String;

      _logger.i('✅ Joined call successfully');
      _logger.i('   Room: $roomName');

      return {
        'callId': callId,
        'token': token,
        'roomName': roomName,
      };
    } catch (e, stackTrace) {
      _logger.e('❌ Error joining call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Connect to LiveKit room
  Future<Room> connectToRoom({
    required String token,
    required String roomName,
    bool enableVideo = true,
    bool enableAudio = true,
  }) async {
    print('🔗 [LiveKitCallService.connectToRoom] START');
    print('🔗 Room: $roomName');
    print('🔗 Server: $livekitUrl');
    print('🔗 Video: $enableVideo, Audio: $enableAudio');
    
    try {
      _logger.i('🔗 Connecting to LiveKit room: $roomName');
      _logger.i('   Server: $livekitUrl');
      _logger.i('   Video: $enableVideo, Audio: $enableAudio');

      // Create room instance
      print('🔗 Creating Room instance...');
      final room = Room();
      print('🔗 Room instance created');

      // Set up event listeners before connecting
      print('🔗 Adding room listener...');
      room.addListener(() => _onRoomStateChanged(room));
      print('🔗 Listener added');

      // Create connection options
      print('🔗 Creating connect options...');
      final connectOptions = ConnectOptions(
        autoSubscribe: true,
        timeouts: const Timeouts(
          connection: Duration(seconds: 45), // Increased from default 15s to 45s
          peerConnection: Duration(seconds: 45), // Increased from default 15s to 45s
          iceRestart: Duration(seconds: 30),
          debounce: Duration(milliseconds: 100), // Required parameter
          publish: Duration(seconds: 30), // Required parameter
          subscribe: Duration(seconds: 30), // Required parameter
        ),
      );

      // Configure audio/video tracks
      final roomOptions = RoomOptions(
        adaptiveStream: true,
        dynacast: true,
        defaultVideoPublishOptions: const VideoPublishOptions(
          videoEncoding: VideoEncoding(
            maxBitrate: 1500000, // 1.5 Mbps
            maxFramerate: 30,
          ),
        ),
        defaultAudioPublishOptions: const AudioPublishOptions(
          audioBitrate: 64000, // 64 Kbps
        ),
      );
      print('🔗 Options created');

      // Connect to room
      print('🔗 Calling room.connect()...');
      await room.connect(
        livekitUrl,
        token,
        connectOptions: connectOptions,
        roomOptions: roomOptions,
      );
      print('✅ room.connect() completed');

      _logger.i('✅ Connected to room: ${room.name}');

      // Enable local camera and microphone
      print('🔗 Enabling local tracks...');
      if (enableVideo) {
        print('🔗 Enabling camera...');
        await room.localParticipant?.setCameraEnabled(true);
        print('✅ Camera enabled');
      }
      if (enableAudio) {
        print('🔗 Enabling microphone...');
        await room.localParticipant?.setMicrophoneEnabled(true);
        print('✅ Microphone enabled');
      }

      _currentRoom = room;
      print('✅ [LiveKitCallService.connectToRoom] COMPLETE');
      return room;
    } catch (e, stackTrace) {
      print('❌ [LiveKitCallService.connectToRoom] ERROR: $e');
      print('Stack trace: $stackTrace');
      _logger.e('❌ Error connecting to room', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Handle room state changes
  void _onRoomStateChanged(Room room) {
    _logger.i('🔄 Room state changed: ${room.connectionState}');

    switch (room.connectionState) {
      case ConnectionState.connected:
        _logger.i('✅ Room connected');
        break;
      case ConnectionState.disconnected:
        _logger.w('⚠️ Room disconnected');
        break;
      case ConnectionState.reconnecting:
        _logger.w('🔄 Room reconnecting...');
        break;
      default:
        break;
    }
  }

  /// End call
  Future<void> endCall(String callId) async {
    try {
      _logger.i('🔚 Ending call: $callId');

      // Disconnect from LiveKit room
      await disconnectFromRoom();

      // End the CallKit/ConnectionService call UI
      try {
        await FlutterCallkitIncoming.endCall(callId);
        _logger.i('✅ CallKit call ended: $callId');
      } catch (callkitError) {
        _logger.w('⚠️ Error ending CallKit call: $callkitError');
        // Continue anyway - the call will still end in Firestore
      }

      // Call Firebase Cloud Function to end call
      await _functions.httpsCallable('endCall').call({
        'callId': callId,
      });

      _logger.i('✅ Call ended successfully');
    } catch (e, stackTrace) {
      _logger.e('❌ Error ending call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Reject incoming call
  Future<void> rejectCall(String callId) async {
    try {
      _logger.i('📵 Rejecting call: $callId');

      // End the CallKit/ConnectionService call UI
      try {
        await FlutterCallkitIncoming.endCall(callId);
        _logger.i('✅ CallKit call ended: $callId');
      } catch (callkitError) {
        _logger.w('⚠️ Error ending CallKit call: $callkitError');
        // Continue anyway - the call will still be rejected in Firestore
      }

      // Call Firebase Cloud Function to reject call
      await _functions.httpsCallable('rejectCall').call({
        'callId': callId,
      });

      _logger.i('✅ Call rejected successfully');
    } catch (e, stackTrace) {
      _logger.e('❌ Error rejecting call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Disconnect from LiveKit room
  Future<void> disconnectFromRoom() async {
    try {
      if (_currentRoom != null) {
        _logger.i('🔌 Disconnecting from room');
        
        await _currentRoom?.disconnect();
        await _currentRoom?.dispose();
        
        _currentRoom = null;
        _logger.i('✅ Disconnected from room');
      }
    } catch (e, stackTrace) {
      _logger.e('❌ Error disconnecting from room', error: e, stackTrace: stackTrace);
    }
  }

  /// Toggle camera on/off
  Future<void> toggleCamera() async {
    try {
      final enabled = localParticipant?.isCameraEnabled() ?? false;
      await localParticipant?.setCameraEnabled(!enabled);
      _logger.i('📷 Camera ${!enabled ? 'enabled' : 'disabled'}');
    } catch (e) {
      _logger.e('❌ Error toggling camera', error: e);
    }
  }

  /// Toggle microphone on/off
  Future<void> toggleMicrophone() async {
    try {
      final enabled = localParticipant?.isMicrophoneEnabled() ?? false;
      await localParticipant?.setMicrophoneEnabled(!enabled);
      _logger.i('🎤 Microphone ${!enabled ? 'enabled' : 'disabled'}');
    } catch (e) {
      _logger.e('❌ Error toggling microphone', error: e);
    }
  }

  /// Switch camera (front/back)
  Future<void> switchCamera() async {
    try {
      final cameraTracks = localParticipant?.videoTrackPublications
          .where((pub) => pub.source == TrackSource.camera);
      
      if (cameraTracks != null && cameraTracks.isNotEmpty) {
        final track = cameraTracks.first.track as LocalVideoTrack;
        // Simply flip to the opposite camera
        await track.setCameraPosition(CameraPosition.back);
        _logger.i('📷 Camera switched');
      }
    } catch (e) {
      _logger.e('❌ Error switching camera', error: e);
    }
  }

  /// Toggle speaker on/off  
  Future<void> toggleSpeaker() async {
    try {
      _logger.i('🔊 Speaker toggle requested');
      
      final room = _currentRoom;
      if (room == null) {
        _logger.w('⚠️ No active room to toggle speaker');
        return;
      }

      // Toggle the state
      _isSpeakerOn = !_isSpeakerOn;
      
      // Set speaker phone
      await Hardware.instance.setSpeakerphoneOn(_isSpeakerOn);
      
      _logger.i('✅ Speaker toggled to: $_isSpeakerOn');
    } catch (e) {
      _logger.e('❌ Error toggling speaker', error: e);
    }
  }

  /// Watch call document for changes
  Stream<CallModel?> watchCall(String callId) {
    _logger.i('👀 Watching call: $callId');

    return _firestore
        .collection('calls')
        .doc(callId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) return null;
      return CallModel.fromFirestore(doc);
    });
  }

  /// Get call by ID
  Future<CallModel?> getCall(String callId) async {
    try {
      final doc = await _firestore.collection('calls').doc(callId).get();

      if (!doc.exists) {
        _logger.w('⚠️ Call $callId not found');
        return null;
      }

      return CallModel.fromFirestore(doc);
    } catch (e, stackTrace) {
      _logger.e('❌ Error getting call', error: e, stackTrace: stackTrace);
      return null;
    }
  }

  /// Check if currently in a call
  bool get isInCall => _currentRoom != null && _currentRoom!.connectionState == ConnectionState.connected;

  /// Dispose resources
  Future<void> dispose() async {
    await disconnectFromRoom();
  }
}
