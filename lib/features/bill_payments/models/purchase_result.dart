/// Purchase Result Model
/// Response from bill payment purchase operations

class PurchaseResult {
  final bool success;
  final String? transactionId;
  final String? message;
  final String? error;
  final double? amount;
  final double? newBalance;
  final double? zealPointsUsed;
  final double? zealPointDiscount;
  final double? zealPointsEarned;
  final Map<String, dynamic>? metadata;

  PurchaseResult({
    required this.success,
    this.transactionId,
    this.message,
    this.error,
    this.amount,
    this.newBalance,
    this.zealPointsUsed,
    this.zealPointDiscount,
    this.zealPointsEarned,
    this.metadata,
  });

  factory PurchaseResult.fromMap(Map<String, dynamic> map) {
    return PurchaseResult(
      success: map['success'] as bool? ?? false,
      transactionId: map['transaction_id'] as String?,
      message: map['message'] as String?,
      error: map['error'] as String?,
      amount: (map['amount'] as num?)?.toDouble(),
      newBalance: (map['new_balance'] as num?)?.toDouble(),
      zealPointsUsed: (map['zealpoints_used'] as num?)?.toDouble(),
      zealPointDiscount: (map['zealpoint_discount'] as num?)?.toDouble(),
      zealPointsEarned: (map['zealpoints_earned'] as num?)?.toDouble(),
      metadata: map['metadata'] as Map<String, dynamic>?,
    );
  }

  factory PurchaseResult.fromJson(Map<String, dynamic> json) => PurchaseResult.fromMap(json);

  Map<String, dynamic> toMap() {
    return {
      'success': success,
      if (transactionId != null) 'transaction_id': transactionId,
      if (message != null) 'message': message,
      if (error != null) 'error': error,
      if (amount != null) 'amount': amount,
      if (newBalance != null) 'new_balance': newBalance,
      if (zealPointsUsed != null) 'zealpoints_used': zealPointsUsed,
      if (zealPointDiscount != null) 'zealpoint_discount': zealPointDiscount,
      if (zealPointsEarned != null) 'zealpoints_earned': zealPointsEarned,
      if (metadata != null) 'metadata': metadata,
    };
  }

  Map<String, dynamic> toJson() => toMap();

  PurchaseResult copyWith({
    bool? success,
    String? transactionId,
    String? message,
    String? error,
    double? amount,
    double? newBalance,
    double? zealPointsUsed,
    double? zealPointDiscount,
    double? zealPointsEarned,
    Map<String, dynamic>? metadata,
  }) {
    return PurchaseResult(
      success: success ?? this.success,
      transactionId: transactionId ?? this.transactionId,
      message: message ?? this.message,
      error: error ?? this.error,
      amount: amount ?? this.amount,
      newBalance: newBalance ?? this.newBalance,
      zealPointsUsed: zealPointsUsed ?? this.zealPointsUsed,
      zealPointDiscount: zealPointDiscount ?? this.zealPointDiscount,
      zealPointsEarned: zealPointsEarned ?? this.zealPointsEarned,
      metadata: metadata ?? this.metadata,
    );
  }
}
