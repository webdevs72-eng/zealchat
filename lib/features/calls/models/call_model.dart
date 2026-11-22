import 'package:cloud_firestore/cloud_firestore.dart';
import 'call_participant.dart';

/// Represents a voice or video call
class CallModel {
  final String callId;
  final String meetingId;
  final String type; // 'audio' or 'video'
  final String callType; // 'one_to_one' or 'group'
  final String initiatorId;
  final String initiatorName;
  final String? initiatorAvatar;
  final String? initiatorPhone; // Add phone number for contact resolution
  final String conversationId;
  final Map<String, CallParticipant> participants;
  final String status; // 'initiating', 'ringing', 'active', 'ended', 'missed', 'rejected'
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? endedAt;
  final int? duration; // in seconds
  final String? platform;
  final String? appVersion;

  CallModel({
    required this.callId,
    required this.meetingId,
    required this.type,
    required this.callType,
    required this.initiatorId,
    required this.initiatorName,
    this.initiatorAvatar,
    this.initiatorPhone,
    required this.conversationId,
    required this.participants,
    required this.status,
    required this.createdAt,
    this.startedAt,
    this.endedAt,
    this.duration,
    this.platform,
    this.appVersion,
  });

  /// Create from Firestore document
  factory CallModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return CallModel(
      callId: doc.id,
      meetingId: data['meetingId'] as String? ?? '',
      type: data['type'] as String? ?? 'audio',
      callType: data['callType'] as String? ?? 'one_to_one',
      initiatorId: data['initiatorId'] as String? ?? '',
      initiatorName: data['initiatorName'] as String? ?? '',
      initiatorAvatar: data['initiatorAvatar'] as String?,
      initiatorPhone: data['initiatorPhone'] as String?,
      conversationId: data['conversationId'] as String? ?? '',
      participants: _parseParticipants(data['participants']),
      status: data['status'] as String? ?? 'initiating',
      createdAt: _parseTimestamp(data['createdAt']),
      startedAt: _parseTimestamp(data['startedAt']),
      endedAt: _parseTimestamp(data['endedAt']),
      duration: data['duration'] as int?,
      platform: data['platform'] as String?,
      appVersion: data['appVersion'] as String?,
    );
  }

  /// Parse participants map from Firestore
  static Map<String, CallParticipant> _parseParticipants(dynamic data) {
    if (data == null) return {};
    
    final participantsMap = data as Map<String, dynamic>;
    return participantsMap.map(
      (key, value) => MapEntry(
        key,
        CallParticipant.fromMap(value as Map<String, dynamic>),
      ),
    );
  }

  /// Parse timestamp from Firestore
  static DateTime _parseTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    if (timestamp is Timestamp) return timestamp.toDate();
    if (timestamp is DateTime) return timestamp;
    return DateTime.now();
  }

  /// Convert to map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'meetingId': meetingId,
      'type': type,
      'callType': callType,
      'initiatorId': initiatorId,
      'initiatorName': initiatorName,
      'initiatorAvatar': initiatorAvatar,
      'conversationId': conversationId,
      'participants': participants.map((key, value) => MapEntry(key, value.toMap())),
      'status': status,
      'createdAt': FieldValue.serverTimestamp(),
      'startedAt': startedAt,
      'endedAt': endedAt,
      'duration': duration,
      'platform': platform,
      'appVersion': appVersion,
    };
  }

  /// Check if call is active
  bool get isActive => status == 'active' || status == 'ringing';

  /// Check if call has ended
  bool get hasEnded => status == 'ended' || status == 'missed' || status == 'rejected';

  /// Alias for meetingId (for Jitsi compatibility)
  String get roomId => meetingId;

  /// Get list of participant IDs (excluding initiator)
  List<String> get recipientIds {
    return participants.keys
        .where((id) => id != initiatorId)
        .toList();
  }

  /// Get participant by user ID
  CallParticipant? getParticipant(String userId) {
    return participants[userId];
  }

  /// Get formatted duration string
  String get formattedDuration {
    if (duration == null) return '0:00';
    
    final minutes = duration! ~/ 60;
    final seconds = duration! % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  /// Check if user is part of this call
  bool hasParticipant(String userId) {
    return participants.containsKey(userId);
  }

  /// Check if all recipients have declined
  bool get allDeclined {
    return recipientIds.every((id) {
      final participant = participants[id];
      return participant?.status == 'declined';
    });
  }

  /// Check if at least one recipient accepted
  bool get anyAccepted {
    return recipientIds.any((id) {
      final participant = participants[id];
      return participant?.status == 'accepted';
    });
  }

  /// Copy with updated fields
  CallModel copyWith({
    String? callId,
    String? meetingId,
    String? type,
    String? callType,
    String? initiatorId,
    String? initiatorName,
    String? initiatorAvatar,
    String? initiatorPhone,
    String? conversationId,
    Map<String, CallParticipant>? participants,
    String? status,
    DateTime? createdAt,
    DateTime? startedAt,
    DateTime? endedAt,
    int? duration,
    String? platform,
    String? appVersion,
  }) {
    return CallModel(
      callId: callId ?? this.callId,
      meetingId: meetingId ?? this.meetingId,
      type: type ?? this.type,
      callType: callType ?? this.callType,
      initiatorId: initiatorId ?? this.initiatorId,
      initiatorName: initiatorName ?? this.initiatorName,
      initiatorAvatar: initiatorAvatar ?? this.initiatorAvatar,
      initiatorPhone: initiatorPhone ?? this.initiatorPhone,
      conversationId: conversationId ?? this.conversationId,
      participants: participants ?? this.participants,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      startedAt: startedAt ?? this.startedAt,
      endedAt: endedAt ?? this.endedAt,
      duration: duration ?? this.duration,
      platform: platform ?? this.platform,
      appVersion: appVersion ?? this.appVersion,
    );
  }

  @override
  String toString() {
    return 'CallModel(callId: $callId, type: $type, status: $status, initiator: $initiatorName, participants: ${participants.length})';
  }
}
