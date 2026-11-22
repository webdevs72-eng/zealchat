import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:logger/logger.dart';
import '../models/call_model.dart';

/// Service for managing voice and video calls
class CallService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final Logger _logger = Logger();

  /// Get current user ID
  String get currentUserId => _auth.currentUser!.uid;

  /// Initiate a call (audio or video)
  /// Uses Jitsi Meet by default (sdkType: 'jitsi')
  Future<String> initiateCall({
    required String conversationId,
    required List<String> recipientIds,
    required String type, // 'audio' or 'video'
    required String initiatorName,
    String? initiatorAvatar,
    String? initiatorPhone,
    String sdkType = 'jitsi', // Default to Jitsi ('jitsi' or 'hms')
  }) async {
    try {
      final initiatorId = currentUserId;
      _logger.i('🎬 Initiating $type call from $initiatorName to ${recipientIds.length} recipient(s)');
      _logger.i('   SDK: $sdkType');

      // Create call document
      final callRef = _firestore.collection('calls').doc();
      final callId = callRef.id;

      // Generate room ID for Jitsi (HMS uses Cloud Function)
      final roomId = sdkType == 'jitsi' 
          ? 'zealchat_${callId}_${DateTime.now().millisecondsSinceEpoch}'
          : '';

      // Build participants map based on SDK type
      final participants = <String, dynamic>{};
      
      // Add all recipients
      for (final userId in recipientIds) {
        participants[userId] = sdkType == 'jitsi'
          ? {
              'status': 'ringing',
              'jwtToken': null,
              'roomId': roomId,
              'role': 'guest',
              'joinedAt': null,
              'leftAt': null,
            }
          : {
              'status': 'ringing',
              'authToken': null,
              'roomId': null,
              'role': 'guest',
              'joinedAt': null,
              'leftAt': null,
            };
      }

      // Add initiator (as host for Jitsi)
      participants[initiatorId] = sdkType == 'jitsi'
        ? {
            'status': 'ringing',
            'jwtToken': null,
            'roomId': roomId,
            'role': 'host',
            'joinedAt': null,
            'leftAt': null,
          }
        : {
            'status': 'ringing',
            'authToken': null,
            'roomId': null,
            'role': 'host',
            'joinedAt': null,
            'leftAt': null,
          };

      // Create call in Firestore
      await callRef.set({
        'meetingId': sdkType == 'jitsi' ? roomId : '', // Jitsi: roomId, HMS: filled by Cloud Function
        'roomId': sdkType == 'jitsi' ? roomId : '',
        'type': type,
        'callType': recipientIds.length == 1 ? 'one_to_one' : 'group',
        'initiatorId': initiatorId,
        'initiatorName': initiatorName,
        'initiatorAvatar': initiatorAvatar,
        'initiatorPhone': initiatorPhone,
        'conversationId': conversationId,
        'participants': participants,
        'status': sdkType == 'jitsi' ? 'initiating' : 'initiating',
        'createdAt': FieldValue.serverTimestamp(),
        'startedAt': null,
        'endedAt': null,
        'duration': null,
        'platform': Platform.isAndroid ? 'android' : 'ios',
        'appVersion': '1.0.0',
        'sdkType': sdkType, // IMPORTANT: Identifies which SDK to use
      });

      _logger.i('✅ Call document created: $callId (SDK: $sdkType)');
      if (sdkType == 'jitsi') {
        _logger.i('   Room ID: $roomId');
      }

      // Write to RTDB for real-time signaling
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'ringing',
        'userId': initiatorId,
        'timestamp': ServerValue.timestamp,
      });

      _logger.i('✅ Call initiated successfully: $callId');
      return callId;

    } catch (e, stackTrace) {
      _logger.e('❌ Error initiating call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Accept an incoming call
  Future<void> acceptCall(String callId) async {
    try {
      final userId = currentUserId;
      _logger.i('📞 User $userId accepting call $callId');

      // Update Firestore
      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.status': 'accepted',
        'participants.$userId.joinedAt': FieldValue.serverTimestamp(),
      });

      // Write to RTDB for real-time signaling
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'accepted',
        'userId': userId,
        'timestamp': ServerValue.timestamp,
      });

      _logger.i('✅ Call accepted: $callId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error accepting call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Decline an incoming call
  Future<void> declineCall(String callId, {String? reason}) async {
    try {
      final userId = currentUserId;
      _logger.i('📵 User $userId declining call $callId (reason: ${reason ?? "none"})');

      // Update Firestore
      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.status': 'declined',
      });

      // Write to RTDB
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'declined',
        'userId': userId,
        'timestamp': ServerValue.timestamp,
        'metadata': {
          'reason': reason ?? 'rejected',
        },
      });

      _logger.i('✅ Call declined: $callId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error declining call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// End an active call
  Future<void> endCall(String callId) async {
    try {
      final userId = currentUserId;
      _logger.i('🔚 User $userId ending call $callId');

      // Update Firestore
      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.leftAt': FieldValue.serverTimestamp(),
      });

      // Write to RTDB
      await _rtdb.ref('call_events/$callId').push().set({
        'event': 'ended',
        'userId': userId,
        'timestamp': ServerValue.timestamp,
      });

      _logger.i('✅ Call ended: $callId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error ending call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Mark call as missed (used by timeout)
  Future<void> markCallAsMissed(String callId) async {
    try {
      final userId = currentUserId;
      _logger.i('⏰ Marking call $callId as missed for user $userId');

      await _firestore.collection('calls').doc(callId).update({
        'participants.$userId.status': 'missed',
      });

      _logger.i('✅ Call marked as missed: $callId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error marking call as missed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Update call to active status (when first participant joins)
  Future<void> markCallAsActive(String callId) async {
    try {
      _logger.i('▶️ Marking call $callId as active');

      final callDoc = await _firestore.collection('calls').doc(callId).get();
      final callData = callDoc.data();

      // Only update if not already active
      if (callData?['status'] != 'active') {
        await _firestore.collection('calls').doc(callId).update({
          'status': 'active',
          'startedAt': callData?['startedAt'] ?? FieldValue.serverTimestamp(),
        });
      }

      _logger.i('✅ Call marked as active: $callId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error marking call as active', error: e, stackTrace: stackTrace);
      rethrow;
    }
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

  /// Listen to call state changes (for real-time updates)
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

  /// Listen to call events from RTDB (real-time signaling)
  Stream<DatabaseEvent> watchCallEvents(String callId) {
    _logger.i('👀 Watching call events from RTDB: $callId');
    
    return _rtdb.ref('call_events/$callId').onChildAdded;
  }

  /// Get call history for a conversation
  Future<List<CallModel>> getCallHistory(String conversationId, {int limit = 50}) async {
    try {
      _logger.i('📋 Getting call history for conversation: $conversationId');

      final snapshot = await _firestore
          .collection('calls')
          .where('conversationId', isEqualTo: conversationId)
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final calls = snapshot.docs
          .map((doc) => CallModel.fromFirestore(doc))
          .toList();

      _logger.i('✅ Retrieved ${calls.length} calls');
      return calls;

    } catch (e, stackTrace) {
      _logger.e('❌ Error getting call history', error: e, stackTrace: stackTrace);
      return [];
    }
  }

  /// Get all calls for current user (recent calls screen)
  Future<List<CallModel>> getMyRecentCalls({int limit = 50}) async {
    final userId = currentUserId; // Define at method scope
    try {
      _logger.i('📋 Getting recent calls for user: $userId');

      final snapshot = await _firestore
          .collection('calls')
          .where('participants.$userId', isNotEqualTo: null)
          .orderBy('participants.$userId')
          .orderBy('createdAt', descending: true)
          .limit(limit)
          .get();

      final calls = snapshot.docs
          .map((doc) => CallModel.fromFirestore(doc))
          .where((call) => call.hasParticipant(userId))
          .toList();

      _logger.i('✅ Retrieved ${calls.length} recent calls');
      return calls;

    } catch (e, stackTrace) {
      _logger.e('❌ Error getting recent calls', error: e, stackTrace: stackTrace);
      
      // Fallback: query without compound index (less efficient)
      try {
        _logger.w('⚠️ Attempting fallback query without compound index');
        
        final allCalls = await _firestore
            .collection('calls')
            .orderBy('createdAt', descending: true)
            .limit(200)
            .get();

        final myCalls = allCalls.docs
            .map((doc) => CallModel.fromFirestore(doc))
            .where((call) => call.hasParticipant(userId))
            .take(limit)
            .toList();

        _logger.i('✅ Retrieved ${myCalls.length} recent calls (fallback)');
        return myCalls;

      } catch (fallbackError) {
        _logger.e('❌ Fallback query also failed', error: fallbackError);
        return [];
      }
    }
  }

  /// Check if user is currently in a call
  Future<CallModel?> getCurrentActiveCall() async {
    try {
      final userId = currentUserId;

      final snapshot = await _firestore
          .collection('calls')
          .where('participants.$userId.status', isEqualTo: 'accepted')
          .where('status', isEqualTo: 'active')
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) return null;

      return CallModel.fromFirestore(snapshot.docs.first);

    } catch (e) {
      _logger.e('❌ Error checking active call', error: e);
      return null;
    }
  }

  /// Update user presence in RTDB
  Future<void> updatePresence({required bool inCall, String? currentCallId}) async {
    try {
      final userId = currentUserId;

      await _rtdb.ref('user_presence/$userId').set({
        'online': true,
        'lastSeen': ServerValue.timestamp,
        'currentCallId': currentCallId,
        'inCall': inCall,
      });

      _logger.i('✅ Updated presence: inCall=$inCall, callId=$currentCallId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error updating presence', error: e, stackTrace: stackTrace);
    }
  }

  /// Listen to user presence
  Stream<DatabaseEvent> watchUserPresence(String userId) {
    return _rtdb.ref('user_presence/$userId').onValue;
  }

  /// Delete a call (admin only, for testing)
  Future<void> deleteCall(String callId) async {
    try {
      _logger.w('🗑️ Deleting call: $callId');

      // Delete from Firestore
      await _firestore.collection('calls').doc(callId).delete();

      // Delete from RTDB
      await _rtdb.ref('call_events/$callId').remove();

      _logger.i('✅ Call deleted: $callId');

    } catch (e, stackTrace) {
      _logger.e('❌ Error deleting call', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Clean up old call events from RTDB (older than 24 hours)
  Future<void> cleanupOldCallEvents() async {
    try {
      _logger.i('🧹 Cleaning up old call events from RTDB');

      final oneDayAgo = DateTime.now().subtract(const Duration(days: 1)).millisecondsSinceEpoch;

      final snapshot = await _rtdb.ref('call_events').get();
      
      if (!snapshot.exists) {
        _logger.i('✅ No call events to clean up');
        return;
      }

      final data = snapshot.value as Map<dynamic, dynamic>?;
      if (data == null) return;

      int deletedCount = 0;

      for (final callId in data.keys) {
        final callEvents = data[callId] as Map<dynamic, dynamic>?;
        if (callEvents == null) continue;

        bool shouldDelete = true;
        
        for (final event in callEvents.values) {
          final timestamp = (event as Map<dynamic, dynamic>)['timestamp'] as int?;
          if (timestamp != null && timestamp > oneDayAgo) {
            shouldDelete = false;
            break;
          }
        }

        if (shouldDelete) {
          await _rtdb.ref('call_events/$callId').remove();
          deletedCount++;
        }
      }

      _logger.i('✅ Cleaned up $deletedCount old call events');

    } catch (e, stackTrace) {
      _logger.e('❌ Error cleaning up call events', error: e, stackTrace: stackTrace);
    }
  }
}
