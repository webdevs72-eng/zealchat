import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/checkout_transaction.dart';
import '../services/checkout_service.dart';

/// Provider for CheckoutService instance
final checkoutServiceProvider = Provider<CheckoutService>((ref) {
  return CheckoutService();
});

/// Provider to stream user's checkout transactions
final checkoutTransactionsProvider = StreamProvider.autoDispose<List<CheckoutTransaction>>((ref) {
  final service = ref.watch(checkoutServiceProvider);
  return service.streamUserTransactions(limit: 20);
});

/// Provider to stream a specific transaction (for tracking payment status)
final checkoutTransactionProvider = StreamProvider.autoDispose.family<CheckoutTransaction?, String>(
  (ref, transactionId) {
    final service = ref.watch(checkoutServiceProvider);
    return service.streamTransaction(transactionId);
  },
);

/// Provider to get pending transactions
final pendingCheckoutTransactionsProvider = FutureProvider.autoDispose<List<CheckoutTransaction>>((ref) {
  final service = ref.watch(checkoutServiceProvider);
  return service.getPendingTransactions();
});

/// State notifier for checkout flow
class CheckoutStateNotifier extends StateNotifier<AsyncValue<CheckoutTransaction?>> {
  final CheckoutService _service;

  CheckoutStateNotifier(this._service) : super(const AsyncValue.data(null));

  /// Generate checkout link and open it in webview
  Future<void> initiateCheckout({
    required BuildContext context,
    required double amount,
    String? email,
    String? phone,
  }) async {
    state = const AsyncValue.loading();
    
    try {
      // Generate checkout link
      final transaction = await _service.generateCheckoutLink(
        amount: amount,
        email: email,
        phone: phone,
      );

      // Update state with transaction
      state = AsyncValue.data(transaction);

      // Open checkout URL in webview
      await _service.openCheckoutUrl(
        context,
        transaction.checkoutUrl,
        transaction.id,
        transaction.reference,
      );
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
      rethrow;
    }
  }

  /// Refresh transaction status
  Future<void> refreshStatus(String transactionId) async {
    try {
      final transaction = await _service.refreshTransactionStatus(transactionId);
      state = AsyncValue.data(transaction);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  /// Reset state
  void reset() {
    state = const AsyncValue.data(null);
  }
}

/// Provider for checkout state management
final checkoutStateProvider = StateNotifierProvider.autoDispose<CheckoutStateNotifier, AsyncValue<CheckoutTransaction?>>(
  (ref) {
    final service = ref.watch(checkoutServiceProvider);
    return CheckoutStateNotifier(service);
  },
);
