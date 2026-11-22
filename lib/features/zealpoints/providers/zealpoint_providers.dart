import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/zealpoint_balance.dart';
import '../../../core/models/zealpoint_settings.dart';
import '../../../core/models/zealpoint_transaction.dart';
import '../services/zealpoint_service.dart';

// ============================================================================
// SERVICE PROVIDER
// ============================================================================

final zealPointServiceProvider = Provider<ZealPointService>((ref) {
  return ZealPointService();
});

// ============================================================================
// BALANCE PROVIDERS
// ============================================================================

/// ZealPoints balance provider
final zealPointsBalanceProvider = FutureProvider<double>((ref) async {
  final service = ref.read(zealPointServiceProvider);
  final balance = await service.getBalance();
  return balance.balance;
});

/// Full ZealPoints balance object provider
final zealPointsBalanceObjectProvider = FutureProvider<ZealPointBalance>((ref) async {
  final service = ref.read(zealPointServiceProvider);
  return await service.getBalance();
});

/// ZealPoints balance for specific user (admin use)
final zealPointsBalanceForUserProvider = FutureProvider.family<double, String>(
  (ref, userId) async {
    final service = ref.read(zealPointServiceProvider);
    final balance = await service.getBalance(userId: userId);
    return balance.balance;
  },
);

// ============================================================================
// SETTINGS PROVIDER
// ============================================================================

/// ZealPoints settings provider
final zealPointsSettingsProvider = FutureProvider<ZealPointSettings?>((ref) async {
  final service = ref.read(zealPointServiceProvider);
  return await service.getSettings();
});

// ============================================================================
// TRANSACTIONS PROVIDER
// ============================================================================

/// ZealPoints transactions history provider
final zealPointsTransactionsProvider = FutureProvider.family<
    List<ZealPointTransaction>,
    ZealPointTransactionsParams>(
  (ref, params) async {
    final service = ref.read(zealPointServiceProvider);
    return await service.getTransactions(
      userId: params.userId,
      limit: params.limit,
      startAfter: params.startAfter,
      type: params.type,
    );
  },
);

/// Recent ZealPoints transactions (last 20)
final recentZealPointsTransactionsProvider =
    FutureProvider<List<ZealPointTransaction>>((ref) async {
  final service = ref.read(zealPointServiceProvider);
  return await service.getTransactions(limit: 20);
});

// ============================================================================
// PARAMETERS CLASSES
// ============================================================================

class ZealPointTransactionsParams {
  final String? userId;
  final int limit;
  final String? startAfter;
  final ZealPointTransactionType? type;

  const ZealPointTransactionsParams({
    this.userId,
    this.limit = 50,
    this.startAfter,
    this.type,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ZealPointTransactionsParams &&
          runtimeType == other.runtimeType &&
          userId == other.userId &&
          limit == other.limit &&
          startAfter == other.startAfter &&
          type == other.type;

  @override
  int get hashCode =>
      userId.hashCode ^ limit.hashCode ^ startAfter.hashCode ^ type.hashCode;
}
