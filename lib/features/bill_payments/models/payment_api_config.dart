import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

/// Payment API Provider Types
enum PaymentProvider {
  payscribe,
  vtung,
  // Add more providers as needed
}

/// API Environment (Sandbox vs Production)
enum ApiEnvironment {
  sandbox,
  production,
}

/// Configuration for a Payment API Provider
/// 
/// This model stores all configuration needed to interact with a payment provider
/// including API keys, base URLs, and enabled status.
/// 
/// Stored in Firestore: payment_api_config/{provider_name}
class PaymentApiConfig {
  final String id; // Provider name (e.g., 'payscribe', 'vtung')
  final PaymentProvider provider;
  final bool isEnabled;
  final bool isActive; // The currently selected/active provider
  final ApiEnvironment environment;
  
  // API Credentials
  final String apiKey;
  final String secretKey;
  
  // Base URLs
  final String sandboxBaseUrl;
  final String productionBaseUrl;
  
  // Additional settings
  final Map<String, dynamic>? additionalSettings;
  
  // Metadata
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? lastTestedAt;
  final bool? lastTestSuccessful;
  final String? lastTestMessage;

  PaymentApiConfig({
    required this.id,
    required this.provider,
    required this.isEnabled,
    required this.isActive,
    required this.environment,
    required this.apiKey,
    required this.secretKey,
    required this.sandboxBaseUrl,
    required this.productionBaseUrl,
    this.additionalSettings,
    required this.createdAt,
    required this.updatedAt,
    this.lastTestedAt,
    this.lastTestSuccessful,
    this.lastTestMessage,
  });

  /// Get the current base URL based on environment
  String get baseUrl {
    return environment == ApiEnvironment.production
        ? productionBaseUrl
        : sandboxBaseUrl;
  }

  /// Check if this provider is ready to use
  bool get isReady {
    return isEnabled && 
           apiKey.isNotEmpty && 
           secretKey.isNotEmpty && 
           baseUrl.isNotEmpty;
  }

  /// Factory constructor from Firestore document
  factory PaymentApiConfig.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    
    return PaymentApiConfig(
      id: doc.id,
      provider: PaymentProvider.values.firstWhere(
        (e) => e.name == data['provider'],
        orElse: () => PaymentProvider.payscribe,
      ),
      isEnabled: data['is_enabled'] ?? false,
      isActive: data['is_active'] ?? false,
      environment: ApiEnvironment.values.firstWhere(
        (e) => e.name == data['environment'],
        orElse: () => ApiEnvironment.sandbox,
      ),
      apiKey: data['api_key'] ?? '',
      secretKey: data['secret_key'] ?? '',
      sandboxBaseUrl: data['sandbox_base_url'] ?? '',
      productionBaseUrl: data['production_base_url'] ?? '',
      additionalSettings: data['additional_settings'] as Map<String, dynamic>?,
      createdAt: (data['created_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastTestedAt: data['last_tested_at'],
      lastTestSuccessful: data['last_test_successful'],
      lastTestMessage: data['last_test_message'],
    );
  }

  /// Convert to Firestore document
  Map<String, dynamic> toFirestore() {
    return {
      'provider': provider.name,
      'is_enabled': isEnabled,
      'is_active': isActive,
      'environment': environment.name,
      'api_key': apiKey,
      'secret_key': secretKey,
      'sandbox_base_url': sandboxBaseUrl,
      'production_base_url': productionBaseUrl,
      'additional_settings': additionalSettings,
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
      'last_tested_at': lastTestedAt,
      'last_test_successful': lastTestSuccessful,
      'last_test_message': lastTestMessage,
    };
  }

  /// Create a copy with updated fields
  PaymentApiConfig copyWith({
    String? id,
    PaymentProvider? provider,
    bool? isEnabled,
    bool? isActive,
    ApiEnvironment? environment,
    String? apiKey,
    String? secretKey,
    String? sandboxBaseUrl,
    String? productionBaseUrl,
    Map<String, dynamic>? additionalSettings,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? lastTestedAt,
    bool? lastTestSuccessful,
    String? lastTestMessage,
  }) {
    return PaymentApiConfig(
      id: id ?? this.id,
      provider: provider ?? this.provider,
      isEnabled: isEnabled ?? this.isEnabled,
      isActive: isActive ?? this.isActive,
      environment: environment ?? this.environment,
      apiKey: apiKey ?? this.apiKey,
      secretKey: secretKey ?? this.secretKey,
      sandboxBaseUrl: sandboxBaseUrl ?? this.sandboxBaseUrl,
      productionBaseUrl: productionBaseUrl ?? this.productionBaseUrl,
      additionalSettings: additionalSettings ?? this.additionalSettings,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastTestedAt: lastTestedAt ?? this.lastTestedAt,
      lastTestSuccessful: lastTestSuccessful ?? this.lastTestSuccessful,
      lastTestMessage: lastTestMessage ?? this.lastTestMessage,
    );
  }

  @override
  String toString() {
    return 'PaymentApiConfig('
        'id: $id, '
        'provider: ${provider.name}, '
        'isActive: $isActive, '
        'isEnabled: $isEnabled, '
        'environment: ${environment.name}, '
        'baseUrl: $baseUrl'
        ')';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PaymentApiConfig &&
        other.id == id &&
        other.provider == provider &&
        other.isEnabled == isEnabled &&
        other.isActive == isActive &&
        other.environment == environment;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      provider,
      isEnabled,
      isActive,
      environment,
    );
  }
}

/// Service to manage Payment API configurations
class PaymentApiConfigService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _collection = 'payment_api_config';

  /// Get all API configurations
  Stream<List<PaymentApiConfig>> getConfigs() {
    return _firestore
        .collection(_collection)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => PaymentApiConfig.fromFirestore(doc))
            .toList());
  }

  /// Get the active API configuration
  Future<PaymentApiConfig?> getActiveConfig() async {
    try {
      final snapshot = await _firestore
          .collection(_collection)
          .where('is_active', isEqualTo: true)
          .where('is_enabled', isEqualTo: true)
          .limit(1)
          .get();

      if (snapshot.docs.isEmpty) {
        debugPrint('⚠️ No active payment API configured');
        return null;
      }

      return PaymentApiConfig.fromFirestore(snapshot.docs.first);
    } catch (e) {
      debugPrint('❌ Error getting active config: $e');
      return null;
    }
  }

  /// Get configuration for a specific provider
  Future<PaymentApiConfig?> getConfig(PaymentProvider provider) async {
    try {
      final doc = await _firestore
          .collection(_collection)
          .doc(provider.name)
          .get();

      if (!doc.exists) return null;

      return PaymentApiConfig.fromFirestore(doc);
    } catch (e) {
      debugPrint('❌ Error getting config for ${provider.name}: $e');
      return null;
    }
  }

  /// Save or update API configuration
  Future<void> saveConfig(PaymentApiConfig config) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(config.id)
          .set(config.toFirestore(), SetOptions(merge: true));
      
      debugPrint('✅ Saved config for ${config.provider.name}');
    } catch (e) {
      debugPrint('❌ Error saving config: $e');
      rethrow;
    }
  }

  /// Set a provider as the active one (and deactivate others)
  Future<void> setActiveProvider(PaymentProvider provider) async {
    try {
      final batch = _firestore.batch();

      // Deactivate all providers
      final allConfigs = await _firestore.collection(_collection).get();
      for (var doc in allConfigs.docs) {
        batch.update(doc.reference, {'is_active': false});
      }

      // Activate the selected provider
      final providerDoc = _firestore.collection(_collection).doc(provider.name);
      batch.update(providerDoc, {
        'is_active': true,
        'updated_at': FieldValue.serverTimestamp(),
      });

      await batch.commit();
      debugPrint('✅ Set ${provider.name} as active provider');
    } catch (e) {
      debugPrint('❌ Error setting active provider: $e');
      rethrow;
    }
  }

  /// Enable or disable a provider
  Future<void> toggleProvider(PaymentProvider provider, bool enabled) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(provider.name)
          .update({
        'is_enabled': enabled,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      debugPrint('✅ ${enabled ? "Enabled" : "Disabled"} ${provider.name}');
    } catch (e) {
      debugPrint('❌ Error toggling provider: $e');
      rethrow;
    }
  }

  /// Update test results for a provider
  Future<void> updateTestResults({
    required PaymentProvider provider,
    required bool success,
    required String message,
  }) async {
    try {
      await _firestore
          .collection(_collection)
          .doc(provider.name)
          .update({
        'last_tested_at': DateTime.now().toIso8601String(),
        'last_test_successful': success,
        'last_test_message': message,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      debugPrint('✅ Updated test results for ${provider.name}');
    } catch (e) {
      debugPrint('❌ Error updating test results: $e');
      rethrow;
    }
  }

  /// Initialize default configurations (call once during setup)
  Future<void> initializeDefaultConfigs() async {
    try {
      // Payscribe default config
      final payscribeConfig = PaymentApiConfig(
        id: PaymentProvider.payscribe.name,
        provider: PaymentProvider.payscribe,
        isEnabled: true,
        isActive: true, // Default to Payscribe as active
        environment: ApiEnvironment.sandbox,
        apiKey: '',
        secretKey: '',
        sandboxBaseUrl: 'https://sandbox.payscribe.ng/api/v1',
        productionBaseUrl: 'https://api.payscribe.ng/api/v1',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // VTung default config
      final vtungConfig = PaymentApiConfig(
        id: PaymentProvider.vtung.name,
        provider: PaymentProvider.vtung,
        isEnabled: false,
        isActive: false,
        environment: ApiEnvironment.sandbox,
        apiKey: '',
        secretKey: '',
        sandboxBaseUrl: 'https://sandbox.vtung.com/api/v1',
        productionBaseUrl: 'https://api.vtung.com/api/v1',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Check if configs already exist
      final payscribeDoc = await _firestore
          .collection(_collection)
          .doc(PaymentProvider.payscribe.name)
          .get();

      if (!payscribeDoc.exists) {
        await saveConfig(payscribeConfig);
        debugPrint('✅ Initialized Payscribe default config');
      }

      final vtungDoc = await _firestore
          .collection(_collection)
          .doc(PaymentProvider.vtung.name)
          .get();

      if (!vtungDoc.exists) {
        await saveConfig(vtungConfig);
        debugPrint('✅ Initialized VTung default config');
      }
    } catch (e) {
      debugPrint('❌ Error initializing default configs: $e');
      rethrow;
    }
  }
}
