import 'package:intl/intl.dart';

/// Utility to get time format based on device settings
class TimeFormatUtils {
  /// Get time format string based on device's 12h/24h setting
  /// Returns 'hh:mm a' for 12-hour format, 'HH:mm' for 24-hour format
  static String getDeviceTimeFormat() {
    final now = DateTime.now();
    final formatted = DateFormat.jm().format(now);
    // If contains AM/PM, device uses 12-hour format
    return formatted.contains('AM') || formatted.contains('PM') ? 'hh:mm a' : 'HH:mm';
  }
  
  /// Format time using device settings
  static String formatTime(DateTime dateTime) {
    return DateFormat(getDeviceTimeFormat()).format(dateTime);
  }
}
