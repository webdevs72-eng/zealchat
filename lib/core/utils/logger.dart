import 'package:logger/logger.dart';
import 'package:flutter/foundation.dart';

// Performance-optimized logger that only logs in debug mode
final Logger appLogger = Logger(
  filter: ProductionFilter(), // Only logs in debug mode by default
  printer: PrettyPrinter(
    methodCount: 0,
    colors: true,
    printEmojis: true,
    dateTimeFormat: DateTimeFormat.onlyTime,
    // Note: printTime is controlled by dateTimeFormat, so we don't set it separately
  ),
  level: kDebugMode ? Level.debug : Level.error, // Only errors in release mode
);

// Use this for critical logs that should appear even in release mode
final Logger criticalLogger = Logger(
  printer: SimplePrinter(),
  level: Level.warning, // Warning and above in all modes
);
