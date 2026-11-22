import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/utils/logger.dart';

/// Strowallet API service.
/// Docs: https://strowallet.readme.io/reference/welcome
class StrowalletService {
  static const _baseUrl = 'https://strowallet.com/api';

  final String publicKey;
  final String secretKey;
  final http.Client _http;

  StrowalletService({
    required this.publicKey,
    required this.secretKey,
    http.Client? client,
  }) : _http = client ?? http.Client();

  Map<String, String> get _headers => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      };

  Future<Map<String, dynamic>> _post(
      String endpoint, Map<String, dynamic> body) async {
    if (publicKey.isEmpty || secretKey.isEmpty) {
      throw const StrowalletException(
          'Strowallet API keys not configured. Contact admin.');
    }
    
    final uri = Uri.parse('$_baseUrl/$endpoint');
    final payload = {
      ...body,
      'public_key': publicKey,
    };
    
    appLogger.i('🌐 [STROWALLET] POST $endpoint');
    appLogger.d('📤 [STROWALLET] Request payload: ${jsonEncode(payload)}');
    
    final response = await _http
        .post(uri, headers: _headers, body: jsonEncode(payload))
        .timeout(const Duration(seconds: 30));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    
    appLogger.i('📥 [STROWALLET] Response status: ${response.statusCode}');
    appLogger.d('📥 [STROWALLET] Response body: ${response.body}');
    
    if (response.statusCode != 200 && response.statusCode != 201) {
      appLogger.e('❌ [STROWALLET] Request failed: ${data['message']}');
      throw StrowalletException(
          data['message']?.toString() ?? 'Request failed (${response.statusCode})');
    }
    if (data['status'] == false || data['status'] == 'false') {
      appLogger.e('❌ [STROWALLET] Transaction failed: ${data['message']}');
      throw StrowalletException(
          data['message']?.toString() ?? 'Transaction failed');
    }
    
    appLogger.i('✅ [STROWALLET] Request successful');
    return data;
  }

  Future<Map<String, dynamic>> _get(
      String endpoint, Map<String, String> params) async {
    if (publicKey.isEmpty || secretKey.isEmpty) {
      throw const StrowalletException(
          'Strowallet API keys not configured. Contact admin.');
    }
    
    final uri = Uri.parse('$_baseUrl/$endpoint').replace(queryParameters: {
      ...params,
      'public_key': publicKey,
    });
    
    appLogger.i('🌐 [STROWALLET] GET $endpoint');
    appLogger.d('📤 [STROWALLET] Query params: $params');
    
    final response = await _http
        .get(uri, headers: _headers)
        .timeout(const Duration(seconds: 30));

    final data = jsonDecode(response.body) as Map<String, dynamic>;
    
    appLogger.i('📥 [STROWALLET] Response status: ${response.statusCode}');
    appLogger.d('📥 [STROWALLET] Response body: ${response.body}');
    
    if (response.statusCode != 200) {
      appLogger.e('❌ [STROWALLET] Request failed: ${data['message']}');
      throw StrowalletException(
          data['message']?.toString() ?? 'Request failed (${response.statusCode})');
    }
    if (data['status'] == false || data['status'] == 'false') {
      appLogger.e('❌ [STROWALLET] Request failed: ${data['message']}');
      throw StrowalletException(
          data['message']?.toString() ?? 'Request failed');
    }
    
    appLogger.i('✅ [STROWALLET] Request successful');
    return data;
  }

  // ── Airtime ───────────────────────────────────────────────────────────────

  /// Buy airtime. network: mtn, glo, airtel, etisalat
  /// Per Strowallet docs: service_name should be just the network name (mtn, glo, airtel, etisalat)
  Future<Map<String, dynamic>> buyAirtime({
    required String network,
    required String phone,
    required double amount,
    required String requestId,
  }) {
    appLogger.i('╔═══════════════════════════════════════════════════════════╗');
    appLogger.i('║  🌐 [STROWALLET] buyAirtime() CALLED                     ║');
    appLogger.i('╚═══════════════════════════════════════════════════════════╝');
    appLogger.i('📥 [STROWALLET] Input parameters:');
    appLogger.i('   network: $network');
    appLogger.i('   phone: $phone');
    appLogger.i('   amount: $amount');
    appLogger.i('   requestId: $requestId');
    
    // FIXED: service_name should be just the network name, not "mtn-airtime"
    final serviceName = network.toLowerCase();
    final payload = {
      'service_name': serviceName,
      'phone': phone,
      'amount': amount.toStringAsFixed(0),
    };
    
    appLogger.i('📦 [STROWALLET] Constructed payload:');
    appLogger.i('   service_name: $serviceName');
    appLogger.i('   phone: $phone');
    appLogger.i('   amount: ${amount.toStringAsFixed(0)}');
    appLogger.i('🚀 [STROWALLET] Calling POST buyairtime/request...');
    
    return _post('buyairtime/request', payload);
  }

  // ── Data ──────────────────────────────────────────────────────────────────

  /// Fetch available data plans for a network.
  Future<Map<String, dynamic>> getDataPlans(String network) =>
      _get('buydata/plans', {'service_name': '${network.toLowerCase()}-data'});

  /// Buy data bundle.
  Future<Map<String, dynamic>> buyData({
    required String network,
    required String phone,
    required String planId,
    required String requestId,
  }) =>
      _post('buydata/request', {
        'network': network,
        'phone': phone,
        'service_id': '${network.toLowerCase()}-data',
        'variation_code': planId,
      });

  // ── Electricity ───────────────────────────────────────────────────────────

  /// Verify a meter number before payment.
  Future<Map<String, dynamic>> verifyMeter({
    required String disco,
    required String meterNumber,
    required String meterType, // prepaid | postpaid
  }) =>
      _post('electricity/verify-merchant', {
        'service_id': disco,
        'meter_type': meterType,
        'customer_id': meterNumber,
      });

  /// Pay electricity bill.
  Future<Map<String, dynamic>> payElectricity({
    required String disco,
    required String meterNumber,
    required String meterType,
    required double amount,
    required String requestId,
  }) =>
      _post('electricity/request', {
        'service_name': disco,
        'meter_number': meterNumber,
        'meter_type': meterType,
        'amount': amount.toStringAsFixed(0),
        'phone': '', // Optional for some APIs
      });

  // ── Cable TV ──────────────────────────────────────────────────────────────

  /// Fetch cable TV bouquets. provider: dstv | gotv | startimes | showmax
  Future<Map<String, dynamic>> getCablePlans(String provider) =>
      _get('cable-subscription/plans', {'service_id': provider.toLowerCase()});

  /// Verify a decoder/IUC number.
  Future<Map<String, dynamic>> verifyDecoder({
    required String provider,
    required String iucNumber,
  }) =>
      _post('cable-subscription/verify-merchant', {
        'service_id': provider.toLowerCase(),
        'customer_id': iucNumber,
      });

  /// Subscribe to cable TV.
  Future<Map<String, dynamic>> payCableTV({
    required String provider,
    required String iucNumber,
    required String planId,
    required String requestId,
  }) =>
      _post('cable-subscription/request', {
        'service_id': provider.toLowerCase(),
        'variation_code': planId,
        'customer_id': iucNumber,
        'phone': '', // Optional for some APIs
      });

  // ── Betting ───────────────────────────────────────────────────────────────

  /// Fund a betting wallet. provider: sportybet | betway | 1xbet | betking etc.
  Future<Map<String, dynamic>> fundBetting({
    required String provider,
    required String customerId,
    required double amount,
    required String requestId,
  }) =>
      _post('betting/fund', {
        'provider': provider.toLowerCase(),
        'customer_id': customerId,
        'amount': amount.toStringAsFixed(0),
      });

  // ── Utilities (Water, Betting, etc) ───────────────────────────────────────

  /// Generic utility payment handler for water, betting, and other bill types.
  /// billType: water | betting | other_utility
  /// provider: specific provider name (e.g., LEKMA for water, sportybet for betting)
  Future<Map<String, dynamic>> payUtility({
    required String billType,
    required String provider,
    required String accountNumber,
    required double amount,
    required String requestId,
  }) {
    // Route to appropriate handler or use generic endpoint
    if (billType == 'betting') {
      return fundBetting(
        provider: provider,
        customerId: accountNumber,
        amount: amount,
        requestId: requestId,
      );
    }
    
    // For water and other utilities, use generic endpoint if available
    // Otherwise throw NotImplemented for future expansion
    throw StrowalletException(
      'Utility type "$billType" not yet supported. Please use direct service methods.',
    );
  }

  // ── Transaction status ────────────────────────────────────────────────────

  Future<Map<String, dynamic>> queryTransaction(String requestId) =>
      _get('transaction/query', {'request_id': requestId});
}

class StrowalletException implements Exception {
  final String message;
  const StrowalletException(this.message);
  @override
  String toString() => message;
}
