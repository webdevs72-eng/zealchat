import 'package:cloud_firestore/cloud_firestore.dart';

/// Utility class for converting Firestore Timestamp objects to DateTime
/// This handles the Firebase migration issue where Firestore returns Timestamp
/// objects instead of DateTime strings
class FirestoreTimestampConverter {
  /// Convert any value (Timestamp, String, DateTime) to DateTime
  static DateTime? toDateTime(dynamic value) {
    if (value == null) return null;
    
    // Already a DateTime
    if (value is DateTime) return value;
    
    // Firestore Timestamp object
    if (value is Timestamp) {
      return value.toDate();
    }
    
    // ISO 8601 String
    if (value is String) {
      try {
        return DateTime.parse(value);
      } catch (e) {
        return null;
      }
    }
    
    // Milliseconds since epoch (int)
    if (value is int) {
      try {
        return DateTime.fromMillisecondsSinceEpoch(value);
      } catch (e) {
        return null;
      }
    }
    
    // Double/num (seconds since epoch)
    if (value is num) {
      try {
        return DateTime.fromMillisecondsSinceEpoch((value * 1000).toInt());
      } catch (e) {
        return null;
      }
    }
    
    return null;
  }

  /// Safely convert with fallback to DateTime.now()
  static DateTime toDateTimeOrNow(dynamic value) {
    return toDateTime(value) ?? DateTime.now();
  }

  /// Safely convert with custom fallback
  static DateTime toDateTimeOrDefault(dynamic value, DateTime defaultValue) {
    return toDateTime(value) ?? defaultValue;
  }

  /// Return null if conversion fails
  static DateTime? toDateTimeOrNull(dynamic value) {
    return toDateTime(value);
  }
}
