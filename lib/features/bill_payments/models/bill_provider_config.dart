/**
 * Bill Provider Configuration Model
 * 
 * Model for payment API provider configuration
 * Used by admin to switch between providers
 */

import 'package:freezed_annotation/freezed_annotation.dart';

part 'bill_provider_config.freezed.dart';
part 'bill_provider_config.g.dart';

/// Payment Provider Enum
enum PaymentProvider {
  payscribe,
  vtung;

  String get displayName {
    switch (this) {
      case PaymentProvider.payscribe:
        return 'Payscribe';
      case PaymentProvider.vtung:
        return 'VTU.ng (Draft)';
    }
  }
}

/// API Environment Enum
enum ApiEnvironment {
  sandbox,
  production;

  String get displayName {
    switch (this) {
      case ApiEnvironment.sandbox:
        return 'Sandbox (Test)';
      case ApiEnvironment.production:
        return 'Production (Live)';
    }
  }
}

/// Payment API Configuration Model
@freezed
class PaymentApiConfig with _$PaymentApiConfig {
  const factory PaymentApiConfig({
    required String provider,
    required bool isEnabled,
    required bool isActive,
    required String environment,
    required String apiKey,
    String? secretKey,
    String? publicKey,
    required String sandboxBaseUrl,
    required String productionBaseUrl,
    DateTime? lastTested,
    bool? testPassed,
    String? testMessage,
  }) = _PaymentApiConfig;

  factory PaymentApiConfig.fromJson(Map<String, dynamic> json) =>
      _$PaymentApiConfigFromJson(json);
}

/// Extension for easy checks
extension PaymentApiConfigX on PaymentApiConfig {
  bool get isSandbox => environment == 'sandbox';
  bool get isProduction => environment == 'production';
  
  String get currentBaseUrl => 
      isProduction ? productionBaseUrl : sandboxBaseUrl;
  
  bool get hasSecretKey => secretKey != null && secretKey!.isNotEmpty;
  bool get hasPublicKey => publicKey != null && publicKey!.isNotEmpty;
  
  bool get isFullyConfigured {
    if (apiKey.isEmpty) return false;
    
    // Payscribe requires public and secret keys
    if (provider == 'payscribe' && (!hasPublicKey || !hasSecretKey)) {
      return false;
    }
    
    // VTU.ng requires secret key
    if (provider == 'vtung' && !hasSecretKey) {
      return false;
    }
    
    return true;
  }
}
