/// Transfer Result Model
/// 
/// Represents the result of a completed bank transfer

class TransferResult {
  final bool success;
  final String transactionId;
  final String? transId;
  final String reference;
  final double amount;
  final double totalDeduction;
  final double adminFee;
  final double payscribeFee;
  final double newBalance;
  final TransferRecipient recipient;
  final DateTime timestamp;

  TransferResult({
    required this.success,
    required this.transactionId,
    this.transId,
    required this.reference,
    required this.amount,
    required this.totalDeduction,
    required this.adminFee,
    required this.payscribeFee,
    required this.newBalance,
    required this.recipient,
    required this.timestamp,
  });

  factory TransferResult.fromJson(Map<String, dynamic> json) {
    return TransferResult(
      success: json['success'] as bool? ?? false,
      transactionId: json['transactionId'] as String? ?? '',
      transId: json['transId'] as String?,
      reference: json['reference'] as String? ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0.0,
      totalDeduction: (json['totalDeduction'] as num?)?.toDouble() ?? 0.0,
      adminFee: (json['adminFee'] as num?)?.toDouble() ?? 0.0,
      payscribeFee: (json['payscribeFee'] as num?)?.toDouble() ?? 0.0,
      newBalance: (json['newBalance'] as num?)?.toDouble() ?? 0.0,
      recipient: TransferRecipient.fromJson(
        json['recipient'] as Map<String, dynamic>? ?? {},
      ),
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'transactionId': transactionId,
      if (transId != null) 'transId': transId,
      'reference': reference,
      'amount': amount,
      'totalDeduction': totalDeduction,
      'adminFee': adminFee,
      'payscribeFee': payscribeFee,
      'newBalance': newBalance,
      'recipient': recipient.toJson(),
      'timestamp': timestamp.toIso8601String(),
    };
  }
}

class TransferRecipient {
  final String accountNumber;
  final String accountName;
  final String bankName;

  TransferRecipient({
    required this.accountNumber,
    required this.accountName,
    required this.bankName,
  });

  factory TransferRecipient.fromJson(Map<String, dynamic> json) {
    return TransferRecipient(
      accountNumber: json['accountNumber'] as String? ?? '',
      accountName: json['accountName'] as String? ?? '',
      bankName: json['bankName'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'accountNumber': accountNumber,
      'accountName': accountName,
      'bankName': bankName,
    };
  }
}
