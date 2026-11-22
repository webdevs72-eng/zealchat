/// Error Message Formatter
/// Provides user-friendly error messages for bill payment errors

class ErrorFormatter {
  /// Format error message for display
  static String format(dynamic error) {
    if (error == null) return 'An unknown error occurred';

    final errorString = error.toString();

    // Remove common prefixes
    String cleaned = errorString
        .replaceAll('Exception: ', '')
        .replaceAll('Error: ', '')
        .replaceAll('[firebase_functions/unknown] ', '')
        .replaceAll('[firebase_functions/internal] ', '')
        .replaceAll('[cloud_firestore/unknown] ', '');

    // Handle specific error patterns
    if (cleaned.contains('INSUFFICIENT_BALANCE') || 
        cleaned.toLowerCase().contains('insufficient balance')) {
      return 'Insufficient wallet balance. Please fund your wallet.';
    }

    if (cleaned.contains('INVALID_PIN') || 
        cleaned.toLowerCase().contains('invalid pin')) {
      return 'Invalid PIN. Please try again.';
    }

    if (cleaned.contains('PIN_NOT_SET') || 
        cleaned.toLowerCase().contains('pin not set')) {
      return 'Please set up your PIN first.';
    }

    if (cleaned.contains('NETWORK_ERROR') || 
        cleaned.toLowerCase().contains('network error')) {
      return 'Network error. Please check your connection and try again.';
    }

    if (cleaned.contains('PERMISSION_DENIED') || 
        cleaned.toLowerCase().contains('permission denied')) {
      return 'You do not have permission to perform this action.';
    }

    if (cleaned.contains('TIMEOUT') || 
        cleaned.toLowerCase().contains('timeout')) {
      return 'Request timed out. Please try again.';
    }

    if (cleaned.contains('INVALID_PHONE') || 
        cleaned.toLowerCase().contains('invalid phone')) {
      return 'Invalid phone number. Please check and try again.';
    }

    if (cleaned.contains('INVALID_AMOUNT') || 
        cleaned.toLowerCase().contains('invalid amount')) {
      return 'Invalid amount. Please enter a valid amount.';
    }

    if (cleaned.contains('SERVICE_UNAVAILABLE') || 
        cleaned.toLowerCase().contains('service unavailable')) {
      return 'Service temporarily unavailable. Please try again later.';
    }

    if (cleaned.contains('TRANSACTION_FAILED') || 
        cleaned.toLowerCase().contains('transaction failed')) {
      return 'Transaction failed. Please try again or contact support.';
    }

    if (cleaned.contains('DUPLICATE_TRANSACTION') || 
        cleaned.toLowerCase().contains('duplicate')) {
      return 'A similar transaction was recently processed.';
    }

    if (cleaned.toLowerCase().contains('not found')) {
      return 'Resource not found. Please check your input.';
    }

    if (cleaned.toLowerCase().contains('maintenance')) {
      return 'System is under maintenance. Please try again later.';
    }

    // Return cleaned error if no specific match
    return cleaned.isNotEmpty ? cleaned : 'An error occurred. Please try again.';
  }

  /// Extract error code from error
  static String? extractErrorCode(dynamic error) {
    if (error == null) return null;

    final errorString = error.toString();
    final codePattern = RegExp(r'\[([A-Z_]+)\]');
    final match = codePattern.firstMatch(errorString);

    return match?.group(1);
  }

  /// Check if error is retryable
  static bool isRetryable(dynamic error) {
    if (error == null) return false;

    final errorString = error.toString().toLowerCase();

    return errorString.contains('network') ||
        errorString.contains('timeout') ||
        errorString.contains('unavailable') ||
        errorString.contains('connection');
  }

  /// Format validation error
  static String formatValidationError(String field, String? error) {
    if (error == null || error.isEmpty) return '';

    final cleaned = format(error);

    return '$field: $cleaned';
  }

  /// Get user-friendly message for Firebase error codes
  static String formatFirebaseError(String code) {
    switch (code) {
      case 'permission-denied':
        return 'You do not have permission to perform this action.';
      case 'not-found':
        return 'The requested resource was not found.';
      case 'already-exists':
        return 'This resource already exists.';
      case 'failed-precondition':
        return 'Operation cannot be performed at this time.';
      case 'aborted':
        return 'Operation was aborted. Please try again.';
      case 'out-of-range':
        return 'Value is out of acceptable range.';
      case 'unimplemented':
        return 'This feature is not yet available.';
      case 'internal':
        return 'Internal server error. Please try again later.';
      case 'unavailable':
        return 'Service is temporarily unavailable. Please try again.';
      case 'data-loss':
        return 'Data loss detected. Please contact support.';
      case 'unauthenticated':
        return 'Please sign in to continue.';
      case 'invalid-argument':
        return 'Invalid request. Please check your input.';
      case 'deadline-exceeded':
        return 'Request timed out. Please try again.';
      case 'resource-exhausted':
        return 'Resource limit exceeded. Please try again later.';
      default:
        return 'An error occurred. Please try again.';
    }
  }

  /// Format amount validation error
  static String? validateAmount(double? amount, {double? min, double? max}) {
    if (amount == null || amount <= 0) {
      return 'Please enter a valid amount';
    }

    if (min != null && amount < min) {
      return 'Minimum amount is ₦${min.toStringAsFixed(0)}';
    }

    if (max != null && amount > max) {
      return 'Maximum amount is ₦${max.toStringAsFixed(0)}';
    }

    return null;
  }

  /// Format phone number validation error
  static String? validatePhoneNumber(String? phone) {
    if (phone == null || phone.isEmpty) {
      return 'Please enter phone number';
    }

    final cleaned = phone.replaceAll(RegExp(r'\D'), '');

    if (cleaned.length != 11) {
      return 'Phone number must be 11 digits';
    }

    if (!cleaned.startsWith('0')) {
      return 'Phone number must start with 0';
    }

    final validPrefixes = [
      '0803', '0806', '0703', '0706', '0813', '0816', '0810', '0814', '0903', '0906', // MTN
      '0805', '0807', '0705', '0815', '0811', '0905', // Glo
      '0802', '0808', '0708', '0812', '0701', '0902', '0907', '0901', // Airtel
      '0809', '0818', '0817', '0909', '0908', // 9mobile
    ];

    if (!validPrefixes.any((prefix) => cleaned.startsWith(prefix))) {
      return 'Invalid phone number prefix';
    }

    return null;
  }

  /// Format meter number validation error
  static String? validateMeterNumber(String? meterNumber) {
    if (meterNumber == null || meterNumber.isEmpty) {
      return 'Please enter meter number';
    }

    final cleaned = meterNumber.replaceAll(RegExp(r'\D'), '');

    if (cleaned.length < 10 || cleaned.length > 13) {
      return 'Meter number must be 10-13 digits';
    }

    return null;
  }

  /// Format smartcard number validation error
  static String? validateSmartcardNumber(String? smartcardNumber) {
    if (smartcardNumber == null || smartcardNumber.isEmpty) {
      return 'Please enter smartcard number';
    }

    final cleaned = smartcardNumber.replaceAll(RegExp(r'\D'), '');

    if (cleaned.length < 10 || cleaned.length > 12) {
      return 'Smartcard number must be 10-12 digits';
    }

    return null;
  }
}
