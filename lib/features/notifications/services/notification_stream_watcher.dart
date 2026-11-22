import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import '../../../core/utils/logger.dart';
import '../models/app_notification.dart';
import 'local_push_notification_service.dart';

/// Listens to the current user's Firestore notification stream and fires a
/// local push + sound whenever a new, unread notification appears.
///
/// Lifecycle:
///   - Call [start] when the user logs in (pass their UID).
///   - Call [stop] when the user logs out or the widget is disposed.
///
/// Design notes:
///   - We only fire on documents whose [created_at] timestamp is *after* the
///     watcher was started, so we never re-notify on existing unread items that
///     the user already saw in a previous session.
///   - We track shown IDs in memory so a Firestore snapshot that replays
///     already-shown docs never double-fires.
///   - [isForeground] is kept in sync via [WidgetsBinding] so we can choose
///     between an OS banner (background) and an in-app sound (foreground).
class NotificationStreamWatcher with WidgetsBindingObserver {
  // ── Singleton ──────────────────────────────────────────────────────────────
  static final NotificationStreamWatcher _instance =
      NotificationStreamWatcher._internal();
  factory NotificationStreamWatcher() => _instance;
  NotificationStreamWatcher._internal();

  // ── Dependencies ───────────────────────────────────────────────────────────
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final LocalPushNotificationService _pushService =
      LocalPushNotificationService();

  // ── State ──────────────────────────────────────────────────────────────────
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _sub;
  String? _currentUserId;
  DateTime? _startedAt;
  final Set<String> _shownIds = {};
  bool _isForeground = true;
  bool _running = false;

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Start watching notifications for [userId].
  /// Safe to call multiple times — stops the previous watcher first.
  Future<void> start(String userId) async {
    if (_running && _currentUserId == userId) return; // already watching
    await stop();

    _currentUserId = userId;
    _startedAt = DateTime.now();
    _shownIds.clear();
    _running = true;

    // Ensure push service is ready
    await _pushService.init();

    // Register for foreground/background lifecycle events
    WidgetsBinding.instance.addObserver(this);

    // Open a real-time stream on this user's notifications subcollection,
    // ordered by created_at desc so we always process newest first
    _sub = _firestore
        .collection('users')
        .doc(userId)
        .collection('notifications')
        .orderBy('created_at', descending: true)
        .limit(20) // only care about recent 20 at a time
        .snapshots()
        .listen(_onSnapshot, onError: _onError);

    appLogger.i('NotificationStreamWatcher started for user: $userId');
  }

  /// Stop watching and clean up.
  Future<void> stop() async {
    WidgetsBinding.instance.removeObserver(this);
    await _sub?.cancel();
    _sub = null;
    _currentUserId = null;
    _startedAt = null;
    _shownIds.clear();
    _running = false;
    appLogger.i('NotificationStreamWatcher stopped');
  }

  // ── WidgetsBindingObserver ─────────────────────────────────────────────────

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isForeground = state == AppLifecycleState.resumed;
  }

  // ── Stream handling ────────────────────────────────────────────────────────

  void _onSnapshot(QuerySnapshot<Map<String, dynamic>> snapshot) {
    for (final change in snapshot.docChanges) {
      // Only process newly added documents
      if (change.type != DocumentChangeType.added) continue;

      final doc = change.doc;
      final docId = doc.id;

      // Skip if already shown this session
      if (_shownIds.contains(docId)) continue;

      // Parse the notification
      AppNotification notification;
      try {
        final data = doc.data();
        if (data == null) continue;
        notification = AppNotification.fromJson({...data, 'id': docId});
      } catch (e) {
        appLogger.w('Failed to parse notification $docId: $e');
        continue;
      }

      // Skip already-read notifications — user saw these before
      if (notification.isRead) {
        _shownIds.add(docId);
        continue;
      }

      // Skip notifications that existed before the watcher started
      // (within a 3-second grace window to handle server timestamp lag)
      final createdAt = notification.createdAt;
      final cutoff = (_startedAt ?? DateTime.now())
          .subtract(const Duration(seconds: 3));
      if (createdAt.isBefore(cutoff)) {
        _shownIds.add(docId);
        continue;
      }

      // Fire! Mark as shown first to prevent double-fire
      _shownIds.add(docId);
      _fire(notification);
    }
  }

  void _onError(Object error) {
    appLogger.e('NotificationStreamWatcher stream error', error: error);
  }

  Future<void> _fire(AppNotification notification) async {
    try {
      appLogger.i(
          'Firing local push for: [${notification.type.toJson()}] ${notification.title}');
      await _pushService.show(notification, isForeground: _isForeground);
    } catch (e) {
      appLogger.e('Failed to fire local push for ${notification.id}', error: e);
    }
  }
}
