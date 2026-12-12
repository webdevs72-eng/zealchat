import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:math';
import '../constants/bill_types.dart';
import '../constants/transaction_status.dart';

/// V2 Bill Payment Service
/// 
/// Uses the new refactored backend (Week 1-3)
class BillPaymentServiceV2 {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Generate idempotency key for duplicate prevention
  String generateIdempotencyKey() {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final random = Random().nextInt(999999).toString().padLeft(6, '0');
    return 'TXN_${timestamp}_$random';
  }

  /// Process bill payment
  /// 
  /// Returns transaction ID on success/pending
  /// Throws exception on failure
  Future<BillPaymentResult> processBillPayment({
    required BillType billType,
    required String recipient,
    required double amount,
    String? variationCode,
    int pointsToRedeem = 0,
    required String pin,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      // Get current user
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('User not authenticated');
      }

      // Generate idempotency key
      final idempotencyKey = generateIdempotencyKey();

      // Build request
      final request = {
        'userId': user.uid,
        'billType': billType.value,
        'recipient': recipient,
        'amount': amount,
        'variationCode': variationCode,
        'pointsToRedeem': pointsToRedeem,
        'pin': pin,
        'idempotencyKey': idempotencyKey,
        'metadata': metadata ?? {},
      };

      // Call Cloud Function
      final callable = _functions.httpsCallable('processBillPaymentV2');
      final result = await callable.call(request);

      final data = result.data as Map<String, dynamic>;

      return BillPaymentResult(
        success: data['success'] ?? false,
        transactionId: data['transactionId'] ?? '',
        status: TransactionStatus.fromString(data['status']) ?? TransactionStatus.pending,
        message: data['message'] ?? '',
        needsReview: data['needsReview'] ?? false,
        error: data['error'],
      );
    } catch (e) {
      print('Bill payment error: $e');
      rethrow;
    }
  }

  /// Validate bill recipient (meter, smartcard, etc.)
  /// 
  /// Returns customer name if valid
  Future<ValidationResult> validateRecipient({
    required BillType billType,
    required String recipient,
    String? variationCode,
    Map<String, dynamic>? metadata,
  }) async {
    try {
      final callable = _functions.httpsCallable('validateBillRecipient');
      final result = await callable.call({
        'billType': billType.value,
        'recipient': recipient,
        'variationCode': variationCode,
        'metadata': metadata ?? {},
      });

      final data = result.data as Map<String, dynamic>;

      return ValidationResult(
        valid: data['valid'] ?? false,
        customerName: data['customerName'],
        message: data['message'] ?? '',
      );
    } catch (e) {
      print('Validation error: $e');
      return ValidationResult(
        valid: false,
        customerName: null,
        message: 'Validation failed: $e',
      );
    }
  }

  /// Get transaction details
  Future<BillTransactionDetails?> getTransaction(String transactionId) async {
    try {
      final doc = await _firestore
          .collection('billTransactions')
          .doc(transactionId)
          .get();

      if (!doc.exists) {
        return null;
      }

      return BillTransactionDetails.fromFirestore(doc);
    } catch (e) {
      print('Get transaction error: $e');
      return null;
    }
  }

  /// Get user transaction history
  Stream<List<BillTransactionDetails>> getTransactionHistory({
    int limit = 50,
  }) {
    final user = _auth.currentUser;
    if (user == null) {
      return Stream.value([]);
    }

    return _firestore
        .collection('billTransactions')
        .where('userId', isEqualTo: user.uid)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs
          .map((doc) => BillTransactionDetails.fromFirestore(doc))
          .toList();
    });
  }

  /// Get wallet balance
  Future<double> getWalletBalance() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return 0.0;
      }

      final doc = await _firestore
          .collection('wallet_balances')
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        return 0.0;
      }

      return (doc.data()?['balance'] ?? 0.0).toDouble();
    } catch (e) {
      print('Get wallet balance error: $e');
      return 0.0;
    }
  }

  /// Get ZealPoints balance
  Future<int> getZealPointsBalance() async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        return 0;
      }

      final doc = await _firestore
          .collection('zealPointsBalances')
          .doc(user.uid)
          .get();

      if (!doc.exists) {
        return 0;
      }

      return (doc.data()?['balance'] ?? 0).toInt();
    } catch (e) {
      print('Get ZealPoints balance error: $e');
      return 0;
    }
  }

  /// Calculate discount from points
  /// 
  /// 1 point = ₦0.10
  double calculateDiscountFromPoints(int points) {
    return points * 0.10;
  }

  /// Calculate points earned from amount
  /// 
  /// 0.05 points per ₦1 (5 points per ₦100)
  int calculatePointsEarned(double amount) {
    return (amount * 0.05).floor();
  }

  /// Validate points redemption
  /// 
  /// Returns max points that can be redeemed for this bill
  ValidationPointsResult validatePointsRedemption({
    required int pointsToRedeem,
    required int availablePoints,
    required double billAmount,
  }) {
    // Check minimum points
    if (pointsToRedeem < 100) {
      return ValidationPointsResult(
        valid: false,
        error: 'Minimum 100 points required to redeem',
        maxAllowed: 0,
      );
    }

    // Check available balance
    if (pointsToRedeem > availablePoints) {
      return ValidationPointsResult(
        valid: false,
        error: 'Insufficient points. Available: $availablePoints',
        maxAllowed: availablePoints,
      );
    }

    // Check max 50% of bill
    final discount = calculateDiscountFromPoints(pointsToRedeem);
    final maxDiscount = billAmount * 0.5;

    if (discount > maxDiscount) {
      final maxPoints = (maxDiscount / 0.10).floor();
      return ValidationPointsResult(
        valid: false,
        error: 'You can redeem maximum 50% of bill value',
        maxAllowed: maxPoints,
      );
    }

    return ValidationPointsResult(
      valid: true,
      error: null,
      maxAllowed: pointsToRedeem,
    );
  }
}

/// Bill payment result
class BillPaymentResult {
  final bool success;
  final String transactionId;
  final TransactionStatus status;
  final String message;
  final bool needsReview;
  final String? error;

  BillPaymentResult({
    required this.success,
    required this.transactionId,
    required this.status,
    required this.message,
    this.needsReview = false,
    this.error,
  });
}

/// Validation result
class ValidationResult {
  final bool valid;
  final String? customerName;
  final String message;

  ValidationResult({
    required this.valid,
    this.customerName,
    required this.message,
  });
}

/// Points validation result
class ValidationPointsResult {
  final bool valid;
  final String? error;
  final int maxAllowed;

  ValidationPointsResult({
    required this.valid,
    this.error,
    required this.maxAllowed,
  });
}

/// Transaction details
class BillTransactionDetails {
  final String transactionId;
  final String userId;
  final BillType billType;
  final TransactionStatus status;
  final String recipient;
  final double amount;
  final double discountAmount;
  final double totalCharged;
  final int pointsEarned;
  final int pointsRedeemed;
  final String? providerReference;
  final String? errorMessage;
  final bool needsReview;
  final DateTime createdAt;
  final DateTime? completedAt;

  BillTransactionDetails({
    required this.transactionId,
    required this.userId,
    required this.billType,
    required this.status,
    required this.recipient,
    required this.amount,
    required this.discountAmount,
    required this.totalCharged,
    required this.pointsEarned,
    required this.pointsRedeemed,
    this.providerReference,
    this.errorMessage,
    required this.needsReview,
    required this.createdAt,
    this.completedAt,
  });

  factory BillTransactionDetails.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return BillTransactionDetails(
      transactionId: data['transactionId'] ?? doc.id,
      userId: data['userId'] ?? '',
      billType: BillType.fromString(data['billType']) ?? BillType.airtime,
      status: TransactionStatus.fromString(data['status']) ?? TransactionStatus.pending,
      recipient: data['recipient'] ?? '',
      amount: (data['amount'] ?? 0.0).toDouble(),
      discountAmount: (data['discountAmount'] ?? 0.0).toDouble(),
      totalCharged: (data['totalCharged'] ?? 0.0).toDouble(),
      pointsEarned: (data['pointsEarned'] ?? 0).toInt(),
      pointsRedeemed: (data['pointsRedeemed'] ?? 0).toInt(),
      providerReference: data['providerReference'],
      errorMessage: data['errorMessage'],
      needsReview: data['needsReview'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  String get statusDisplayName => status.displayName;
  String get billTypeDisplayName => billType.displayName;
  
  String get formattedAmount => '₦${amount.toStringAsFixed(2)}';
  String get formattedTotalCharged => '₦${totalCharged.toStringAsFixed(2)}';
  String get formattedDiscount => '₦${discountAmount.toStringAsFixed(2)}';
}
