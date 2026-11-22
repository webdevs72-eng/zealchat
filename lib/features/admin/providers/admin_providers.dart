// Admin Providers - Phase 4
// Riverpod providers for admin dashboard state management

import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/admin_models.dart';
import '../repositories/admin_repository.dart';
import '../services/admin_repository.dart' as marketplace_admin;
import '../services/admin_setup_service.dart';
import '../../categories/repositories/category_repository.dart';
import '../../categories/services/category_service.dart';
import '../../categories/models/category.dart';

// ============================================================================
// REPOSITORY PROVIDER
// ============================================================================

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return AdminRepository();
});

/// AdminSetupService provider for testing/setup operations
final adminSetupServiceProvider = Provider<AdminSetupService>((ref) {
  return AdminSetupService();
});

/// Category service provider for admin
final categoryServiceProvider = Provider<CategoryService>((ref) {
  return CategoryService();
});

/// Category repository provider for admin
final categoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  final service = ref.watch(categoryServiceProvider);
  return CategoryRepository(service);
});

// ============================================================================
// CURRENT ADMIN PROVIDERS
// ============================================================================

/// Stream current admin user
final currentAdminProvider = StreamProvider<AdminUser?>((ref) {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.streamCurrentAdmin();
});

/// Get current admin as FutureProvider
final currentAdminFutureProvider = FutureProvider<AdminUser?>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getCurrentAdmin();
});

/// Check if current user has specific permission
final hasPermissionProvider = Provider.family<bool, AdminPermission>((
  ref,
  permission,
) {
  print('🔍 [hasPermissionProvider] Checking permission: ${permission.value}');

  final adminAsync = ref.watch(currentAdminProvider);
  final result = adminAsync.when(
    data: (admin) {
      if (admin == null) {
        print('   ❌ No admin user found');
        return false;
      }
      print('   Admin user found: ${admin.email}');
      return admin.hasPermission(permission);
    },
    loading: () {
      print('   ⏳ Admin data loading...');
      return false;
    },
    error: (error, stackTrace) {
      print('   ❌ Error loading admin: $error');
      return false;
    },
  );

  print('   hasPermissionProvider result: $result');
  return result;
});

// ============================================================================
// ADMIN USERS MANAGEMENT
// ============================================================================

/// Get all admins
final allAdminsProvider = FutureProvider<List<AdminUser>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAllAdmins();
});

/// Get specific admin by ID
final adminByIdProvider = FutureProvider.family<AdminUser?, String>((
  ref,
  adminId,
) async {
  final admins = await ref.watch(allAdminsProvider.future);
  try {
    return admins.firstWhere((a) => a.id == adminId);
  } catch (e) {
    return null;
  }
});

// ============================================================================
// STROWALLET CONFIGURATION
// ============================================================================

/// Stream StroWallet configuration
final stroWalletConfigProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.streamStroWalletConfig();
});

/// Get StroWallet configuration as FutureProvider
final stroWalletConfigFutureProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getStroWalletConfig();
});

// ============================================================================
// PROFIT SETTINGS
// ============================================================================

/// Stream profit settings
final profitSettingsProvider = StreamProvider<Map<String, dynamic>?>((ref) {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.streamProfitSettings();
});

/// Get profit settings as FutureProvider
final profitSettingsFutureProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getProfitSettings();
});

// ============================================================================
// DASHBOARD STATISTICS
// ============================================================================

/// Get dashboard statistics
final dashboardStatsProvider = FutureProvider<DashboardStats>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getDashboardStats();
});

/// Auto-refresh dashboard stats every 30 seconds
final dashboardStatsAutoRefreshProvider = StreamProvider<DashboardStats>((
  ref,
) async* {
  final repository = ref.watch(adminRepositoryProvider);

  while (true) {
    try {
      final stats = await repository.getDashboardStats();
      yield stats;
      await Future.delayed(const Duration(seconds: 30));
    } catch (e) {
      // Continue despite errors
      await Future.delayed(const Duration(seconds: 30));
    }
  }
});

// ============================================================================
// SYSTEM HEALTH
// ============================================================================

/// Stream system health status
final systemHealthProvider = StreamProvider<SystemHealthStatus?>((ref) {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.streamSystemHealth();
});

/// Get system health as FutureProvider
final systemHealthFutureProvider = FutureProvider<SystemHealthStatus>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getSystemHealth();
});

/// Trigger StroWallet balance check
final checkBalanceProvider = FutureProvider<double>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.checkStroWalletBalance();
});

// ============================================================================
// TRANSACTION REPORTS
// ============================================================================

/// Report parameters state
class ReportParameters {
  final DateTime startDate;
  final DateTime endDate;
  final String? category;

  ReportParameters({
    required this.startDate,
    required this.endDate,
    this.category,
  });

  ReportParameters copyWith({
    DateTime? startDate,
    DateTime? endDate,
    String? category,
  }) {
    return ReportParameters(
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      category: category ?? this.category,
    );
  }
}

/// Current report parameters
final reportParametersProvider = StateProvider<ReportParameters>((ref) {
  final now = DateTime.now();
  final todayStart = DateTime(now.year, now.month, now.day);
  final todayEnd = todayStart.add(const Duration(days: 1));

  return ReportParameters(startDate: todayStart, endDate: todayEnd);
});

/// Get transaction report based on parameters
final transactionReportProvider = FutureProvider<TransactionReport>((
  ref,
) async {
  print('📊 [TransactionReport] Fetching transaction report...');
  final repository = ref.watch(adminRepositoryProvider);
  final params = ref.watch(reportParametersProvider);

  print('   Start date: ${params.startDate}');
  print('   End date: ${params.endDate}');
  print('   Category: ${params.category ?? "all"}');

  try {
    final report = await repository.getTransactionReport(
      startDate: params.startDate,
      endDate: params.endDate,
      category: params.category,
    );
    print('✅ [TransactionReport] Report fetched successfully');
    print('   Total transactions: ${report.totalTransactions}');
    print('   Total revenue: ${report.totalRevenue}');
    return report;
  } catch (e, stackTrace) {
    print('❌ [TransactionReport] Error fetching report: $e');
    print('   Stack trace: $stackTrace');
    rethrow;
  }
});

// ============================================================================
// ACTIVITY LOGS
// ============================================================================

/// Stream admin activity logs
final activityLogsProvider = StreamProvider<List<AdminActivityLog>>((ref) {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.streamActivityLogs(limit: 100);
});

/// Stream activity logs for specific admin
final activityLogsByAdminProvider =
    StreamProvider.family<List<AdminActivityLog>, String>((ref, adminId) {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.streamActivityLogs(limit: 50, adminId: adminId);
    });

// ============================================================================
// USER MANAGEMENT
// ============================================================================

/// Get users list
final usersProvider = FutureProvider<List<Map<String, dynamic>>>((ref) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getUsers(limit: 50);
});

/// Get specific user by ID
final userByIdProvider = FutureProvider.family<Map<String, dynamic>?, String>((
  ref,
  userId,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getUserById(userId);
});

/// Get user wallet
final userWalletProvider = FutureProvider.family<Map<String, dynamic>?, String>(
  (ref, userId) async {
    final repository = ref.watch(adminRepositoryProvider);
    return repository.getUserWallet(userId);
  },
);

/// Get user transactions
final userTransactionsProvider =
    FutureProvider.family<List<Map<String, dynamic>>, String>((
      ref,
      userId,
    ) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getUserTransactions(userId, limit: 20);
    });

// ============================================================================
// TRANSACTION MONITORING
// ============================================================================

/// Transaction filter state
class TransactionFilter {
  final String? status;
  final String? category;
  final int limit;

  TransactionFilter({this.status, this.category, this.limit = 100});

  TransactionFilter copyWith({String? status, String? category, int? limit}) {
    return TransactionFilter(
      status: status ?? this.status,
      category: category ?? this.category,
      limit: limit ?? this.limit,
    );
  }
}

/// Current transaction filter
final transactionFilterProvider = StateProvider<TransactionFilter>((ref) {
  return TransactionFilter();
});

/// Stream all transactions with filters
final allTransactionsProvider = StreamProvider<List<Map<String, dynamic>>>((
  ref,
) {
  print('💳 [TransactionMonitoring] Setting up transactions stream...');
  final repository = ref.watch(adminRepositoryProvider);
  final filter = ref.watch(transactionFilterProvider);

  print('   Filter - Status: ${filter.status ?? "all"}');
  print('   Filter - Category: ${filter.category ?? "all"}');
  print('   Filter - Limit: ${filter.limit}');

  return repository
      .streamAllTransactions(
        limit: filter.limit,
        status: filter.status,
        category: filter.category,
      )
      .map((transactions) {
        print(
          '📦 [TransactionMonitoring] Received ${transactions.length} transactions',
        );
        if (transactions.isNotEmpty) {
          print('   Sample transaction: ${transactions.first}');
        }
        return transactions;
      })
      .handleError((error, stackTrace) {
        print('❌ [TransactionMonitoring] Stream error: $error');
        print('   Stack trace: $stackTrace');
      });
});

/// Get specific transaction by ID
final transactionByIdProvider =
    FutureProvider.family<Map<String, dynamic>?, String>((
      ref,
      transactionId,
    ) async {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.getTransactionById(transactionId);
    });

// ============================================================================
// UI STATE PROVIDERS
// ============================================================================

/// Selected report period
final selectedReportPeriodProvider = StateProvider<ReportPeriod>((ref) {
  return ReportPeriod.today;
});

/// Is loading state for operations
final isLoadingProvider = StateProvider<bool>((ref) => false);

/// Error message state
final errorMessageProvider = StateProvider<String?>((ref) => null);

/// Success message state
final successMessageProvider = StateProvider<String?>((ref) => null);

/// Selected admin for editing
final selectedAdminProvider = StateProvider<AdminUser?>((ref) => null);

/// Selected user for viewing
final selectedUserProvider = StateProvider<String?>((ref) => null);

/// Selected transaction for viewing
final selectedTransactionProvider = StateProvider<String?>((ref) => null);

// ============================================================================
// COMPUTED PROVIDERS
// ============================================================================

/// Check if user is super admin
final isSuperAdminProvider = Provider<bool>((ref) {
  final adminAsync = ref.watch(currentAdminProvider);
  return adminAsync.when(
    data: (admin) => admin?.role == AdminRole.superAdmin,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// Check if user is admin or super admin
final isAdminProvider = Provider<bool>((ref) {
  final adminAsync = ref.watch(currentAdminProvider);
  return adminAsync.when(
    data: (admin) =>
        admin?.role == AdminRole.superAdmin || admin?.role == AdminRole.admin,
    loading: () => false,
    error: (_, __) => false,
  );
});

/// Get admin permissions list
final adminPermissionsProvider = Provider<List<AdminPermission>>((ref) {
  final adminAsync = ref.watch(currentAdminProvider);
  return adminAsync.when(
    data: (admin) => admin?.permissions ?? [],
    loading: () => [],
    error: (_, __) => [],
  );
});

/// Check if system is healthy
final isSystemHealthyProvider = Provider<bool>((ref) {
  final healthAsync = ref.watch(systemHealthProvider);
  return healthAsync.when(
    data: (health) => health?.isHealthy ?? false,
    loading: () => true, // Assume healthy while loading
    error: (_, __) => false,
  );
});

/// Get StroWallet balance
final stroWalletBalanceProvider = Provider<double>((ref) {
  final healthAsync = ref.watch(systemHealthProvider);
  return healthAsync.when(
    data: (health) => health?.stroWalletBalance ?? 0.0,
    loading: () => 0.0,
    error: (_, __) => 0.0,
  );
});

/// Today's statistics
final todayStatsProvider = Provider<Map<String, dynamic>>((ref) {
  final statsAsync = ref.watch(dashboardStatsProvider);
  return statsAsync.when(
    data: (stats) => {
      'transactions': stats.todayTransactions,
      'revenue': stats.todayRevenue,
      'profit': stats.todayProfit,
    },
    loading: () => {'transactions': 0, 'revenue': 0.0, 'profit': 0.0},
    error: (_, __) => {'transactions': 0, 'revenue': 0.0, 'profit': 0.0},
  );
});

// ============================================================================
// HELPER PROVIDERS FOR DATE RANGES
// ============================================================================

/// Get date range for selected period
final dateRangeForPeriodProvider = Provider<ReportParameters>((ref) {
  final period = ref.watch(selectedReportPeriodProvider);
  final now = DateTime.now();

  DateTime startDate;
  DateTime endDate;

  switch (period) {
    case ReportPeriod.today:
      startDate = DateTime(now.year, now.month, now.day);
      endDate = startDate.add(const Duration(days: 1));
      break;

    case ReportPeriod.yesterday:
      startDate = DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(const Duration(days: 1));
      endDate = DateTime(now.year, now.month, now.day);
      break;

    case ReportPeriod.last7Days:
      endDate = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 1));
      startDate = endDate.subtract(const Duration(days: 7));
      break;

    case ReportPeriod.last30Days:
      endDate = DateTime(
        now.year,
        now.month,
        now.day,
      ).add(const Duration(days: 1));
      startDate = endDate.subtract(const Duration(days: 30));
      break;

    case ReportPeriod.thisMonth:
      startDate = DateTime(now.year, now.month, 1);
      endDate = DateTime(now.year, now.month + 1, 1);
      break;

    case ReportPeriod.lastMonth:
      startDate = DateTime(now.year, now.month - 1, 1);
      endDate = DateTime(now.year, now.month, 1);
      break;

    case ReportPeriod.custom:
      // Use current report parameters
      final params = ref.watch(reportParametersProvider);
      return params;
  }

  return ReportParameters(startDate: startDate, endDate: endDate);
});

// ============================================================================
// MARKETPLACE ADMIN PROVIDERS (Legacy)
// ============================================================================

/// Marketplace admin repository provider
final marketplaceAdminRepositoryProvider =
    Provider<marketplace_admin.AdminRepository>((ref) {
      return marketplace_admin.AdminRepository();
    });

/// Admin Stats Provider
final adminStatsProvider = FutureProvider<AdminStats>((ref) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  return repository.getAdminStats();
});

/// Admin Merchants Provider
final adminMerchantsProvider =
    FutureProvider.family<List<AdminMerchant>, String?>((
      ref,
      statusFilter,
    ) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      return repository.getMerchants(statusFilter: statusFilter);
    });

/// Admin Orders Provider
final adminOrdersProvider = FutureProvider.family<List<AdminOrder>, String?>((
  ref,
  statusFilter,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  return repository.getOrders(statusFilter: statusFilter);
});

/// Admin Disputes Provider
final adminDisputesProvider =
    FutureProvider.family<List<AdminDispute>, String?>((
      ref,
      statusFilter,
    ) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      return repository.getDisputes(statusFilter: statusFilter);
    });

/// Admin Withdrawals Provider
final adminWithdrawalsProvider =
    FutureProvider.family<List<AdminWithdrawal>, String?>((
      ref,
      statusFilter,
    ) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      return repository.getWithdrawals(statusFilter: statusFilter);
    });

/// Admin Announcements Provider
final adminAnnouncementsProvider = FutureProvider<List<Announcement>>((
  ref,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  return repository.getAnnouncements();
});

/// Admin Settings Provider
final adminSettingsProvider = FutureProvider<AdminSettings>((ref) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  return repository.getAdminSettings();
});

/// Admin Single Merchant Provider
final adminMerchantProvider = FutureProvider.family<AdminMerchant, String>((
  ref,
  merchantId,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  return repository.getMerchantById(merchantId);
});

/// Admin Users Provider (marketplace version)
final adminUsersProvider = FutureProvider<List<AdminUser>>((ref) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  return repository.getUsers();
});

// Action Providers

/// Approve Merchant Provider
final approveMerchantProvider = FutureProvider.family<void, String>((
  ref,
  merchantId,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  await repository.approveMerchant(merchantId);
  ref.invalidate(adminMerchantsProvider);
  ref.invalidate(adminStatsProvider);
});

/// Reject Merchant Provider
final rejectMerchantProvider = FutureProvider.family<void, Map<String, String>>(
  (ref, params) async {
    final repository = ref.watch(marketplaceAdminRepositoryProvider);
    await repository.rejectMerchant(params['merchantId']!, params['reason']!);
    ref.invalidate(adminMerchantsProvider);
    ref.invalidate(adminStatsProvider);
  },
);

/// Suspend Merchant Provider
final suspendMerchantProvider =
    FutureProvider.family<void, Map<String, String>>((ref, params) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      await repository.suspendMerchant(
        params['merchantId']!,
        params['reason']!,
      );
      ref.invalidate(adminMerchantsProvider);
    });

/// Unsuspend Merchant Provider
final unsuspendMerchantProvider = FutureProvider.family<void, String>((
  ref,
  merchantId,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  await repository.unsuspendMerchant(merchantId);
  ref.invalidate(adminMerchantsProvider);
});

/// Update Order Status Provider
final updateOrderStatusProvider =
    FutureProvider.family<void, Map<String, String>>((ref, params) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      await repository.updateOrderStatus(params['orderId']!, params['status']!);
      ref.invalidate(adminOrdersProvider);
      ref.invalidate(adminStatsProvider);
    });

/// Process Refund Provider
final processRefundProvider = FutureProvider.family<void, Map<String, dynamic>>(
  (ref, params) async {
    final repository = ref.watch(marketplaceAdminRepositoryProvider);
    await repository.processRefund(
      params['orderId'] as String,
      params['amount'] as double,
      params['reason'] as String,
    );
    ref.invalidate(adminOrdersProvider);
  },
);

/// Resolve Dispute Provider
final resolveDisputeProvider = FutureProvider.family<void, Map<String, String>>(
  (ref, params) async {
    final repository = ref.watch(marketplaceAdminRepositoryProvider);
    await repository.resolveDispute(
      params['disputeId']!,
      params['resolution']!,
      params['resolutionNotes'] ?? '',
    );
    ref.invalidate(adminDisputesProvider);
    ref.invalidate(adminStatsProvider);
  },
);

/// Update Admin Settings Provider
final updateAdminSettingsProvider = FutureProvider.family<void, AdminSettings>((
  ref,
  settings,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  await repository.updateAdminSettings(settings);
  ref.invalidate(adminSettingsProvider);
});

/// Verify User Provider
final verifyUserProvider = FutureProvider.family<void, String>((
  ref,
  userId,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  await repository.verifyUser(userId);
  ref.invalidate(adminUsersProvider);
});

/// Suspend User Provider
final suspendUserProvider = FutureProvider.family<void, Map<String, String>>((
  ref,
  params,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  await repository.suspendUser(params['userId']!, params['reason'] ?? '');
  ref.invalidate(adminUsersProvider);
  ref.invalidate(adminStatsProvider);
});

/// Unsuspend User Provider
final unsuspendUserProvider = FutureProvider.family<void, String>((
  ref,
  userId,
) async {
  final repository = ref.watch(marketplaceAdminRepositoryProvider);
  await repository.unsuspendUser(userId);
  ref.invalidate(adminUsersProvider);
  ref.invalidate(adminStatsProvider);
});

/// Approve Withdrawal Provider
final approveWithdrawalProvider =
    FutureProvider.family<void, Map<String, String>>((ref, params) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      await repository.approveWithdrawal(
        params['withdrawalId']!,
        params['bankTransactionId']!,
      );
      ref.invalidate(adminWithdrawalsProvider);
      ref.invalidate(adminStatsProvider);
    });

/// Reject Withdrawal Provider
final rejectWithdrawalProvider =
    FutureProvider.family<void, Map<String, String>>((ref, params) async {
      final repository = ref.watch(marketplaceAdminRepositoryProvider);
      await repository.rejectWithdrawal(
        params['withdrawalId']!,
        params['reason']!,
      );
      ref.invalidate(adminWithdrawalsProvider);
      ref.invalidate(adminStatsProvider);
    });

// ============================================================================
// ANNOUNCEMENTS
// ============================================================================

/// Stream announcements with optional filters
final announcementsStreamProvider =
    StreamProvider.family<
      List<Announcement>,
      ({
        AnnouncementRecipient? recipientFilter,
        AnnouncementStatus? statusFilter,
        bool? pinnedOnly,
      })
    >((ref, filters) {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.streamAnnouncements(
        recipientFilter: filters.recipientFilter,
        statusFilter: filters.statusFilter,
        pinnedOnly: filters.pinnedOnly,
      );
    });

/// Stream pinned announcements for shops tab
final pinnedAnnouncementsProvider =
    StreamProvider.family<List<Announcement>, AnnouncementRecipient?>((
      ref,
      recipientFilter,
    ) {
      final repository = ref.watch(adminRepositoryProvider);
      return repository.streamPinnedAnnouncements(
        recipientFilter: recipientFilter,
      );
    });

/// Get announcement stats
final announcementStatsProvider = FutureProvider<Map<String, dynamic>>((
  ref,
) async {
  final repository = ref.watch(adminRepositoryProvider);
  return repository.getAnnouncementStats();
});

// ============================================================================
// MARKETPLACE CATEGORY MANAGEMENT (Admin)
// ============================================================================

/// Category repository provider for admin (uses shared categoryRepositoryProvider)
final adminCategoryRepositoryProvider = Provider<CategoryRepository>((ref) {
  return ref.watch(categoryRepositoryProvider);
});

/// Stream all categories for admin (including inactive)
final adminAllCategoriesProvider = StreamProvider<List<Category>>((ref) {
  final repository = ref.watch(adminCategoryRepositoryProvider);
  return repository.watchCategoriesForAdmin(onlyActive: false);
});

/// Get all categories for admin as FutureProvider
final adminAllCategoriesFutureProvider = FutureProvider<List<Category>>((
  ref,
) async {
  final repository = ref.watch(adminCategoryRepositoryProvider);
  return await repository.getAllCategoriesForAdmin();
});

/// Create category action provider
final createCategoryProvider =
    FutureProvider.family<Category, Map<String, dynamic>>((ref, params) async {
      final repository = ref.watch(adminCategoryRepositoryProvider);
      final category = await repository.createCategory(
        name: params['name'] as String,
        slug: params['slug'] as String,
        iconUrl: params['iconUrl'] as String?,
        description: params['description'] as String?,
        sortOrder: params['sortOrder'] as int? ?? 0,
        isActive: params['isActive'] as bool? ?? true,
      );
      ref.invalidate(adminAllCategoriesProvider);
      ref.invalidate(adminAllCategoriesFutureProvider);
      return category;
    });

/// Update category action provider
final updateCategoryProvider =
    FutureProvider.family<Category, Map<String, dynamic>>((ref, params) async {
      final repository = ref.watch(adminCategoryRepositoryProvider);
      final category = await repository.updateCategory(
        id: params['id'] as String,
        name: params['name'] as String?,
        slug: params['slug'] as String?,
        iconUrl: params['iconUrl'] as String?,
        description: params['description'] as String?,
        sortOrder: params['sortOrder'] as int?,
        isActive: params['isActive'] as bool?,
      );
      ref.invalidate(adminAllCategoriesProvider);
      ref.invalidate(adminAllCategoriesFutureProvider);
      return category;
    });

/// Delete category action provider
final deleteCategoryProvider = FutureProvider.family<void, String>((
  ref,
  categoryId,
) async {
  final repository = ref.watch(adminCategoryRepositoryProvider);
  await repository.deleteCategory(categoryId);
  ref.invalidate(adminAllCategoriesProvider);
  ref.invalidate(adminAllCategoriesFutureProvider);
});

/// Reorder categories action provider
final reorderCategoriesProvider =
    FutureProvider.family<void, List<Map<String, dynamic>>>((
      ref,
      categories,
    ) async {
      final repository = ref.watch(adminCategoryRepositoryProvider);
      for (final cat in categories) {
        await repository.updateCategory(
          id: cat['id'] as String,
          sortOrder: cat['sortOrder'] as int,
        );
      }
      ref.invalidate(adminAllCategoriesProvider);
      ref.invalidate(adminAllCategoriesFutureProvider);
    });
