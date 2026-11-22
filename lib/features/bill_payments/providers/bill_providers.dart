import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/bill_models.dart';
import '../repositories/bill_repository.dart';
import '../services/strowallet_service.dart';
import '../services/bill_payment_service.dart';
import '../../admin/models/admin_models.dart';

// ── Admin settings ────────────────────────────────────────────────────────────

final adminSettingsProvider = FutureProvider<AdminSettings>((ref) async {
  try {
    print('📦 [adminSettingsProvider] Fetching admin settings...');
    final doc = await FirebaseFirestore.instance
        .collection('admin_settings')
        .doc('default')
        .get();
    
    print('📦 [adminSettingsProvider] Document exists: ${doc.exists}');
    
    if (doc.exists) {
      final data = doc.data() as Map<String, dynamic>;
      print('📦 [adminSettingsProvider] Raw data: $data');
      print('📦 [adminSettingsProvider] updated_at type: ${data['updated_at']?.runtimeType}');
      print('📦 [adminSettingsProvider] updated_at value: ${data['updated_at']}');
      
      final settings = AdminSettings.fromJson(data, doc.id);
      print('✅ [adminSettingsProvider] Settings loaded successfully');
      return settings;
    }
    
    // Return default empty settings if not found
    print('⚠️ [adminSettingsProvider] Document not found, returning defaults');
    return AdminSettings(
      id: 'default',
      strowalletPublicKey: '',
      strowalletSecretKey: '',
      updatedAt: DateTime.now(),
    );
  } catch (e, stackTrace) {
    print('❌ [adminSettingsProvider] Error: $e');
    print('❌ [adminSettingsProvider] StackTrace: $stackTrace');
    throw Exception('Failed to load admin settings: $e');
  }
});

// ── Strowallet Service ────────────────────────────────────────────────────────

final strowalletServiceProvider = FutureProvider<StrowalletService>((ref) async {
  final settings = await ref.watch(adminSettingsProvider.future);
  return StrowalletService(
    publicKey: settings.strowalletPublicKey ?? '',
    secretKey: settings.strowalletSecretKey ?? '',
  );
});

final billRepositoryProvider = FutureProvider<BillRepository>((ref) async {
  final service = await ref.watch(strowalletServiceProvider.future);
  return BillRepository(service);
});

// ── Bill Payment Service (with wallet deduction) ────────────────────────────

final billPaymentServiceProvider = Provider<BillPaymentService>((ref) {
  final firestore = FirebaseFirestore.instance;
  // Use dummy strowallet service for now since we're using Payscribe Cloud Functions
  final dummyStrowalletService = StrowalletService(
    publicKey: '',
    secretKey: '',
  );
  
  return BillPaymentService(
    strowalletService: dummyStrowalletService,
    firestore: firestore,
  );
});

// ── Data plans ────────────────────────────────────────────────────────────

final dataPlansProvider =
    FutureProvider.family<List<DataPlan>, String>((ref, network) async {
  final repo = await ref.watch(billRepositoryProvider.future);
  return repo.getDataPlans(network);
});

// ── Cable plans ───────────────────────────────────────────────────────────

final cablePlansProvider =
    FutureProvider.family<List<CablePlan>, String>((ref, provider) async {
  final repo = await ref.watch(billRepositoryProvider.future);
  return repo.getCablePlans(provider);
});

// ── Meter verification ────────────────────────────────────────────────────

class MeterVerifyParams {
  final String disco;
  final String meterNumber;
  final String meterType;
  const MeterVerifyParams(this.disco, this.meterNumber, this.meterType);
  @override
  bool operator ==(Object other) =>
      other is MeterVerifyParams &&
      disco == other.disco &&
      meterNumber == other.meterNumber &&
      meterType == other.meterType;
  @override
  int get hashCode => Object.hash(disco, meterNumber, meterType);
}

final meterVerifyProvider =
    FutureProvider.family<MeterInfo, MeterVerifyParams>((ref, p) async {
  final repo = await ref.watch(billRepositoryProvider.future);
  return repo.verifyMeter(
    disco: p.disco,
    meterNumber: p.meterNumber,
    meterType: p.meterType,
  );
});

// ── Decoder verification ──────────────────────────────────────────────────

class DecoderVerifyParams {
  final String provider;
  final String iucNumber;
  const DecoderVerifyParams(this.provider, this.iucNumber);
  @override
  bool operator ==(Object other) =>
      other is DecoderVerifyParams &&
      provider == other.provider &&
      iucNumber == other.iucNumber;
  @override
  int get hashCode => Object.hash(provider, iucNumber);
}

final decoderVerifyProvider =
    FutureProvider.family<DecoderInfo, DecoderVerifyParams>((ref, p) async {
  final repo = await ref.watch(billRepositoryProvider.future);
  return repo.verifyDecoder(
    provider: p.provider,
    iucNumber: p.iucNumber,
  );
});
