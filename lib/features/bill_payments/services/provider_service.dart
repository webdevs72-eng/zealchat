/**
 * Provider Service
 * 
 * Service for fetching products and validating customers
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/railway_api_service.dart';
import '../models/bill_payment_models.dart';

class ProviderService {
  final RailwayApiService _api = RailwayApiService();

  /// Fetch Data Plans for a network
  Future<List<DataPlan>> fetchDataPlans(String network) async {
    try {
      print('📊 Fetching data plans for $network');

      final result = await _api.call('bills/getDataPlans', data: {'network': network});

      final plansList = result['plans'] as List;

      final plans = plansList
          .map((plan) => DataPlan.fromJson(plan as Map<String, dynamic>))
          .toList();

      print('✅ Fetched ${plans.length} data plans');

      return plans;
    } on RailwayApiException catch (e) {
      print('❌ Error fetching data plans: ${e.message}');
      throw Exception(_formatError(e));
    } catch (e) {
      print('❌ Unexpected error: $e');
      throw Exception('Failed to fetch data plans. Please try again.');
    }
  }

  /// Fetch Cable TV Plans for a provider
  Future<List<CablePackage>> fetchCablePlans(String provider) async {
    try {
      print('📺 Fetching cable plans for $provider');

      final result = await _api.call('bills/getCablePlans', data: {'provider': provider});

      final plansList = result['plans'] as List;

      final plans = plansList
          .map((plan) => CablePackage.fromJson(plan as Map<String, dynamic>))
          .toList();

      print('✅ Fetched ${plans.length} cable plans');

      return plans;
    } on RailwayApiException catch (e) {
      print('❌ Error fetching cable plans: ${e.message}');
      throw Exception(_formatError(e));
    } catch (e) {
      print('❌ Unexpected error: $e');
      throw Exception('Failed to fetch cable plans. Please try again.');
    }
  }

  /// Validate Customer (Electricity Meter or Cable Smartcard)
  Future<CustomerValidation> validateCustomer({
    required String serviceType,
    required String identifier,
    required String provider,
  }) async {
    try {
      print('🔍 Validating customer: $serviceType - $identifier');

      final result = await _api.call('bills/validateCustomer', data: {
        'serviceType': serviceType,
        'identifier': identifier,
        'provider': provider,
      });

      print('✅ Validation result: ${result['isValid']}');

      return CustomerValidation.fromJson(result);
    } on RailwayApiException catch (e) {
      print('❌ Error validating customer: ${e.message}');
      
      return CustomerValidation(
        isValid: false,
        errorMessage: _formatError(e),
      );
    } catch (e) {
      print('❌ Unexpected error: $e');
      
      return CustomerValidation(
        isValid: false,
        errorMessage: 'Failed to validate. Please try again.',
      );
    }
  }

  /// Validate Electricity Meter
  Future<CustomerValidation> validateElectricityMeter({
    required String meterNumber,
    required String disco,
  }) async {
    return validateCustomer(
      serviceType: 'electricity',
      identifier: meterNumber,
      provider: disco,
    );
  }

  /// Validate Cable Smartcard
  Future<CustomerValidation> validateCableSmartcard({
    required String smartcard,
    required String cableProvider,
  }) async {
    return validateCustomer(
      serviceType: 'cable',
      identifier: smartcard,
      provider: cableProvider,
    );
  }

  /// Format error message
  String _formatError(RailwayApiException e) {
    switch (e.code) {
      case 'unauthenticated':
        return 'Please sign in to continue';
      case 'invalid-argument':
        return e.message;
      case 'not-found':
        return 'Service not found';
      case 'unavailable':
        return 'Service temporarily unavailable';
      default:
        return e.message;
    }
  }
}

// Riverpod Provider
final providerServiceProvider = Provider<ProviderService>((ref) {
  return ProviderService();
});
