import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// ── Current User ID Provider ──────────────────────────────────────────────

final currentUserIdProvider = Provider<String?>((ref) {
  return FirebaseAuth.instance.currentUser?.uid;
});

// ── Account Balance Provider (Firestore) ──────────────────────────────────

/// Stream of user's current wallet balance from Firestore
final accountBalanceProvider = StreamProvider.autoDispose<double>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value(0.0);
  }

  print('💰 [accountBalanceProvider] Streaming balance for user: $userId');

  return FirebaseFirestore.instance
      .collection('wallet_balances')
      .doc(userId)
      .snapshots()
      .map((snapshot) {
    if (!snapshot.exists) {
      print('💰 [accountBalanceProvider] No balance record found');
      return 0.0;
    }
    final balance = (snapshot.data()?['balance'] as num?)?.toDouble() ?? 0.0;
    print('💰 [accountBalanceProvider] Balance: ₦$balance');
    return balance;
  });
});

// ── Transaction History Provider (Firestore) ──────────────────────────────

/// Stream of user's wallet transaction history from Firestore
final walletTransactionsProvider = StreamProvider.autoDispose<List<Map<String, dynamic>>>((ref) {
  final userId = ref.watch(currentUserIdProvider);
  if (userId == null) {
    return Stream.value([]);
  }

  print('📜 [walletTransactionsProvider] Streaming transactions for user: $userId');

  return FirebaseFirestore.instance
      .collection('wallet_transactions')
      .where('user_id', isEqualTo: userId)
      .orderBy('created_at', descending: true)
      .limit(50)
      .snapshots()
      .map((snapshot) {
    print('📜 [walletTransactionsProvider] Loaded ${snapshot.docs.length} transactions');
    return snapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();
  });
});
