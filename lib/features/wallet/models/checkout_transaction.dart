import 'package:cloud_firestore/cloud_firestore.dart';

/// Model for checkout payment transactions
class CheckoutTransaction {
  final String id;
  final String userId;
  final double amount;
  final String status; // 'pending', 'success', 'failed', 'expired'
  final String reference;
  final String checkoutUrl;
  final String? email;
  final String? phone;
  final DateTime createdAt;
  final DateTime? completedAt;
  final DateTime expiresAt;
  final Map<String, dynamic>? metadata;

  CheckoutTransaction({
    required this.id,
    required this.userId,
    required this.amount,
    required this.status,
    required this.reference,
    required this.checkoutUrl,
    this.email,
    this.phone,
    required this.createdAt,
    this.completedAt,
    required this.expiresAt,
    this.metadata,
  });

  /// Create from Firestore document
  factory CheckoutTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return CheckoutTransaction(
      id: doc.id,
      userId: data['user_id'] as String,
      amount: (data['amount'] as num).toDouble(),
      status: data['status'] as String,
      reference: data['reference'] as String,
      checkoutUrl: data['checkout_url'] as String,
      email: data['email'] as String?,
      phone: data['phone'] as String?,
      createdAt: (data['created_at'] as Timestamp).toDate(),
      completedAt: data['completed_at'] != null
          ? (data['completed_at'] as Timestamp).toDate()
          : null,
      expiresAt: (data['expires_at'] as Timestamp).toDate(),
      metadata: data['metadata'] as Map<String, dynamic>?,
    );
  }

  /// Convert to JSON for API calls
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'amount': amount,
      'status': status,
      'reference': reference,
      'checkout_url': checkoutUrl,
      'email': email,
      'phone': phone,
      'created_at': Timestamp.fromDate(createdAt),
      'completed_at': completedAt != null ? Timestamp.fromDate(completedAt!) : null,
      'expires_at': Timestamp.fromDate(expiresAt),
      'metadata': metadata,
    };
  }

  /// Check if transaction is expired
  bool get isExpired => DateTime.now().isAfter(expiresAt);

  /// Check if transaction is pending
  bool get isPending => status == 'pending';

  /// Check if transaction is successful
  bool get isSuccess => status == 'success';

  /// Check if transaction is failed
  bool get isFailed => status == 'failed';

  /// Copy with method for immutability
  CheckoutTransaction copyWith({
    String? id,
    String? userId,
    double? amount,
    String? status,
    String? reference,
    String? checkoutUrl,
    String? email,
    String? phone,
    DateTime? createdAt,
    DateTime? completedAt,
    DateTime? expiresAt,
    Map<String, dynamic>? metadata,
  }) {
    return CheckoutTransaction(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      reference: reference ?? this.reference,
      checkoutUrl: checkoutUrl ?? this.checkoutUrl,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
      completedAt: completedAt ?? this.completedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      metadata: metadata ?? this.metadata,
    );
  }

  @override
  String toString() {
    return 'CheckoutTransaction(id: $id, amount: $amount, status: $status, reference: $reference)';
  }
}
