import 'package:cloud_firestore/cloud_firestore.dart';

/// Service for managing user wallet balances in Firestore
/// This tracks the actual spendable balance for users
class WalletBalanceService {
  final FirebaseFirestore _firestore;

  WalletBalanceService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  /// Get user's current balance
  Future<double> getBalance(String userId) async {
    try {
      final doc = await _firestore.collection('wallet_balances').doc(userId).get();
      if (!doc.exists) {
        return 0.0;
      }
      return (doc.data()?['balance'] as num?)?.toDouble() ?? 0.0;
    } catch (e) {
      print('Error getting balance: $e');
      return 0.0;
    }
  }

  /// Check if user's wallet is frozen
  Future<bool> isWalletFrozen(String userId) async {
    try {
      final doc = await _firestore.collection('wallet_balances').doc(userId).get();
      if (!doc.exists) {
        return false;
      }
      return doc.data()?['is_frozen'] as bool? ?? false;
    } catch (e) {
      print('Error checking wallet freeze status: $e');
      return false;
    }
  }

  /// Credit user's wallet (add money)
  /// Used when user receives bank transfer or top-up
  Future<void> creditWallet({
    required String userId,
    required double amount,
    required String reference,
    required String source, // 'bank_transfer', 'card', etc.
    Map<String, dynamic>? metadata,
  }) async {
    final batch = _firestore.batch();

    // Get current balance and check if frozen
    final balanceRef = _firestore.collection('wallet_balances').doc(userId);
    final balanceDoc = await balanceRef.get();
    
    final isFrozen = balanceDoc.data()?['is_frozen'] as bool? ?? false;
    if (isFrozen) {
      throw Exception('Wallet is frozen. Contact support for assistance.');
    }
    
    final currentBalance = (balanceDoc.data()?['balance'] as num?)?.toDouble() ?? 0.0;
    final newBalance = currentBalance + amount;

    // Update balance
    batch.set(
      balanceRef,
      {
        'balance': newBalance,
        'updated_at': FieldValue.serverTimestamp(),
      },
      SetOptions(merge: true),
    );

    // Record transaction
    final transactionRef = _firestore.collection('wallet_transactions').doc();
    batch.set(transactionRef, {
      'id': transactionRef.id,
      'user_id': userId,
      'type': 'credit',
      'amount': amount,
      'balance_before': currentBalance,
      'balance_after': newBalance,
      'reference': reference,
      'source': source,
      'status': 'completed',
      'description': 'Wallet funded via $source',
      'metadata': metadata ?? {},
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Debit user's wallet (deduct money)
  /// Used when user pays bills or makes purchases
  Future<void> debitWallet({
    required String userId,
    required double amount,
    required String reference,
    required String purpose, // 'airtime', 'data', 'electricity', etc.
    Map<String, dynamic>? metadata,
  }) async {
    final batch = _firestore.batch();

    // Get current balance and check if frozen
    final balanceRef = _firestore.collection('wallet_balances').doc(userId);
    final balanceDoc = await balanceRef.get();
    
    if (!balanceDoc.exists) {
      throw InsufficientBalanceException('Wallet not found');
    }

    final isFrozen = balanceDoc.data()?['is_frozen'] as bool? ?? false;
    if (isFrozen) {
      throw Exception('Wallet is frozen. Contact support for assistance.');
    }

    final currentBalance = (balanceDoc.data()?['balance'] as num?)?.toDouble() ?? 0.0;

    if (currentBalance < amount) {
      throw InsufficientBalanceException(
        'Insufficient balance. Available: ₦${currentBalance.toStringAsFixed(2)}, Required: ₦${amount.toStringAsFixed(2)}',
      );
    }

    final newBalance = currentBalance - amount;

    // Update balance
    batch.update(balanceRef, {
      'balance': newBalance,
      'updated_at': FieldValue.serverTimestamp(),
    });

    // Record transaction
    final transactionRef = _firestore.collection('wallet_transactions').doc();
    batch.set(transactionRef, {
      'id': transactionRef.id,
      'user_id': userId,
      'type': 'debit',
      'amount': amount,
      'balance_before': currentBalance,
      'balance_after': newBalance,
      'reference': reference,
      'purpose': purpose,
      'status': 'completed',
      'description': 'Payment for $purpose',
      'metadata': metadata ?? {},
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  /// Check if user has sufficient balance
  Future<bool> hasSufficientBalance(String userId, double amount) async {
    final balance = await getBalance(userId);
    return balance >= amount;
  }

  /// Get transaction history for a user
  Stream<List<Map<String, dynamic>>> getTransactionHistory(String userId) {
    return _firestore
        .collection('wallet_transactions')
        .where('user_id', isEqualTo: userId)
        .orderBy('created_at', descending: true)
        .limit(50)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) => doc.data()).toList());
  }
}

/// Exception thrown when user has insufficient balance
class InsufficientBalanceException implements Exception {
  final String message;
  InsufficientBalanceException(this.message);

  @override
  String toString() => message;
}
