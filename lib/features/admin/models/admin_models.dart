// Admin Models - Phase 4
// Models for admin users, permissions, activity logs, system configuration, and notifications

import 'package:cloud_firestore/cloud_firestore.dart';

// ============================================================================
// ENUMS
// ============================================================================

/// Admin role types
enum AdminRole {
  superAdmin,
  admin,
  support,
  viewer;

  String get displayName {
    switch (this) {
      case AdminRole.superAdmin:
        return 'Super Admin';
      case AdminRole.admin:
        return 'Admin';
      case AdminRole.support:
        return 'Support';
      case AdminRole.viewer:
        return 'Viewer';
    }
  }

  String get value {
    switch (this) {
      case AdminRole.superAdmin:
        return 'super_admin';
      case AdminRole.admin:
        return 'admin';
      case AdminRole.support:
        return 'support';
      case AdminRole.viewer:
        return 'viewer';
    }
  }

  static AdminRole fromString(String value) {
    switch (value) {
      case 'super_admin':
        return AdminRole.superAdmin;
      case 'admin':
        return AdminRole.admin;
      case 'support':
        return AdminRole.support;
      case 'viewer':
        return AdminRole.viewer;
      default:
        return AdminRole.viewer;
    }
  }
}

/// Helper to log permission checks in admin screens
void logPermissionCheck(
  String screenName,
  AdminPermission permission,
  bool hasAccess,
) {
  print('🔐 [$screenName] Permission check:');
  print('   Permission: ${permission.displayName} (${permission.value})');
  print('   Has Access: ${hasAccess ? '✅ Yes' : '❌ No'}');
}

/// Admin permission types
enum AdminPermission {
  // Dashboard permissions
  viewDashboard,

  // Configuration permissions
  manageStroWalletConfig,
  updateConfig, // Alias for manageStroWalletConfig
  manageProfitSettings,
  updateProfitSettings, // Alias for manageProfitSettings
  manageSystemSettings,
  checkBalance,

  // Transaction permissions
  viewTransactions,
  manageTransactions,
  refundTransactions,
  exportTransactions,

  // User permissions
  viewUsers,
  manageUsers,
  suspendUsers,

  // Report permissions
  viewReports,
  exportReports,

  // System permissions
  viewSystemHealth,
  viewActivityLogs,
  manageAdmins,

  // ZealPoints permissions
  manageZealPoints;

  String get displayName {
    switch (this) {
      case AdminPermission.viewDashboard:
        return 'View Dashboard';
      case AdminPermission.manageStroWalletConfig:
      case AdminPermission.updateConfig:
        return 'Manage StroWallet Config';
      case AdminPermission.manageProfitSettings:
      case AdminPermission.updateProfitSettings:
        return 'Manage Profit Settings';
      case AdminPermission.manageSystemSettings:
        return 'Manage System Settings';
      case AdminPermission.checkBalance:
        return 'Check Balance';
      case AdminPermission.viewTransactions:
        return 'View Transactions';
      case AdminPermission.manageTransactions:
        return 'Manage Transactions';
      case AdminPermission.refundTransactions:
        return 'Refund Transactions';
      case AdminPermission.exportTransactions:
        return 'Export Transactions';
      case AdminPermission.viewUsers:
        return 'View Users';
      case AdminPermission.manageUsers:
        return 'Manage Users';
      case AdminPermission.suspendUsers:
        return 'Suspend Users';
      case AdminPermission.viewReports:
        return 'View Reports';
      case AdminPermission.exportReports:
        return 'Export Reports';
      case AdminPermission.viewSystemHealth:
        return 'View System Health';
      case AdminPermission.viewActivityLogs:
        return 'View Activity Logs';
      case AdminPermission.manageAdmins:
        return 'Manage Admins';
      case AdminPermission.manageZealPoints:
        return 'Manage ZealPoints';
    }
  }

  String get value {
    // Convert camelCase enum name to snake_case for Firestore
    return name.replaceAllMapped(
      RegExp(r'[A-Z]'),
      (match) => '_${match.group(0)!.toLowerCase()}',
    );
  }
}

/// Report period types
enum ReportPeriod {
  today,
  yesterday,
  last7Days,
  last30Days,
  thisMonth,
  lastMonth,
  custom;

  String get displayName {
    switch (this) {
      case ReportPeriod.today:
        return 'Today';
      case ReportPeriod.yesterday:
        return 'Yesterday';
      case ReportPeriod.last7Days:
        return 'Last 7 Days';
      case ReportPeriod.last30Days:
        return 'Last 30 Days';
      case ReportPeriod.thisMonth:
        return 'This Month';
      case ReportPeriod.lastMonth:
        return 'Last Month';
      case ReportPeriod.custom:
        return 'Custom Range';
    }
  }
}

/// Admin activity action types
enum AdminActivityAction {
  login,
  logout,
  updateConfig,
  updateProfitSettings,
  viewTransaction,
  refundTransaction,
  viewUser,
  suspendUser,
  createAdmin,
  updateAdmin,
  deleteAdmin,
  exportReport,
  checkSystemHealth;

  String get displayName {
    switch (this) {
      case AdminActivityAction.login:
        return 'Login';
      case AdminActivityAction.logout:
        return 'Logout';
      case AdminActivityAction.updateConfig:
        return 'Update Configuration';
      case AdminActivityAction.updateProfitSettings:
        return 'Update Profit Settings';
      case AdminActivityAction.viewTransaction:
        return 'View Transaction';
      case AdminActivityAction.refundTransaction:
        return 'Refund Transaction';
      case AdminActivityAction.viewUser:
        return 'View User';
      case AdminActivityAction.suspendUser:
        return 'Suspend User';
      case AdminActivityAction.createAdmin:
        return 'Create Admin';
      case AdminActivityAction.updateAdmin:
        return 'Update Admin';
      case AdminActivityAction.deleteAdmin:
        return 'Delete Admin';
      case AdminActivityAction.exportReport:
        return 'Export Report';
      case AdminActivityAction.checkSystemHealth:
        return 'Check System Health';
    }
  }
}

// ============================================================================
// MODELS
// ============================================================================

/// Admin User Model
class AdminUser {
  final String id;
  final String email;
  final String displayName;
  final AdminRole role;
  final List<AdminPermission> permissions;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;
  final String? phoneNumber;
  final String? photoUrl;

  // Additional properties for marketplace admin compatibility
  final String? username;
  final String? fullName;
  final String? avatarUrl;
  final bool isMerchant;
  final bool isSuspended;
  final bool isVerified;
  final int? totalOrders;
  final double? totalSpent;
  final DateTime? lastActive;

  AdminUser({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.permissions,
    this.isActive = true,
    required this.createdAt,
    this.lastLoginAt,
    this.phoneNumber,
    this.photoUrl,
    this.username,
    this.fullName,
    this.avatarUrl,
    this.isMerchant = false,
    this.isSuspended = false,
    this.isVerified = false,
    this.totalOrders,
    this.totalSpent,
    this.lastActive,
  });

  // Check if admin has specific permission
  bool hasPermission(AdminPermission permission) {
    print('🔐 [AdminUser] Checking permission: ${permission.value}');
    print('   User ID: $id');
    print('   Email: $email');
    print('   Role: ${role.value}');
    print('   Permissions: ${permissions.map((p) => p.value).toList()}');

    // Super admins have all permissions
    if (role == AdminRole.superAdmin) {
      print('   ✅ Super Admin - Access granted automatically');
      return true;
    }

    // Check for exact match
    final hasExactMatch = permissions.contains(permission);
    print('   Exact match for ${permission.value}: $hasExactMatch');

    // Check for alias permissions
    bool hasAccess = hasExactMatch;

    // Handle updateConfig alias for manageStroWalletConfig
    if (permission == AdminPermission.updateConfig ||
        permission == AdminPermission.manageStroWalletConfig) {
      hasAccess =
          permissions.contains(AdminPermission.updateConfig) ||
          permissions.contains(AdminPermission.manageStroWalletConfig);
      print(
        '   Checking updateConfig/manageStroWalletConfig alias: $hasAccess',
      );
    }

    // Handle updateProfitSettings alias for manageProfitSettings
    if (permission == AdminPermission.updateProfitSettings ||
        permission == AdminPermission.manageProfitSettings) {
      hasAccess =
          permissions.contains(AdminPermission.updateProfitSettings) ||
          permissions.contains(AdminPermission.manageProfitSettings);
      print(
        '   Checking updateProfitSettings/manageProfitSettings alias: $hasAccess',
      );
    }

    print('   Final result: ${hasAccess ? "✅ GRANTED" : "❌ DENIED"}');
    return hasAccess;
  }

  // Check if admin has any of the permissions
  bool hasAnyPermission(List<AdminPermission> perms) {
    if (role == AdminRole.superAdmin) return true;
    return perms.any((p) => permissions.contains(p));
  }

  factory AdminUser.fromJson(Map<String, dynamic> json, String id) {
    print('🔄 [AdminUser.fromJson] Parsing admin user');
    print('   ID: $id');
    print('   Raw JSON: $json');

    final permissionsRaw = json['permissions'] as List<dynamic>?;
    print('   Raw permissions: $permissionsRaw');

    final parsedPermissions =
        permissionsRaw?.map((p) {
          print('     Parsing permission: $p (type: ${p.runtimeType})');
          try {
            final permission = AdminPermission.values.firstWhere(
              (e) => e.value == p,
              orElse: () {
                print('       ⚠️ No matching enum for: $p');
                return AdminPermission.viewTransactions;
              },
            );
            print('       ✅ Matched to: ${permission.value}');
            return permission;
          } catch (e) {
            print('       ❌ Error parsing: $e');
            return AdminPermission.viewTransactions;
          }
        }).toList() ??
        [];

    print(
      '   Final parsed permissions: ${parsedPermissions.map((p) => p.value).toList()}',
    );

    // Handle missing display_name field
    final displayName =
        json['display_name'] as String? ??
        json['email'] as String? ??
        json['username'] as String? ??
        'Admin User';

    return AdminUser(
      id: id,
      email: json['email'] as String,
      displayName: displayName,
      role: AdminRole.fromString(json['role'] as String),
      permissions: parsedPermissions,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: (json['created_at'] as Timestamp).toDate(),
      lastLoginAt: json['last_login_at'] != null
          ? (json['last_login_at'] as Timestamp).toDate()
          : null,
      phoneNumber: json['phone_number'] as String?,
      photoUrl: json['photo_url'] as String?,
      username: json['username'] as String?,
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isMerchant: json['is_merchant'] as bool? ?? false,
      isSuspended: json['is_suspended'] as bool? ?? false,
      isVerified: json['is_verified'] as bool? ?? false,
      totalOrders: json['total_orders'] as int?,
      totalSpent: (json['total_spent'] as num?)?.toDouble(),
      lastActive: json['last_active'] != null
          ? (json['last_active'] as Timestamp).toDate()
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'email': email,
      'display_name': displayName,
      'role': role.value,
      'permissions': permissions.map((p) => p.value).toList(),
      'is_active': isActive,
      'created_at': Timestamp.fromDate(createdAt),
      'last_login_at': lastLoginAt != null
          ? Timestamp.fromDate(lastLoginAt!)
          : null,
      'phone_number': phoneNumber,
      'photo_url': photoUrl,
      'username': username,
      'full_name': fullName,
      'avatar_url': avatarUrl,
      'is_merchant': isMerchant,
      'is_suspended': isSuspended,
      'is_verified': isVerified,
    };
  }

  AdminUser copyWith({
    String? displayName,
    AdminRole? role,
    List<AdminPermission>? permissions,
    bool? isActive,
    DateTime? lastLoginAt,
    String? phoneNumber,
    String? photoUrl,
    String? username,
    String? fullName,
    String? avatarUrl,
    bool? isMerchant,
    bool? isSuspended,
    bool? isVerified,
    int? totalOrders,
    double? totalSpent,
    DateTime? lastActive,
  }) {
    return AdminUser(
      id: id,
      email: email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      permissions: permissions ?? this.permissions,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      photoUrl: photoUrl ?? this.photoUrl,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isMerchant: isMerchant ?? this.isMerchant,
      isSuspended: isSuspended ?? this.isSuspended,
      isVerified: isVerified ?? this.isVerified,
      totalOrders: totalOrders ?? this.totalOrders,
      totalSpent: totalSpent ?? this.totalSpent,
      lastActive: lastActive ?? this.lastActive,
    );
  }
}

/// Admin Activity Log Model
class AdminActivityLog {
  final String id;
  final String adminId;
  final String adminEmail;
  final String adminName;
  final String action;
  final String details;
  final Map<String, dynamic> metadata;
  final DateTime timestamp;
  final String? ipAddress;
  final String? userAgent;

  AdminActivityLog({
    required this.id,
    required this.adminId,
    required this.adminEmail,
    required this.adminName,
    required this.action,
    required this.details,
    this.metadata = const {},
    required this.timestamp,
    this.ipAddress,
    this.userAgent,
  });

  factory AdminActivityLog.fromJson(Map<String, dynamic> json, String id) {
    return AdminActivityLog(
      id: id,
      adminId: json['admin_id'] as String,
      adminEmail: json['admin_email'] as String,
      adminName: json['admin_name'] as String? ?? json['admin_email'] as String,
      action: json['action'] as String,
      details: json['details'] as String? ?? '',
      metadata: Map<String, dynamic>.from(json['metadata'] as Map? ?? {}),
      timestamp: (json['timestamp'] as Timestamp).toDate(),
      ipAddress: json['ip_address'] as String?,
      userAgent: json['user_agent'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'admin_id': adminId,
      'admin_email': adminEmail,
      'admin_name': adminName,
      'action': action,
      'details': details,
      'metadata': metadata,
      'timestamp': Timestamp.fromDate(timestamp),
      'ip_address': ipAddress,
      'user_agent': userAgent,
    };
  }
}

/// Transaction Report Model
class TransactionReport {
  final DateTime startDate;
  final DateTime endDate;
  final int totalTransactions;
  final double totalAmount;
  final double totalProfit;
  final int successfulTransactions;
  final int failedTransactions;
  final int pendingTransactions;
  final Map<String, CategoryStats> categoryBreakdown;

  TransactionReport({
    required this.startDate,
    required this.endDate,
    required this.totalTransactions,
    required this.totalAmount,
    required this.totalProfit,
    required this.successfulTransactions,
    required this.failedTransactions,
    required this.pendingTransactions,
    required this.categoryBreakdown,
  });

  double get successRate => totalTransactions > 0
      ? (successfulTransactions / totalTransactions) * 100
      : 0;

  double get averageTransactionAmount =>
      totalTransactions > 0 ? totalAmount / totalTransactions : 0;

  // Alias properties for backward compatibility
  double get averageTransactionValue => averageTransactionAmount;
  double get totalRevenue => totalAmount;

  factory TransactionReport.fromJson(Map<String, dynamic> json) {
    // Helper function to safely cast nested maps
    Map<String, dynamic> _castMap(dynamic value) {
      if (value is Map<String, dynamic>) {
        return value;
      } else if (value is Map) {
        return Map<String, dynamic>.from(value);
      }
      return {};
    }

    return TransactionReport(
      startDate: DateTime.parse(json['start_date'] as String),
      endDate: DateTime.parse(json['end_date'] as String),
      totalTransactions: json['total_transactions'] as int,
      totalAmount: (json['total_amount'] as num).toDouble(),
      totalProfit: (json['total_profit'] as num).toDouble(),
      successfulTransactions: json['successful_transactions'] as int,
      failedTransactions: json['failed_transactions'] as int,
      pendingTransactions: json['pending_transactions'] as int,
      categoryBreakdown: _castMap(json['category_breakdown']).map(
        (key, value) => MapEntry(key, CategoryStats.fromJson(_castMap(value))),
      ),
    );
  }
}

/// Category Statistics Model
class CategoryStats {
  final int count;
  final double amount;
  final double profit;

  CategoryStats({
    required this.count,
    required this.amount,
    required this.profit,
  });

  factory CategoryStats.fromJson(Map<String, dynamic> json) {
    return CategoryStats(
      count: json['count'] as int,
      amount: (json['amount'] as num).toDouble(),
      profit: (json['profit'] as num).toDouble(),
    );
  }
}

/// System Health Status Model
class SystemHealthStatus {
  final bool isHealthy;
  final double stroWalletBalance;
  final bool stroWalletApiHealthy;
  final bool firestoreHealthy;
  final bool rtdbHealthy;
  final bool functionsHealthy;
  final bool apiOnline;
  final int errorCount24h;
  final DateTime lastChecked;
  final Map<String, dynamic> services;
  final List<Map<String, dynamic>> recentErrors;

  SystemHealthStatus({
    required this.isHealthy,
    required this.stroWalletBalance,
    required this.stroWalletApiHealthy,
    required this.firestoreHealthy,
    required this.rtdbHealthy,
    required this.functionsHealthy,
    required this.apiOnline,
    required this.errorCount24h,
    required this.lastChecked,
    required this.services,
    this.recentErrors = const [],
  });

  factory SystemHealthStatus.fromJson(Map<String, dynamic> json) {
    return SystemHealthStatus(
      isHealthy: json['is_healthy'] as bool? ?? true,
      stroWalletBalance:
          (json['strowallet_balance'] as num?)?.toDouble() ?? 0.0,
      stroWalletApiHealthy: json['strowallet_api_healthy'] as bool? ?? true,
      firestoreHealthy: json['firestore_healthy'] as bool? ?? true,
      rtdbHealthy: json['rtdb_healthy'] as bool? ?? true,
      functionsHealthy: json['functions_healthy'] as bool? ?? true,
      apiOnline: json['api_online'] as bool? ?? true,
      errorCount24h: json['error_count_24h'] as int? ?? 0,
      lastChecked: json['last_checked'] != null
          ? DateTime.parse(json['last_checked'] as String)
          : DateTime.now(),
      services: Map<String, dynamic>.from(json['services'] as Map? ?? {}),
      recentErrors:
          (json['recent_errors'] as List<dynamic>?)
              ?.map((e) => Map<String, dynamic>.from(e as Map))
              .toList() ??
          [],
    );
  }
}

/// Dashboard Statistics Model
class DashboardStats {
  final int todayTransactions;
  final double todayRevenue;
  final double todayProfit;
  final int todayFailedTransactions;
  final int todayDeposits;
  final double todayDepositAmount;
  final int activeUsers;
  final int totalUsers;
  final int totalTransactions;
  final double totalRevenue;
  final double totalProfit;
  final int totalDeposits;
  final double totalDepositAmount;
  final int totalWithdrawals;
  final double totalWithdrawalAmount;
  final double totalWalletBalance;
  final double stroWalletBalance;
  final double? vtuNaijaBalance;
  final String? vtuNaijaStatus;
  final String? vtuNaijaLastChecked;
  final Map<String, dynamic> categoryBreakdown;
  final Map<String, int> transactionsByCategory;
  final List<RecentTransaction> recentTransactions;

  DashboardStats({
    required this.todayTransactions,
    required this.todayRevenue,
    required this.todayProfit,
    this.todayFailedTransactions = 0,
    this.todayDeposits = 0,
    this.todayDepositAmount = 0.0,
    required this.activeUsers,
    required this.totalUsers,
    this.totalTransactions = 0,
    this.totalRevenue = 0.0,
    this.totalProfit = 0.0,
    this.totalDeposits = 0,
    this.totalDepositAmount = 0.0,
    this.totalWithdrawals = 0,
    this.totalWithdrawalAmount = 0.0,
    this.totalWalletBalance = 0.0,
    required this.stroWalletBalance,
    this.vtuNaijaBalance,
    this.vtuNaijaStatus,
    this.vtuNaijaLastChecked,
    this.categoryBreakdown = const {},
    required this.transactionsByCategory,
    required this.recentTransactions,
  });

  factory DashboardStats.fromJson(Map<String, dynamic> json) {
    // Helper to safely cast maps
    Map<String, dynamic> _castMapStringDynamic(dynamic value) {
      if (value is Map<String, dynamic>) return value;
      if (value is Map) return Map<String, dynamic>.from(value);
      return {};
    }

    Map<String, int> _castMapStringInt(dynamic value) {
      if (value is Map<String, int>) return value;
      if (value is Map) {
        return value.map(
          (k, v) => MapEntry(k.toString(), (v as num?)?.toInt() ?? 0),
        );
      }
      return {};
    }

    return DashboardStats(
      todayTransactions: json['today_transactions'] as int? ?? 0,
      todayRevenue: (json['today_revenue'] as num?)?.toDouble() ?? 0.0,
      todayProfit: (json['today_profit'] as num?)?.toDouble() ?? 0.0,
      todayFailedTransactions: json['today_failed_transactions'] as int? ?? 0,
      todayDeposits: json['today_deposits'] as int? ?? 0,
      todayDepositAmount:
          (json['today_deposit_amount'] as num?)?.toDouble() ?? 0.0,
      activeUsers: json['active_users'] as int? ?? 0,
      totalUsers: json['total_users'] as int? ?? 0,
      totalTransactions: json['total_transactions'] as int? ?? 0,
      totalRevenue: (json['total_revenue'] as num?)?.toDouble() ?? 0.0,
      totalProfit: (json['total_profit'] as num?)?.toDouble() ?? 0.0,
      totalDeposits: json['total_deposits'] as int? ?? 0,
      totalDepositAmount:
          (json['total_deposit_amount'] as num?)?.toDouble() ?? 0.0,
      totalWithdrawals: json['total_withdrawals'] as int? ?? 0,
      totalWithdrawalAmount:
          (json['total_withdrawal_amount'] as num?)?.toDouble() ?? 0.0,
      totalWalletBalance:
          (json['total_wallet_balance'] as num?)?.toDouble() ?? 0.0,
      stroWalletBalance:
          (json['strowallet_balance'] as num?)?.toDouble() ?? 0.0,
      vtuNaijaBalance: (json['vtu_naija_balance'] as num?)?.toDouble(),
      vtuNaijaStatus: json['vtu_naija_status'] as String?,
      vtuNaijaLastChecked: json['vtu_naija_last_checked'] as String?,
      categoryBreakdown: _castMapStringDynamic(json['category_breakdown']),
      transactionsByCategory: _castMapStringInt(
        json['transactions_by_category'],
      ),
      recentTransactions:
          (json['recent_transactions'] as List<dynamic>?)
              ?.map((t) => RecentTransaction.fromJson(_castMapStringDynamic(t)))
              .toList() ??
          [],
    );
  }
}

/// Recent Transaction Summary Model
class RecentTransaction {
  final String id;
  final String category;
  final double amount;
  final String status;
  final DateTime timestamp;
  final String userId;

  RecentTransaction({
    required this.id,
    required this.category,
    required this.amount,
    required this.status,
    required this.timestamp,
    required this.userId,
  });

  factory RecentTransaction.fromJson(Map<String, dynamic> json) {
    return RecentTransaction(
      id: json['id'] as String,
      category: json['category'] as String,
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      userId: json['user_id'] as String,
    );
  }
}

// ============================================================================
// PERMISSION HELPERS
// ============================================================================

/// Get default permissions for each role
class RolePermissions {
  static List<AdminPermission> getDefaultPermissions(AdminRole role) {
    switch (role) {
      case AdminRole.superAdmin:
        return AdminPermission.values; // All permissions

      case AdminRole.admin:
        return [
          AdminPermission.manageStroWalletConfig,
          AdminPermission.manageProfitSettings,
          AdminPermission.viewTransactions,
          AdminPermission.refundTransactions,
          AdminPermission.exportTransactions,
          AdminPermission.viewUsers,
          AdminPermission.viewReports,
          AdminPermission.exportReports,
          AdminPermission.viewSystemHealth,
          AdminPermission.viewActivityLogs,
        ];

      case AdminRole.support:
        return [
          AdminPermission.viewTransactions,
          AdminPermission.viewUsers,
          AdminPermission.viewReports,
          AdminPermission.viewActivityLogs,
        ];

      case AdminRole.viewer:
        return [AdminPermission.viewTransactions, AdminPermission.viewReports];
    }
  }
}

// ============================================================================
// MARKETPLACE ADMIN MODELS (Legacy)
// ============================================================================

/// Admin Stats Model (for marketplace dashboard)
class AdminStats {
  final int totalUsers;
  final int approvedMerchants;
  final int totalOrders;
  final int openDisputes;
  final int pendingWithdrawals;
  final int pendingMerchants;

  AdminStats({
    required this.totalUsers,
    required this.approvedMerchants,
    required this.totalOrders,
    required this.openDisputes,
    required this.pendingWithdrawals,
    required this.pendingMerchants,
  });
}

/// Admin Merchant Model (for marketplace merchant management)
class AdminMerchant {
  final String id;
  final String userId;
  final String businessName;
  final String contactEmail;
  final String? contactPhone;
  final String approvalStatus;
  final DateTime createdAt;
  final String? fullName;
  final String? avatarUrl;
  final String? logo_url;
  final String? merchantProfileName;
  final String? email;
  final String? phone;
  final String? website;
  final String? businessAddress;
  final double? rating;
  final int? totalProducts;
  final int? totalOrders;
  final double? responseRate;
  final String? description;
  final String? businessRegistration;
  final String? taxId;
  final bool verified;
  final bool isSuspended;

  AdminMerchant({
    required this.id,
    required this.userId,
    required this.businessName,
    required this.contactEmail,
    this.contactPhone,
    required this.approvalStatus,
    required this.createdAt,
    this.fullName,
    this.avatarUrl,
    this.logo_url,
    this.merchantProfileName,
    this.email,
    this.phone,
    this.website,
    this.businessAddress,
    this.rating,
    this.totalProducts,
    this.totalOrders,
    this.responseRate,
    this.description,
    this.businessRegistration,
    this.taxId,
    this.verified = false,
    this.isSuspended = false,
  });

  factory AdminMerchant.fromJson(Map<String, dynamic> json) {
    final profileData = json['profiles'] as Map<String, dynamic>?;
    // Support both merchant document field names (store_name, business_email, etc.)
    // and legacy field names (business_name, contact_email, etc.)
    return AdminMerchant(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      businessName:
          json['store_name'] as String? ??
          json['business_name'] as String? ??
          'Unknown Business',
      contactEmail:
          json['business_email'] as String? ??
          json['contact_email'] as String? ??
          json['email'] as String? ??
          '',
      contactPhone:
          json['business_phone'] as String? ?? json['contact_phone'] as String?,
      approvalStatus: json['approval_status'] as String? ?? 'pending',
      createdAt: json['created_at'] != null
          ? (json['created_at'] as Timestamp).toDate()
          : (json['submitted_at'] != null
                ? (json['submitted_at'] as Timestamp).toDate()
                : DateTime.now()),
      fullName: profileData?['full_name'] as String?,
      avatarUrl: profileData?['avatar_url'] as String?,
      logo_url:
          json['store_logo_url'] as String? ?? json['logo_url'] as String?,
      merchantProfileName: json['merchant_profile_name'] as String?,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      website: json['website'] as String?,
      businessAddress: json['business_address'] as String?,
      rating: (json['rating'] as num?)?.toDouble(),
      totalProducts: json['total_products'] as int?,
      totalOrders: json['total_orders'] as int?,
      responseRate: (json['response_rate'] as num?)?.toDouble(),
      description:
          json['store_description'] as String? ??
          json['description'] as String?,
      businessRegistration: json['business_registration'] as String?,
      taxId: json['tax_id'] as String?,
      verified: json['verified'] as bool? ?? false,
      isSuspended: json['is_suspended'] as bool? ?? false,
    );
  }
}

/// Admin Order Model (for marketplace order management)
class AdminOrder {
  final String id;
  final String userId;
  final String merchantId;
  final String status;
  final double totalAmount;
  final DateTime createdAt;
  final String? customerName;
  final String? merchantName;
  final int? itemCount;
  final String? buyerName;
  final String? trackingNumber;
  final DateTime? deliveredAt;

  AdminOrder({
    required this.id,
    required this.userId,
    required this.merchantId,
    required this.status,
    required this.totalAmount,
    required this.createdAt,
    this.customerName,
    this.merchantName,
    this.itemCount,
    this.buyerName,
    this.trackingNumber,
    this.deliveredAt,
  });

  factory AdminOrder.fromJson(Map<String, dynamic> json) {
    return AdminOrder(
      id: json['id'] as String,
      userId: json['user_id'] as String,
      merchantId: json['merchant_id'] as String,
      status: json['status'] as String,
      totalAmount: (json['total_amount'] as num).toDouble(),
      createdAt: (json['created_at'] as Timestamp).toDate(),
      customerName: json['customer_name'] as String?,
      merchantName: json['merchant_name'] as String?,
      itemCount: json['item_count'] as int?,
      buyerName: json['buyer_name'] as String?,
      trackingNumber: json['tracking_number'] as String?,
      deliveredAt: json['delivered_at'] != null
          ? (json['delivered_at'] as Timestamp).toDate()
          : null,
    );
  }
}

/// Admin Dispute Model (for marketplace dispute management)
class AdminDispute {
  final String id;
  final String orderId;
  final String userId;
  final String merchantId;
  final String status;
  final String reason;
  final DateTime createdAt;
  final String? customerName;
  final String? merchantName;
  final String? openerName;
  final double? orderAmount;
  final String? resolution;
  final String? resolutionNotes;

  AdminDispute({
    required this.id,
    required this.orderId,
    required this.userId,
    required this.merchantId,
    required this.status,
    required this.reason,
    required this.createdAt,
    this.customerName,
    this.merchantName,
    this.openerName,
    this.orderAmount,
    this.resolution,
    this.resolutionNotes,
  });

  factory AdminDispute.fromJson(Map<String, dynamic> json) {
    return AdminDispute(
      id: json['id'] as String,
      orderId: json['order_id'] as String,
      userId: json['user_id'] as String,
      merchantId: json['merchant_id'] as String,
      status: json['status'] as String,
      reason: json['reason'] as String,
      createdAt: (json['created_at'] as Timestamp).toDate(),
      customerName: json['customer_name'] as String?,
      merchantName: json['merchant_name'] as String?,
      openerName: json['opener_name'] as String?,
      orderAmount: (json['order_amount'] as num?)?.toDouble(),
      resolution: json['resolution'] as String?,
      resolutionNotes: json['resolution_notes'] as String?,
    );
  }
}

/// Admin Withdrawal Model (for marketplace withdrawal management)
class AdminWithdrawal {
  final String id;
  final String merchantId;
  final double amount;
  final String status;
  final DateTime createdAt;
  final String? merchantName;
  final String? bankAccount;
  final String? reference;
  final String? bankName;
  final String? bankAccountName;
  final String? bankAccountNumber;
  final String? notes;
  final String? merchantUsername;

  AdminWithdrawal({
    required this.id,
    required this.merchantId,
    required this.amount,
    required this.status,
    required this.createdAt,
    this.merchantName,
    this.bankAccount,
    this.reference,
    this.bankName,
    this.bankAccountName,
    this.bankAccountNumber,
    this.notes,
    this.merchantUsername,
  });

  factory AdminWithdrawal.fromJson(Map<String, dynamic> json) {
    return AdminWithdrawal(
      id: json['id'] as String,
      merchantId: json['merchant_id'] as String,
      amount: (json['amount'] as num).toDouble(),
      status: json['status'] as String,
      createdAt: (json['created_at'] as Timestamp).toDate(),
      merchantName: json['merchant_name'] as String?,
      bankAccount: json['bank_account'] as String?,
      reference: json['reference'] as String?,
      bankName: json['bank_name'] as String?,
      bankAccountName: json['bank_account_name'] as String?,
      bankAccountNumber: json['bank_account_number'] as String?,
      notes: json['notes'] as String?,
      merchantUsername: json['merchant_username'] as String?,
    );
  }
}

/// Announcement Recipients Enum
enum AnnouncementRecipient {
  allUsers('all_users', 'All Users'),
  admins('admins', 'Admins Only'),
  merchants('merchants', 'Merchants Only'),
  regularUsers('regular_users', 'Regular Users');

  final String value;
  final String displayName;

  const AnnouncementRecipient(this.value, this.displayName);

  static AnnouncementRecipient fromString(String value) {
    return AnnouncementRecipient.values.firstWhere(
      (e) => e.value == value,
      orElse: () => AnnouncementRecipient.allUsers,
    );
  }
}

/// Announcement Repeat Interval Enum
enum AnnouncementRepeatInterval {
  once('once', 'Once'),
  daily('daily', 'Daily'),
  weekly('weekly', 'Weekly'),
  monthly('monthly', 'Monthly');

  final String value;
  final String displayName;

  const AnnouncementRepeatInterval(this.value, this.displayName);

  static AnnouncementRepeatInterval fromString(String value) {
    return AnnouncementRepeatInterval.values.firstWhere(
      (e) => e.value == value,
      orElse: () => AnnouncementRepeatInterval.once,
    );
  }
}

/// Announcement Status Enum
enum AnnouncementStatus {
  scheduled('scheduled', 'Scheduled'),
  sent('sent', 'Sent'),
  failed('failed', 'Failed');

  final String value;
  final String displayName;

  const AnnouncementStatus(this.value, this.displayName);

  static AnnouncementStatus fromString(String value) {
    return AnnouncementStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => AnnouncementStatus.sent,
    );
  }
}

/// Admin Announcement Model
class Announcement {
  final String id;
  final String title;
  final String message;
  final String? imageUrl;
  final AnnouncementRecipient recipients;
  final bool isPinned;
  final AnnouncementStatus status;
  final DateTime? scheduleTime;
  final AnnouncementRepeatInterval repeatInterval;
  final DateTime? sentAt;
  final DateTime? lastSentAt;
  final String createdBy;
  final String createdByEmail;
  final DateTime createdAt;
  final String? fcmMessageId;
  final String? errorMessage;
  final DateTime? failedAt;
  final int sendCount;
  final List<String> readBy;
  final List<String> dismissedBy;

  Announcement({
    required this.id,
    required this.title,
    required this.message,
    this.imageUrl,
    required this.recipients,
    this.isPinned = false,
    required this.status,
    this.scheduleTime,
    this.repeatInterval = AnnouncementRepeatInterval.once,
    this.sentAt,
    this.lastSentAt,
    required this.createdBy,
    required this.createdByEmail,
    required this.createdAt,
    this.fcmMessageId,
    this.errorMessage,
    this.failedAt,
    this.sendCount = 0,
    this.readBy = const [],
    this.dismissedBy = const [],
  });

  factory Announcement.fromJson(Map<String, dynamic> json, String id) {
    return Announcement(
      id: id,
      title: json['title'] as String,
      message: json['message'] as String,
      imageUrl: json['image_url'] as String?,
      recipients: AnnouncementRecipient.fromString(
        json['recipients'] as String? ?? 'all_users',
      ),
      isPinned: json['is_pinned'] as bool? ?? false,
      status: AnnouncementStatus.fromString(
        json['status'] as String? ?? 'sent',
      ),
      scheduleTime: json['schedule_time'] != null
          ? (json['schedule_time'] as Timestamp).toDate()
          : null,
      repeatInterval: AnnouncementRepeatInterval.fromString(
        json['repeat_interval'] as String? ?? 'once',
      ),
      sentAt: json['sent_at'] != null
          ? (json['sent_at'] as Timestamp).toDate()
          : null,
      lastSentAt: json['last_sent_at'] != null
          ? (json['last_sent_at'] as Timestamp).toDate()
          : null,
      createdBy: json['created_by'] as String,
      createdByEmail: json['created_by_email'] as String,
      createdAt: (json['created_at'] as Timestamp).toDate(),
      fcmMessageId: json['fcm_message_id'] as String?,
      errorMessage: json['error_message'] as String?,
      failedAt: json['failed_at'] != null
          ? (json['failed_at'] as Timestamp).toDate()
          : null,
      sendCount: json['send_count'] as int? ?? 0,
      readBy:
          (json['read_by'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      dismissedBy:
          (json['dismissed_by'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'message': message,
      'image_url': imageUrl,
      'recipients': recipients.value,
      'is_pinned': isPinned,
      'status': status.value,
      'schedule_time': scheduleTime != null
          ? Timestamp.fromDate(scheduleTime!)
          : null,
      'repeat_interval': repeatInterval.value,
      'sent_at': sentAt != null ? Timestamp.fromDate(sentAt!) : null,
      'last_sent_at': lastSentAt != null
          ? Timestamp.fromDate(lastSentAt!)
          : null,
      'created_by': createdBy,
      'created_by_email': createdByEmail,
      'created_at': Timestamp.fromDate(createdAt),
      'fcm_message_id': fcmMessageId,
      'error_message': errorMessage,
      'failed_at': failedAt != null ? Timestamp.fromDate(failedAt!) : null,
      'send_count': sendCount,
      'read_by': readBy,
      'dismissed_by': dismissedBy,
    };
  }

  // Helper method to check if user has read the announcement
  bool isReadBy(String userId) => readBy.contains(userId);

  // Helper method to check if user has dismissed the announcement
  bool isDismissedBy(String userId) => dismissedBy.contains(userId);

  // Helper to format schedule time
  String get scheduleTimeFormatted {
    if (scheduleTime == null) return 'N/A';
    return '${scheduleTime!.day}/${scheduleTime!.month}/${scheduleTime!.year} ${scheduleTime!.hour}:${scheduleTime!.minute.toString().padLeft(2, '0')}';
  }

  // Helper to get status display text
  String get statusDisplay {
    if (status == AnnouncementStatus.scheduled && scheduleTime != null) {
      return 'Scheduled for ${scheduleTimeFormatted}';
    }
    return status.displayName;
  }
}

/// Admin Settings Model (for marketplace settings)
class AdminSettings {
  final String id;
  final double commissionRate;
  final double minWithdrawalAmount;
  final bool maintenanceMode;
  final String? maintenanceMessage;
  final String? strowalletPublicKey;
  final String? strowalletSecretKey;
  final String? payscribePublicKey;
  final String? payscribeSecretKey;
  final String? payscribeBaseUrl;
  final String? livekitUrl;
  final String? livekitApiKey;
  final String? hmsAppAccessKey;
  final String? hmsAppSecret;
  final String? hmsDefaultRoomId;
  final DateTime? updatedAt;
  final String? sendchampApiKey;
  final String? sendchampSenderId;

  AdminSettings({
    required this.id,
    this.commissionRate = 0.15,
    this.minWithdrawalAmount = 10.0,
    this.maintenanceMode = false,
    this.maintenanceMessage,
    this.strowalletPublicKey,
    this.strowalletSecretKey,
    this.payscribePublicKey,
    this.payscribeSecretKey,
    this.payscribeBaseUrl,
    this.livekitUrl,
    this.livekitApiKey,
    this.hmsAppAccessKey,
    this.hmsAppSecret,
    this.hmsDefaultRoomId,
    this.updatedAt,
    this.sendchampApiKey,
    this.sendchampSenderId,
  });

  factory AdminSettings.fromJson(Map<String, dynamic> json, String id) {
    // Handle updated_at field which might be a Timestamp or a String
    DateTime? updatedAt;
    try {
      if (json['updated_at'] != null) {
        final updatedAtValue = json['updated_at'];
        if (updatedAtValue is Timestamp) {
          updatedAt = updatedAtValue.toDate();
        } else if (updatedAtValue is String) {
          updatedAt = DateTime.parse(updatedAtValue);
        }
      }
    } catch (e) {
      print('⚠️ [AdminSettings] Error parsing updated_at: $e');
      updatedAt = null;
    }

    return AdminSettings(
      id: id,
      commissionRate: (json['commission_rate'] as num?)?.toDouble() ?? 0.15,
      minWithdrawalAmount:
          (json['min_withdrawal_amount'] as num?)?.toDouble() ?? 10.0,
      maintenanceMode: json['maintenance_mode'] as bool? ?? false,
      maintenanceMessage: json['maintenance_message'] as String?,
      strowalletPublicKey: json['strowallet_public_key'] as String?,
      strowalletSecretKey: json['strowallet_secret_key'] as String?,
      payscribePublicKey: json['payscribe_public_key'] as String?,
      payscribeSecretKey: json['payscribe_secret_key'] as String?,
      payscribeBaseUrl: json['payscribe_base_url'] as String?,
      livekitUrl: json['livekit_url'] as String?,
      livekitApiKey: json['livekit_api_key'] as String?,
      hmsAppAccessKey: json['hms_app_access_key'] as String?,
      hmsAppSecret: json['hms_app_secret'] as String?,
      hmsDefaultRoomId: json['hms_default_room_id'] as String?,
      updatedAt: updatedAt,
      sendchampApiKey: json['sendchamp_api_key'] as String?,
      sendchampSenderId: json['sendchamp_sender_id'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'commission_rate': commissionRate,
      'min_withdrawal_amount': minWithdrawalAmount,
      'maintenance_mode': maintenanceMode,
      'maintenance_message': maintenanceMessage,
      'strowallet_public_key': strowalletPublicKey,
      'strowallet_secret_key': strowalletSecretKey,
      'payscribe_public_key': payscribePublicKey,
      'payscribe_secret_key': payscribeSecretKey,
      'payscribe_base_url': payscribeBaseUrl,
      'livekit_url': livekitUrl,
      'livekit_api_key': livekitApiKey,
      'hms_app_access_key': hmsAppAccessKey,
      'hms_app_secret': hmsAppSecret,
      'hms_default_room_id': hmsDefaultRoomId,
      'updated_at': updatedAt != null
          ? Timestamp.fromDate(updatedAt!)
          : FieldValue.serverTimestamp(),
      'sendchamp_api_key': sendchampApiKey,
      'sendchamp_sender_id': sendchampSenderId,
    };
  }

  AdminSettings copyWith({
    double? commissionRate,
    double? minWithdrawalAmount,
    bool? maintenanceMode,
    String? maintenanceMessage,
    String? strowalletPublicKey,
    String? strowalletSecretKey,
    String? payscribePublicKey,
    String? payscribeSecretKey,
    String? payscribeBaseUrl,
    String? livekitUrl,
    String? livekitApiKey,
    String? hmsAppAccessKey,
    String? hmsAppSecret,
    String? hmsDefaultRoomId,
    String? sendchampApiKey,
    String? sendchampSenderId,
  }) {
    return AdminSettings(
      id: id,
      commissionRate: commissionRate ?? this.commissionRate,
      minWithdrawalAmount: minWithdrawalAmount ?? this.minWithdrawalAmount,
      maintenanceMode: maintenanceMode ?? this.maintenanceMode,
      maintenanceMessage: maintenanceMessage ?? this.maintenanceMessage,
      strowalletPublicKey: strowalletPublicKey ?? this.strowalletPublicKey,
      strowalletSecretKey: strowalletSecretKey ?? this.strowalletSecretKey,
      payscribePublicKey: payscribePublicKey ?? this.payscribePublicKey,
      payscribeSecretKey: payscribeSecretKey ?? this.payscribeSecretKey,
      payscribeBaseUrl: payscribeBaseUrl ?? this.payscribeBaseUrl,
      livekitUrl: livekitUrl ?? this.livekitUrl,
      livekitApiKey: livekitApiKey ?? this.livekitApiKey,
      hmsAppAccessKey: hmsAppAccessKey ?? this.hmsAppAccessKey,
      hmsAppSecret: hmsAppSecret ?? this.hmsAppSecret,
      hmsDefaultRoomId: hmsDefaultRoomId ?? this.hmsDefaultRoomId,
      sendchampApiKey: sendchampApiKey ?? this.sendchampApiKey,
      sendchampSenderId: sendchampSenderId ?? this.sendchampSenderId,
      updatedAt: DateTime.now(),
    );
  }
}
