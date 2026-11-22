// Bill Payment Provider - State Management with Riverpod
// Manages all bill payment state and operations

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/utils/logger.dart';
import '../models/bill_payment_models.dart';
import '../repositories/bill_payment_repository.dart';

// ============================================================================
// REPOSITORY PROVIDER
// ============================================================================

final billPaymentRepositoryProvider = Provider<BillPaymentRepository>((ref) {
  return BillPaymentRepository();
});

// ============================================================================
// CATEGORIES & PRODUCTS
// ============================================================================

/// Bill categories provider
final billCategoriesProvider = FutureProvider<List<BillCategoryInfo>>((ref) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.getBillCategories();
});

/// Bill products provider (by category and optional provider)
final billProductsProvider = FutureProvider.family<List<BillProduct>, BillProductsParams>(
  (ref, params) async {
    final repository = ref.read(billPaymentRepositoryProvider);
    return await repository.getBillProducts(
      category: params.category,
      provider: params.provider,
    );
  },
);

class BillProductsParams {
  final BillCategory category;
  final String? provider;

  const BillProductsParams({
    required this.category,
    this.provider,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BillProductsParams &&
          runtimeType == other.runtimeType &&
          category == other.category &&
          provider == other.provider;

  @override
  int get hashCode => category.hashCode ^ provider.hashCode;
}

/// Filtered data plans by network
final dataPlansProvider = FutureProvider.family<List<BillProduct>, DataServiceId>(
  (ref, serviceId) async {
    final repository = ref.read(billPaymentRepositoryProvider);
    return await repository.getBillProducts(
      category: BillCategory.data,
      provider: serviceId.apiId,
    );
  },
);

/// Filtered cable TV plans by provider
final cablePlansProvider = FutureProvider.family<List<BillProduct>, CableTVProvider>(
  (ref, provider) async {
    final repository = ref.read(billPaymentRepositoryProvider);
    return await repository.getBillProducts(
      category: BillCategory.cable,
      provider: provider.id,
    );
  },
);

// ============================================================================
// VALIDATION STATE
// ============================================================================

/// Customer validation state provider
final customerValidationProvider =
    StateNotifierProvider<CustomerValidationNotifier, CustomerValidationState>(
  (ref) => CustomerValidationNotifier(ref.read(billPaymentRepositoryProvider)),
);

class CustomerValidationState {
  final bool isValidating;
  final CustomerValidationResult? result;
  final String? error;

  const CustomerValidationState({
    this.isValidating = false,
    this.result,
    this.error,
  });

  CustomerValidationState copyWith({
    bool? isValidating,
    CustomerValidationResult? result,
    String? error,
  }) {
    return CustomerValidationState(
      isValidating: isValidating ?? this.isValidating,
      result: result ?? this.result,
      error: error ?? this.error,
    );
  }

  bool get isValidated => result?.isValidated ?? false;
}

class CustomerValidationNotifier extends StateNotifier<CustomerValidationState> {
  final BillPaymentRepository _repository;

  CustomerValidationNotifier(this._repository)
      : super(const CustomerValidationState());

  Future<void> validate({
    required BillCategory category,
    required String provider,
    required String customerId,
    MeterType? meterType,
  }) async {
    state = state.copyWith(isValidating: true, error: null);

    try {
      final result = await _repository.validateBillCustomer(
        category: category,
        provider: provider,
        customerId: customerId,
        meterType: meterType,
      );

      state = state.copyWith(
        isValidating: false,
        result: result,
        error: result.success ? null : result.error,
      );
    } catch (e) {
      state = state.copyWith(
        isValidating: false,
        error: e.toString(),
      );
    }
  }

  Future<void> validateCustomer({
    required BillCategory category,
    required String provider,
    required String customerId,
    MeterType? meterType,
  }) async {
    return validate(
      category: category,
      provider: provider,
      customerId: customerId,
      meterType: meterType,
    );
  }

  void reset() {
    state = const CustomerValidationState();
  }
}

// ============================================================================
// PURCHASE STATE
// ============================================================================

/// Purchase state provider
final purchaseStateProvider =
    StateNotifierProvider<PurchaseStateNotifier, PurchaseState>(
  (ref) => PurchaseStateNotifier(ref.read(billPaymentRepositoryProvider)),
);

class PurchaseState {
  final bool isPurchasing;
  final PurchaseResult? result;
  final String? error;
  final double? progressPercentage;

  const PurchaseState({
    this.isPurchasing = false,
    this.result,
    this.error,
    this.progressPercentage,
  });

  PurchaseState copyWith({
    bool? isPurchasing,
    PurchaseResult? result,
    String? error,
    double? progressPercentage,
  }) {
    return PurchaseState(
      isPurchasing: isPurchasing ?? this.isPurchasing,
      result: result ?? this.result,
      error: error ?? this.error,
      progressPercentage: progressPercentage ?? this.progressPercentage,
    );
  }

  bool get isSuccess => result?.success ?? false;
  bool get isProcessing => isPurchasing;
}

class PurchaseStateNotifier extends StateNotifier<PurchaseState> {
  final BillPaymentRepository _repository;

  PurchaseStateNotifier(this._repository) : super(const PurchaseState());

  Future<void> purchaseAirtime({
    required String phone,
    required double amount,
    required MobileNetwork network,
    String? pin,
    double? zealPointsToUse,
  }) async {
    appLogger.i('═══════════════════════════════════════════════════════════');
    appLogger.i('🔵 [PROVIDER] purchaseAirtime() called');
    appLogger.i('═══════════════════════════════════════════════════════════');
    appLogger.i('📥 [PROVIDER] Input parameters:');
    appLogger.i('   phone: $phone');
    appLogger.i('   amount: $amount');
    appLogger.i('   network: ${network.displayName} (ID: ${network.id})');
    appLogger.i('   pin: ${pin != null ? "*" * pin.length : "null"}');
    appLogger.i('   zealPointsToUse: ${zealPointsToUse ?? "null"}');
    
    state = state.copyWith(isPurchasing: true, error: null, progressPercentage: 0);
    appLogger.d('🔄 [PROVIDER] State updated: isPurchasing=true, progress=0%');

    try {
      state = state.copyWith(progressPercentage: 0.5);
      appLogger.d('📊 [PROVIDER] Progress updated to 50%');
      
      appLogger.i('🚀 [PROVIDER] Calling repository.purchaseAirtime()...');
      final result = await _repository.purchaseAirtime(
        phone: phone,
        amount: amount,
        network: network,
        pin: pin,
        zealPointsToUse: zealPointsToUse,
      );

      appLogger.i('📩 [PROVIDER] Repository returned result:');
      appLogger.i('   success: ${result.success}');
      appLogger.i('   error: ${result.error ?? "null"}');
      appLogger.i('   transactionId: ${result.transactionId ?? "null"}');
      appLogger.i('   reference: ${result.reference ?? "null"}');
      appLogger.i('   status: ${result.status ?? "null"}');
      appLogger.i('   newBalance: ${result.newBalance ?? "null"}');

      state = state.copyWith(
        isPurchasing: false,
        result: result,
        error: result.success ? null : result.error,
        progressPercentage: 1.0,
      );
      
      if (result.success) {
        appLogger.i('✅ [PROVIDER] Purchase completed successfully');
      } else {
        appLogger.w('⚠️ [PROVIDER] Purchase failed: ${result.error}');
      }
    } catch (e, stackTrace) {
      appLogger.e('❌ [PROVIDER] Exception caught in purchaseAirtime()');
      appLogger.e('   Error: $e');
      appLogger.e('   Stack trace: $stackTrace');
      
      state = state.copyWith(
        isPurchasing: false,
        error: e.toString(),
        progressPercentage: null,
      );
      
      appLogger.d('🔄 [PROVIDER] State updated with error');
    }
    
    appLogger.i('🏁 [PROVIDER] purchaseAirtime() completed');
  }

  Future<void> purchaseData({
    required String phone,
    required DataServiceId serviceId,
    required String variationCode,
    required double amount,
  }) async {
    state = state.copyWith(isPurchasing: true, error: null, progressPercentage: 0);

    try {
      state = state.copyWith(progressPercentage: 0.5);
      
      final result = await _repository.purchaseData(
        phone: phone,
        serviceId: serviceId,
        variationCode: variationCode,
        amount: amount,
      );

      state = state.copyWith(
        isPurchasing: false,
        result: result,
        error: result.success ? null : result.error,
        progressPercentage: 1.0,
      );
    } catch (e) {
      state = state.copyWith(
        isPurchasing: false,
        error: e.toString(),
        progressPercentage: null,
      );
    }
  }

  Future<void> purchaseCableTV({
    required String smartcardNumber,
    required CableTVProvider serviceId,
    required String variationCode,
    required double amount,
    required String phone,
  }) async {
    state = state.copyWith(isPurchasing: true, error: null, progressPercentage: 0);

    try {
      state = state.copyWith(progressPercentage: 0.5);
      
      final result = await _repository.purchaseCableTV(
        smartcardNumber: smartcardNumber,
        serviceId: serviceId,
        variationCode: variationCode,
        amount: amount,
        phone: phone,
      );

      state = state.copyWith(
        isPurchasing: false,
        result: result,
        error: result.success ? null : result.error,
        progressPercentage: 1.0,
      );
    } catch (e) {
      state = state.copyWith(
        isPurchasing: false,
        error: e.toString(),
        progressPercentage: null,
      );
    }
  }

  Future<void> purchaseElectricity({
    required String meterNumber,
    required ElectricityProvider serviceId,
    required MeterType meterType,
    required double amount,
    required String phone,
  }) async {
    state = state.copyWith(isPurchasing: true, error: null, progressPercentage: 0);

    try {
      state = state.copyWith(progressPercentage: 0.5);
      
      final result = await _repository.purchaseElectricity(
        meterNumber: meterNumber,
        serviceId: serviceId,
        meterType: meterType,
        amount: amount,
        phone: phone,
      );

      state = state.copyWith(
        isPurchasing: false,
        result: result,
        error: result.success ? null : result.error,
        progressPercentage: 1.0,
      );
    } catch (e) {
      state = state.copyWith(
        isPurchasing: false,
        error: e.toString(),
        progressPercentage: null,
      );
    }
  }

  void reset() {
    state = const PurchaseState();
  }
}

// ============================================================================
// TRANSACTION HISTORY
// ============================================================================

/// Transaction history stream provider
final transactionHistoryProvider =
    StreamProvider.family<List<BillPaymentTransaction>, TransactionHistoryParams>(
  (ref, params) {
    final repository = ref.read(billPaymentRepositoryProvider);
    return repository.getTransactionHistory(
      limit: params.limit,
      category: params.category,
    );
  },
);

/// Alias for transaction history
final transactionHistoryStreamProvider = transactionHistoryProvider;

class TransactionHistoryParams {
  final int limit;
  final BillCategory? category;

  const TransactionHistoryParams({
    this.limit = 50,
    this.category,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransactionHistoryParams &&
          runtimeType == other.runtimeType &&
          limit == other.limit &&
          category == other.category;

  @override
  int get hashCode => limit.hashCode ^ category.hashCode;
}

/// Recent transactions provider (last 10)
final recentTransactionsProvider =
    StreamProvider<List<BillPaymentTransaction>>((ref) {
  final repository = ref.read(billPaymentRepositoryProvider);
  return repository.getTransactionHistory(limit: 10);
});

/// Specific transaction provider
final transactionProvider = FutureProvider.family<BillPaymentTransaction?, String>(
  (ref, transactionId) async {
    final repository = ref.read(billPaymentRepositoryProvider);
    return await repository.getTransaction(transactionId);
  },
);

/// Alias for transaction by ID
final transactionByIdProvider = transactionProvider;

/// Real-time transaction status stream
final transactionStatusProvider =
    StreamProvider.family<TransactionStatus?, String>((ref, transactionId) {
  final repository = ref.read(billPaymentRepositoryProvider);
  return repository.listenToTransactionStatus(transactionId);
});

// ============================================================================
// WALLET
// ============================================================================

/// Wallet balance provider (from Cloud Function)
final walletBalanceProvider = FutureProvider<double>((ref) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.getWalletBalance();
});

/// Real-time wallet balance stream
final walletBalanceStreamProvider = StreamProvider<double>((ref) {
  final repository = ref.read(billPaymentRepositoryProvider);
  return repository.listenToWalletBalance();
});

// ============================================================================
// SAVED BENEFICIARIES
// ============================================================================

/// Saved beneficiaries stream provider
final savedBeneficiariesProvider =
    StreamProvider.family<List<SavedBeneficiary>, BillCategory?>((ref, category) {
  final repository = ref.read(billPaymentRepositoryProvider);
  return repository.getSavedBeneficiaries(category: category);
});

/// All saved beneficiaries
final allSavedBeneficiariesProvider = StreamProvider<List<SavedBeneficiary>>((ref) {
  final repository = ref.read(billPaymentRepositoryProvider);
  return repository.getSavedBeneficiaries();
});

// ============================================================================
// STATISTICS
// ============================================================================

/// Spending by category provider
final spendingByCategoryProvider =
    FutureProvider<Map<BillCategory, double>>((ref) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.getSpendingByCategory();
});

/// Recent transactions count
final recentTransactionsCountProvider = FutureProvider<int>((ref) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.getRecentTransactionsCount();
});

// ============================================================================
// SYSTEM STATUS
// ============================================================================

/// Bill payment enabled status
final billPaymentEnabledProvider = FutureProvider<bool>((ref) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.isBillPaymentEnabled();
});

/// Maintenance mode status
final maintenanceModeProvider = FutureProvider<bool>((ref) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.isMaintenanceMode();
});

// ============================================================================
// UI STATE PROVIDERS
// ============================================================================

/// Selected category provider
final selectedCategoryProvider =
    StateProvider<BillCategory?>((ref) => null);

/// Selected network provider (for airtime/data)
final selectedNetworkProvider = StateProvider<MobileNetwork?>((ref) => null);

/// Selected data service provider
final selectedDataServiceProvider =
    StateProvider<DataServiceId?>((ref) => null);

/// Selected data service ID (alias)
final selectedServiceIdProvider =
    StateProvider<DataServiceId?>((ref) => null);

/// Selected cable TV provider
final selectedCableTVProvider =
    StateProvider<CableTVProvider?>((ref) => null);

/// Selected electricity provider
final selectedElectricityProvider =
    StateProvider<ElectricityProvider?>((ref) => null);

/// Selected meter type
final selectedMeterTypeProvider = StateProvider<MeterType?>((ref) => null);

/// Selected bill product
final selectedBillProductProvider =
    StateProvider<BillProduct?>((ref) => null);

/// Phone number input
final phoneNumberProvider = StateProvider<String>((ref) => '');

/// Amount input
final amountProvider = StateProvider<double?>((ref) => null);

/// Customer ID input (smartcard/meter)
final customerIdProvider = StateProvider<String>((ref) => '');

/// Beneficiary label input
final beneficiaryLabelProvider = StateProvider<String>((ref) => '');

/// Save beneficiary flag
final saveBeneficiaryProvider = StateProvider<bool>((ref) => false);

// ============================================================================
// ADDITIONAL PROVIDERS FOR PURCHASE & FILTERING
// ============================================================================

/// Purchase notifier provider (alias for purchaseStateProvider)
final purchaseNotifierProvider =
    StateNotifierProvider<PurchaseStateNotifier, PurchaseState>(
  (ref) => PurchaseStateNotifier(ref.read(billPaymentRepositoryProvider)),
);

/// Bill products by category provider (filtered by category)
final billProductsByCategoryProvider =
    FutureProvider.family<List<BillProduct>, BillCategory>((ref, category) async {
  final repository = ref.read(billPaymentRepositoryProvider);
  return await repository.getBillProducts(category: category);
});

