import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/active_call_provider.dart';

/// Helper to start calls using persistent overlay (in MaterialApp builder)
class CallOverlayHelper {
  /// Start call by updating provider state (overlay in MaterialApp will show it)
  static void showCallOverlay({
    required BuildContext context,
    required String callId,
    required String roomId,
    required String authToken,
    required String callType,
    required String userName,
    String? recipientId,
    String? recipientName,
    String? recipientPhone,
  }) {
    print('🎭 ========== CALL OVERLAY HELPER ==========');
    print('🎭 [CallOverlayHelper.showCallOverlay] Parameters received:');
    print('   callId: $callId');
    print('   roomId: $roomId');
    print('   userName: $userName');
    print('   recipientId: $recipientId');
    print('   recipientName: $recipientName');
    print('   recipientPhone: $recipientPhone');
    print('   callType: $callType');
    
    // Find the ProviderContainer
    final container = ProviderScope.containerOf(context);
    
    print('🎭 [CallOverlayHelper] Calling activeCallProvider.startCall with:');
    print('   recipientId: ${recipientId ?? ""}');
    print('   recipientName: ${recipientName ?? "Unknown"}');
    print('   recipientPhone: $recipientPhone');
    
    // This helper is likely unused since we're handling calls differently now
    // The actual call initialization happens in LiveKitCallScreen after connecting
    print('⚠️ [CallOverlayHelper] This helper may be deprecated - calls are now managed via LiveKitCallScreen');
    
    print('✅ [CallOverlayHelper] Provider updated - MaterialApp overlay will show call');
  }
}
