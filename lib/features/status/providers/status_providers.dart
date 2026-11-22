import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../authentication/providers/auth_providers.dart';
import '../models/status.dart';
import '../repositories/status_repository.dart';
import '../services/status_service.dart';
import '../services/status_view_service.dart';
import '../../../core/utils/logger.dart';

final statusServiceProvider = Provider<StatusService>((ref) {
  return StatusService();
});

final statusViewServiceProvider = Provider<StatusViewService>((ref) {
  return StatusViewService();
});

final statusRepositoryProvider = Provider<StatusRepository>((ref) {
  return StatusRepository(
    ref.read(statusServiceProvider),
    ref.read(statusViewServiceProvider),
  );
});

final statusUpdatesProvider =
    FutureProvider<List<Status>>((ref) async {
  final authState = ref.watch(authStateProvider);
  final userId = authState.valueOrNull?.uid
      ?? FirebaseAuth.instance.currentUser?.uid;
  if (userId == null) return [];
  return ref.read(statusRepositoryProvider).getStatusUpdates(userId);
});

final myStatusUpdatesProvider =
    AsyncNotifierProvider<_MyStatusNotifier, List<Status>>(
        _MyStatusNotifier.new);

class _MyStatusNotifier extends AsyncNotifier<List<Status>> {
  String? get _userId {
    // Watch auth state so build() re-runs when session is restored
    final authState = ref.watch(authStateProvider);
    return authState.valueOrNull?.uid
        ?? FirebaseAuth.instance.currentUser?.uid;
  }

  @override
  Future<List<Status>> build() async {
    final userId = _userId;
    appLogger.i('🔍 _MyStatusNotifier.build() called, userId: $userId');
    if (userId == null) {
      appLogger.w('⚠️ userId is null, returning empty list');
      return [];
    }
    appLogger.i('📊 Calling getMyStatusUpdates for userId: $userId');
    final result = await ref.read(statusRepositoryProvider).getMyStatusUpdates(userId);
    appLogger.i('✅ getMyStatusUpdates returned ${result.length} statuses');
    return result;
  }

  Future<void> refresh() async {
    final userId = FirebaseAuth.instance.currentUser?.uid;
    appLogger.i('🔄 refresh() called, userId: $userId');
    if (userId == null) {
      appLogger.w('⚠️ refresh(): userId is null');
      return;
    }
    final previous = state.valueOrNull ?? [];
    state = AsyncData(previous);
    state = await AsyncValue.guard(
        () => ref.read(statusRepositoryProvider).getMyStatusUpdates(userId));
  }
}
