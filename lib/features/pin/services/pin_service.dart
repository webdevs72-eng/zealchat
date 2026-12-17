import '../../../core/services/railway_api_service.dart';

class PinService {
  final RailwayApiService _api = RailwayApiService();

  /// Check if user has set up PIN
  Future<Map<String, dynamic>> checkPINStatus() async {
    try {
      final result = await _api.call('pin/checkStatus');
      return result['data'] as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to check PIN status: $e');
    }
  }

  /// Set new PIN (first time setup)
  Future<void> setPIN(String pin, {String? confirmPin}) async {
    try {
      await _api.call('pin/set', data: {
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
      await _api.call('pin/change', data: {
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
      final result = await _api.call('pin/verify', data: {
        'pin': pin,
      });
      return result['data'] as Map<String, dynamic>;
    } catch (e) {
      throw Exception('Failed to verify PIN: $e');
    }
  }
}
