/// Phone Number Utilities
/// 
/// Provides consistent phone number normalization across the app
/// to handle different input formats (with/without leading zeros)

class PhoneUtils {
  /// Normalize phone number to international format
  /// 
  /// Examples:
  /// - +2348107760478 → +2348107760478 (already normalized)
  /// - +234 810 776 0478 → +2348107760478 (remove spaces)
  /// - +23408107760478 → +2348107760478 (remove extra zero after country code - WRONG FORMAT)
  /// - 08107760478 → 8107760478 (remove leading zero from local format)
  /// - 09037631196 → 9037631196 (remove leading zero from local format)
  /// - 8107760478 → 8107760478 (no change)
  static String normalize(String phoneNumber) {
    // Remove all spaces, dashes, and parentheses
    String cleaned = phoneNumber.replaceAll(RegExp(r'[\s\-\(\)]'), '');
    
    // If starts with +, it has country code
    if (cleaned.startsWith('+')) {
      // Remove spaces if any
      cleaned = cleaned.replaceAll(' ', '');
      
      // Nigerian numbers: Check for erroneous double-zero after country code
      // +23408107760478 → +2348107760478 (user entered 0810...)
      // +23409037631196 → +2349037631196 (user entered 0903...)
      if (cleaned.startsWith('+234') && cleaned.length > 14) {
        // If the character after +234 is 0, and next is 7,8,9 (valid Nigerian prefixes)
        if (cleaned[4] == '0' && '789'.contains(cleaned[5])) {
          // Remove the extra 0
          return '+234${cleaned.substring(5)}';
        }
      }
      
      return cleaned;
    }
    
    // If starts with country code without +
    if (cleaned.startsWith('234') && cleaned.length > 10) {
      // Nigerian number with country code but no +
      // Check for erroneous double-zero: 23408107760478 → +2348107760478
      if (cleaned.length > 13 && cleaned[3] == '0' && '789'.contains(cleaned[4])) {
        return '+234${cleaned.substring(4)}';
      }
      return '+$cleaned';
    }
    
    // Local format (without country code)
    // If starts with 0 (Nigerian local format: 0810..., 0903...), remove it
    // 08107760478 → 8107760478
    // 09037631196 → 9037631196
    if (cleaned.startsWith('0') && cleaned.length == 11) {
      return cleaned.substring(1); // Remove the leading 0
    }
    
    return cleaned;
  }
  
  /// Get display format of phone number
  /// Converts +2348107760478 to 0810 776 0478
  static String toDisplayFormat(String phoneNumber) {
    String normalized = normalize(phoneNumber);
    
    // Remove + and country code for display
    if (normalized.startsWith('+234')) {
      String localNumber = normalized.substring(4);
      // Add leading 0 and format with spaces
      if (localNumber.length == 10) {
        return '0${localNumber.substring(0, 3)} ${localNumber.substring(3, 6)} ${localNumber.substring(6)}';
      }
      return '0$localNumber';
    }
    
    // For other country codes, just return normalized
    return normalized;
  }
  
  /// Check if two phone numbers are the same
  /// Handles different formats
  static bool areEqual(String phone1, String phone2) {
    // Convert both to E.164 format before comparing
    return toE164(phone1) == toE164(phone2);
  }
  
  /// Validate phone number format
  static bool isValid(String phoneNumber, {String defaultCountryCode = '234'}) {
    String normalized = normalize(phoneNumber);
    
    // Check if it's a valid international format
    if (normalized.startsWith('+')) {
      // Remove the + for validation
      String digits = normalized.substring(1);
      
      // For Nigerian numbers: +234 followed by exactly 10 digits
      if (digits.startsWith('234')) {
        String localPart = digits.substring(3);
        return localPart.length == 10 && RegExp(r'^\d{10}$').hasMatch(localPart);
      }
      
      // For other countries: 10-15 digits total (including country code)
      return digits.length >= 10 && digits.length <= 15 && RegExp(r'^\d+$').hasMatch(digits);
    }
    
    // Local format without country code
    // For Nigeria: exactly 10 digits (without leading 0) or 11 digits (with leading 0)
    if (defaultCountryCode == '234') {
      return (normalized.length == 10 || normalized.length == 11) && 
             RegExp(r'^\d{10,11}$').hasMatch(normalized);
    }
    
    // For other countries: 10-11 digits
    return normalized.length >= 10 && 
           normalized.length <= 11 && 
           RegExp(r'^\d+$').hasMatch(normalized);
  }
  
  /// Convert to E.164 format (international standard)
  /// Assumes Nigerian numbers if no country code is present
  static String toE164(String phoneNumber, {String defaultCountryCode = '234'}) {
    String normalized = normalize(phoneNumber);
    
    // Already in E.164 format
    if (normalized.startsWith('+')) {
      return normalized;
    }
    
    // Add country code
    return '+$defaultCountryCode$normalized';
  }
}
