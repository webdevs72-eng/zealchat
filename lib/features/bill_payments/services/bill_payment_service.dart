/**
 * Bill Payment Service
 * 
 * Main service for bill payment operations
 * Calls the Railway Express backend API
 */

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/railway_api_service.dart';
import '../models/purchase_result.dart';
import '../models/transaction_models.dart';

class BillPaymentService {
  final RailwayApiService _api = RailwayApiService();

  /// Process Bill Payment - Unified Method
  Future<BillPaymentResult> processBillPayment({
    required BillType billType,
    required double amount,
    required String pin,
    
    // Optional fields based on bill type
    String? phone,
    String? network,
    String? planId,
    String? smartcard,
    String? cableProvider,
    String? packageId,
    String? meterNumber,
    String? disco,
    MeterType? meterType,
    String? customerId,
    String? bettingProvider,
    double? zealPointsToUse,
  }) async {
    try {
      // Determine the endpoint based on bill type
      String endpoint;
      Map<String, dynamic> payload = {
        'amount': amount,
        'pin': pin,
      };

      switch (billType) {
        case BillType.airtime:
          endpoint = 'bills/purchaseAirtime';
          payload.addAll({
            'phone': phone,
            'network': network,
            if (zealPointsToUse != null) 'zealPointsToUse': zealPointsToUse,
          });
          break;
        case BillType.data:
          endpoint = 'bills/purchaseData';
          payload.addAll({
            'phone': phone,
            'network': network,
            'planId': planId,
            if (zealPointsToUse != null) 'zealPointsToUse': zealPointsToUse,
          });
          break;
        case BillType.cable:
          endpoint = 'bills/purchaseCable';
          payload.addAll({
            'smartcard': smartcard,
            'provider': cableProvider,
            'packageId': packageId,
            if (zealPointsToUse != null) 'zealPointsToUse': zealPointsToUse,
          });
          break;
        case BillType.electricity:
          endpoint = 'bills/purchaseElectricity';
          payload.addAll({
            'meterNumber': meterNumber,
            'disco': disco,
            'meterType': meterType?.name,
            if (zealPointsToUse != null) 'zealPointsToUse': zealPointsToUse,
          });
          break;
        case BillType.betting:
          endpoint = 'bills/purchaseBetting';
          payload.addAll({
            'customerId': customerId,
            'provider': bettingProvider,
            if (zealPointsToUse != null) 'zealPointsToUse': zealPointsToUse,
          });
          break;
      }

      print('📞 Calling $endpoint: ${billType.name}');

      final result = await _api.call(endpoint, data: payload);

      print('✅ Bill payment response: ${result['status']}');

      // Parse response
      if (result['success'] == true && result['status'] == 'completed') {
        return BillPaymentResult.success(
          transactionId: result['transactionId'],
          message: result['message'] ?? 'Transaction successful',
          transactionRef: result['transactionRef'],
          providerRef: result['providerRef'],
          token: result['token'],
          units: result['units'],
          pointsEarned: result['pointsEarned'],
        );
      } else if (result['status'] == 'pending' || result['status'] == 'processing') {
        return BillPaymentResult.pending(
          transactionId: result['transactionId'],
          message: result['message'] ?? 'Transaction is being processed',
          transactionRef: result['transactionRef'],
          providerRef: result['providerRef'],
        );
      } else {
        return BillPaymentResult.failed(
          message: result['errorMessage'] ?? result['message'] ?? 'Transaction failed',
          transactionId: result['transactionId'],
        );
      }
    } on RailwayApiException catch (e) {
      print('❌ Railway API error: ${e.code} - ${e.message}');
      
      return BillPaymentResult.failed(
        message: _formatErrorMessage(e),
        errorCode: e.code,
      );
    } catch (e) {
      print('❌ Unexpected error: $e');
      
      return BillPaymentResult.failed(
        message: 'An unexpected error occurred. Please try again.',
      );
    }
  }

  /// Purchase Airtime
  Future<BillPaymentResult> purchaseAirtime({
    required String phone,
    required String network,
    required double amount,
    required String pin,
    double? zealPointsToUse,
  }) async {
    return processBillPayment(
      billType: BillType.airtime,
      amount: amount,
      pin: pin,
      phone: phone,
      network: network,
      zealPointsToUse: zealPointsToUse,
    );
  }

  /// Purchase Data
  Future<BillPaymentResult> purchaseData({
    required String phone,
    required String network,
    required String planId,
    required double amount,
    required String pin,
    double? zealPointsToUse,
  }) async {
    return processBillPayment(
      billType: BillType.data,
      amount: amount,
      pin: pin,
      phone: phone,
      network: network,
      planId: planId,
      zealPointsToUse: zealPointsToUse,
    );
  }

  /// Purchase Cable TV
  Future<BillPaymentResult> purchaseCableTV({
    required String smartcard,
    required String cableProvider,
    required String packageId,
    required double amount,
    required String pin,
    double? zealPointsToUse,
  }) async {
    return processBillPayment(
      billType: BillType.cable,
      amount: amount,
      pin: pin,
      smartcard: smartcard,
      cableProvider: cableProvider,
      packageId: packageId,
      zealPointsToUse: zealPointsToUse,
    );
  }

  /// Purchase Electricity
  Future<BillPaymentResult> purchaseElectricity({
    required String meterNumber,
    required String disco,
    required MeterType meterType,
    required double amount,
    required String pin,
    double? zealPointsToUse,
  }) async {
    return processBillPayment(
      billType: BillType.electricity,
      amount: amount,
      pin: pin,
      meterNumber: meterNumber,
      disco: disco,
      meterType: meterType,
      zealPointsToUse: zealPointsToUse,
    );
  }

  /// Fund Betting Wallet
  Future<BillPaymentResult> fundBettingWallet({
    required String customerId,
    required String bettingProvider,
    required double amount,
    required String pin,
    double? zealPointsToUse,
  }) async {
    return processBillPayment(
      billType: BillType.betting,
      amount: amount,
      pin: pin,
      customerId: customerId,
      bettingProvider: bettingProvider,
      zealPointsToUse: zealPointsToUse,
    );
  }

  /// Format error message for user display
  String _formatErrorMessage(RailwayApiException e) {
    switch (e.code) {
      case 'unauthenticated':
        return 'Please sign in to continue';
      case 'permission-denied':
      case 'incorrect-pin':
        return 'Invalid PIN. Please try again.';
      case 'invalid-argument':
        return e.message;
      case 'not-found':
        return 'Transaction not found';
      case 'already-exists':
        return 'A similar transaction is already in progress';
      case 'resource-exhausted':
        return 'Service temporarily unavailable. Please try again later.';
      case 'failed-precondition':
        return e.message;
      case 'aborted':
        return 'Transaction was cancelled. Please try again.';
      case 'out-of-range':
        return 'Amount is out of valid range';
      case 'unimplemented':
        return 'This feature is not available yet';
      case 'internal':
        return e.message;
      case 'unavailable':
        return 'Service is currently unavailable. Please try again.';
      case 'deadline-exceeded':
        return 'Request timeout. Please check your connection and try again.';
      case 'insufficient-balance':
        return 'Insufficient wallet balance';
      default:
        return e.message;
    }
  }
}


// Riverpod Provider
final billPaymentServiceProvider = Provider<BillPaymentService>((ref) {
  return BillPaymentService();
});
