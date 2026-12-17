// Admin Repository - Phase 4
// Handles all Firebase operations for admin dashboard

import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/services/railway_api_service.dart';
import '../models/admin_models.dart';

class AdminRepository {
  final FirebaseFirestore _firestore;
  final RailwayApiService _api;
  final FirebaseAuth _auth;

  AdminRepository({
    FirebaseFirestore? firestore,
    RailwayApiService? api,
    FirebaseAuth? auth,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _api = api ?? RailwayApiService(),
        _auth = auth ?? FirebaseAuth.instance;

  // =========================================================================
  // ADMIN USER OPERATIONS
  // =========================================================================

  /// Get current admin user
  Future<AdminUser?> getCurrentAdmin() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return null;

    try {
      final doc =
          await _firestore.collection('admins').doc(currentUser.uid).get();

      if (!doc.exists) return null;

      return AdminUser.fromJson(doc.data()!, doc.id);
    } catch (e) {
      throw Exception('Failed to get current admin: $e');
    }
  }

  /// Stream current admin user
  Stream<AdminUser?> streamCurrentAdmin() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) {
      if (kDebugMode) print('📡 [streamCurrentAdmin] No authenticated user');
      return Stream.value(null);
    }

    // Streaming admin for user
    return _firestore
        .collection('admins')
        .doc(currentUser.uid)
        .snapshots()
        .map((snapshot) {
      if (kDebugMode) print('📡 [streamCurrentAdmin] Snapshot received');
      if (kDebugMode) print('   Document exists: ${snapshot.exists}');
      
      if (!snapshot.exists) {
        if (kDebugMode) print('   ❌ Admin document does not exist for user: ${currentUser.uid}');
        return null;
      }
      
      final data = snapshot.data()!;
      if (kDebugMode) print('   ✅ Admin document found');
      if (kDebugMode) print('   Raw data: $data');
      if (kDebugMode) print('   Role: ${data['role']}');
      if (kDebugMode) print('   Permissions: ${data['permissions']}');
      
      final adminUser = AdminUser.fromJson(data, snapshot.id);
      if (kDebugMode) print('   Parsed AdminUser:');
      if (kDebugMode) print('     - ID: ${adminUser.id}');
      if (kDebugMode) print('     - Email: ${adminUser.email}');
      if (kDebugMode) print('     - Role: ${adminUser.role.value}');
      if (kDebugMode) print('     - Permissions (enum): ${adminUser.permissions.map((p) => p.value).toList()}');
      
      return adminUser;
    });
  }

  /// Get all admins
  Future<List<AdminUser>> getAllAdmins() async {
    try {
      final snapshot = await _firestore.collection('admins').get();

      return snapshot.docs
          .map((doc) => AdminUser.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      throw Exception('Failed to get admins: $e');
    }
  }

  /// Create admin user
  Future<void> createAdmin({
    required String userId,
    required String email,
    required String displayName,
    required AdminRole role,
    List<AdminPermission>? permissions,
  }) async {
    try {
      final adminData = AdminUser(
        id: userId,
        email: email,
        displayName: displayName,
        role: role,
        permissions: permissions ?? RolePermissions.getDefaultPermissions(role),
        createdAt: DateTime.now(),
      );

      await _firestore
          .collection('admins')
          .doc(userId)
          .set(adminData.toJson());
    } catch (e) {
      throw Exception('Failed to create admin: $e');
    }
  }

  /// Update admin user
  Future<void> updateAdmin({
    required String adminId,
    String? displayName,
    AdminRole? role,
    List<AdminPermission>? permissions,
    bool? isActive,
  }) async {
    try {
      final updateData = <String, dynamic>{};

      if (displayName != null) updateData['display_name'] = displayName;
      if (role != null) updateData['role'] = role.value;
      if (permissions != null) {
        updateData['permissions'] = permissions.map((p) => p.value).toList();
      }
      if (isActive != null) updateData['is_active'] = isActive;

      await _firestore.collection('admins').doc(adminId).update(updateData);
    } catch (e) {
      throw Exception('Failed to update admin: $e');
    }
  }

  /// Delete admin user
  Future<void> deleteAdmin(String adminId) async {
    try {
      await _firestore.collection('admins').doc(adminId).delete();
    } catch (e) {
      throw Exception('Failed to delete admin: $e');
    }
  }

  // =========================================================================
  // STROWALLET CONFIGURATION
  // =========================================================================

  /// Get StroWallet configuration
  Future<Map<String, dynamic>> getStroWalletConfig() async {
    try {
      final doc = await _firestore
          .collection('admin_settings')
          .doc('strowallet_config')
          .get();

      if (!doc.exists) {
        throw Exception('StroWallet configuration not found');
      }

      return doc.data()!;
    } catch (e) {
      throw Exception('Failed to get StroWallet config: $e');
    }
  }

  /// Stream StroWallet configuration
  Stream<Map<String, dynamic>?> streamStroWalletConfig() {
    return _firestore
        .collection('admin_settings')
        .doc('strowallet_config')
        .snapshots()
        .map((snapshot) => snapshot.data());
  }

  /// Update StroWallet configuration
  Future<void> updateStroWalletConfig({
    String? publicKey,
    String? secretKey,
    String? webhookUrl,
    bool? isLiveMode,
  }) async {
    try {
      final response = await _api.call('admin/updateStroWalletConfig', data: {
        if (publicKey != null) 'publicKey': publicKey,
        if (secretKey != null) 'secretKey': secretKey,
        if (webhookUrl != null) 'webhookUrl': webhookUrl,
        if (isLiveMode != null) 'isLiveMode': isLiveMode,
      });

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Update failed');
      }
    } on RailwayApiException catch (e) {
      throw Exception('Failed to update StroWallet config: ${e.message}');
    } catch (e) {
      throw Exception('Failed to update StroWallet config: $e');
    }
  }

  // =========================================================================
  // PROFIT SETTINGS
  // =========================================================================

  /// Get profit settings
  Future<Map<String, dynamic>> getProfitSettings() async {
    try {
      final doc = await _firestore
          .collection('admin_settings')
          .doc('bill_payment_settings')
          .get();

      if (!doc.exists) {
        // Return default settings
        return {
          'enabled': true,
          'mode': 'percentage',
          'airtime': {'percentage': 2.0, 'flat_amount': 0.0},
          'data': {'percentage': 2.0, 'flat_amount': 0.0},
          'cable': {'percentage': 2.0, 'flat_amount': 0.0},
          'electricity': {'percentage': 2.0, 'flat_amount': 0.0},
        };
      }

      return doc.data()!;
    } catch (e) {
      throw Exception('Failed to get profit settings: $e');
    }
  }

  /// Stream profit settings
  Stream<Map<String, dynamic>?> streamProfitSettings() async* {
    // Combine data from both bill_payment_settings and default documents
    await for (final billSnapshot in _firestore
        .collection('admin_settings')
        .doc('bill_payment_settings')
        .snapshots()) {
      
      // Get deposit fee settings from default document
      final defaultDoc = await _firestore
          .collection('admin_settings')
          .doc('default')
          .get();
      
      final billData = billSnapshot.data() ?? {};
      final defaultData = defaultDoc.data() ?? {};
      
      // Merge: bill payment settings + deposit fee settings
      final combined = {
        ...billData,
        'deposit_fee_mode': defaultData['deposit_fee_mode'] ?? 'percentage',
        'deposit_fee_value': defaultData['deposit_fee_value'] ?? 0.0,
      };
      
      yield combined;
    }
  }

  /// Update profit settings
  Future<void> updateProfitSettings({
    required String profitMode,
    required Map<String, double> margins,
  }) async {
    try {
      // Write directly to Firestore instead of calling Cloud Function
      await _firestore
          .collection('admin_settings')
          .doc('bill_payment_settings')
          .set({
        'enabled': true,
        'mode': profitMode,
        'airtime': {
          'percentage': margins['airtime_percentage'] ?? 0.0,
          'flat_amount': margins['airtime_flat'] ?? 0.0,
        },
        'data': {
          'percentage': margins['data_percentage'] ?? 0.0,
          'flat_amount': margins['data_flat'] ?? 0.0,
        },
        'cable_tv': {
          'percentage': margins['cable_percentage'] ?? 0.0,
          'flat_amount': margins['cable_flat'] ?? 0.0,
        },
        'electricity': {
          'percentage': margins['electricity_percentage'] ?? 0.0,
          'flat_amount': margins['electricity_flat'] ?? 0.0,
        },
        'betting': {
          'percentage': margins['betting_percentage'] ?? 0.0,
          'flat_amount': margins['betting_flat'] ?? 0.0,
        },
        'updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update profit settings: $e');
    }
  }

  // =========================================================================
  // TRANSACTION REPORTS
  // =========================================================================

  /// Get transaction report
  Future<TransactionReport> getTransactionReport({
    required DateTime startDate,
    required DateTime endDate,
    String? category,
  }) async {
    try {
      final response = await _api.call('admin/getTransactionReports', data: {
        'startDate': startDate.toIso8601String(),
        'endDate': endDate.toIso8601String(),
        if (category != null) 'category': category,
      });

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to generate report');
      }

      return TransactionReport.fromJson(response['report']);
    } on RailwayApiException catch (e) {
      throw Exception('Failed to get transaction report: ${e.message}');
    } catch (e) {
      throw Exception('Failed to get transaction report: $e');
    }
  }

  // =========================================================================
  // SYSTEM HEALTH
  // =========================================================================

  /// Check StroWallet balance
  Future<double> checkStroWalletBalance() async {
    try {
      final response = await _api.call('admin/checkStroWalletBalance');

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to check balance');
      }

      return (response['balance'] as num).toDouble();
    } on RailwayApiException catch (e) {
      throw Exception('Failed to check StroWallet balance: ${e.message}');
    } catch (e) {
      throw Exception('Failed to check StroWallet balance: $e');
    }
  }

  /// Get system health status
  Future<SystemHealthStatus> getSystemHealth() async {
    try {
      final doc =
          await _firestore.collection('system_health').doc('strowallet').get();

      if (!doc.exists) {
        // Trigger balance check if no data exists
        await checkStroWalletBalance();
        // Retry fetching
        final retryDoc =
            await _firestore.collection('system_health').doc('strowallet').get();
        if (!retryDoc.exists) {
          throw Exception('System health data not available');
        }
        return SystemHealthStatus.fromJson({
          ...retryDoc.data()!,
          'last_checked': DateTime.now().toIso8601String(),
        });
      }

      return SystemHealthStatus.fromJson({
        ...doc.data()!,
        'last_checked':
            (doc.data()!['last_checked'] as Timestamp).toDate().toIso8601String(),
      });
    } catch (e) {
      throw Exception('Failed to get system health: $e');
    }
  }

  /// Stream system health
  Stream<SystemHealthStatus?> streamSystemHealth() {
    return _firestore
        .collection('system_health')
        .doc('strowallet')
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) return null;
      return SystemHealthStatus.fromJson({
        ...snapshot.data()!,
        'last_checked':
            (snapshot.data()!['last_checked'] as Timestamp).toDate().toIso8601String(),
      });
    });
  }

  // =========================================================================
  // DASHBOARD STATISTICS
  // =========================================================================

  /// Get dashboard statistics
  Future<DashboardStats> getDashboardStats() async {
    try {
      if (kDebugMode) print('📊 [getDashboardStats] Calling Railway API...');
      final response = await _api.call('admin/getDashboardStats');

      if (kDebugMode) print('📊 [getDashboardStats] Response received');
      if (kDebugMode) print('   Response data type: ${response.runtimeType}');
      if (kDebugMode) print('   Response data: $response');

      if (response['success'] != true) {
        if (kDebugMode) print('❌ [getDashboardStats] Success field is not true');
        throw Exception(response['message'] ?? 'Failed to get stats');
      }

      if (kDebugMode) print('📊 [getDashboardStats] Parsing stats from response...');
      final statsData = response['stats'];
      if (kDebugMode) print('   Stats data type: ${statsData.runtimeType}');
      if (kDebugMode) print('   Stats data keys: ${(statsData as Map).keys.toList()}');
      
      // Cast to Map<String, dynamic> to avoid type mismatch
      final statsMap = Map<String, dynamic>.from(statsData as Map);
      if (kDebugMode) print('   Stats map casted successfully');
      if (kDebugMode) print('   Checking critical fields:');
      if (kDebugMode) print('     - total_wallet_balance: ${statsMap['total_wallet_balance']}');
      if (kDebugMode) print('     - category_breakdown: ${statsMap['category_breakdown']}');
      if (kDebugMode) print('     - category_breakdown type: ${statsMap['category_breakdown']?.runtimeType}');
      
      if (kDebugMode) print('   Attempting to parse DashboardStats.fromJson...');
      final stats = DashboardStats.fromJson(statsMap);
      if (kDebugMode) print('✅ [getDashboardStats] Stats parsed successfully');
      if (kDebugMode) print('   Total wallet balance in object: ${stats.totalWalletBalance}');
      if (kDebugMode) print('   Category breakdown: ${stats.categoryBreakdown}');
      return stats;
    } on RailwayApiException catch (e) {
      if (kDebugMode) print('❌ [getDashboardStats] Railway API Error: ${e.message}');
      throw Exception('Failed to get dashboard stats: ${e.message}');
    } catch (e, stackTrace) {
      if (kDebugMode) print('❌ [getDashboardStats] Error: $e');
      if (kDebugMode) print('   Stack trace: $stackTrace');
      throw Exception('Failed to get dashboard stats: $e');
    }
  }

  /// Check VTU Naija wallet balance
  Future<Map<String, dynamic>> checkVTUNaijaBalance() async {
    try {
      if (kDebugMode) print('💰 [checkVTUNaijaBalance] Calling Railway API...');
      final response = await _api.call('admin/checkVTUNaijaBalance');

      if (kDebugMode) print('💰 [checkVTUNaijaBalance] Response received');
      if (kDebugMode) print('   Response data: $response');

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to check balance');
      }

      return {
        'balance': response['balance'] ?? 0.0,
        'currency': response['currency'] ?? 'NGN',
        'status': response['status'] ?? 'unknown',
        'threshold': response['threshold'] ?? 5000,
      };
    } on RailwayApiException catch (e) {
      if (kDebugMode) print('❌ [checkVTUNaijaBalance] Railway API Error: ${e.message}');
      throw Exception('Failed to check VTU balance: ${e.message}');
    } catch (e, stackTrace) {
      if (kDebugMode) print('❌ [checkVTUNaijaBalance] Error: $e');
      if (kDebugMode) print('   Stack trace: $stackTrace');
      throw Exception('Failed to check VTU balance: $e');
    }
  }

  // =========================================================================
  // ACTIVITY LOGS
  // =========================================================================

  /// Get admin activity logs
  Stream<List<AdminActivityLog>> streamActivityLogs({
    int limit = 50,
    String? adminId,
  }) {
    Query query = _firestore
        .collection('admin_activity_logs')
        .orderBy('timestamp', descending: true)
        .limit(limit);

    if (adminId != null) {
      query = query.where('admin_id', isEqualTo: adminId);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs
          .map((doc) => AdminActivityLog.fromJson(doc.data() as Map<String, dynamic>, doc.id))
          .toList();
    });
  }

  /// Log admin activity
  Future<void> logActivity({
    required String action,
    required String details,
    Map<String, dynamic>? metadata,
  }) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    try {
      // Get current admin info
      final adminDoc = await _firestore
          .collection('admins')
          .doc(currentUser.uid)
          .get();
      
      final adminName = adminDoc.data()?['display_name'] as String? ?? 
                       currentUser.email ?? 'Unknown';

      final log = AdminActivityLog(
        id: '',
        adminId: currentUser.uid,
        adminEmail: currentUser.email ?? 'unknown',
        adminName: adminName,
        action: action,
        details: details,
        metadata: metadata ?? {},
        timestamp: DateTime.now(),
      );

      await _firestore.collection('admin_activity_logs').add(log.toJson());
    } catch (e) {
      // Log errors but don't throw - activity logging shouldn't break operations
      if (kDebugMode) print('Failed to log admin activity: $e');
    }
  }

  // =========================================================================
  // USER MANAGEMENT
  // =========================================================================

  /// Get all users with pagination
  Future<List<Map<String, dynamic>>> getUsers({
    int limit = 50,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      Query query = _firestore.collection('users').limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final createdAt = data['created_at'] as Timestamp?;
        
        return {
          'id': doc.id,
          'displayName': data['display_name'] ?? data['displayName'] ?? data['email'] ?? 'Unknown User',
          'email': data['email'],
          'phoneNumber': data['phone_number'] ?? data['phoneNumber'],
          'createdAt': createdAt?.toDate(),
          'isActive': data['is_active'] ?? data['isActive'] ?? true,
          'role': data['role'],
          'is_admin': data['is_admin'],
          // Keep all original data as well
          ...data,
        };
      }).toList();
    } catch (e) {
      throw Exception('Failed to get users: $e');
    }
  }

  /// Get user by ID
  Future<Map<String, dynamic>?> getUserById(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      final createdAt = data['created_at'] as Timestamp?;
      
      // Map field names to support both snake_case and camelCase
      return {
        'id': doc.id,
        'displayName': data['display_name'] ?? data['displayName'] ?? data['full_name'] ?? data['email'] ?? 'Unknown User',
        'email': data['email'] ?? 'N/A',
        'phoneNumber': data['phone_number'] ?? data['phoneNumber'] ?? 'N/A',
        'createdAt': createdAt?.toDate(),
        'isActive': data['is_active'] ?? data['isActive'] ?? true,
        'role': data['role'],
        'is_admin': data['is_admin'],
        // Keep all original data as well
        ...data,
      };
    } catch (e) {
      throw Exception('Failed to get user: $e');
    }
  }

  /// Get user wallet
  Future<Map<String, dynamic>?> getUserWallet(String userId) async {
    try {
      final doc = await _firestore.collection('wallet_balances').doc(userId).get();

      if (!doc.exists) return null;

      return {'id': doc.id, ...doc.data()!};
    } catch (e) {
      throw Exception('Failed to get user wallet: $e');
    }
  }

  /// Toggle wallet freeze status
  Future<void> toggleWalletFreeze(String userId, bool freeze) async {
    try {
      if (kDebugMode) print('🔒 [toggleWalletFreeze] User: $userId, Freeze: $freeze');
      
      await _firestore.collection('wallet_balances').doc(userId).set(
        {
          'is_frozen': freeze,
          'frozen_at': freeze ? FieldValue.serverTimestamp() : null,
          'updated_at': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // Log the action
      await logActivity(
        action: freeze ? 'freeze_wallet' : 'unfreeze_wallet',
        details: freeze 
            ? 'Froze wallet for user $userId'
            : 'Unfroze wallet for user $userId',
        metadata: {'user_id': userId},
      );

      if (kDebugMode) print('✅ [toggleWalletFreeze] Wallet ${freeze ? 'frozen' : 'unfrozen'} successfully');
    } catch (e) {
      if (kDebugMode) print('❌ [toggleWalletFreeze] Error: $e');
      throw Exception('Failed to ${freeze ? 'freeze' : 'unfreeze'} wallet: $e');
    }
  }

  /// Get user transactions
  Future<List<Map<String, dynamic>>> getUserTransactions(
    String userId, {
    int limit = 20,
  }) async {
    try {
      final snapshot = await _firestore
          .collection('bill_payment_transactions')
          .where('user_id', isEqualTo: userId)
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList();
    } catch (e) {
      throw Exception('Failed to get user transactions: $e');
    }
  }

  // =========================================================================
  // TRANSACTION MONITORING
  // =========================================================================

  /// Stream all transactions (bill payments, wallet transactions, and checkout transactions)
  Stream<List<Map<String, dynamic>>> streamAllTransactions({
    int limit = 100,
    String? status,
    String? category,
  }) {
    // Fetch from multiple collections and merge
    final billPaymentsStream = _firestore
        .collection('bill_payment_transactions')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots();

    final walletTransactionsStream = _firestore
        .collection('wallet_transactions')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots();

    final checkoutTransactionsStream = _firestore
        .collection('checkout_transactions')
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots();

    // Helper to normalize transaction data
    Map<String, dynamic> normalizeTransaction(DocumentSnapshot doc, String txnType) {
      final data = doc.data() as Map<String, dynamic>;
      final createdAt = data['created_at'] as Timestamp?;
      
      // Try different possible field names for category/type
      String category = 'Unknown';
      if (data.containsKey('category')) {
        category = data['category'];
      } else if (data.containsKey('type')) {
        // Wallet transactions use 'type' field
        final type = data['type'] as String?;
        if (type == 'credit') {
          category = 'wallet_credit';
        } else if (type == 'debit') {
          category = 'wallet_debit';
        } else if (type == 'deposit') {
          category = 'deposit';
        } else {
          category = type ?? 'Unknown';
        }
      } else if (data.containsKey('service_type')) {
        category = data['service_type'];
      } else if (data.containsKey('bill_type')) {
        category = data['bill_type'];
      } else if (txnType == 'checkout') {
        // Checkout transactions are for wallet funding via payment gateway
        category = 'checkout_payment';
      }
      
      final normalized = {
        'id': doc.id,
        'userId': data['user_id'] ?? 'Unknown',  // Map snake_case to camelCase
        'category': category,
        'amount': data['amount'] ?? 0.0,
        'status': data['status'] ?? 'unknown',
        'timestamp': createdAt?.toDate() ?? DateTime.now(),  // Convert Timestamp to DateTime
        'provider': data['provider'],
        'beneficiary': data['beneficiary'],
        'reference': data['reference'],
        'transaction_type': txnType,
        // Keep all original data as well
        ...data,
      };
      
      // Log sample transactions for debugging
      if (data.isEmpty == false) {
        if (kDebugMode) print('📝 [streamAllTransactions] Sample $txnType transaction:');
        if (kDebugMode) print('   Available fields: ${data.keys.join(", ")}');
        if (kDebugMode) print('   Extracted category: $category');
        if (kDebugMode) print('   User ID: ${normalized['userId']}');
        if (kDebugMode) print('   Status: ${normalized['status']}');
      }
      
      return normalized;
    }

    // Combine all streams
    return Stream.value([]).asyncExpand((initial) async* {
      await for (final billPayments in billPaymentsStream) {
        await for (final walletTxns in walletTransactionsStream) {
          await for (final checkoutTxns in checkoutTransactionsStream) {
            final allTransactions = <Map<String, dynamic>>[];

            // Add bill payment transactions
            for (final doc in billPayments.docs) {
              final data = normalizeTransaction(doc, 'bill_payment');
              if (status == null || data['status'] == status) {
                if (category == null || data['category'] == category) {
                  allTransactions.add(data);
                }
              }
            }

            // Add wallet transactions
            for (final doc in walletTxns.docs) {
              final data = normalizeTransaction(doc, 'wallet');
              if (status == null || data['status'] == status) {
                allTransactions.add(data);
              }
            }

            // Add checkout transactions
            for (final doc in checkoutTxns.docs) {
              final data = normalizeTransaction(doc, 'checkout');
              if (status == null || data['status'] == status) {
                allTransactions.add(data);
              }
            }

            // Sort by timestamp (already converted to DateTime)
            allTransactions.sort((a, b) {
              final aTime = a['timestamp'] as DateTime;
              final bTime = b['timestamp'] as DateTime;
              return bTime.compareTo(aTime);
            });

            // Limit results
            yield allTransactions.take(limit).toList();
            break;
          }
          break;
        }
      }
    });
  }

  /// Get transaction by ID (checks all transaction collections)
  Future<Map<String, dynamic>?> getTransactionById(String transactionId) async {
    try {
      // Try bill payment transactions first
      var doc = await _firestore
          .collection('bill_payment_transactions')
          .doc(transactionId)
          .get();

      if (doc.exists) {
        return {'id': doc.id, ...doc.data()!, 'transaction_type': 'bill_payment'};
      }

      // Try wallet transactions
      doc = await _firestore
          .collection('wallet_transactions')
          .doc(transactionId)
          .get();

      if (doc.exists) {
        return {'id': doc.id, ...doc.data()!, 'transaction_type': 'wallet'};
      }

      // Try checkout transactions
      doc = await _firestore
          .collection('checkout_transactions')
          .doc(transactionId)
          .get();

      if (doc.exists) {
        return {'id': doc.id, ...doc.data()!, 'transaction_type': 'checkout'};
      }

      return null;
    } catch (e) {
      throw Exception('Failed to get transaction: $e');
    }
  }

  /// Backfill deposit fee fields for existing checkout transactions
  Future<Map<String, dynamic>> backfillDepositFees() async {
    try {
      if (kDebugMode) print('🔄 [backfillDepositFees] Starting migration...');
      final response = await _api.call('admin/backfillDepositFees');
      
      if (kDebugMode) print('✅ [backfillDepositFees] Migration complete');
      if (kDebugMode) print('   Updated: ${response['updated']} transactions');
      if (kDebugMode) print('   Skipped: ${response['skipped']} transactions');
      
      return {
        'success': response['success'],
        'updated': response['updated'],
        'skipped': response['skipped'],
        'message': response['message'],
      };
    } on RailwayApiException catch (e) {
      if (kDebugMode) print('❌ [backfillDepositFees] Railway API Error: ${e.message}');
      rethrow;
    } catch (e) {
      if (kDebugMode) print('❌ [backfillDepositFees] Error: $e');
      rethrow;
    }
  }

  // =========================================================================
  // NOTIFICATION SETTINGS
  // =========================================================================

  /// Update notification settings for current admin
  Future<void> updateNotificationSettings(Map<String, dynamic> settings) async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      // Save settings in the user's document under notification_preferences
      await _firestore
          .collection('users')
          .doc(userId)
          .set({
        'notification_preferences': settings,
        'notification_preferences_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (e) {
      throw Exception('Failed to update notification settings: $e');
    }
  }

  /// Get notification settings for current admin
  Future<Map<String, dynamic>> getNotificationSettings() async {
    try {
      final userId = _auth.currentUser?.uid;
      if (userId == null) {
        throw Exception('User not authenticated');
      }

      final userDoc = await _firestore.collection('users').doc(userId).get();
      
      if (!userDoc.exists) {
        return {
          'deposit_notifications_enabled': false,
          'failed_deposit_notifications_enabled': false,
          'bill_payment_notifications_enabled': false,
          'tier_upgrade_notifications_enabled': true,
        };
      }

      final data = userDoc.data();
      final prefs = data?['notification_preferences'] as Map<String, dynamic>?;

      return prefs ?? {
        'deposit_notifications_enabled': false,
        'failed_deposit_notifications_enabled': false,
        'bill_payment_notifications_enabled': false,
        'tier_upgrade_notifications_enabled': true,
        'wallet_transfer_notifications_enabled': false,
        'vtu_balance_notifications_enabled': true,
        'user_registration_notifications_enabled': true,
        'merchant_application_notifications_enabled': true,
      };
    } catch (e) {
      throw Exception('Failed to get notification settings: $e');
    }
  }

  /// Stream notification settings for current admin
  Stream<Map<String, dynamic>> streamNotificationSettings() {
    final userId = _auth.currentUser?.uid;
    if (userId == null) {
      return Stream.value({
        'deposit_notifications_enabled': false,
        'failed_deposit_notifications_enabled': false,
        'bill_payment_notifications_enabled': false,
        'tier_upgrade_notifications_enabled': true,
        'wallet_transfer_notifications_enabled': false,
        'vtu_balance_notifications_enabled': true,
        'user_registration_notifications_enabled': true,
        'merchant_application_notifications_enabled': true,
      });
    }

    return _firestore
        .collection('users')
        .doc(userId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        return {
          'deposit_notifications_enabled': false,
          'failed_deposit_notifications_enabled': false,
          'bill_payment_notifications_enabled': false,
          'tier_upgrade_notifications_enabled': true,
          'wallet_transfer_notifications_enabled': false,
          'vtu_balance_notifications_enabled': true,
          'user_registration_notifications_enabled': true,
          'merchant_application_notifications_enabled': true,
        };
      }
      
      final data = doc.data();
      final prefs = data?['notification_preferences'] as Map<String, dynamic>?;

      return prefs ?? {
        'deposit_notifications_enabled': false,
        'failed_deposit_notifications_enabled': false,
        'bill_payment_notifications_enabled': false,
        'tier_upgrade_notifications_enabled': true,
        'wallet_transfer_notifications_enabled': false,
        'vtu_balance_notifications_enabled': true,
        'user_registration_notifications_enabled': true,
        'merchant_application_notifications_enabled': true,
      };
    });
  }

  // =========================================================================
  // ANNOUNCEMENTS
  // =========================================================================

  /// Send announcement to users
  Future<Map<String, dynamic>> sendAnnouncement({
    required String title,
    required String message,
    String? imageUrl,
    required AnnouncementRecipient recipients,
    bool isPinned = false,
    DateTime? scheduleTime,
    AnnouncementRepeatInterval repeatInterval = AnnouncementRepeatInterval.once,
  }) async {
    try {
      if (kDebugMode) print('📢 [sendAnnouncement] Sending announcement...');

      final response = await _api.call('admin/sendAnnouncement', data: {
        'title': title,
        'message': message,
        if (imageUrl != null) 'imageUrl': imageUrl,
        'recipients': recipients.value,
        'isPinned': isPinned,
        if (scheduleTime != null) 'scheduleTime': scheduleTime.toIso8601String(),
        'repeatInterval': repeatInterval.value,
      });

      if (kDebugMode) print('✅ [sendAnnouncement] Response: $response');

      if (response['success'] != true) {
        throw Exception(response['message'] ?? 'Failed to send announcement');
      }

      return {
        'announcement_id': response['announcement_id'],
        'status': response['status'],
        'fcm_message_id': response['fcm_message_id'],
        'recipients_topic': response['recipients_topic'],
        'schedule_time': response['schedule_time'],
      };
    } catch (e, stackTrace) {
      if (kDebugMode) print('❌ [sendAnnouncement] Error: $e');
      if (kDebugMode) print('   Stack trace: $stackTrace');
      throw Exception('Failed to send announcement: $e');
    }
  }

  /// Get announcements with optional filters
  Stream<List<Announcement>> streamAnnouncements({
    AnnouncementRecipient? recipientFilter,
    AnnouncementStatus? statusFilter,
    bool? pinnedOnly,
    int limit = 50,
  }) {
    try {
      Query query = _firestore
          .collection('announcements')
          .orderBy('created_at', descending: true)
          .limit(limit);

      if (recipientFilter != null) {
        query = query.where('recipients', isEqualTo: recipientFilter.value);
      }

      if (statusFilter != null) {
        query = query.where('status', isEqualTo: statusFilter.value);
      }

      if (pinnedOnly == true) {
        query = query.where('is_pinned', isEqualTo: true);
      }

      return query.snapshots().map((snapshot) {
        return snapshot.docs
            .map((doc) => Announcement.fromJson(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ))
            .toList();
      });
    } catch (e) {
      if (kDebugMode) print('❌ [streamAnnouncements] Error: $e');
      return Stream.value([]);
    }
  }

  /// Get single announcement by ID
  Future<Announcement?> getAnnouncement(String announcementId) async {
    try {
      final doc = await _firestore
          .collection('announcements')
          .doc(announcementId)
          .get();

      if (!doc.exists) return null;

      return Announcement.fromJson(
        doc.data() as Map<String, dynamic>,
        doc.id,
      );
    } catch (e) {
      if (kDebugMode) print('❌ [getAnnouncement] Error: $e');
      return null;
    }
  }

  /// Get pinned announcements for shops tab
  Stream<List<Announcement>> streamPinnedAnnouncements({
    AnnouncementRecipient? recipientFilter,
  }) {
    try {
      final currentUser = _auth.currentUser;
      if (kDebugMode) {
        print('🔔 [streamPinnedAnnouncements] Current user: ${currentUser?.uid}');
        print('🔔 [streamPinnedAnnouncements] Recipient filter: $recipientFilter');
      }
      
      Query query = _firestore
          .collection('announcements')
          .where('is_pinned', isEqualTo: true)
          .where('status', isEqualTo: 'sent')
          .orderBy('created_at', descending: true)
          .limit(10);

      // Note: Firestore doesn't allow multiple where clauses on different fields
      // with orderBy, so we'll filter recipients in memory if needed

      return query.snapshots().map((snapshot) {
        if (kDebugMode) {
          print('🔔 [streamPinnedAnnouncements] Raw count: ${snapshot.docs.length}');
        }
        
        var announcements = snapshot.docs
            .map((doc) => Announcement.fromJson(
                  doc.data() as Map<String, dynamic>,
                  doc.id,
                ))
            .toList();

        if (kDebugMode) {
          print('🔔 [streamPinnedAnnouncements] Parsed count: ${announcements.length}');
          for (var a in announcements) {
            print('   - ${a.title} (id: ${a.id})');
            print('     dismissed_by: ${a.dismissedBy}');
          }
        }

        // Filter out dismissed announcements
        if (currentUser != null) {
          announcements = announcements
              .where((a) => !a.dismissedBy.contains(currentUser.uid))
              .toList();
          if (kDebugMode) {
            print('🔔 [streamPinnedAnnouncements] After dismiss filter: ${announcements.length}');
          }
        }

        // Apply recipient filter in memory if specified
        if (recipientFilter != null) {
          announcements = announcements
              .where((a) => a.recipients == recipientFilter || 
                           a.recipients == AnnouncementRecipient.allUsers)
              .toList();
          if (kDebugMode) {
            print('🔔 [streamPinnedAnnouncements] After recipient filter: ${announcements.length}');
          }
        }

        if (kDebugMode) {
          print('🔔 [streamPinnedAnnouncements] Final count: ${announcements.length}');
        }

        return announcements;
      });
    } catch (e) {
      if (kDebugMode) print('❌ [streamPinnedAnnouncements] Error: $e');
      return Stream.value([]);
    }
  }

  /// Mark announcement as read by current user
  Future<void> markAnnouncementAsRead(String announcementId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    try {
      await _firestore
          .collection('announcements')
          .doc(announcementId)
          .update({
        'read_by': FieldValue.arrayUnion([currentUser.uid]),
      });
    } catch (e) {
      if (kDebugMode) print('❌ [markAnnouncementAsRead] Error: $e');
    }
  }

  /// Dismiss announcement for current user
  Future<void> dismissAnnouncement(String announcementId) async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    try {
      if (kDebugMode) {
        print('🔕 [dismissAnnouncement] Dismissing announcement: $announcementId for user: ${currentUser.uid}');
      }
      
      await _firestore
          .collection('announcements')
          .doc(announcementId)
          .update({
        'dismissed_by': FieldValue.arrayUnion([currentUser.uid]),
      });
      
      if (kDebugMode) {
        print('✅ [dismissAnnouncement] Successfully dismissed');
      }
    } catch (e) {
      if (kDebugMode) print('❌ [dismissAnnouncement] Error: $e');
    }
  }

  /// Delete announcement (admin only)
  Future<void> deleteAnnouncement(String announcementId) async {
    try {
      await _firestore
          .collection('announcements')
          .doc(announcementId)
          .delete();

      if (kDebugMode) print('✅ [deleteAnnouncement] Deleted: $announcementId');
    } catch (e) {
      if (kDebugMode) print('❌ [deleteAnnouncement] Error: $e');
      throw Exception('Failed to delete announcement: $e');
    }
  }

  /// Update announcement pinned status
  Future<void> updateAnnouncementPinned(
    String announcementId,
    bool isPinned,
  ) async {
    try {
      await _firestore
          .collection('announcements')
          .doc(announcementId)
          .update({'is_pinned': isPinned});

      if (kDebugMode) {
        print('✅ [updateAnnouncementPinned] Updated: $announcementId -> $isPinned');
      }
    } catch (e) {
      if (kDebugMode) print('❌ [updateAnnouncementPinned] Error: $e');
      throw Exception('Failed to update announcement: $e');
    }
  }

  /// Get announcement statistics for admin dashboard
  Future<Map<String, dynamic>> getAnnouncementStats() async {
    try {
      final allDocs = await _firestore.collection('announcements').get();
      final sentDocs = await _firestore
          .collection('announcements')
          .where('status', isEqualTo: 'sent')
          .get();
      final scheduledDocs = await _firestore
          .collection('announcements')
          .where('status', isEqualTo: 'scheduled')
          .get();
      final pinnedDocs = await _firestore
          .collection('announcements')
          .where('is_pinned', isEqualTo: true)
          .get();

      return {
        'total': allDocs.size,
        'sent': sentDocs.size,
        'scheduled': scheduledDocs.size,
        'pinned': pinnedDocs.size,
      };
    } catch (e) {
      if (kDebugMode) print('❌ [getAnnouncementStats] Error: $e');
      return {
        'total': 0,
        'sent': 0,
        'scheduled': 0,
        'pinned': 0,
      };
    }
  }
}
