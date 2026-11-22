import 'package:cloud_firestore/cloud_firestore.dart';

/// ZealPoint balance for a user
class ZealPointBalance {
  final String userId;
  final double balance;
  final double totalEarned;
  final double totalSpent;
  final double totalGifted;
  final double totalRevoked;
  final DateTime lastUpdated;
  final DateTime createdAt;

  ZealPointBalance({
    required this.userId,
    required this.balance,
    required this.totalEarned,
    required this.totalSpent,
    required this.totalGifted,
    required this.totalRevoked,
    required this.lastUpdated,
    required this.createdAt,
  });

  factory ZealPointBalance.fromMap(Map<String, dynamic> map) {
    return ZealPointBalance(
      userId: map['user_id'] as String,
      balance: (map['balance'] as num?)?.toDouble() ?? 0.0,
      totalEarned: (map['total_earned'] as num?)?.toDouble() ?? 0.0,
      totalSpent: (map['total_spent'] as num?)?.toDouble() ?? 0.0,
      totalGifted: (map['total_gifted'] as num?)?.toDouble() ?? 0.0,
      totalRevoked: (map['total_revoked'] as num?)?.toDouble() ?? 0.0,
      lastUpdated: (map['last_updated'] as Timestamp).toDate(),
      createdAt: (map['created_at'] as Timestamp).toDate(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'user_id': userId,
      'balance': balance,
      'total_earned': totalEarned,
      'total_spent': totalSpent,
      'total_gifted': totalGifted,
      'total_revoked': totalRevoked,
      'last_updated': Timestamp.fromDate(lastUpdated),
      'created_at': Timestamp.fromDate(createdAt),
    };
  }

  ZealPointBalance copyWith({
    String? userId,
    double? balance,
    double? totalEarned,
    double? totalSpent,
    double? totalGifted,
    double? totalRevoked,
    DateTime? lastUpdated,
    DateTime? createdAt,
  }) {
    return ZealPointBalance(
      userId: userId ?? this.userId,
      balance: balance ?? this.balance,
      totalEarned: totalEarned ?? this.totalEarned,
      totalSpent: totalSpent ?? this.totalSpent,
      totalGifted: totalGifted ?? this.totalGifted,
      totalRevoked: totalRevoked ?? this.totalRevoked,
      lastUpdated: lastUpdated ?? this.lastUpdated,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}
