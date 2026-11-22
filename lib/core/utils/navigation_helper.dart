import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

/// Navigation helper that uses ONLY context.pop() for proper navigation history
/// 
/// This ensures device back button always works correctly by maintaining
/// the navigation stack properly. Never uses context.go() which replaces history.
class NavigationHelper {
  /// Performs back navigation using ONLY context.pop()
  /// 
  /// This is the ONLY method you should use for back button handlers.
  /// It properly maintains navigation stack so device back button works.
  /// 
  /// Usage in any screen with back button:
  /// ```dart
  /// NavigationHelper.goBack(context)
  /// ```
  /// 
  /// OR in IconButton:
  /// ```dart
  /// IconButton(
  ///   icon: const Icon(Icons.arrow_back),
  ///   onPressed: () => NavigationHelper.goBack(context),
  /// )
  /// ```
  static void goBack(BuildContext context) {
    if (context.canPop()) {
      context.pop();
    } else {
      // This should rarely happen - it means we're at root
      // In this case, do nothing - let the PopScope in MainScreen handle it
      debugPrint('[NavigationHelper] Cannot pop - at root level');
    }
  }

  /// DEPRECATED: Use goBack(context) instead
  /// Kept for backward compatibility during migration
  @Deprecated('Use goBack(context) instead - no fallbackRoute needed')
  static void smartBack(BuildContext context, {required String fallbackRoute}) {
    goBack(context);
  }

  /// DEPRECATED: Use goBack(context) instead
  /// Kept for backward compatibility during migration
  @Deprecated('Use goBack(context) instead')
  static void backFromMerchantScreen(BuildContext context) {
    goBack(context);
  }
}
