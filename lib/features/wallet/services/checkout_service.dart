import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../models/checkout_transaction.dart';
import '../screens/checkout_webview_screen.dart';

/// Service for handling Payscribe payment link operations (wallet deposits)
class CheckoutService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Generate a checkout payment link and create transaction record
  /// 
  /// [amount] - Amount to deposit (in Naira)
  /// [email] - Optional email (defaults to user's email)
  /// [phone] - Optional phone number
  /// 
  /// Returns CheckoutTransaction with checkout URL
  Future<CheckoutTransaction> generateCheckoutLink({
    required double amount,
    String? email,
    String? phone,
  }) async {
    try {
      // Validate amount
      if (amount < 100) {
        throw Exception('Minimum deposit amount is ₦100');
      }
      if (amount > 1000000) {
        throw Exception('Maximum deposit amount is ₦1,000,000');
      }

      // Get current user
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      print('💳 [CheckoutService] Generating checkout link for ₦${amount.toStringAsFixed(2)}');

      // Call Cloud Function to generate Payscribe payment link
      final callable = _functions.httpsCallable('generatePayscribePaymentLink');
      final result = await callable.call({
        'amount': amount,
        'email': email ?? user.email,
        'phone': phone,
      });

      final data = result.data as Map<String, dynamic>;
      
      print('✅ [CheckoutService] Payscribe payment link generated: ${data['reference']}');
      print('🔗 [CheckoutService] URL: ${data['paymentUrl']}');

      // Fetch the transaction from Firestore
      final transactionDoc = await _firestore
          .collection('checkout_transactions')
          .doc(data['transactionId'])
          .get();

      if (!transactionDoc.exists) {
        throw Exception('Transaction record not found');
      }

      return CheckoutTransaction.fromFirestore(transactionDoc);
    } catch (e) {
      print('🔴 [CheckoutService] Error generating checkout link: $e');
      rethrow;
    }
  }

  /// Open checkout URL in webview
  /// 
  /// [context] - BuildContext for navigation
  /// [checkoutUrl] - The StroWallet checkout URL
  /// [transactionId] - Transaction ID for tracking
  /// [reference] - Payment reference
  Future<bool?> openCheckoutUrl(
    BuildContext context,
    String checkoutUrl,
    String transactionId,
    String reference,
  ) async {
    try {
      print('🌐 [CheckoutService] Opening checkout in webview: $checkoutUrl');
      
      // Navigate to webview screen
      final result = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          builder: (context) => CheckoutWebViewScreen(
            checkoutUrl: checkoutUrl,
            transactionId: transactionId,
            reference: reference,
          ),
          fullscreenDialog: true,
        ),
      );
      
      print('✅ [CheckoutService] Webview closed with result: $result');
      return result;
    } catch (e) {
      print('🔴 [CheckoutService] Error opening checkout URL: $e');
      rethrow;
    }
  }

  /// Get a specific checkout transaction by ID
  Future<CheckoutTransaction?> getTransaction(String transactionId) async {
    try {
      final doc = await _firestore
          .collection('checkout_transactions')
          .doc(transactionId)
          .get();

      if (!doc.exists) {
        return null;
      }

      return CheckoutTransaction.fromFirestore(doc);
    } catch (e) {
      print('🔴 [CheckoutService] Error fetching transaction: $e');
      rethrow;
    }
  }

  /// Get user's checkout transactions (paginated)
  /// 
  /// [limit] - Number of transactions to fetch
  /// [startAfter] - Document to start after (for pagination)
  Future<List<CheckoutTransaction>> getUserTransactions({
    int limit = 20,
    DocumentSnapshot? startAfter,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      Query query = _firestore
          .collection('checkout_transactions')
          .where('user_id', isEqualTo: user.uid)
          .orderBy('created_at', descending: true)
          .limit(limit);

      if (startAfter != null) {
        query = query.startAfterDocument(startAfter);
      }

      final snapshot = await query.get();

      return snapshot.docs
          .map((doc) => CheckoutTransaction.fromFirestore(doc))
          .toList();
    } catch (e) {
      print('🔴 [CheckoutService] Error fetching user transactions: $e');
      rethrow;
    }
  }

  /// Stream user's checkout transactions (real-time updates)
  Stream<List<CheckoutTransaction>> streamUserTransactions({int limit = 20}) {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('checkout_transactions')
        .where('user_id', isEqualTo: user.uid)
        .orderBy('created_at', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => CheckoutTransaction.fromFirestore(doc))
            .toList());
  }

  /// Stream a specific transaction (for tracking payment status)
  Stream<CheckoutTransaction?> streamTransaction(String transactionId) {
    return _firestore
        .collection('checkout_transactions')
        .doc(transactionId)
        .snapshots()
        .map((doc) => doc.exists ? CheckoutTransaction.fromFirestore(doc) : null);
  }

  /// Get pending transactions for current user
  Future<List<CheckoutTransaction>> getPendingTransactions() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      final snapshot = await _firestore
          .collection('checkout_transactions')
          .where('user_id', isEqualTo: user.uid)
          .where('status', isEqualTo: 'pending')
          .orderBy('created_at', descending: true)
          .get();

      return snapshot.docs
          .map((doc) => CheckoutTransaction.fromFirestore(doc))
          .where((txn) => !txn.isExpired) // Filter out expired transactions
          .toList();
    } catch (e) {
      print('🔴 [CheckoutService] Error fetching pending transactions: $e');
      rethrow;
    }
  }

  /// Check transaction status (manual refresh)
  Future<CheckoutTransaction?> refreshTransactionStatus(String transactionId) async {
    try {
      print('🔄 [CheckoutService] Refreshing transaction status: $transactionId');
      
      final doc = await _firestore
          .collection('checkout_transactions')
          .doc(transactionId)
          .get();

      if (!doc.exists) {
        return null;
      }

      final transaction = CheckoutTransaction.fromFirestore(doc);
      print('📊 [CheckoutService] Transaction status: ${transaction.status}');
      
      return transaction;
    } catch (e) {
      print('🔴 [CheckoutService] Error refreshing transaction status: $e');
      rethrow;
    }
  }
}
