import '../services/railway_api_service.dart';
import 'logger.dart';

/// User-friendly error messages for different error codes
class ErrorHandler {
  /// Convert Railway API error to user-friendly message
  static String getUserFriendlyMessage(dynamic error) {
    appLogger.e('ErrorHandler processing error: $error');
    appLogger.e('Error type: ${error.runtimeType}');

    // Handle RailwayApiException
    if (error is RailwayApiException) {
      appLogger.e('RailwayApiException code: ${error.code}');
      appLogger.e('RailwayApiException message: ${error.message}');
      appLogger.e('RailwayApiException details: ${error.details}');

      switch (error.code) {
        // Authentication errors
        case 'unauthenticated':
        case 'UNAUTHENTICATED':
          return 'Please log in to continue';

        // Invalid input errors
        case 'invalid-argument':
        case 'INVALID_ARGUMENT':
          return _extractValidationMessage(error.message);

        // Precondition failures (e.g., insufficient balance, locked PIN)
        case 'failed-precondition':
        case 'FAILED_PRECONDITION':
          return _extractPreconditionMessage(error.message);

        // Permission denied (e.g., wrong PIN)
        case 'permission-denied':
        case 'PERMISSION_DENIED':
          return error.message ?? 'Access denied. Please check your PIN and try again';

        // Internal errors
        case 'internal':
        case 'INTERNAL':
          return _extractInternalErrorMessage(error.message);

        // Network/timeout errors
        case 'unavailable':
        case 'UNAVAILABLE':
          return 'Service temporarily unavailable. Please check your connection and try again';

        case 'deadline-exceeded':
        case 'DEADLINE_EXCEEDED':
          return 'Request timed out. Please try again';

        // Resource errors
        case 'not-found':
        case 'NOT_FOUND':
          return 'Transaction not found';

        case 'already-exists':
        case 'ALREADY_EXISTS':
          return 'This transaction already exists';

        // Rate limiting
        case 'resource-exhausted':
          return 'Too many requests. Please wait a moment and try again';

        default:
          appLogger.w('Unhandled error code: ${error.code}');
          return error.message ?? 'An unexpected error occurred. Please try again';
      }
    }

    // Handle generic exceptions
    if (error is Exception) {
      final errorString = error.toString();
      
      // Network errors
      if (errorString.contains('SocketException') || 
          errorString.contains('NetworkException') ||
          errorString.contains('network error')) {
        return 'Network error. Please check your connection and try again';
      }

      // Timeout errors
      if (errorString.contains('TimeoutException') || 
          errorString.contains('timeout')) {
        return 'Request timed out. Please try again';
      }

      // Format errors
      if (errorString.contains('FormatException')) {
        return 'Invalid data format. Please contact support';
      }
    }

    // Fallback for unknown errors
    return 'Something went wrong. Please try again';
  }

  /// Extract user-friendly message from validation errors
  static String _extractValidationMessage(String? message) {
    if (message == null) return 'Invalid input. Please check your details';

    // Common validation patterns
    if (message.contains('Phone') || message.contains('phone')) {
      return 'Please enter a valid phone number';
    }
    if (message.contains('amount') || message.contains('Amount')) {
      return 'Please enter a valid amount';
    }
    if (message.contains('network') || message.contains('Network')) {
      return 'Please select a valid network';
    }
    if (message.contains('PIN') || message.contains('pin')) {
      return 'Please enter your transaction PIN';
    }
    if (message.contains('ZealPoint') || message.contains('points')) {
      return message; // ZealPoint messages are already user-friendly
    }

    // Return the original message if it's already user-friendly
    return message;
  }

  /// Extract user-friendly message from precondition errors
  static String _extractPreconditionMessage(String? message) {
    if (message == null) return 'Unable to process transaction. Please try again';

    // Common precondition patterns
    if (message.contains('Insufficient balance')) {
      return message; // Already user-friendly
    }
    if (message.contains('PIN is locked')) {
      return 'Your PIN is locked due to multiple failed attempts. Please try again later';
    }
    if (message.contains('No PIN set')) {
      return 'Please set up your transaction PIN first';
    }
    if (message.contains('ZealPoint') || message.contains('points')) {
      return message; // Already user-friendly
    }

    // Return the original message if it's clear
    return message;
  }

  /// Extract user-friendly message from internal errors
  static String _extractInternalErrorMessage(String? message) {
    if (message == null) return 'Transaction failed. Please try again';

    // Network/provider errors
    if (message.contains('network') || message.contains('provider')) {
      return 'Service provider error. Please try again in a moment';
    }

    // Wallet errors
    if (message.contains('wallet') || message.contains('debit')) {
      return 'Unable to process payment. Please contact support if this persists';
    }

    // Payscribe/API errors
    if (message.contains('Airtime purchase failed') || 
        message.contains('purchase failed')) {
      return 'Unable to complete purchase. Please try again or contact support';
    }

    // Generic internal error
    return 'Transaction failed. Please try again or contact support if this persists';
  }

  /// Get error category for analytics/logging
  static ErrorCategory getErrorCategory(dynamic error) {
    if (error is RailwayApiException) {
      switch (error.code) {
        case 'unauthenticated':
        case 'UNAUTHENTICATED':
          return ErrorCategory.authentication;
        case 'invalid-argument':
        case 'INVALID_ARGUMENT':
          return ErrorCategory.validation;
        case 'failed-precondition':
        case 'FAILED_PRECONDITION':
          return ErrorCategory.precondition;
        case 'permission-denied':
        case 'PERMISSION_DENIED':
          return ErrorCategory.permission;
        case 'internal':
          return ErrorCategory.internal;
        case 'unavailable':
        case 'deadline-exceeded':
          return ErrorCategory.network;
        default:
          return ErrorCategory.unknown;
      }
    }

    if (error is Exception) {
      final errorString = error.toString();
      if (errorString.contains('SocketException') || 
          errorString.contains('NetworkException')) {
        return ErrorCategory.network;
      }
      if (errorString.contains('TimeoutException')) {
        return ErrorCategory.timeout;
      }
    }

    return ErrorCategory.unknown;
  }
}

/// Error categories for analytics
enum ErrorCategory {
  authentication,
  validation,
  precondition,
  permission,
  internal,
  network,
  timeout,
  unknown,
}
