import 'dart:async';
import '../../../core/services/railway_presence_service.dart';

/// Presence service - Now uses Railway API instead of Firebase RTDB
/// 
/// This class is kept for backward compatibility.
/// All functionality now delegated to RailwayPresenceService.
/// 
/// Migration: Consider using RailwayPresenceService() directly in new code.
class PresenceService {
  static final PresenceService _instance = PresenceService._internal();
  factory PresenceService() => _instance;
  PresenceService._internal();

  final _railway = RailwayPresenceService();
  
  String? _currentUserId;
  
  // Keep these for backward compatibility with existing code that checks them
  Timer? _pollingTimer;

  /// Initialize presence tracking for current user
  /// Now delegates to Railway API service
  Future<void> initialize(String userId) async {
    print('═══════════════════════════════════════════════════════');
    print('🟢 [PresenceService] initialize() called (Railway API)');
    print('   userId: $userId');
    print('   _currentUserId: $_currentUserId');
    
    _currentUserId = userId;
    await _railway.initialize(userId);
    
    print('   ✅ Railway presence service initialized');
    print('═══════════════════════════════════════════════════════');
  }

  /// Set user as offline manually (on logout/app close)
  /// Now delegates to Railway API service
  Future<void> setOffline() async {
    print('═══════════════════════════════════════════════════════');
    print('🔴 [PresenceService] setOffline() called (Railway API)');
    print('   _currentUserId: $_currentUserId');
    
    await _railway.setOffline();
    
    print('   ✅ Railway presence service set offline');
    print('═══════════════════════════════════════════════════════');
  }

  /// Stream a user's online status
  /// Now polls Railway API every 5 seconds (instead of real-time RTDB stream)
  Stream<bool> streamUserOnlineStatus(String userId) {
    print('═══════════════════════════════════════════════════════');
    print('👀 [PresenceService] streamUserOnlineStatus() START (Railway API polling)');
    print('   Watching userId: $userId');
    print('═══════════════════════════════════════════════════════');
    
    // Create stream controller
    final controller = StreamController<bool>();
    
    // Each stream gets its own timer (don't reuse _pollingTimer)
    Timer? timer;
    
    // Poll every 5 seconds (faster refresh for better UX)
    timer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      try {
        final presence = await _railway.getUserPresence(userId);
        if (!controller.isClosed) {
          controller.add(presence.isOnline);
        }
      } catch (e) {
        print('❌ Error polling presence: $e');
        if (!controller.isClosed) {
          controller.add(false); // Fallback to offline on error
        }
      }
    });
    
    // Initial fetch
    _railway.getUserPresence(userId).then((presence) {
      if (!controller.isClosed) {
        controller.add(presence.isOnline);
      }
    }).catchError((e) {
      print('❌ Error fetching initial presence: $e');
      if (!controller.isClosed) {
        controller.add(false);
      }
    });
    
    // Clean up timer when stream is cancelled
    controller.onCancel = () {
      timer?.cancel();
    };
    
    return controller.stream;
  }

  /// Stream a user's last seen timestamp
  /// Now polls Railway API every 5 seconds
  Stream<DateTime?> streamUserLastSeen(String userId) {
    print('═══════════════════════════════════════════════════════');
    print('👀 [PresenceService] streamUserLastSeen() START (Railway API polling)');
    print('   Watching userId: $userId');
    print('═══════════════════════════════════════════════════════');
    
    // Create stream controller
    final controller = StreamController<DateTime?>();
    
    // Poll every 5 seconds (faster refresh)
    final timer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      try {
        final presence = await _railway.getUserPresence(userId);
        if (!controller.isClosed) {
          controller.add(presence.lastSeen);
        }
      } catch (e) {
        print('❌ Error polling last seen: $e');
        if (!controller.isClosed) {
          controller.add(null);
        }
      }
    });
    
    // Initial fetch
    _railway.getUserPresence(userId).then((presence) {
      if (!controller.isClosed) {
        controller.add(presence.lastSeen);
      }
    }).catchError((e) {
      print('❌ Error fetching initial last seen: $e');
      if (!controller.isClosed) {
        controller.add(null);
      }
    });
    
    // Clean up timer when stream is cancelled
    controller.onCancel = () {
      timer.cancel();
    };
    
    return controller.stream;
  }

  /// Get formatted last seen text
  /// Now uses Railway UserPresence formatting
  String formatLastSeen(DateTime? lastSeen, bool isOnline) {
    final presence = UserPresence(
      userId: '',
      isOnline: isOnline,
      lastSeen: lastSeen,
    );
    return presence.formattedLastSeen;
  }

  /// Cleanup
  Future<void> dispose() async {
    print('═══════════════════════════════════════════════════════');
    print('🧹 [PresenceService] dispose() called (Railway API)');
    print('   _currentUserId: $_currentUserId');
    
    // Cancel polling timer
    _pollingTimer?.cancel();
    _pollingTimer = null;
    
    // Dispose Railway service
    await _railway.dispose();
    
    _currentUserId = null;
    
    print('   ✅ Cleanup complete');
    print('═══════════════════════════════════════════════════════');
  }
}
