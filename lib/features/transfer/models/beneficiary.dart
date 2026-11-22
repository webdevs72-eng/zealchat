/// Beneficiary Model
/// 
/// Represents a saved beneficiary for bank transfers

import 'package:cloud_firestore/cloud_firestore.dart';

class Beneficiary {
  final String id;
  final String userId;
  final String accountNumber;
  final String accountName;
  final String bankCode;
  final String bankName;
  final String nickname;
  final DateTime createdAt;
  final DateTime? lastUsedAt;

  Beneficiary({
    required this.id,
    required this.userId,
    required this.accountNumber,
    required this.accountName,
    required this.bankCode,
    required this.bankName,
    required this.nickname,
    required this.createdAt,
    this.lastUsedAt,
  });

  factory Beneficiary.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return Beneficiary(
      id: doc.id,
      userId: data['user_id'] as String? ?? '',
      accountNumber: data['account_number'] as String? ?? '',
      accountName: data['account_name'] as String? ?? '',
      bankCode: data['bank_code'] as String? ?? '',
      bankName: data['bank_name'] as String? ?? '',
      nickname: data['nickname'] as String? ?? data['account_name'] as String? ?? '',
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastUsedAt: (data['last_used_at'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'user_id': userId,
      'account_number': accountNumber,
      'account_name': accountName,
      'bank_code': bankCode,
      'bank_name': bankName,
      'nickname': nickname,
      'created_at': FieldValue.serverTimestamp(),
      'last_used_at': FieldValue.serverTimestamp(),
    };
  }

  Beneficiary copyWith({
    String? id,
    String? userId,
    String? accountNumber,
    String? accountName,
    String? bankCode,
    String? bankName,
    String? nickname,
    DateTime? createdAt,
    DateTime? lastUsedAt,
  }) {
    return Beneficiary(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      accountNumber: accountNumber ?? this.accountNumber,
      accountName: accountName ?? this.accountName,
      bankCode: bankCode ?? this.bankCode,
      bankName: bankName ?? this.bankName,
      nickname: nickname ?? this.nickname,
      createdAt: createdAt ?? this.createdAt,
      lastUsedAt: lastUsedAt ?? this.lastUsedAt,
    );
  }

  @override
  String toString() => 'Beneficiary(nickname: $nickname, account: $accountNumber, bank: $bankName)';
}
