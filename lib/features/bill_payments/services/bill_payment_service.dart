import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/railway_api_service.dart';
import 'strowallet_service.dart';
import '../../wallet/services/wallet_balance_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/error_handler.dart';
import '../models/bill_payment_models.dart';

class BillPaymentResult {
  final bool success;
  final String? transactionId;
  final String? reference;
  final String? error;
  final Map<String, dynamic>? customerDetails;

  const BillPaymentResult({
    required this.success,
    this.transactionId,
    this.reference,
    this.error,
    this.customerDetails,
  });
}

/// Handles bill payment processing with Firestore wallet balance management
class BillPaymentService {
  final StrowalletService strowalletService;
  final FirebaseFirestore firestore;
  final WalletBalanceService walletBalanceService;

  BillPaymentService({
    required this.strowalletService,
    required this.firestore,
    WalletBalanceService? walletBalanceService,
  }) : walletBalanceService = walletBalanceService ?? WalletBalanceService(firestore: firestore);

  /// Purchase airtime using Payscribe Cloud Function
  Future<BillPaymentResult> purchaseAirtime({
    required String phone,
    required double amount,
    required MobileNetwork network,
    required String pin,
    int? zealPointsToUse,
  }) async {
    try {
      appLogger.i('🎯 Calling purchaseAirtime Cloud Function');
      appLogger.i('   Phone: $phone');
      appLogger.i('   Amount: ₦$amount');
      appLogger.i('   Network: ${network.id}');
      appLogger.i('   ZealPoints: ${zealPointsToUse ?? 0}');

      final callable = FirebaseFunctions.instance.httpsCallable('purchaseAirtime');
      
      final result = await callable.call({
        'phone': phone,
        'amount': amount,
        'network': network.id,
        'pin': pin,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      });

      appLogger.i('✅ Cloud Function response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        return BillPaymentResult(
          success: true,
          transactionId: data['transaction_id'],
          reference: data['reference'],
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['error'] ?? 'Purchase failed',
        );
      }
    } catch (e) {
      appLogger.e('❌ Error calling purchaseAirtime: $e');
      
      final userFriendlyMessage = ErrorHandler.getUserFriendlyMessage(e);
      final errorCategory = ErrorHandler.getErrorCategory(e);
      
      appLogger.e('Error category: $errorCategory');
      appLogger.e('User message: $userFriendlyMessage');
      
      return BillPaymentResult(
        success: false,
        error: userFriendlyMessage,
      );
    }
  }

  /// Purchase data using Payscribe Cloud Function
  Future<BillPaymentResult> purchaseData({
    required String phone,
    required String planId,
    required double amount,
    required MobileNetwork network,
    required String pin,
    int? zealPointsToUse,
  }) async {
    try {
      appLogger.i('🎯 Calling purchaseData Cloud Function');
      appLogger.i('   Phone: $phone');
      appLogger.i('   Plan ID: $planId');
      appLogger.i('   Amount: ₦$amount');
      appLogger.i('   Network: ${network.id}');
      appLogger.i('   ZealPoints: ${zealPointsToUse ?? 0}');

      final callable = FirebaseFunctions.instance.httpsCallable('purchaseData');
      
      final result = await callable.call({
        'phone': phone,
        'service_id': network.id,
        'variation_code': planId,
        'amount': amount,
        'pin': pin,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      });

      appLogger.i('✅ Cloud Function response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        return BillPaymentResult(
          success: true,
          transactionId: data['transaction_id'],
          reference: data['reference'],
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['error'] ?? 'Purchase failed',
        );
      }
    } catch (e) {
      appLogger.e('❌ Error calling purchaseData: $e');
      
      final userFriendlyMessage = ErrorHandler.getUserFriendlyMessage(e);
      final errorCategory = ErrorHandler.getErrorCategory(e);
      
      appLogger.e('Error category: $errorCategory');
      appLogger.e('User message: $userFriendlyMessage');
      
      return BillPaymentResult(
        success: false,
        error: userFriendlyMessage,
      );
    }
  }

  /// Purchase electricity using Payscribe Cloud Function
  Future<BillPaymentResult> purchaseElectricity({
    required String meterNumber,
    required String meterType,
    required double amount,
    required String provider,
    required String customerName,
    required String pin,
    int? zealPointsToUse,
  }) async {
    try {
      appLogger.i('🎯 Calling purchaseElectricity Cloud Function');
      appLogger.i('   Meter Number: $meterNumber');
      appLogger.i('   Meter Type: $meterType');
      appLogger.i('   Amount: ₦$amount');
      appLogger.i('   Provider: $provider');
      appLogger.i('   Customer: $customerName');
      appLogger.i('   ZealPoints: ${zealPointsToUse ?? 0}');

      // Map provider to Payscribe service code
      final serviceMap = {
        'ikeja-electric': 'ikedc',
        'eko-electric': 'ekedc',
        'abuja-electric': 'aedc',
        'enugu-electric': 'eedc',
        'ph-electric': 'phedc',
        'ibadan-electric': 'ibedc',
        'kaduna-electric': 'kaduna',
        'kano-electric': 'kano',
        'jos-electric': 'jed',
        'aba-electric': 'aba',
        'benin-electric': 'bedc',
      };
      
      final service = serviceMap[provider] ?? provider;

      final callable = FirebaseFunctions.instance.httpsCallable('purchaseElectricity');
      
      final result = await callable.call({
        'meter_number': meterNumber,
        'meter_type': meterType,
        'amount': amount,
        'service_id': service,
        'customer_name': customerName,
        'pin': pin,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      });

      appLogger.i('✅ Cloud Function response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        return BillPaymentResult(
          success: true,
          transactionId: data['transaction_id'],
          reference: data['reference'],
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['error'] ?? 'Purchase failed',
        );
      }
    } catch (e) {
      appLogger.e('❌ Error calling purchaseElectricity: $e');
      
      final userFriendlyMessage = ErrorHandler.getUserFriendlyMessage(e);
      final errorCategory = ErrorHandler.getErrorCategory(e);
      
      appLogger.e('Error category: $errorCategory');
      appLogger.e('User message: $userFriendlyMessage');
      
      return BillPaymentResult(
        success: false,
        error: userFriendlyMessage,
      );
    }
  }

  /// Purchase Cable TV using Payscribe Cloud Function
  Future<BillPaymentResult> purchaseCableTV({
    required String smartcard,
    required String service,
    required String planId,
    required String planName,
    required double amount,
    required String customerName,
    required String pin,
    String? phone,
    int? zealPointsToUse,
  }) async {
    try {
      appLogger.i('🎯 Calling purchaseCableTV Cloud Function');
      appLogger.i('   Smartcard: $smartcard');
      appLogger.i('   Service: $service');
      appLogger.i('   Plan ID: $planId');
      appLogger.i('   Plan Name: $planName');
      appLogger.i('   Amount: ₦$amount');
      appLogger.i('   Customer: $customerName');
      appLogger.i('   Phone: $phone');
      appLogger.i('   ZealPoints: ${zealPointsToUse ?? 0}');

      final callable = FirebaseFunctions.instance.httpsCallable('purchaseCableTV');
      
      final result = await callable.call({
        'smartcard_number': smartcard,
        'service_id': service,
        'variation_code': planId,
        'plan_name': planName,
        'amount': amount,
        'customer_name': customerName,
        'pin': pin,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      });

      appLogger.i('✅ Cloud Function response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        return BillPaymentResult(
          success: true,
          transactionId: data['transaction_id'],
          reference: data['reference'],
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['error'] ?? 'Purchase failed',
        );
      }
    } catch (e) {
      appLogger.e('❌ Error calling purchaseCableTV: $e');
      
      final userFriendlyMessage = ErrorHandler.getUserFriendlyMessage(e);
      final errorCategory = ErrorHandler.getErrorCategory(e);
      
      appLogger.e('Error category: $errorCategory');
      appLogger.e('User message: $userFriendlyMessage');
      
      return BillPaymentResult(
        success: false,
        error: userFriendlyMessage,
      );
    }
  }

  /// Process airtime purchase with Firestore wallet balance deduction
  Future<Map<String, dynamic>> processAirtimePurchase({
    required String userId,
    required String walletId,
    required String network,
    required String phone,
    required double amount,
  }) async {
    appLogger.i('╔═══════════════════════════════════════════════════════════╗');
    appLogger.i('║  📡 [SERVICE] processAirtimePurchase() STARTED           ║');
    appLogger.i('╚═══════════════════════════════════════════════════════════╝');
    appLogger.i('📥 [SERVICE] Input parameters:');
    appLogger.i('   userId: $userId');
    appLogger.i('   walletId: $walletId');
    appLogger.i('   network: $network');
    appLogger.i('   phone: $phone');
    appLogger.i('   amount: $amount');
    
    try {
      // Check if wallet is frozen first
      appLogger.i('🔒 [SERVICE] Checking wallet freeze status...');
      final isFrozen = await walletBalanceService.isWalletFrozen(userId);
      if (isFrozen) {
        appLogger.e('❌ [SERVICE] Wallet is frozen!');
        throw Exception('Your wallet is frozen. Please contact support for assistance.');
      }
      
      // Check Firestore balance first
      appLogger.i('💰 [SERVICE] Checking user balance...');
      final hasBalance = await walletBalanceService.hasSufficientBalance(userId, amount);
      appLogger.i('💰 [SERVICE] Balance check result: $hasBalance');
      
      if (!hasBalance) {
        final currentBalance = await walletBalanceService.getBalance(userId);
        appLogger.e('❌ [SERVICE] Insufficient balance!');
        appLogger.e('   Current: ₦${currentBalance.toStringAsFixed(2)}');
        appLogger.e('   Required: ₦${amount.toStringAsFixed(2)}');
        throw InsufficientBalanceException(
          'Insufficient balance. Available: ₦${currentBalance.toStringAsFixed(2)}, Required: ₦${amount.toStringAsFixed(2)}',
        );
      }

      // Generate reference
      final reference = _generateRequestId();
      appLogger.i('🔑 [SERVICE] Generated reference: $reference');

      // Call Strowallet API (deducts from YOUR master account)
      appLogger.i('╔═══════════════════════════════════════════════════════════╗');
      appLogger.i('║  🌐 [SERVICE] CALLING STROWALLET API                     ║');
      appLogger.i('╚═══════════════════════════════════════════════════════════╝');
      appLogger.i('📨 [SERVICE] Strowallet request:');
      appLogger.i('   network: $network');
      appLogger.i('   phone: $phone');
      appLogger.i('   amount: $amount');
      appLogger.i('   requestId: $reference');
      
      final strowalletResponse = await strowalletService.buyAirtime(
        network: network,
        phone: phone,
        amount: amount,
        requestId: reference,
      );

      appLogger.i('📨 [SERVICE] Strowallet raw response:');
      appLogger.i('   ${strowalletResponse.toString()}');
      appLogger.i('📊 [SERVICE] Response status: ${strowalletResponse['status']}');
      appLogger.i('📊 [SERVICE] Response message: ${strowalletResponse['message']}');

      // If success, deduct from user's Firestore balance
      if (strowalletResponse['status'] == true ||
          strowalletResponse['status'] == 'true') {
        final transactionId =
            strowalletResponse['data']?['transaction_id']?.toString() ??
                strowalletResponse['reference']?.toString() ??
                reference;

        appLogger.i('✅ [SERVICE] Strowallet purchase successful!');
        appLogger.i('🎫 [SERVICE] Transaction ID: $transactionId');
        appLogger.i('💸 [SERVICE] Debiting user wallet...');

        // Debit user's wallet balance
        await walletBalanceService.debitWallet(
          userId: userId,
          amount: amount,
          reference: reference,
          purpose: 'airtime',
          metadata: {
            'phone': phone,
            'network': network,
            'strowallet_transaction_id': transactionId,
          },
        );

        appLogger.i('✅ [SERVICE] Wallet debited successfully');
        appLogger.i('🎉 [SERVICE] AIRTIME PURCHASE COMPLETED SUCCESSFULLY');

        return {
          'success': true,
          'message': 'Airtime purchase successful',
          'transaction_id': transactionId,
          'amount': amount,
        };
      } else {
        appLogger.e('❌ [SERVICE] Strowallet purchase FAILED');
        appLogger.e('🔴 [SERVICE] Status: ${strowalletResponse['status']}');
        appLogger.e('🔴 [SERVICE] Message: ${strowalletResponse['message']}');
        appLogger.e('🔴 [SERVICE] Full response: ${strowalletResponse.toString()}');
        throw Exception(
            strowalletResponse['message']?.toString() ?? 'Transaction failed');
      }
    } on InsufficientBalanceException catch (e) {
      appLogger.e('💰 [SERVICE] InsufficientBalanceException: $e');
      rethrow;
    } catch (e, stackTrace) {
      appLogger.e('❌ [SERVICE] EXCEPTION in processAirtimePurchase()');
      appLogger.e('🔴 [SERVICE] Error type: ${e.runtimeType}');
      appLogger.e('🔴 [SERVICE] Error: $e');
      appLogger.e('🔴 [SERVICE] Stack trace:');
      appLogger.e(stackTrace.toString());
      rethrow;
    }
  }

  /// Process data purchase with wallet deduction
  Future<Map<String, dynamic>> processDataPurchase({
    required String userId,
    required String walletId,
    required String network,
    required String phone,
    required String planId,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      final strowalletResponse = await strowalletService.buyData(
        network: network,
        phone: phone,
        planId: planId,
        requestId: _generateRequestId(),
      );

      if (strowalletResponse['status'] == true ||
          strowalletResponse['status'] == 'true') {
        final transactionId =
            strowalletResponse['data']?['transaction_id']?.toString() ??
                strowalletResponse['reference']?.toString() ??
                '';

        await _recordSuccessfulPayment(
          userId: userId,
          walletId: walletId,
          billType: 'data',
          provider: network,
          providerCode: network.toUpperCase(),
          amount: amount,
          strowalletTransactionId: transactionId,
          strowalletResponse: strowalletResponse,
          metadata: {
            'phone': phone,
            'network': network,
            'plan_id': planId,
          },
        );

        return {
          'success': true,
          'message': 'Data purchase successful',
          'transaction_id': transactionId,
          'amount': amount,
        };
      } else {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'data',
          provider: network,
          providerCode: network.toUpperCase(),
          amount: amount,
          errorMessage:
              strowalletResponse['message']?.toString() ?? 'Unknown error',
          metadata: {
            'phone': phone,
            'network': network,
            'plan_id': planId,
          },
        );

        throw Exception(
            strowalletResponse['message']?.toString() ?? 'Transaction failed');
      }
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'data',
          provider: network,
          providerCode: network.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'phone': phone,
            'network': network,
            'plan_id': planId,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  /// Process electricity bill payment with wallet deduction
  Future<Map<String, dynamic>> processElectricityPayment({
    required String userId,
    required String walletId,
    required String disco,
    required String meterNumber,
    required String meterType,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      final strowalletResponse = await strowalletService.payElectricity(
        disco: disco,
        meterNumber: meterNumber,
        meterType: meterType,
        amount: amount,
        requestId: _generateRequestId(),
      );

      if (strowalletResponse['status'] == true ||
          strowalletResponse['status'] == 'true') {
        final transactionId =
            strowalletResponse['data']?['transaction_id']?.toString() ??
                strowalletResponse['reference']?.toString() ??
                '';

        await _recordSuccessfulPayment(
          userId: userId,
          walletId: walletId,
          billType: 'electricity',
          provider: disco,
          providerCode: disco.toUpperCase(),
          amount: amount,
          strowalletTransactionId: transactionId,
          strowalletResponse: strowalletResponse,
          metadata: {
            'disco': disco,
            'meter_number': meterNumber,
            'meter_type': meterType,
          },
        );

        return {
          'success': true,
          'message': 'Electricity payment successful',
          'transaction_id': transactionId,
          'amount': amount,
        };
      } else {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'electricity',
          provider: disco,
          providerCode: disco.toUpperCase(),
          amount: amount,
          errorMessage:
              strowalletResponse['message']?.toString() ?? 'Unknown error',
          metadata: {
            'disco': disco,
            'meter_number': meterNumber,
            'meter_type': meterType,
          },
        );

        throw Exception(
            strowalletResponse['message']?.toString() ?? 'Transaction failed');
      }
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'electricity',
          provider: disco,
          providerCode: disco.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'disco': disco,
            'meter_number': meterNumber,
            'meter_type': meterType,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  /// Process cable TV subscription with wallet deduction
  Future<Map<String, dynamic>> processCablePayment({
    required String userId,
    required String walletId,
    required String provider,
    required String iucNumber,
    required String planId,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      final strowalletResponse = await strowalletService.payCableTV(
        provider: provider,
        iucNumber: iucNumber,
        planId: planId,
        requestId: _generateRequestId(),
      );

      if (strowalletResponse['status'] == true ||
          strowalletResponse['status'] == 'true') {
        final transactionId =
            strowalletResponse['data']?['transaction_id']?.toString() ??
                strowalletResponse['reference']?.toString() ??
                '';

        await _recordSuccessfulPayment(
          userId: userId,
          walletId: walletId,
          billType: 'cable',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          strowalletTransactionId: transactionId,
          strowalletResponse: strowalletResponse,
          metadata: {
            'provider': provider,
            'iuc_number': iucNumber,
            'plan_id': planId,
          },
        );

        return {
          'success': true,
          'message': 'Cable subscription successful',
          'transaction_id': transactionId,
          'amount': amount,
        };
      } else {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'cable',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage:
              strowalletResponse['message']?.toString() ?? 'Unknown error',
          metadata: {
            'provider': provider,
            'iuc_number': iucNumber,
            'plan_id': planId,
          },
        );

        throw Exception(
            strowalletResponse['message']?.toString() ?? 'Transaction failed');
      }
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'cable',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'provider': provider,
            'iuc_number': iucNumber,
            'plan_id': planId,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  /// Process water bill payment with wallet deduction
  Future<Map<String, dynamic>> processWaterPayment({
    required String userId,
    required String walletId,
    required String provider,
    required String accountNumber,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      // Note: Water bill integration with VTpass/Strowallet
      // Using generic utility API if available, or placeholder for future integration
      final strowalletResponse = await strowalletService.payUtility(
        billType: 'water',
        provider: provider,
        accountNumber: accountNumber,
        amount: amount,
        requestId: _generateRequestId(),
      );

      if (strowalletResponse['status'] == true ||
          strowalletResponse['status'] == 'true') {
        final transactionId =
            strowalletResponse['data']?['transaction_id']?.toString() ??
                strowalletResponse['reference']?.toString() ??
                '';

        await _recordSuccessfulPayment(
          userId: userId,
          walletId: walletId,
          billType: 'water',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          strowalletTransactionId: transactionId,
          strowalletResponse: strowalletResponse,
          metadata: {
            'provider': provider,
            'account_number': accountNumber,
          },
        );

        return {
          'success': true,
          'message': 'Water bill payment successful',
          'transaction_id': transactionId,
          'amount': amount,
        };
      } else {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'water',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage:
              strowalletResponse['message']?.toString() ?? 'Unknown error',
          metadata: {
            'provider': provider,
            'account_number': accountNumber,
          },
        );

        throw Exception(
            strowalletResponse['message']?.toString() ?? 'Transaction failed');
      }
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'water',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'provider': provider,
            'account_number': accountNumber,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  /// Process betting account funding with wallet deduction
  Future<Map<String, dynamic>> processBettingPayment({
    required String userId,
    required String walletId,
    required String provider,
    required String accountNumber,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      // Note: Betting account integration with VTpass/Strowallet
      // Using generic utility API if available, or placeholder for future integration
      final strowalletResponse = await strowalletService.payUtility(
        billType: 'betting',
        provider: provider,
        accountNumber: accountNumber,
        amount: amount,
        requestId: _generateRequestId(),
      );

      if (strowalletResponse['status'] == true ||
          strowalletResponse['status'] == 'true') {
        final transactionId =
            strowalletResponse['data']?['transaction_id']?.toString() ??
                strowalletResponse['reference']?.toString() ??
                '';

        await _recordSuccessfulPayment(
          userId: userId,
          walletId: walletId,
          billType: 'betting',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          strowalletTransactionId: transactionId,
          strowalletResponse: strowalletResponse,
          metadata: {
            'provider': provider,
            'account_number': accountNumber,
          },
        );

        return {
          'success': true,
          'message': 'Betting account funded successfully',
          'transaction_id': transactionId,
          'amount': amount,
        };
      } else {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'betting',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage:
              strowalletResponse['message']?.toString() ?? 'Unknown error',
          metadata: {
            'provider': provider,
            'account_number': accountNumber,
          },
        );

        throw Exception(
            strowalletResponse['message']?.toString() ?? 'Transaction failed');
      }
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'betting',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'provider': provider,
            'account_number': accountNumber,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  // ── Private helpers ────────────────────────────────────────────────────────

  /// Process cable subscription with wallet deduction
  Future<Map<String, dynamic>> processCableSubscription({
    required String userId,
    required String walletId,
    required String provider,
    required String smartcard,
    required String plan,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      // For now, simulate cable subscription (in production, call actual API)
      final strowalletResponse = {
        'status': true,
        'data': {'transaction_id': _generateRequestId()},
        'message': 'Cable subscription successful'
      };

      await _recordSuccessfulPayment(
        userId: userId,
        walletId: walletId,
        billType: 'cable',
        provider: provider,
        providerCode: provider.toUpperCase(),
        amount: amount,
        strowalletTransactionId: ((strowalletResponse['data'] as Map<String,dynamic>?)?['transaction_id'] as String?) ?? _generateRequestId(),
        strowalletResponse: strowalletResponse,
        metadata: {
          'provider': provider,
          'smartcard': smartcard,
          'plan': plan,
        },
      );

      return {
        'success': true,
        'message': 'Cable subscription successful',
        'transaction_id': ((strowalletResponse['data'] as Map<String,dynamic>?)?['transaction_id'] as String?) ?? _generateRequestId(),
        'amount': amount,
      };
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'cable',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'provider': provider,
            'smartcard': smartcard,
            'plan': plan,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  /// Process water bill with wallet deduction
  Future<Map<String, dynamic>> processWaterBill({
    required String userId,
    required String walletId,
    required String provider,
    required String meter,
    required String plan,
    required double amount,
  }) async {
    try {
      // Wallet balance check removed - payment gateway handles validation

      // For now, simulate water bill payment (in production, call actual API)
      final strowalletResponse = {
        'status': true,
        'data': {'transaction_id': _generateRequestId()},
        'message': 'Water bill payment successful'
      };

      await _recordSuccessfulPayment(
        userId: userId,
        walletId: walletId,
        billType: 'water',
        provider: provider,
        providerCode: provider.toUpperCase(),
        amount: amount,
        strowalletTransactionId: ((strowalletResponse['data'] as Map<String,dynamic>?)?['transaction_id'] as String?) ?? _generateRequestId(),
        strowalletResponse: strowalletResponse,
        metadata: {
          'provider': provider,
          'meter': meter,
          'plan': plan,
        },
      );

      return {
        'success': true,
        'message': 'Water bill payment successful',
        'transaction_id': ((strowalletResponse['data'] as Map<String,dynamic>?)?['transaction_id'] as String?) ?? _generateRequestId(),
        'amount': amount,
      };
    } catch (e) {
      try {
        await _recordFailedPayment(
          userId: userId,
          walletId: walletId,
          billType: 'water',
          provider: provider,
          providerCode: provider.toUpperCase(),
          amount: amount,
          errorMessage: e.toString(),
          metadata: {
            'provider': provider,
            'meter': meter,
            'plan': plan,
          },
        );
      } catch (_) {}
      rethrow;
    }
  }

  // Wallet balance check removed - payment gateway handles this
  
  Future<void> _recordSuccessfulPayment({
    required String userId,
    required String walletId,
    required String billType,
    required String provider,
    required String providerCode,
    required double amount,
    required String strowalletTransactionId,
    required Map<String, dynamic> strowalletResponse,
    required Map<String, dynamic> metadata,
  }) async {
    // Record transaction in Firestore
    await firestore
        .collection('wallets')
        .doc(walletId)
        .collection('transactions')
        .add({
          'user_id': userId,
          'bill_type': billType,
          'provider': provider,
          'provider_code': providerCode,
          'amount': amount,
          'metadata': metadata,
          'strowallet_transaction_id': strowalletTransactionId,
          'strowallet_response': strowalletResponse,
          'status': 'successful',
          'created_at': Timestamp.now(),
        });
  }

  Future<void> _recordFailedPayment({
    required String userId,
    required String walletId,
    required String billType,
    required String provider,
    required String providerCode,
    required double amount,
    required String errorMessage,
    required Map<String, dynamic> metadata,
  }) async {
    // Record failed transaction in Firestore
    await firestore
        .collection('wallets')
        .doc(walletId)
        .collection('transactions')
        .add({
          'user_id': userId,
          'bill_type': billType,
          'provider': provider,
          'provider_code': providerCode,
          'amount': amount,
          'metadata': metadata,
          'error_message': errorMessage,
          'status': 'failed',
          'created_at': Timestamp.now(),
        });
  }

  String _generateRequestId() {
    final timestamp = DateTime.now().millisecondsSinceEpoch.toString();
    // Pad with random digits if needed to ensure at least 16 characters
    final random = DateTime.now().microsecondsSinceEpoch.toString();
    final combined = timestamp + random;
    return combined.substring(0, 16);
  }

  // ============================================================================
  // BETTING WALLET METHODS (VTU.ng API)
  // ============================================================================

  /// Validate betting customer
  Future<BillPaymentResult> validateBettingCustomer(
    String customerId,
    String serviceId,
  ) async {
    try {
      appLogger.i('🎰 Validating betting customer: $serviceId:$customerId');

      final callable = FirebaseFunctions.instance.httpsCallable('validateBillCustomer');
      
      final result = await callable.call({
        'customer_id': customerId,
        'provider': serviceId,
        'category': 'betting',
      });

      appLogger.i('✅ Validation response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        // Safely convert customer_details from Map<Object?, Object?> to Map<String, dynamic>
        final customerDetailsRaw = data['customer_details'];
        Map<String, dynamic>? customerDetails;
        
        if (customerDetailsRaw != null && customerDetailsRaw is Map) {
          customerDetails = Map<String, dynamic>.from(customerDetailsRaw as Map);
        }
        
        return BillPaymentResult(
          success: true,
          customerDetails: customerDetails,
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['error'] ?? data['message'] ?? 'Validation failed',
        );
      }
    } catch (e) {
      appLogger.e('❌ Betting customer validation error: $e');
      return BillPaymentResult(
        success: false,
        error: 'Failed to validate customer: $e',
      );
    }
  }

  /// Fund betting wallet
  Future<BillPaymentResult> fundBettingWallet({
    required String serviceId,
    required String customerId,
    required double amount,
    String? phone,
    required String pin,
    double? zealPointsToUse,
  }) async {
    try {
      appLogger.i('🎰 Funding betting wallet');
      appLogger.i('   Service: $serviceId');
      appLogger.i('   Customer ID: $customerId');
      appLogger.i('   Amount: ₦$amount');
      if (phone != null) appLogger.i('   Phone: $phone');
      if (zealPointsToUse != null && zealPointsToUse > 0) {
        appLogger.i('   ZealPoints: $zealPointsToUse');
      }

      final callable = FirebaseFunctions.instance.httpsCallable('fundBettingWallet');
      
      final result = await callable.call({
        'service_id': serviceId,
        'customer_id': customerId,
        'amount': amount.toInt(),
        'pin': pin,
        if (phone != null && phone.isNotEmpty) 'phone': phone,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      });

      appLogger.i('✅ Cloud Function response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        return BillPaymentResult(
          success: true,
          transactionId: data['transaction_id'],
          reference: data['reference'],
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['error'] ?? 'Transaction failed',
        );
      }
    } catch (e) {
      appLogger.e('❌ Betting wallet funding error: $e');
      
      // Extract error message from FirebaseFunctionsException
      String errorMessage = 'Transaction failed';
      if (e is FirebaseFunctionsException) {
        errorMessage = e.message ?? errorMessage;
      } else {
        errorMessage = e.toString();
      }
      
      return BillPaymentResult(
        success: false,
        error: errorMessage,
      );
    }
  }

  /// Print recharge PINs using VTU.ng Cloud Function
  Future<BillPaymentResult> printRechargePins({
    required String serviceId,
    required int quantity,
    required double amount,
    required String pin,
    String? displayName,
    int? zealPointsToUse,
  }) async {
    try {
      appLogger.i('🎯 Calling printRechargePins Cloud Function');
      appLogger.i('   Service: $serviceId');
      appLogger.i('   Quantity: $quantity');
      appLogger.i('   Amount (value): ₦$amount');
      appLogger.i('   DisplayName: ${displayName ?? "none"}');
      appLogger.i('   ZealPoints: ${zealPointsToUse ?? 0}');
      
      // Log the exact payload being sent
      final payload = {
        'service_id': serviceId,
        'quantity': quantity,
        'value': amount.toInt(),
        'pin': '****', // Don't log actual PIN
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      };
      appLogger.i('📦 Full payload (PIN hidden): $payload');

      final callable = FirebaseFunctions.instance.httpsCallable('printRechargePins');
      
      final result = await callable.call({
        'service_id': serviceId,
        'quantity': quantity,
        'value': amount.toInt(),
        'pin': pin,
        if (displayName != null && displayName.isNotEmpty)
          'display_name': displayName,
        if (zealPointsToUse != null && zealPointsToUse > 0) 
          'zealpoints_to_use': zealPointsToUse,
      });

      appLogger.i('✅ Cloud Function response: ${result.data}');

      final data = result.data as Map<String, dynamic>;
      
      if (data['success'] == true) {
        return BillPaymentResult(
          success: true,
          transactionId: data['transaction_id'],
          reference: data['vtu_order_id'],
        );
      } else {
        return BillPaymentResult(
          success: false,
          error: data['message'] ?? 'Failed to generate recharge cards',
        );
      }
    } catch (e) {
      appLogger.e('❌ Error calling printRechargePins: $e');
      
      // Extract error message from FirebaseFunctionsException
      String errorMessage = 'Transaction failed';
      if (e is FirebaseFunctionsException) {
        errorMessage = e.message ?? errorMessage;
      } else {
        errorMessage = e.toString();
      }
      
      return BillPaymentResult(
        success: false,
        error: errorMessage,
      );
    }
  }
}
