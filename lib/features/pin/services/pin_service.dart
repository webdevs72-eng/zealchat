import 'package:cloud_functions/cloud_functions.dart';

class PinService {
  final FirebaseFunctions _functions = FirebaseFunctions.instance;

  /// Check if user has set up PIN
  Future<Map<String, dynamic>> checkPINStatus() async {
    try {
      final result = await _functions.httpsCallable('checkPINStatus').call();
      return Map<String, dynamic>.from(result.data);
    } catch (e) {
      throw Exception('Failed to check PIN status: $e');
    }
  }

  /// Set new PIN (first time setup)
  Future<void> setPIN(String pin, {String? confirmPin}) async {
    try {
      await _functions.httpsCallable('setPIN').call({
        'pin': pin,
        if (confirmPin != null) 'confirm_pin': confirmPin,
      });
    } catch (e) {
      throw Exception('Failed to set PIN: $e');
    }
  }

  /// Change existing PIN
  Future<void> changePIN({
    required String oldPin,
    required String newPin,
    String? confirmNewPin,
  }) async {
    try {
      await _functions.httpsCallable('changePIN').call({
        'old_pin': oldPin,
        'new_pin': newPin,
        if (confirmNewPin != null) 'confirm_new_pin': confirmNewPin,
      });
    } catch (e) {
      throw Exception('Failed to change PIN: $e');
    }
  }

  /// Verify PIN (returns verification result)
  Future<Map<String, dynamic>> verifyPIN(String pin) async {
    try {
      final result = await _functions.httpsCallable('verifyPIN').call({
        'pin': pin,
      });
      return Map<String, dynamic>.from(result.data);
    } catch (e) {
      throw Exception('Failed to verify PIN: $e');
    }
  }
}
