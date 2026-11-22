import 'package:firebase_database/firebase_database.dart';
import '../../../core/utils/logger.dart';
import '../models/status.dart';

/// Status View Service - RTDB real-time view tracking
/// 
/// Uses Firebase Realtime Database for instant view count updates
/// and atomic increment operations (prevents race conditions)
class StatusViewService {
  final DatabaseReference _rtdb = FirebaseDatabase.instance.ref();

  StatusViewService();

  // ══════════════════════════════════════════════════════════════════════════
  // Record View
  // ══════════════════════════════════════════════════════════════════════════

  /// Record a view (idempotent - won't double-count same user)
  Future<void> recordView({
    required String statusId,
    required String userId,
    required String userName,
    String? userAvatar,
  }) async {
    try {
      appLogger.i('👁️ Recording view: statusId=$statusId, userId=$userId');
      
      final statusViewRef = _rtdb.child('status_views/$statusId');
      final viewerRef = statusViewRef.child('viewers/$userId');
      
      // Check if user has already viewed
      final existing = await viewerRef.once();
      final alreadyViewed = existing.snapshot.exists;
      
      // Record viewer data
      await viewerRef.set({
        'user_id': userId,
        'name': userName,
        'avatar': userAvatar,
        'viewed_at': ServerValue.timestamp,
      });
      
      // Increment view count only if this is a new view
      if (!alreadyViewed) {
        await statusViewRef.child('view_count').set(ServerValue.increment(1));
        appLogger.i('✅ View recorded and count incremented');
      } else {
        appLogger.i('ℹ️ View updated (already viewed)');
      }
    } catch (e) {
      appLogger.e('❌ Error recording view', error: e);
      rethrow;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Get View Count
  // ══════════════════════════════════════════════════════════════════════════

  /// Get current view count (one-time read)
  Future<int> getViewCount(String statusId) async {
    try {
      final snapshot = await _rtdb
          .child('status_views/$statusId/view_count')
          .once();
      
      final count = snapshot.snapshot.value as int? ?? 0;
      return count;
    } catch (e) {
      appLogger.e('❌ Error getting view count', error: e);
      return 0;
    }
  }

  /// Stream view count in real-time
  Stream<int> streamViewCount(String statusId) {
    return _rtdb
        .child('status_views/$statusId/view_count')
        .onValue
        .map((event) {
          final value = event.snapshot.value;
          if (value == null) return 0;
          if (value is int) return value;
          if (value is String) return int.tryParse(value) ?? 0;
          return 0;
        })
        .handleError((error) {
          appLogger.e('❌ Error streaming view count', error: error);
          return 0;
        });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Get Viewers
  // ══════════════════════════════════════════════════════════════════════════

  /// Get list of viewers with details
  Future<List<StatusViewer>> getViewers(String statusId) async {
    try {
      final snapshot = await _rtdb
          .child('status_views/$statusId/viewers')
          .once();
      
      if (!snapshot.snapshot.exists || snapshot.snapshot.value == null) {
        return [];
      }
      
      final viewersMap = Map<String, dynamic>.from(
        snapshot.snapshot.value as Map
      );
      
      final viewers = <StatusViewer>[];
      for (final entry in viewersMap.entries) {
        try {
          final viewerData = Map<String, dynamic>.from(entry.value as Map);
          final viewer = StatusViewer.fromJson(viewerData);
          viewers.add(viewer);
        } catch (e) {
          appLogger.e('❌ Error parsing viewer: ${entry.key}', error: e);
        }
      }
      
      // Sort by viewed_at descending (most recent first)
      viewers.sort((a, b) => b.viewedAt.compareTo(a.viewedAt));
      
      return viewers;
    } catch (e) {
      appLogger.e('❌ Error getting viewers', error: e);
      return [];
    }
  }

  /// Stream viewers in real-time
  Stream<List<StatusViewer>> streamViewers(String statusId) {
    return _rtdb
        .child('status_views/$statusId/viewers')
        .onValue
        .map((event) {
          if (!event.snapshot.exists || event.snapshot.value == null) {
            return <StatusViewer>[];
          }
          
          final viewersMap = Map<String, dynamic>.from(
            event.snapshot.value as Map
          );
          
          final viewers = <StatusViewer>[];
          for (final entry in viewersMap.entries) {
            try {
              final viewerData = Map<String, dynamic>.from(entry.value as Map);
              final viewer = StatusViewer.fromJson(viewerData);
              viewers.add(viewer);
            } catch (e) {
              appLogger.e('❌ Error parsing viewer in stream: ${entry.key}', error: e);
            }
          }
          
          // Sort by viewed_at descending
          viewers.sort((a, b) => b.viewedAt.compareTo(a.viewedAt));
          
          return viewers;
        })
        .handleError((error) {
          appLogger.e('❌ Error streaming viewers', error: error);
          return <StatusViewer>[];
        });
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Delete Views
  // ══════════════════════════════════════════════════════════════════════════

  /// Delete all view data for a status (cleanup on status delete)
  Future<void> deleteViews(String statusId) async {
    try {
      appLogger.i('🗑️ Deleting views for statusId: $statusId');
      await _rtdb.child('status_views/$statusId').remove();
      appLogger.i('✅ Views deleted successfully');
    } catch (e) {
      appLogger.e('❌ Error deleting views', error: e);
      rethrow;
    }
  }

  /// Delete views for multiple statuses (batch cleanup)
  Future<void> deleteViewsBatch(List<String> statusIds) async {
    try {
      appLogger.i('🗑️ Batch deleting views for ${statusIds.length} statuses');
      
      final updates = <String, dynamic>{};
      for (final statusId in statusIds) {
        updates['status_views/$statusId'] = null; // null = delete
      }
      
      await _rtdb.update(updates);
      appLogger.i('✅ Batch delete completed');
    } catch (e) {
      appLogger.e('❌ Error batch deleting views', error: e);
      rethrow;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Initialize View Counter
  // ══════════════════════════════════════════════════════════════════════════

  /// Initialize view counter for new status (set to 0)
  Future<void> initializeViewCounter(String statusId) async {
    try {
      await _rtdb.child('status_views/$statusId/view_count').set(0);
      appLogger.i('✅ View counter initialized for $statusId');
    } catch (e) {
      appLogger.e('❌ Error initializing view counter', error: e);
      // Don't rethrow - this is not critical
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Has Viewed Check
  // ══════════════════════════════════════════════════════════════════════════

  /// Check if a user has already viewed a status
  Future<bool> hasViewed(String statusId, String userId) async {
    try {
      final snapshot = await _rtdb
          .child('status_views/$statusId/viewers/$userId')
          .once();
      
      return snapshot.snapshot.exists;
    } catch (e) {
      appLogger.e('❌ Error checking if viewed', error: e);
      return false;
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Sync to Firestore (Periodic)
  // ══════════════════════════════════════════════════════════════════════════

  /// Sync view count from RTDB to Firestore (for caching/backup)
  /// This is called periodically by Cloud Function or manually
  Future<void> syncViewCountToFirestore(String statusId, int viewCount) async {
    // This would be implemented in status_service.dart as it touches Firestore
    // Just a placeholder here to show the architecture
    appLogger.i('💾 Syncing view count to Firestore: $statusId = $viewCount');
  }
}
