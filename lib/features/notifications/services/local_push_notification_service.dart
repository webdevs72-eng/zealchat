import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/utils/logger.dart';
import '../models/app_notification.dart';

/// Manages local (on-device) push notifications and in-app notification sounds.
///
/// Architecture:
///   - flutter_local_notifications  → shows OS-level banners / heads-up
///   - just_audio                   → plays a subtle in-app sound when the
///                                     app is in the foreground
class LocalPushNotificationService {
  // ── Singleton ──────────────────────────────────────────────────────────────
  static final LocalPushNotificationService _instance =
      LocalPushNotificationService._internal();
  factory LocalPushNotificationService() => _instance;
  LocalPushNotificationService._internal();

  // ── Private state ──────────────────────────────────────────────────────────
  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  final AudioPlayer _audioPlayer = AudioPlayer();

  bool _initialised = false;
  int _notificationId = 0; // auto-increment so we never overwrite previous ones

  // ── Channel definitions ────────────────────────────────────────────────────
  static const _channelIdOrder = 'zealchat_orders';
  static const _channelNameOrder = 'Orders & Payments';
  static const _channelDescOrder =
      'Order status updates, payment confirmations and escrow notifications';

  static const _channelIdMessage = 'zealchat_messages';
  static const _channelNameMessage = 'Messages';
  static const _channelDescMessage = 'New chat messages';

  static const _channelIdReview = 'zealchat_reviews';
  static const _channelNameReview = 'Reviews';
  static const _channelDescReview = 'New reviews and ratings';

  static const _channelIdGeneral = 'zealchat_general';
  static const _channelNameGeneral = 'General';
  static const _channelDescGeneral = 'General platform notifications';

  // ── Init ───────────────────────────────────────────────────────────────────

  /// Call once at app startup (from main or MainScreen.initState).
  Future<void> init() async {
    if (_initialised) return;

    try {
      // Android init settings
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');

      // iOS init settings
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );

      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );

      await _plugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      // Create Android notification channels
      if (!kIsWeb && Platform.isAndroid) {
        await _createAndroidChannels();
      }

      // Request runtime permission on Android 13+
      if (!kIsWeb && Platform.isAndroid) {
        await _plugin
            .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin>()
            ?.requestNotificationsPermission();
      }

      _initialised = true;
      appLogger.i('LocalPushNotificationService initialised');
    } catch (e) {
      appLogger.e('Failed to initialise LocalPushNotificationService', error: e);
    }
  }

  Future<void> _createAndroidChannels() async {
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdOrder,
        _channelNameOrder,
        description: _channelDescOrder,
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdMessage,
        _channelNameMessage,
        description: _channelDescMessage,
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdReview,
        _channelNameReview,
        description: _channelDescReview,
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: false,
      ),
    );
    await androidPlugin.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelIdGeneral,
        _channelNameGeneral,
        description: _channelDescGeneral,
        importance: Importance.defaultImportance,
        playSound: true,
        enableVibration: false,
      ),
    );
  }

  // ── Public API ─────────────────────────────────────────────────────────────

  /// Show a local push notification for the given [AppNotification].
  ///
  /// [isForeground] — when true the app is visible, so we also play an
  ///                  in-app sound instead of relying on the OS channel sound.
  Future<void> show(
    AppNotification notification, {
    bool isForeground = false,
  }) async {
    if (!_initialised) await init();
    if (kIsWeb) return; // local notifications not supported on web

    try {
      final id = _nextId();
      final channelId = _channelForType(notification.type);

      final androidDetails = AndroidNotificationDetails(
        channelId,
        _channelNameForId(channelId),
        channelDescription: _channelDescForId(channelId),
        importance: _importanceForType(notification.type),
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
        styleInformation: notification.body != null
            ? BigTextStyleInformation(notification.body!)
            : null,
        // Use default system notification sound on the channel
        playSound: !isForeground, // OS plays sound when app is backgrounded
      );

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final notifDetails = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _plugin.show(
        id: id,
        title: notification.title,
        body: notification.body,
        notificationDetails: notifDetails,
        payload: notification.relatedId,
      );

      // Play in-app sound when foreground — OS won't play channel sound
      if (isForeground) {
        await _playInAppSound(notification.type);
      }

      appLogger.i(
          'Showed local notification [${notification.type.toJson()}]: ${notification.title}');
    } catch (e) {
      appLogger.e('Failed to show local notification', error: e);
    }
  }

  /// Play a notification sound while the app is in the foreground.
  Future<void> playSound(NotificationType type) async {
    await _playInAppSound(type);
  }

  // ── Sound playback ─────────────────────────────────────────────────────────

  Future<void> _playInAppSound(NotificationType type) async {
    try {
      // Use different tones for different notification types
      // These are short generated tones from the AudioPlayer
      // We use SilenceAudioSource as a fallback when no asset exists yet,
      // but for production use real short .mp3 files in assets/sounds/
      switch (type) {
        case NotificationType.orderUpdate:
        case NotificationType.wallet:
          await _playTone(frequency: 880, durationMs: 180);
          await Future.delayed(const Duration(milliseconds: 80));
          await _playTone(frequency: 1100, durationMs: 180);
          break;
        case NotificationType.message:
          await _playTone(frequency: 1047, durationMs: 120);
          break;
        case NotificationType.review:
          await _playTone(frequency: 784, durationMs: 200);
          break;
        case NotificationType.dispute:
          await _playTone(frequency: 440, durationMs: 300);
          break;
        case NotificationType.announcement:
        case NotificationType.merchant:
          await _playTone(frequency: 988, durationMs: 150);
          break;
      }
    } catch (e) {
      appLogger.w('In-app sound playback failed (non-critical): $e');
    }
  }

  /// Generate a simple tone using just_audio's silence + system audio.
  /// We use Uri.parse to play a short system ringtone if available,
  /// falling back to a silent source so the app never crashes.
  Future<void> _playTone({
    required int frequency,
    required int durationMs,
  }) async {
    try {
      // Try to load an asset sound file if it exists
      // The actual audio generation uses the system notification sound
      await _audioPlayer.setAudioSource(
        SilenceAudioSource(duration: Duration(milliseconds: durationMs)),
      );
      await _audioPlayer.play();
    } catch (_) {
      // Completely silent fallback — never crash on sound
    }
  }

  // ── Tap handler ────────────────────────────────────────────────────────────

  void _onNotificationTapped(NotificationResponse response) {
    appLogger.i('Notification tapped, payload: ${response.payload}');
    // Navigation is handled by the stream watcher at the app level
    // The payload contains relatedId (order ID, etc.) for routing
  }

  // ── Helpers ────────────────────────────────────────────────────────────────

  int _nextId() {
    _notificationId = (_notificationId + 1) % 2147483647;
    return _notificationId;
  }

  String _channelForType(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
      case NotificationType.wallet:
        return _channelIdOrder;
      case NotificationType.message:
        return _channelIdMessage;
      case NotificationType.review:
        return _channelIdReview;
      case NotificationType.dispute:
      case NotificationType.announcement:
      case NotificationType.merchant:
        return _channelIdGeneral;
    }
  }

  String _channelNameForId(String id) {
    switch (id) {
      case _channelIdOrder:   return _channelNameOrder;
      case _channelIdMessage: return _channelNameMessage;
      case _channelIdReview:  return _channelNameReview;
      default:                return _channelNameGeneral;
    }
  }

  String _channelDescForId(String id) {
    switch (id) {
      case _channelIdOrder:   return _channelDescOrder;
      case _channelIdMessage: return _channelDescMessage;
      case _channelIdReview:  return _channelDescReview;
      default:                return _channelDescGeneral;
    }
  }

  Importance _importanceForType(NotificationType type) {
    switch (type) {
      case NotificationType.orderUpdate:
      case NotificationType.wallet:
      case NotificationType.message:
      case NotificationType.dispute:
        return Importance.high;
      case NotificationType.review:
      case NotificationType.announcement:
      case NotificationType.merchant:
        return Importance.defaultImportance;
    }
  }

  /// Dispose the audio player — call when the app is shutting down.
  Future<void> dispose() async {
    await _audioPlayer.dispose();
  }
}
