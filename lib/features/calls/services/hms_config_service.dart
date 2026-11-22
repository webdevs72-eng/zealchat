import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:logger/logger.dart';

/// Service to manage 100ms configuration
/// Handles fetching app credentials from Firestore
class HMSConfigService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Logger _logger = Logger();

  // Singleton pattern
  static final HMSConfigService _instance = HMSConfigService._internal();
  factory HMSConfigService() => _instance;
  HMSConfigService._internal();

  // Cache credentials
  String? _appAccessKey;
  String? _appSecret;
  String? _defaultRoomId;
  DateTime? _lastFetched;

  /// Get 100ms app access key from Firestore
  Future<String?> getAppAccessKey() async {
    await _fetchCredentials();
    return _appAccessKey;
  }

  /// Get 100ms app secret from Firestore
  Future<String?> getAppSecret() async {
    await _fetchCredentials();
    return _appSecret;
  }

  /// Get default room ID from Firestore
  Future<String?> getDefaultRoomId() async {
    await _fetchCredentials();
    return _defaultRoomId;
  }

  /// Check if credentials are configured
  Future<bool> areCredentialsConfigured() async {
    await _fetchCredentials();
    return _appAccessKey != null && 
           _appSecret != null && 
           _appAccessKey!.isNotEmpty && 
           _appSecret!.isNotEmpty;
  }

  /// Fetch credentials from Firestore (with 5-minute cache)
  Future<void> _fetchCredentials() async {
    // Use cache if less than 5 minutes old
    if (_lastFetched != null && 
        DateTime.now().difference(_lastFetched!) < const Duration(minutes: 5)) {
      return;
    }

    try {
      _logger.i('🔍 Fetching 100ms credentials from Firestore...');

      final doc = await _firestore
          .collection('app_settings')
          .doc('hms')
          .get();

      if (doc.exists) {
        final data = doc.data();
        _appAccessKey = data?['app_access_key'] as String?;
        _appSecret = data?['app_secret'] as String?;
        _defaultRoomId = data?['default_room_id'] as String?;
        _lastFetched = DateTime.now();

        if (_appAccessKey != null && _appSecret != null) {
          _logger.i('✅ 100ms credentials loaded successfully');
        } else {
          _logger.w('⚠️ 100ms credentials incomplete');
        }
      } else {
        _logger.w('⚠️ 100ms config document not found in Firestore');
      }
    } catch (e, stackTrace) {
      _logger.e('❌ Error fetching 100ms credentials', error: e, stackTrace: stackTrace);
    }
  }

  /// Clear cached credentials (useful for testing)
  void clearCache() {
    _appAccessKey = null;
    _appSecret = null;
    _defaultRoomId = null;
    _lastFetched = null;
    _logger.i('🗑️ 100ms credentials cache cleared');
  }

  /// Get credentials as a map (for debugging)
  Future<Map<String, String?>> getCredentialsMap() async {
    await _fetchCredentials();
    return {
      'app_access_key': _appAccessKey != null ? '${_appAccessKey!.substring(0, 8)}...' : null,
      'app_secret': _appSecret != null ? 'configured' : null,
      'default_room_id': _defaultRoomId,
      'last_fetched': _lastFetched?.toIso8601String(),
    };
  }
}
