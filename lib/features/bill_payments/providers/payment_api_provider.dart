import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/payment_api_config.dart';

/// Provider for accessing payment API configurations
final paymentApiConfigServiceProvider = Provider<PaymentApiConfigService>((ref) {
  return PaymentApiConfigService();
});

/// Stream provider for all API configurations
final paymentApiConfigsProvider = StreamProvider<List<PaymentApiConfig>>((ref) {
  final service = ref.watch(paymentApiConfigServiceProvider);
  return service.getConfigs();
});

/// Future provider for the active API configuration
final activePaymentApiConfigProvider = FutureProvider<PaymentApiConfig?>((ref) async {
  final service = ref.watch(paymentApiConfigServiceProvider);
  return await service.getActiveConfig();
});

/// Provider for a specific provider's configuration
final paymentProviderConfigProvider = FutureProvider.family<PaymentApiConfig?, PaymentProvider>(
  (ref, provider) async {
    final service = ref.watch(paymentApiConfigServiceProvider);
    return await service.getConfig(provider);
  },
);
