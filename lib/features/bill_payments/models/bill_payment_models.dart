/**
 * Bill Payment Models
 * 
 * Core data models for bill payment feature:
 * - Mobile networks
 * - Cable providers
 * - Electricity discos
 * - Betting providers
 * - Data plans
 * - Cable packages
 */

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bill_payment_models.freezed.dart';
part 'bill_payment_models.g.dart';

/// Mobile Network Model
@freezed
class MobileNetwork with _$MobileNetwork {
  const factory MobileNetwork({
    required String id,
    required String name,
    required String displayName,
    String? logoUrl,
    String? color,
  }) = _MobileNetwork;

  factory MobileNetwork.fromJson(Map<String, dynamic> json) =>
      _$MobileNetworkFromJson(json);
}

/// Cable TV Provider Model
@freezed
class CableProvider with _$CableProvider {
  const factory CableProvider({
    required String id,
    required String name,
    required String displayName,
    String? logoUrl,
    String? color,
  }) = _CableProvider;

  factory CableProvider.fromJson(Map<String, dynamic> json) =>
      _$CableProviderFromJson(json);
}

/// Electricity Disco Model
@freezed
class ElectricityDisco with _$ElectricityDisco {
  const factory ElectricityDisco({
    required String id,
    required String name,
    required String displayName,
    String? logoUrl,
    String? color,
  }) = _ElectricityDisco;

  factory ElectricityDisco.fromJson(Map<String, dynamic> json) =>
      _$ElectricityDiscoFromJson(json);
}

/// Betting Provider Model
@freezed
class BettingProvider with _$BettingProvider {
  const factory BettingProvider({
    required String id,
    required String name,
    required String displayName,
    String? logoUrl,
    String? color,
  }) = _BettingProvider;

  factory BettingProvider.fromJson(Map<String, dynamic> json) =>
      _$BettingProviderFromJson(json);
}

/// Data Plan Model
@freezed
class DataPlan with _$DataPlan {
  const factory DataPlan({
    required String planId,
    required String name,
    required double amount,
    required String validity,
    required String dataAmount,
    String? network,
  }) = _DataPlan;

  factory DataPlan.fromJson(Map<String, dynamic> json) =>
      _$DataPlanFromJson(json);
}

/// Cable Package Model
@freezed
class CablePackage with _$CablePackage {
  const factory CablePackage({
    required String packageId,
    required String name,
    required double amount,
    required String validity,
    String? provider,
  }) = _CablePackage;

  factory CablePackage.fromJson(Map<String, dynamic> json) =>
      _$CablePackageFromJson(json);
}

/// Customer Validation Result
@freezed
class CustomerValidation with _$CustomerValidation {
  const factory CustomerValidation({
    required bool isValid,
    String? customerName,
    String? customerAddress,
    String? currentPlan,
    String? meterType,
    String? errorMessage,
  }) = _CustomerValidation;

  factory CustomerValidation.fromJson(Map<String, dynamic> json) =>
      _$CustomerValidationFromJson(json);
}

/// Bill Payment Transaction
@freezed
class BillPaymentTransaction with _$BillPaymentTransaction {
  const factory BillPaymentTransaction({
    required String id,
    required String userId,
    required String billType,
    required double amount,
    required String status,
    DateTime? createdAt,
    DateTime? completedAt,
    String? providerRef,
    String? token,
    String? units,
    String? message,
    String? errorMessage,
    // Transaction-specific identifiers
    String? phone,
    String? meterNumber,
    String? smartcard,
    String? customerId,
    Map<String, dynamic>? metadata,
  }) = _BillPaymentTransaction;

  factory BillPaymentTransaction.fromJson(Map<String, dynamic> json) =>
      _$BillPaymentTransactionFromJson(json);
}
