/**
 * Transaction Service
 * 
 * Service for transaction operations:
 * - Fetch transaction history
 * - Get transaction details
 * - Verify pending transactions
 */

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/railway_api_service.dart';
import '../models/bill_payment_models.dart';
import '../constants/collections.dart';

class TransactionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final RailwayApiService _api = RailwayApiService();

  /// Get user's transaction history
  Future<List<BillPaymentTransaction>> getTransactionHistory({
    required String userId,
    int limit = 50,
    String? billType,
  }) async {
    try {
      print('📋 Fetching transaction history for user $userId');

      Query query = _firestore
          .collection(BillPaymentCollections.billPaymentTransactions)
          .where('user_id', isEqualTo: userId)
          .orderBy('created_at', descending: true)
          .limit(limit);

      if (billType != null) {
        query = query.where('bill_type', isEqualTo: billType);
      }

      final snapshot = await query.get();

      final transactions = snapshot.docs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return BillPaymentTransaction.fromJson({
          'id': doc.id,
          ...data,
          'createdAt': (data['created_at'] as Timestamp?)?.toDate().toIso8601String(),
          'completedAt': (data['completed_at'] as Timestamp?)?.toDate().toIso8601String(),
        });
      }).toList();

      print('✅ Fetched ${transactions.length} transactions');

      return transactions;
    } catch (e) {
      print('❌ Error fetching transaction history: $e');
      throw Exception('Failed to fetch transaction history');
    }
  }

  /// Get single transaction details
  Future<BillPaymentTransaction?> getTransaction(String transactionId) async {
    try {
      print('🔍 Fetching transaction $transactionId');

      final doc = await _firestore
          .collection(BillPaymentCollections.billPaymentTransactions)
          .doc(transactionId)
          .get();

      if (!doc.exists) {
        print('❌ Transaction not found');
        return null;
      }

      final data = doc.data()!;
      
      return BillPaymentTransaction.fromJson({
        'id': doc.id,
        ...data,
        'createdAt': (data['created_at'] as Timestamp?)?.toDate().toIso8601String(),
        'completedAt': (data['completed_at'] as Timestamp?)?.toDate().toIso8601String(),
      });
    } catch (e) {
      print('❌ Error fetching transaction: $e');
      throw Exception('Failed to fetch transaction details');
    }
  }

  /// Verify pending transaction
  Future<bool> verifyTransaction(String transactionId) async {
    try {
      print('🔍 Verifying transaction $transactionId');

      final result = await _api.call('bills/verifyTransaction', data: {'transactionId': transactionId});

      print('✅ Verification result: ${result['status']}');

      return result['success'] == true;
    } on RailwayApiException catch (e) {
      print('❌ Error verifying transaction: ${e.message}');
      throw Exception(e.message);
    } catch (e) {
      print('❌ Unexpected error: $e');
      throw Exception('Failed to verify transaction');
    }
  }

  /// Get pending transactions count
  Future<int> getPendingTransactionsCount(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(BillPaymentCollections.billPaymentTransactions)
          .where('user_id', isEqualTo: userId)
          .where('status', whereIn: ['pending', 'processing'])
          .count()
          .get();

      return snapshot.count ?? 0;
    } catch (e) {
      print('❌ Error getting pending count: $e');
      return 0;
    }
  }

  /// Stream of transactions (real-time updates)
  Stream<List<BillPaymentTransaction>> transactionStream({
    required String userId,
    int limit = 20,
  }) {
    return _firestore
        .collection(BillPaymentCollections.billPaymentTransactions)
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        final data = doc.data();
        return BillPaymentTransaction.fromJson({
          'id': doc.id,
          ...data,
          'createdAt': (data['created_at'] as Timestamp?)?.toDate().toIso8601String(),
          'completedAt': (data['completed_at'] as Timestamp?)?.toDate().toIso8601String(),
        });
      }).toList();
    });
  }

  /// Get transactions by status
  Future<List<BillPaymentTransaction>> getTransactionsByStatus({
    required String userId,
    required String status,
    int limit = 50,
  }) async {
    try {
      final snapshot = await _firestore
          .collection(BillPaymentCollections.billPaymentTransactions)
          .where('user_id', isEqualTo: userId)
          .where('status', isEqualTo: status)
          .orderBy('created_at', descending: true)
          .limit(limit)
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return BillPaymentTransaction.fromJson({
          'id': doc.id,
          ...data,
          'createdAt': (data['created_at'] as Timestamp?)?.toDate().toIso8601String(),
          'completedAt': (data['completed_at'] as Timestamp?)?.toDate().toIso8601String(),
        });
      }).toList();
    } catch (e) {
      print('❌ Error fetching transactions by status: $e');
      throw Exception('Failed to fetch transactions');
    }
  }

  /// Calculate total spent on bill payments
  Future<double> getTotalSpent(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(BillPaymentCollections.billPaymentTransactions)
          .where('user_id', isEqualTo: userId)
          .where('status', isEqualTo: 'completed')
          .get();

      double total = 0;
      for (final doc in snapshot.docs) {
        final data = doc.data();
        total += (data['amount'] as num?)?.toDouble() ?? 0;
      }

      return total;
    } catch (e) {
      print('❌ Error calculating total spent: $e');
      return 0;
    }
  }

  /// Get transaction statistics
  Future<Map<String, dynamic>> getTransactionStats(String userId) async {
    try {
      final snapshot = await _firestore
          .collection(BillPaymentCollections.billPaymentTransactions)
          .where('user_id', isEqualTo: userId)
          .get();

      int total = snapshot.docs.length;
      int completed = 0;
      int failed = 0;
      int pending = 0;
      double totalAmount = 0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final status = data['status'] as String?;
        
        if (status == 'completed') {
          completed++;
          totalAmount += (data['amount'] as num?)?.toDouble() ?? 0;
        } else if (status == 'failed') {
          failed++;
        } else {
          pending++;
        }
      }

      return {
        'total': total,
        'completed': completed,
        'failed': failed,
        'pending': pending,
        'totalAmount': totalAmount,
        'successRate': total > 0 ? (completed / total * 100).toStringAsFixed(1) : '0.0',
      };
    } catch (e) {
      print('❌ Error getting transaction stats: $e');
      return {
        'total': 0,
        'completed': 0,
        'failed': 0,
        'pending': 0,
        'totalAmount': 0.0,
        'successRate': '0.0',
      };
    }
  }
}


// Riverpod Provider
final transactionServiceProvider = Provider<TransactionService>((ref) {
  return TransactionService();
});
