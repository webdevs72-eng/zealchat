import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:logger/logger.dart';

/// Service to show persistent notification during active calls
/// Allows user to return to call UI if it accidentally closes
class PersistentCallNotification {
  static final PersistentCallNotification _instance = PersistentCallNotification._();
  factory PersistentCallNotification() => _instance;
  PersistentCallNotification._();

  final FlutterLocalNotificationsPlugin _notifications = FlutterLocalNotificationsPlugin();
  final Logger _logger = Logger();
  bool _isInitialized = false;

  static const String _channelId = 'active_calls';
  static const String _channelName = 'Active Calls';
  static const int _notificationId = 9999;

  /// Initialize the notification service
  Future<void> initialize() async {
    if (_isInitialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: _onNotificationTapped,
    );

    _isInitialized = true;
    _logger.i('✅ PersistentCallNotification initialized');
  }

  /// Show ongoing call notification
  Future<void> showCallNotification({
    required String callId,
    required String recipientName,
    required String duration,
    required bool isVideoCall,
  }) async {
    await initialize();

    final androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Notifications for active calls',
      importance: Importance.high,
      priority: Priority.high,
      ongoing: true, // Makes it persistent
      autoCancel: false,
      showWhen: true,
      usesChronometer: true,
      chronometerCountDown: false,
      category: AndroidNotificationCategory.call,
      icon: '@mipmap/ic_launcher',
      largeIcon: const DrawableResourceAndroidBitmap('@mipmap/ic_launcher'),
      color: const Color(0xFF0955fa),
      enableLights: true,
      ledColor: const Color(0xFF0955fa),
      ledOnMs: 1000,
      ledOffMs: 500,
      actions: [
        const AndroidNotificationAction(
          'return_to_call',
          'Return to Call',
          showsUserInterface: true,
        ),
        const AndroidNotificationAction(
          'end_call',
          'End Call',
          showsUserInterface: false,
          cancelNotification: true,
        ),
      ],
    );

    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: false,
    );

    final details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _notifications.show(
      id: _notificationId,
      title: '${isVideoCall ? 'Video' : 'Voice'} Call',
      body: 'Call with $recipientName - $duration',
      notificationDetails: details,
      payload: 'call:$callId',
    );

    _logger.i('📲 Showing persistent call notification for $recipientName');
  }

  /// Update notification with new duration
  Future<void> updateCallDuration({
    required String recipientName,
    required String duration,
    required bool isVideoCall,
  }) async {
    // Just re-show with updated info
    await showCallNotification(
      callId: 'current',
      recipientName: recipientName,
      duration: duration,
      isVideoCall: isVideoCall,
    );
  }

  /// Cancel the persistent notification
  Future<void> cancelNotification() async {
    await _notifications.cancel(id: _notificationId);
    _logger.i('🔕 Cancelled persistent call notification');
  }

  /// Handle notification tap
  void _onNotificationTapped(NotificationResponse response) {
    if (response.payload?.startsWith('call:') == true) {
      _logger.i('📱 User tapped call notification, payload: ${response.payload}');
      // This will be handled by the app's navigation
      // The minimized widget should handle returning to call
    }
  }
}
