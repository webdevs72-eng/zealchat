/**
 * Purchase Result Model
 * 
 * Standardized result format for all bill payment purchases
 */

import 'package:freezed_annotation/freezed_annotation.dart';

part 'purchase_result.freezed.dart';
part 'purchase_result.g.dart';

@freezed
class BillPaymentResult with _$BillPaymentResult {
  const factory BillPaymentResult.success({
    required String transactionId,
    required String message,
    String? transactionRef,
    String? providerRef,
    String? token,
    String? units,
    int? pointsEarned,
    Map<String, dynamic>? metadata,
  }) = BillPaymentSuccess;

  const factory BillPaymentResult.pending({
    required String transactionId,
    required String message,
    String? transactionRef,
    String? providerRef,
  }) = BillPaymentPending;

  const factory BillPaymentResult.failed({
    required String message,
    String? transactionId,
    String? errorCode,
    Map<String, dynamic>? metadata,
  }) = BillPaymentFailed;

  factory BillPaymentResult.fromJson(Map<String, dynamic> json) =>
      _$BillPaymentResultFromJson(json);
}

/// Extension methods for easy checks
extension BillPaymentResultX on BillPaymentResult {
  bool get isSuccess => this is BillPaymentSuccess;
  bool get isPending => this is BillPaymentPending;
  bool get isFailed => this is BillPaymentFailed;

  String get displayMessage {
    return when(
      success: (_, message, __, ___, ____, _____, ______, _______) => message,
      pending: (_, message, __, ___) => message,
      failed: (message, _, __, ___) => message,
    );
  }

  String? get transactionIdOrNull {
    return when(
      success: (transactionId, _, __, ___, ____, _____, ______, _______) =>
          transactionId,
      pending: (transactionId, _, __, ___) => transactionId,
      failed: (_, transactionId, __, ___) => transactionId,
    );
  }
}
