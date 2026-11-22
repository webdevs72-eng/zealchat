// Bill Payment Repository - Cloud Functions Integration
// Handles all bill payment operations via Firebase Cloud Functions

import 'package:cloud_firestore/cloud_firestore.dart' as firestore;
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import '../../../core/utils/logger.dart';
import '../models/bill_payment_models.dart';

class BillPaymentRepository {
  final FirebaseFunctions _functions;
  final firestore.FirebaseFirestore _firestore;
  final FirebaseDatabase _database;
  final FirebaseAuth _auth;

  BillPaymentRepository({
    FirebaseFunctions? functions,
    firestore.FirebaseFirestore? firestoreDb,
    FirebaseDatabase? database,
    FirebaseAuth? auth,
  })  : _functions = functions ?? FirebaseFunctions.instance,
        _firestore = firestoreDb ?? firestore.FirebaseFirestore.instance,
        _database = database ?? FirebaseDatabase.instance,
        _auth = auth ?? FirebaseAuth.instance;

  String? get _currentUserId => _auth.currentUser?.uid;

  // ============================================================================
  // CATEGORIES & PRODUCTS
  // ============================================================================

  /// Get all bill categories
  Future<List<BillCategoryInfo>> getBillCategories() async {
    try {
      final callable = _functions.httpsCallable('getBillCategories');
      final result = await callable.call();

      final data = result.data as Map<String, dynamic>;
      if (data['success'] == true) {
        final categories = data['categories'] as List;
        return categories
            .map((json) =>
                BillCategoryInfo.fromJson(Map<String, dynamic>.from(json)))
            .toList();
      }

      throw Exception('Failed to get bill categories');
    } catch (e) {
      throw Exception('Error getting bill categories: $e');
    }
  }

  /// Get bill products by category
  Future<List<BillProduct>> getBillProducts({
    required BillCategory category,
    String? provider,
  }) async {
    try {
      final callable = _functions.httpsCallable('getBillProducts');
      final result = await callable.call({
        'category': category.name,
        if (provider != null) 'provider': provider,
      });

      final data = result.data as Map<String, dynamic>;
      if (data['success'] == true) {
        final products = data['products'] as List;
        return products
            .map((json) => BillProduct.fromJson(Map<String, dynamic>.from(json)))
            .toList();
      }

      throw Exception('Failed to get bill products');
    } catch (e) {
      throw Exception('Error getting bill products: $e');
    }
  }

  /// Get specific bill product by ID
  Future<BillProduct> getBillProductById(String productId) async {
    try {
      final callable = _functions.httpsCallable('getBillProductById');
      final result = await callable.call({'product_id': productId});

      final data = result.data as Map<String, dynamic>;
      if (data['success'] == true) {
        return BillProduct.fromJson(
            Map<String, dynamic>.from(data['product']));
      }

      throw Exception('Failed to get bill product');
    } catch (e) {
      throw Exception('Error getting bill product: $e');
    }
  }

  /// Manually trigger product sync (admin/testing)
  Future<void> syncBillCategories() async {
    try {
      final callable = _functions.httpsCallable('syncBillCategoriesManual');
      final result = await callable.call();

      final data = result.data as Map<String, dynamic>;
      if (data['success'] != true) {
        throw Exception(data['message'] ?? 'Sync failed');
      }
    } catch (e) {
      throw Exception('Error syncing bill categories: $e');
    }
  }

  // ============================================================================
  // CUSTOMER VALIDATION
  // ============================================================================

  /// Validate customer (phone, smartcard, meter)
  Future<CustomerValidationResult> validateBillCustomer({
    required BillCategory category,
    required String provider,
    required String customerId,
    MeterType? meterType, // Required for electricity
  }) async {
    try {
      final callable = _functions.httpsCallable('validateBillCustomer');
      final result = await callable.call({
        'category': category.name,
        'provider': provider,
        'customer_id': customerId,
        if (meterType != null) 'meter_type': meterType.name,
      });

      return CustomerValidationResult.fromJson(
          Map<String, dynamic>.from(result.data));
    } catch (e) {
      return CustomerValidationResult(
        success: false,
        error: 'Validation error: $e',
      );
    }
  }

  // ============================================================================
  // BILL PAYMENTS
  // ============================================================================

  /// Purchase airtime
  Future<PurchaseResult> purchaseAirtime({
    required String phone,
    required double amount,
    required MobileNetwork network,
    String? pin,
    double? zealPointsToUse,
  }) async {
    appLogger.i('═══════════════════════════════════════════════════════════');
    appLogger.i('🟢 [REPOSITORY] purchaseAirtime() called');
    appLogger.i('═══════════════════════════════════════════════════════════');
    
    try {
      appLogger.i('📦 [REPOSITORY] Preparing Cloud Function payload:');
      
      final payload = {
        'phone': phone,
        'amount': amount,
        'network': network.id,
        if (pin != null) 'pin': pin,
        if (zealPointsToUse != null && zealPointsToUse > 0) 'zealpoints_to_use': zealPointsToUse,
      };
      
      appLogger.i('📋 [REPOSITORY] Payload constructed:');
      appLogger.i('   {');
      appLogger.i('     phone: "$phone",');
      appLogger.i('     amount: $amount,');
      appLogger.i('     network: "${network.id}",');
      appLogger.i('     pin: ${pin != null ? '"' + ("*" * pin.length) + '"' : 'null'},');
      appLogger.i('     zealpoints_to_use: ${zealPointsToUse ?? 'null'}');
      appLogger.i('   }');
      
      appLogger.i('🔌 [REPOSITORY] Getting Cloud Function callable...');
      final callable = _functions.httpsCallable('purchaseAirtime');
      appLogger.i('✅ [REPOSITORY] Callable obtained');
      
      appLogger.i('📡 [REPOSITORY] Calling Cloud Function "purchaseAirtime"...');
      appLogger.i('⏳ [REPOSITORY] Waiting for response...');
      
      final result = await callable.call(payload);
      
      appLogger.i('📨 [REPOSITORY] Cloud Function response received!');
      appLogger.i('📄 [REPOSITORY] Raw response data:');
      appLogger.i('   Type: ${result.data.runtimeType}');
      appLogger.i('   Data: ${result.data}');

      final parsedResult = PurchaseResult.fromJson(Map<String, dynamic>.from(result.data));
      
      appLogger.i('✅ [REPOSITORY] Response parsed successfully:');
      appLogger.i('   success: ${parsedResult.success}');
      appLogger.i('   error: ${parsedResult.error ?? "null"}');
      appLogger.i('   transactionId: ${parsedResult.transactionId ?? "null"}');
      appLogger.i('   reference: ${parsedResult.reference ?? "null"}');
      appLogger.i('   status: ${parsedResult.status ?? "null"}');
      appLogger.i('   newBalance: ${parsedResult.newBalance ?? "null"}');
      
      return parsedResult;
    } catch (e, stackTrace) {
      appLogger.e('❌ [REPOSITORY] Exception in purchaseAirtime()');
      appLogger.e('🔴 [REPOSITORY] Error type: ${e.runtimeType}');
      appLogger.e('🔴 [REPOSITORY] Error message: $e');
      appLogger.e('🔴 [REPOSITORY] Stack trace:');
      appLogger.e(stackTrace.toString());
      
      final errorResult = PurchaseResult(
        success: false,
        error: 'Purchase failed: $e',
      );
      
      appLogger.w('⚠️ [REPOSITORY] Returning error result');
      return errorResult;
    } finally {
      appLogger.i('🏁 [REPOSITORY] purchaseAirtime() completed');
    }
  }

  /// Purchase data bundle
  Future<PurchaseResult> purchaseData({
    required String phone,
    required DataServiceId serviceId,
    required String variationCode,
    required double amount,
  }) async {
    try {
      final callable = _functions.httpsCallable('purchaseData');
      final result = await callable.call({
        'phone': phone,
        'service_id': serviceId.apiId,
        'variation_code': variationCode,
        'amount': amount,
      });

      return PurchaseResult.fromJson(Map<String, dynamic>.from(result.data));
    } catch (e) {
      return PurchaseResult(
        success: false,
        error: 'Purchase failed: $e',
      );
    }
  }

  /// Purchase cable TV subscription
  Future<PurchaseResult> purchaseCableTV({
    required String smartcardNumber,
    required CableTVProvider serviceId,
    required String variationCode,
    required double amount,
    required String phone,
  }) async {
    try {
      final callable = _functions.httpsCallable('purchaseCableTV');
      final result = await callable.call({
        'smartcard_number': smartcardNumber,
        'service_id': serviceId.id,
        'variation_code': variationCode,
        'amount': amount,
        'phone': phone,
      });

      return PurchaseResult.fromJson(Map<String, dynamic>.from(result.data));
    } catch (e) {
      return PurchaseResult(
        success: false,
        error: 'Purchase failed: $e',
      );
    }
  }

  /// Purchase electricity
  Future<PurchaseResult> purchaseElectricity({
    required String meterNumber,
    required ElectricityProvider serviceId,
    required MeterType meterType,
    required double amount,
    required String phone,
  }) async {
    try {
      final callable = _functions.httpsCallable('purchaseElectricity');
      final result = await callable.call({
        'meter_number': meterNumber,
        'service_id': serviceId.apiId,
        'meter_type': meterType.id,
        'amount': amount,
        'phone': phone,
      });

      return PurchaseResult.fromJson(Map<String, dynamic>.from(result.data));
    } catch (e) {
      return PurchaseResult(
        success: false,
        error: 'Purchase failed: $e',
      );
    }
  }

  // ============================================================================
  // TRANSACTION HISTORY
  // ============================================================================

  /// Get user's bill payment transactions
  Stream<List<BillPaymentTransaction>> getTransactionHistory({
    int limit = 50,
    BillCategory? category,
  }) {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    firestore.Query query = _firestore
        .collection('bill_payment_transactions')
        .where('user_id', isEqualTo: _currentUserId)
        .orderBy('created_at', descending: true)
        .limit(limit);

    if (category != null) {
      query = query.where('category', isEqualTo: category.name);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return BillPaymentTransaction.fromJson(data);
      }).toList();
    });
  }

  /// Get specific transaction by ID
  Future<BillPaymentTransaction?> getTransaction(String transactionId) async {
    try {
      final doc = await _firestore
          .collection('bill_payment_transactions')
          .doc(transactionId)
          .get();

      if (!doc.exists) return null;

      final data = doc.data()!;
      data['id'] = doc.id;
      return BillPaymentTransaction.fromJson(data);
    } catch (e) {
      throw Exception('Error getting transaction: $e');
    }
  }

  /// Listen to real-time transaction status updates
  Stream<TransactionStatus?> listenToTransactionStatus(String transactionId) {
    return _database
        .ref('bill_transaction_status/$transactionId/status')
        .onValue
        .map((event) {
      if (event.snapshot.value == null) return null;
      return TransactionStatus.fromString(event.snapshot.value.toString());
    });
  }

  /// Get wallet balance from Cloud Function
  Future<double> getWalletBalance() async {
    try {
      final callable = _functions.httpsCallable('getWalletBalance');
      final result = await callable.call();

      final data = result.data as Map<String, dynamic>;
      if (data['success'] == true) {
        return (data['balance'] as num).toDouble();
      }

      throw Exception('Failed to get wallet balance');
    } catch (e) {
      throw Exception('Error getting wallet balance: $e');
    }
  }

  /// Listen to real-time wallet balance updates
  Stream<double> listenToWalletBalance() {
    final userId = _currentUserId;
    print('💰 [Repository] listenToWalletBalance called');
    print('💰 [Repository] Current user ID: $userId');
    
    if (userId == null) {
      print('❌ [Repository] No user ID, returning 0.0');
      return Stream.value(0.0);
    }

    print('💰 [Repository] Setting up Firestore listener for: wallet_balances/$userId');
    
    // Listen to Firestore wallet_balances collection
    return _firestore
        .collection('wallet_balances')
        .doc(userId)
        .snapshots()
        .map((snapshot) {
      print('💰 [Repository] Snapshot received - exists: ${snapshot.exists}');
      
      if (!snapshot.exists || snapshot.data() == null) {
        print('❌ [Repository] Document does not exist or has no data');
        return 0.0;
      }
      
      final data = snapshot.data()!;
      final balance = (data['balance'] as num?)?.toDouble() ?? 0.0;
      print('✅ [Repository] Balance loaded: ₦$balance');
      return balance;
    });
  }

  // ============================================================================
  // SAVED BENEFICIARIES
  // ============================================================================

  /// Get saved beneficiaries for a category
  Stream<List<SavedBeneficiary>> getSavedBeneficiaries({
    BillCategory? category,
  }) {
    if (_currentUserId == null) {
      return Stream.value([]);
    }

    firestore.Query query = _firestore
        .collection('saved_beneficiaries')
        .where('user_id', isEqualTo: _currentUserId)
        .orderBy('last_used_at', descending: true);

    if (category != null) {
      query = query.where('category', isEqualTo: category.name);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        data['id'] = doc.id;
        return SavedBeneficiary.fromJson(data);
      }).toList();
    });
  }

  /// Save a new beneficiary
  Future<void> saveBeneficiary({
    required BillCategory category,
    required String provider,
    required String recipient,
    required String label,
    Map<String, dynamic>? metadata,
  }) async {
    if (_currentUserId == null) {
      throw Exception('User not authenticated');
    }

    final now = Timestamp.now();
    final beneficiary = SavedBeneficiary(
      id: '', // Will be set by Firestore
      userId: _currentUserId!,
      category: category,
      provider: provider,
      recipient: recipient,
      label: label,
      metadata: metadata,
      createdAt: now.toDate(),
      lastUsedAt: now.toDate(),
    );

    await _firestore
        .collection('saved_beneficiaries')
        .add(beneficiary.toJson());
  }

  /// Update beneficiary last used time
  Future<void> updateBeneficiaryLastUsed(String beneficiaryId) async {
    await _firestore
        .collection('saved_beneficiaries')
        .doc(beneficiaryId)
        .update({'last_used_at': Timestamp.now()});
  }

  /// Delete a saved beneficiary
  Future<void> deleteBeneficiary(String beneficiaryId) async {
    await _firestore
        .collection('saved_beneficiaries')
        .doc(beneficiaryId)
        .delete();
  }

  // ============================================================================
  // STATISTICS
  // ============================================================================

  /// Get user's total spending by category
  Future<Map<BillCategory, double>> getSpendingByCategory() async {
    if (_currentUserId == null) {
      return {};
    }

    final snapshot = await _firestore
        .collection('bill_payment_transactions')
        .where('user_id', isEqualTo: _currentUserId)
        .where('status', isEqualTo: 'completed')
        .get();

    final spending = <BillCategory, double>{};

    for (final doc in snapshot.docs) {
      final data = doc.data();
      final categoryStr = data['category'] as String?;
      final amount = (data['total_charged'] as num?)?.toDouble() ?? 0.0;

      if (categoryStr != null) {
        try {
          final category =
              BillCategory.values.firstWhere((e) => e.name == categoryStr);
          spending[category] = (spending[category] ?? 0.0) + amount;
        } catch (e) {
          // Skip invalid categories
        }
      }
    }

    return spending;
  }

  /// Get recent successful transactions count
  Future<int> getRecentTransactionsCount({int days = 30}) async {
    if (_currentUserId == null) {
      return 0;
    }

    final cutoffDate = DateTime.now().subtract(Duration(days: days));

    final snapshot = await _firestore
        .collection('bill_payment_transactions')
        .where('user_id', isEqualTo: _currentUserId)
        .where('status', isEqualTo: 'completed')
        .where('created_at', isGreaterThan: Timestamp.fromDate(cutoffDate))
        .get();

    return snapshot.size;
  }

  // ============================================================================
  // UTILITY METHODS
  // ============================================================================

  /// Check if bill payment is enabled
  Future<bool> isBillPaymentEnabled() async {
    try {
      final doc =
          await _firestore.collection('admin_settings').doc('bill_payment_settings').get();

      if (!doc.exists) return false;

      final data = doc.data()!;
      return data['bill_payment_enabled'] as bool? ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Check if in maintenance mode
  Future<bool> isMaintenanceMode() async {
    try {
      final doc =
          await _firestore.collection('admin_settings').doc('bill_payment_settings').get();

      if (!doc.exists) return false;

      final data = doc.data()!;
      return data['maintenance_mode'] as bool? ?? false;
    } catch (e) {
      return false;
    }
  }

  /// Dispose resources
  void dispose() {
    // Clean up if needed
  }
}
