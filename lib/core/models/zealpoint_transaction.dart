import 'package:cloud_firestore/cloud_firestore.dart';

enum ZealPointTransactionType {
  earned,
  spent,
  redeemed,
  gifted,
  revoked,
  refunded,
  expired,
}

class ZealPointTransaction {
  final String id;
  final String userId;
  final ZealPointTransactionType type;
  final double amount;
  final double balanceBefore;
  final double balanceAfter;
  final String? billType;
  final String? billTransactionId;
  final double? billAmount;
  final String? adminId;
  final String? adminNote;
  final String description;
  final DateTime createdAt;
  final Map<String, dynamic>? metadata;

  ZealPointTransaction({
    required this.id,
    required this.userId,
    required this.type,
    required this.amount,
    required this.balanceBefore,
    required this.balanceAfter,
    this.billType,
    this.billTransactionId,
    this.billAmount,
    this.adminId,
    this.adminNote,
    required this.description,
    required this.createdAt,
    this.metadata,
  });

  factory ZealPointTransaction.fromMap(String id, Map<String, dynamic> map) {
    return ZealPointTransaction(
      id: id,
      userId: map['user_id'] as String,
      type: _parseTransactionType(map['type'] as String),
      amount: (map['amount'] as num).toDouble(),
      balanceBefore: (map['balance_before'] as num).toDouble(),
      balanceAfter: (map['balance_after'] as num).toDouble(),
      billType: map['bill_type'] as String?,
      billTransactionId: map['bill_transaction_id'] as String?,
      billAmount: (map['bill_amount'] as num?)?.toDouble(),
      adminId: map['admin_id'] as String?,
      adminNote: map['admin_note'] as String?,
      description: map['description'] as String,
      createdAt: (map['created_at'] as Timestamp).toDate(),
      metadata: map['metadata'] as Map<String, dynamic>?,
    );
  }

  static ZealPointTransactionType _parseTransactionType(String type) {
    switch (type) {
      case 'earned':
        return ZealPointTransactionType.earned;
      case 'spent':
      case 'redeemed':
        return ZealPointTransactionType.redeemed;
      case 'gifted':
        return ZealPointTransactionType.gifted;
      case 'revoked':
        return ZealPointTransactionType.revoked;
      case 'refunded':
        return ZealPointTransactionType.refunded;
      case 'expired':
        return ZealPointTransactionType.expired;
      default:
        return ZealPointTransactionType.earned;
    }
  }

  String get typeString {
    switch (type) {
      case ZealPointTransactionType.earned:
        return 'Earned';
      case ZealPointTransactionType.spent:
        return 'Spent';
      case ZealPointTransactionType.redeemed:
        return 'Redeemed';
      case ZealPointTransactionType.gifted:
        return 'Gifted';
      case ZealPointTransactionType.revoked:
        return 'Revoked';
      case ZealPointTransactionType.refunded:
        return 'Refunded';
      case ZealPointTransactionType.expired:
        return 'Expired';
    }
  }

  bool get isPositive =>
      type == ZealPointTransactionType.earned ||
      type == ZealPointTransactionType.gifted ||
      type == ZealPointTransactionType.refunded;

  bool get isNegative =>
      type == ZealPointTransactionType.spent ||
      type == ZealPointTransactionType.redeemed ||
      type == ZealPointTransactionType.revoked ||
      type == ZealPointTransactionType.expired;
}
