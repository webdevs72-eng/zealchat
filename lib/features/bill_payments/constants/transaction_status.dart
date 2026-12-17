import 'package:flutter/material.dart';

/// Canonical Transaction Status (matches backend exactly)
enum TransactionStatus {
  initiated,
  pending,
  success,
  failed,
}

extension TransactionStatusExtension on TransactionStatus {
  /// Backend API value
  String get value {
    switch (this) {
      case TransactionStatus.initiated:
        return 'initiated';
      case TransactionStatus.pending:
        return 'pending';
      case TransactionStatus.success:
        return 'success';
      case TransactionStatus.failed:
        return 'failed';
    }
  }
  
  /// User-facing display name
  String get displayName {
    switch (this) {
      case TransactionStatus.initiated:
        return 'Initiating...';
      case TransactionStatus.pending:
        return 'Pending Confirmation';
      case TransactionStatus.success:
        return 'Successful';
      case TransactionStatus.failed:
        return 'Failed';
    }
  }
  
  /// Status color for UI
  Color get color {
    switch (this) {
      case TransactionStatus.initiated:
        return Colors.blue;
      case TransactionStatus.pending:
        return Colors.orange;
      case TransactionStatus.success:
        return Colors.green;
      case TransactionStatus.failed:
        return Colors.red;
    }
  }
  
  /// Status icon for UI
  IconData get icon {
    switch (this) {
      case TransactionStatus.initiated:
        return Icons.hourglass_empty;
      case TransactionStatus.pending:
        return Icons.pending;
      case TransactionStatus.success:
        return Icons.check_circle;
      case TransactionStatus.failed:
        return Icons.error;
    }
  }
  
  /// Parse from backend string value
  static TransactionStatus? fromString(String value) {
    switch (value) {
      case 'initiated':
        return TransactionStatus.initiated;
      case 'pending':
        return TransactionStatus.pending;
      case 'success':
        return TransactionStatus.success;
      case 'failed':
        return TransactionStatus.failed;
      default:
        return null;
    }
  }
  
  /// Migrate from legacy status
  static TransactionStatus? fromLegacy(String legacy) {
    switch (legacy.toLowerCase()) {
      case 'initiated':
        return TransactionStatus.initiated;
      case 'processing':
      case 'pending':
        return TransactionStatus.pending;
      case 'completed':
      case 'successful':
      case 'success':
        return TransactionStatus.success;
      case 'failed':
        return TransactionStatus.failed;
      default:
        return null;
    }
  }
  
  /// Check if status is final (no more updates expected)
  bool get isFinal {
    return this == TransactionStatus.success || this == TransactionStatus.failed;
  }
  
  /// Check if status is processing
  bool get isProcessing {
    return this == TransactionStatus.initiated || this == TransactionStatus.pending;
  }
}


  /// Parse from string value
  static TransactionStatus? fromString(String? value) {
    if (value == null) return null;
    switch (value.toLowerCase()) {
      case 'initiated':
        return TransactionStatus.initiated;
      case 'pending':
        return TransactionStatus.pending;
      case 'success':
      case 'successful':
        return TransactionStatus.success;
      case 'failed':
      case 'failure':
        return TransactionStatus.failed;
      default:
        return null;
    }
  }
