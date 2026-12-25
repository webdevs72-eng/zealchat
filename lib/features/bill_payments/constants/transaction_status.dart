/**
 * Transaction Status Constants
 * 
 * Status codes and display helpers for transactions
 */

import 'package:flutter/material.dart';

/// Transaction Status
enum BillTransactionStatus {
  pending,
  processing,
  completed,
  failed;

  String get displayName {
    switch (this) {
      case BillTransactionStatus.pending:
        return 'Pending';
      case BillTransactionStatus.processing:
        return 'Processing';
      case BillTransactionStatus.completed:
        return 'Completed';
      case BillTransactionStatus.failed:
        return 'Failed';
    }
  }

  Color get color {
    switch (this) {
      case BillTransactionStatus.pending:
        return Colors.orange;
      case BillTransactionStatus.processing:
        return Colors.blue;
      case BillTransactionStatus.completed:
        return Colors.green;
      case BillTransactionStatus.failed:
        return Colors.red;
    }
  }

  IconData get icon {
    switch (this) {
      case BillTransactionStatus.pending:
        return Icons.schedule;
      case BillTransactionStatus.processing:
        return Icons.sync;
      case BillTransactionStatus.completed:
        return Icons.check_circle;
      case BillTransactionStatus.failed:
        return Icons.error;
    }
  }

  bool get isSuccessful => this == BillTransactionStatus.completed;
  bool get isFailed => this == BillTransactionStatus.failed;
  bool get isPending =>
      this == BillTransactionStatus.pending ||
      this == BillTransactionStatus.processing;

  static BillTransactionStatus fromString(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return BillTransactionStatus.pending;
      case 'processing':
        return BillTransactionStatus.processing;
      case 'completed':
      case 'success':
      case 'successful':
        return BillTransactionStatus.completed;
      case 'failed':
      case 'error':
        return BillTransactionStatus.failed;
      default:
        return BillTransactionStatus.pending;
    }
  }
}
