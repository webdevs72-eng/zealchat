/**
 * Transaction Models
 * 
 * Models for bill payment transactions and results
 */

import 'package:freezed_annotation/freezed_annotation.dart';

part 'transaction_models.freezed.dart';
part 'transaction_models.g.dart';

/// Purchase Result Model
@freezed
class PurchaseResult with _$PurchaseResult {
  const factory PurchaseResult({
    required bool success,
    required String transactionId,
    String? transactionRef,
    String? providerRef,
    required String status,
    required String message,
    String? token,
    String? units,
    int? pointsEarned,
    String? errorMessage,
  }) = _PurchaseResult;

  factory PurchaseResult.fromJson(Map<String, dynamic> json) =>
      _$PurchaseResultFromJson(json);
}

/// Transaction Status Enum
enum TransactionStatus {
  pending,
  processing,
  completed,
  failed;

  String get displayName {
    switch (this) {
      case TransactionStatus.pending:
        return 'Pending';
      case TransactionStatus.processing:
        return 'Processing';
      case TransactionStatus.completed:
        return 'Completed';
      case TransactionStatus.failed:
        return 'Failed';
    }
  }

  bool get isSuccessful => this == TransactionStatus.completed;
  bool get isFailed => this == TransactionStatus.failed;
  bool get isPending => this == TransactionStatus.pending || this == TransactionStatus.processing;
}

/// Bill Type Enum
enum BillType {
  airtime,
  data,
  cable,
  electricity,
  betting;

  String get displayName {
    switch (this) {
      case BillType.airtime:
        return 'Airtime';
      case BillType.data:
        return 'Data';
      case BillType.cable:
        return 'Cable TV';
      case BillType.electricity:
        return 'Electricity';
      case BillType.betting:
        return 'Betting';
    }
  }

  String get icon {
    switch (this) {
      case BillType.airtime:
        return '📱';
      case BillType.data:
        return '📶';
      case BillType.cable:
        return '📺';
      case BillType.electricity:
        return '⚡';
      case BillType.betting:
        return '🎲';
    }
  }
}

/// Meter Type Enum
enum MeterType {
  prepaid,
  postpaid;

  String get displayName {
    switch (this) {
      case MeterType.prepaid:
        return 'Prepaid';
      case MeterType.postpaid:
        return 'Postpaid';
    }
  }
}
