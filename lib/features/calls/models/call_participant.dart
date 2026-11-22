import 'package:cloud_firestore/cloud_firestore.dart';

/// Represents a participant in a call
class CallParticipant {
  final String? authToken;
  final String status; // 'ringing', 'accepted', 'declined', 'missed', 'ended'
  final DateTime? joinedAt;
  final DateTime? leftAt;

  CallParticipant({
    this.authToken,
    required this.status,
    this.joinedAt,
    this.leftAt,
  });

  factory CallParticipant.fromMap(Map<String, dynamic> map) {
    return CallParticipant(
      authToken: map['authToken'] as String?,
      status: map['status'] as String? ?? 'ringing',
      joinedAt: map['joinedAt'] != null 
          ? (map['joinedAt'] as Timestamp).toDate()
          : null,
      leftAt: map['leftAt'] != null 
          ? (map['leftAt'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'authToken': authToken,
      'status': status,
      'joinedAt': joinedAt,
      'leftAt': leftAt,
    };
  }

  /// Alias for authToken (for Jitsi compatibility)
  String? get jwtToken => authToken;

  CallParticipant copyWith({
    String? authToken,
    String? status,
    DateTime? joinedAt,
    DateTime? leftAt,
  }) {
    return CallParticipant(
      authToken: authToken ?? this.authToken,
      status: status ?? this.status,
      joinedAt: joinedAt ?? this.joinedAt,
      leftAt: leftAt ?? this.leftAt,
    );
  }

  @override
  String toString() {
    return 'CallParticipant(status: $status, authToken: ${authToken != null ? "***" : "null"}, joinedAt: $joinedAt, leftAt: $leftAt)';
  }
}
