import 'package:uuid/uuid.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../models/bill_models.dart';
import '../models/bill_payment_models.dart' hide PurchaseResult;
import '../models/purchase_result.dart';
import '../services/strowallet_service.dart';

class BillRepository {
  final StrowalletService _service;
  final FirebaseFunctions _functions = FirebaseFunctions.instance;
  final _uuid = const Uuid();

  BillRepository(this._service);

  String _requestId() => _uuid.v4().replaceAll('-', '').substring(0, 16);

  // ── Airtime ───────────────────────────────────────────────────────────────

  /// Purchase airtime via Cloud Function
  Future<PurchaseResult> purchaseAirtime({
    required String phone,
    required double amount,
    required MobileNetwork network,
    String? pin,
    double? zealPointsToUse,
  }) async {
    try {
      final callable = _functions.httpsCallable('purchaseAirtime');
      
      final result = await callable.call({
        'phone': phone,
        'amount': amount,
        'network': network.name.toUpperCase(),
        if (pin != null) 'pin': pin,
        if (zealPointsToUse != null && zealPointsToUse > 0) 'zealpoints_to_use': zealPointsToUse,
      });

      // Convert response data
      final data = result.data;
      if (data is Map) {
        final responseMap = Map<String, dynamic>.from(data);
        return PurchaseResult.fromMap(responseMap);
      }

      return PurchaseResult(
        success: false,
        error: 'Invalid response format from server',
      );
    } catch (e) {
      return PurchaseResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  /// Legacy method - Direct StroWallet API call (for testing)
  @Deprecated('Use purchaseAirtime instead')
  Future<Map<String, dynamic>> buyAirtime({
    required String network,
    required String phone,
    required double amount,
  }) =>
      _service.buyAirtime(
        network: network,
        phone: phone,
        amount: amount,
        requestId: _requestId(),
      );

  // ── Data ──────────────────────────────────────────────────────────────────

  Future<List<DataPlan>> getDataPlans(String network) async {
    final res = await _service.getDataPlans(network);
    final list = res['data'] as List? ?? res['plans'] as List? ?? [];
    return list
        .map((e) => DataPlan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<Map<String, dynamic>> buyData({
    required String network,
    required String phone,
    required String planId,
  }) =>
      _service.buyData(
        network: network,
        phone: phone,
        planId: planId,
        requestId: _requestId(),
      );

  // ── Electricity ───────────────────────────────────────────────────────────

  Future<MeterInfo> verifyMeter({
    required String disco,
    required String meterNumber,
    required String meterType,
  }) async {
    final res = await _service.verifyMeter(
      disco: disco,
      meterNumber: meterNumber,
      meterType: meterType,
    );
    final data = res['data'] as Map? ?? res;
    return MeterInfo.fromJson(Map<String, dynamic>.from(data));
  }

  Future<Map<String, dynamic>> payElectricity({
    required String disco,
    required String meterNumber,
    required String meterType,
    required double amount,
  }) =>
      _service.payElectricity(
        disco: disco,
        meterNumber: meterNumber,
        meterType: meterType,
        amount: amount,
        requestId: _requestId(),
      );

  // ── Cable TV ──────────────────────────────────────────────────────────────

  Future<List<CablePlan>> getCablePlans(String provider) async {
    final res = await _service.getCablePlans(provider);
    final list = res['data'] as List? ?? res['plans'] as List? ?? [];
    return list
        .map((e) => CablePlan.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<DecoderInfo> verifyDecoder({
    required String provider,
    required String iucNumber,
  }) async {
    final res = await _service.verifyDecoder(
      provider: provider,
      iucNumber: iucNumber,
    );
    final data = res['data'] as Map? ?? res;
    return DecoderInfo.fromJson(Map<String, dynamic>.from(data));
  }

  Future<Map<String, dynamic>> payCableTV({
    required String provider,
    required String iucNumber,
    required String planId,
  }) =>
      _service.payCableTV(
        provider: provider,
        iucNumber: iucNumber,
        planId: planId,
        requestId: _requestId(),
      );

  // ── Betting ───────────────────────────────────────────────────────────────

  Future<Map<String, dynamic>> fundBetting({
    required String provider,
    required String customerId,
    required double amount,
  }) =>
      _service.fundBetting(
        provider: provider,
        customerId: customerId,
        amount: amount,
        requestId: _requestId(),
      );
}
