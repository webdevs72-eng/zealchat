import 'dart:async';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;
import 'package:go_router/go_router.dart';
import '../utils/logger.dart';
import 'contacts_service.dart';
import 'active_conversation_tracker.dart';
import 'notification_reply_handler.dart';
import '../../features/calls/services/jitsi_call_handler.dart';
import '../../features/calls/screens/incoming_call_screen.dart';
import '../../main.dart' show navigatorKey;

/// Firebase Cloud Messaging (FCM) Service
///
/// Handles push notifications for:
/// - Chat messages (when app is in background/terminated)
/// - System notifications
///
/// Features:
/// - Background notification handling
/// - Foreground notification display
/// - Token management and syncing to Firestore
/// - Custom notification channels for different types
class FCMService {
  static final FCMService _instance = FCMService._internal();
  factory FCMService() => _instance;
  FCMService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  String? _fcmToken;
  String? get fcmToken => _fcmToken;

  bool _initialized = false;

  /// Initialize FCM service
  ///
  /// Call this once during app startup
  Future<void> initialize() async {
    if (_initialized) {
      appLogger.w('FCM already initialized');
      return;
    }

    try {
      appLogger.i('🔔 Initializing FCM service...');

      // Request notification permissions (iOS/web)
      await _requestPermissions();

      // Initialize local notifications
      await _initializeLocalNotifications();

      // Get and store FCM token
      await _retrieveToken();

      // Listen to token refresh
      _messaging.onTokenRefresh.listen(_onTokenRefresh);

      // Handle foreground messages
      FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

      // Handle notification taps when app is in background
      FirebaseMessaging.onMessageOpenedApp.listen(_handleNotificationTap);

      // Check if app was opened from a terminated state via notification
      final RemoteMessage? initialMessage = await _messaging
          .getInitialMessage();
      if (initialMessage != null) {
        _handleNotificationTap(initialMessage);
      }

      _initialized = true;
      appLogger.i('✅ FCM service initialized successfully');
    } catch (e, stackTrace) {
      appLogger.e(
        'FCM initialization failed',
        error: e,
        stackTrace: stackTrace,
      );
      // Don't throw - allow app to continue without FCM
    }
  }

  /// Request notification permissions
  Future<void> _requestPermissions() async {
    try {
      final settings = await _messaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );

      appLogger.i(
        'Notification permission status: ${settings.authorizationStatus}',
      );

      if (settings.authorizationStatus == AuthorizationStatus.authorized) {
        appLogger.i('✅ Notification permissions granted');
      } else if (settings.authorizationStatus ==
          AuthorizationStatus.provisional) {
        appLogger.i('✅ Provisional notification permissions granted');
      } else {
        appLogger.w('⚠️ Notification permissions denied');
      }
    } catch (e) {
      appLogger.e('Failed to request permissions', error: e);
    }
  }

  /// Initialize local notifications for foreground display
  Future<void> _initializeLocalNotifications() async {
    try {
      const androidSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const iosSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initSettings = InitializationSettings(
        android: androidSettings,
        iOS: iosSettings,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onLocalNotificationTap,
      );

      // Create notification channels (Android)
      await _createNotificationChannels();

      appLogger.i('✅ Local notifications initialized');
    } catch (e) {
      appLogger.e('Failed to initialize local notifications', error: e);
    }
  }

  /// Create notification channels for different types
  Future<void> _createNotificationChannels() async {
    try {
      // Chat Messages channel
      const chatMessagesChannel = AndroidNotificationChannel(
        'chat_messages',
        'Chat Messages',
        description: 'Notifications for new chat messages',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      );

      // Messages channel (legacy - keeping for compatibility)
      const messagesChannel = AndroidNotificationChannel(
        'messages',
        'Messages',
        description: 'Notifications for new chat messages',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      // Announcements channel
      const announcementsChannel = AndroidNotificationChannel(
        'announcements',
        'Announcements',
        description: 'Platform announcements and updates',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      // ZealPoints channel
      const zealPointsChannel = AndroidNotificationChannel(
        'zealpoints',
        'ZealPoints',
        description: 'Notifications for ZealPoints rewards and updates',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
        enableLights: true,
      );

      // Bill Payments channel (for admin notifications)
      const billPaymentsChannel = AndroidNotificationChannel(
        'bill_payments',
        'Bill Payments',
        description: 'Notifications for bill payment transactions',
        importance: Importance.high,
        playSound: true,
        enableVibration: true,
      );

      // System channel
      const systemChannel = AndroidNotificationChannel(
        'system',
        'System',
        description: 'System notifications',
        importance: Importance.defaultImportance,
      );

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      await androidPlugin?.createNotificationChannel(chatMessagesChannel);
      await androidPlugin?.createNotificationChannel(messagesChannel);
      await androidPlugin?.createNotificationChannel(announcementsChannel);
      await androidPlugin?.createNotificationChannel(zealPointsChannel);
      await androidPlugin?.createNotificationChannel(billPaymentsChannel);
      await androidPlugin?.createNotificationChannel(systemChannel);

      appLogger.i('✅ Notification channels created');
    } catch (e) {
      appLogger.e('Failed to create notification channels', error: e);
    }
  }

  /// Retrieve FCM token
  Future<void> _retrieveToken() async {
    try {
      appLogger.i('🔑 [FCM] Requesting FCM token...');
      _fcmToken = await _messaging.getToken();
      if (_fcmToken != null) {
        appLogger.i(
          '✅ [FCM] FCM Token retrieved: ${_fcmToken!.substring(0, 20)}...',
        );
        await _saveTokenToFirestore(_fcmToken!);
      } else {
        appLogger.w('⚠️ [FCM] Failed to get FCM token - token is null');
      }
    } catch (e, stackTrace) {
      appLogger.e(
        '❌ [FCM] Failed to retrieve FCM token',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Save FCM token to Firestore
  Future<void> _saveTokenToFirestore(String token) async {
    try {
      appLogger.i('💾 [FCM] Saving token to Firestore...');
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        appLogger.w('⚠️ [FCM] No user logged in, skipping token save');
        return;
      }

      appLogger.i('💾 [FCM] Updating user document for user: ${user.uid}');
      // Save BOTH formats for backward compatibility:
      // - fcm_token (snake_case) for Cloud Functions
      // - fcmToken (camelCase) for other platform features
      await _firestore.collection('users').doc(user.uid).set({
        'fcm_token': token, // For Cloud Functions (snake_case)
        'fcmToken': token, // For other platform features (camelCase)
        'fcm_token_updated_at': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      appLogger.i(
        '✅ [FCM] FCM token saved to Firestore (both formats for compatibility)',
      );

      // Subscribe to 'admins' topic if user is an admin
      await _subscribeToAdminTopicIfNeeded(user.uid);
    } catch (e, stackTrace) {
      appLogger.e(
        '❌ [FCM] Failed to save FCM token to Firestore',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Subscribe to role-based topics (admins, merchants, regular_users, all_users)
  Future<void> _subscribeToAdminTopicIfNeeded(String userId) async {
    try {
      // Check if user is an admin
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();

      if (userData == null) {
        appLogger.w(
          '⚠️ [FCM] User document not found, skipping topic subscription',
        );
        return;
      }

      final isAdmin = userData['is_admin'] ?? false;
      final isMerchant = userData['is_merchant'] ?? false;

      // Subscribe to 'all_users' topic - everyone gets this
      appLogger.i('👥 [FCM] Subscribing to all_users topic...');
      await subscribeToTopic('all_users');
      appLogger.i('✅ [FCM] Subscribed to all_users topic');

      // Subscribe to role-specific topics
      if (isAdmin) {
        appLogger.i('👤 [FCM] User is admin, subscribing to admins topic...');
        await subscribeToTopic('admins');
        appLogger.i('✅ [FCM] Subscribed to admins topic');
      } else if (isMerchant) {
        appLogger.i(
          '🏪 [FCM] User is merchant, subscribing to merchants topic...',
        );
        await subscribeToTopic('merchants');
        appLogger.i('✅ [FCM] Subscribed to merchants topic');
      } else {
        // Regular user (not admin, not merchant)
        appLogger.i(
          '👤 [FCM] User is regular user, subscribing to regular_users topic...',
        );
        await subscribeToTopic('regular_users');
        appLogger.i('✅ [FCM] Subscribed to regular_users topic');
      }
    } catch (e) {
      appLogger.e('❌ [FCM] Failed to subscribe to role-based topics', error: e);
    }
  }

  /// Handle token refresh
  void _onTokenRefresh(String token) {
    appLogger.i('🔄 FCM token refreshed: $token');
    _fcmToken = token;
    _saveTokenToFirestore(token);
  }

  /// Handle foreground messages
  Future<void> _handleForegroundMessage(RemoteMessage message) async {
    appLogger.i('📬 Received foreground message: ${message.messageId}');
    appLogger.d('Data: ${message.data}');

    // Handle incoming call notifications (both HMS and Jitsi)
    if (message.data['type'] == 'call' ||
        message.data['type'] == 'incoming_call') {
      appLogger.i('📞 Incoming call in foreground');

      try {
        final callType = message.data['type'];
        final sdkType = message.data['sdkType'];
        appLogger.i('📞 [FCM-FOREGROUND] Call notification received');
        appLogger.i('📞 [FCM-FOREGROUND] Call type: $callType');
        appLogger.i('📞 [FCM-FOREGROUND] SDK type: $sdkType');

        // Check SDK type to determine which handler to use
        if (sdkType == 'livekit') {
          // LiveKit call
          appLogger.i('📞 [FCM-FOREGROUND] LiveKit call detected');
          await _handleLiveKitIncomingCall(message);
        } else if (message.data.containsKey('roomId') &&
            !message.data.containsKey('meetingId')) {
          // Jitsi call (has roomId, no meetingId)
          appLogger.i('📞 [FCM-FOREGROUND] Jitsi call detected');
          await _handleJitsiIncomingCall(message);
        } else {
          // HMS call (has meetingId) or legacy call
          appLogger.i('📞 [FCM-FOREGROUND] HMS/Legacy call detected');
          await _handleHMSIncomingCall(message);
        }

        return; // Don't show regular notification for calls
      } catch (e, stackTrace) {
        appLogger.e(
          '❌ Error showing call in foreground',
          error: e,
          stackTrace: stackTrace,
        );
      }
    }

    // Check if this is a chat message notification
    if (message.data['type'] == 'chat_message') {
      final incomingConvId = message.data['conversation_id'] as String?;
      final activeConvId = ActiveConversationTracker.instance.getActiveConversation();
      
      appLogger.d('💬 Chat message notification check:');
      appLogger.d('   Incoming conversation: $incomingConvId');
      appLogger.d('   Active conversation: $activeConvId');
      
      if (incomingConvId != null && incomingConvId == activeConvId) {
        // User is already viewing this conversation - suppress notification
        appLogger.i('⚠️ [FCM] Suppressing notification - user is already in this chat');
        return; // Skip notification display
      }
    }

    // Display notification when app is in foreground (for non-call messages)
    await _showNotification(message);
  }

  /// Handle HMS incoming call
  Future<void> _handleHMSIncomingCall(RemoteMessage message) async {
    appLogger.i('📞 [FCM] Handling HMS incoming call');
    appLogger.i('📞 [FCM] callerName from FCM: ${message.data['callerName']}');
    appLogger.i(
      '📞 [FCM] callerPhone from FCM: ${message.data['callerPhone']}',
    );

    String callerName = message.data['callerName'] as String;
    final callerPhone = message.data['callerPhone'] as String?;

    // Try to get contact name from device contacts
    if (callerPhone != null && callerPhone.isNotEmpty) {
      // Ensure contacts are initialized
      if (!ContactsService.instance.isInitialized) {
        appLogger.d(
          '⚠️ Contacts not initialized for call, attempting to initialize...',
        );
        await ContactsService.instance.initialize();
      }

      // Try to get contact name
      final contactName = ContactsService.instance.getContactName(callerPhone);

      if (contactName != null) {
        // Use contact name from device
        callerName = contactName;
        appLogger.i('✅ Using contact name for call: $contactName');
      } else {
        // Fallback to phone number if not in contacts
        callerName = callerPhone;
        appLogger.i('ℹ️ Contact not found, using phone number: $callerPhone');
      }
    }

    await JitsiCallHandler().showIncomingCall(
      callId: message.data['callId'] as String,
      callerName: callerName,
      callType: message.data['callType'] as String,
      callerId: message.data['callerId'] as String,
      callerAvatar: message.data['callerAvatar'] as String?,
      roomId:
          message.data['meetingId']
              as String, // Jitsi room ID (stored as meetingId in FCM data)
      jwtToken: message.data['authToken'] as String,
    );

    appLogger.i('✅ Jitsi call UI shown in foreground');
  }

  /// Handle LiveKit incoming call
  Future<void> _handleLiveKitIncomingCall(RemoteMessage message) async {
    appLogger.i('📞 [FCM] Handling LiveKit incoming call');
    appLogger.i('📞 [FCM] callerName from FCM: ${message.data['callerName']}');
    appLogger.i(
      '📞 [FCM] callerPhone from FCM: ${message.data['callerPhone']}',
    );
    appLogger.i('📞 [FCM] Data: ${message.data}');

    final callId = message.data['callId'] as String;
    final callerId = message.data['callerId'] as String;
    String callerName = message.data['callerName'] as String? ?? 'Unknown';
    final callerPhone = message.data['callerPhone'] as String?;
    final callType = message.data['callType'] as String? ?? 'audio';
    final roomName = message.data['roomName'] as String?;

    // Try to get contact name from device contacts
    if (callerPhone != null && callerPhone.isNotEmpty) {
      // Ensure contacts are initialized
      if (!ContactsService.instance.isInitialized) {
        appLogger.d(
          '⚠️ Contacts not initialized for call, attempting to initialize...',
        );
        await ContactsService.instance.initialize();
      }

      // Try to get contact name
      final contactName = ContactsService.instance.getContactName(callerPhone);

      if (contactName != null) {
        // Use contact name from device
        callerName = contactName;
        appLogger.i('✅ Using contact name for call: $contactName');
      } else {
        // Fallback to phone number if not in contacts
        callerName = callerPhone;
        appLogger.i('ℹ️ Contact not found, using phone number: $callerPhone');
      }
    }

    // Fetch call details from Firestore for avatar
    String? callerAvatar;
    try {
      final callDoc = await FirebaseFirestore.instance
          .collection('calls')
          .doc(callId)
          .get();

      if (callDoc.exists) {
        final data = callDoc.data()!;
        callerAvatar = data['initiatorAvatar'] as String?;
      }
    } catch (e) {
      appLogger.e('Error fetching call details', error: e);
    }

    // Show native incoming call UI using flutter_callkit_incoming
    await JitsiCallHandler().showIncomingCall(
      callId: callId,
      callerName:
          callerName, // This will now be contact name, phone number, or fallback name
      callType: callType,
      callerId: callerId,
      callerAvatar: callerAvatar,
      roomId: roomName ?? '', // Use roomName for LiveKit
      jwtToken: '', // Token will be generated when user accepts
    );

    appLogger.i('✅ LiveKit native call UI shown with name: $callerName');
  }

  /// Handle Jitsi incoming call
  Future<void> _handleJitsiIncomingCall(RemoteMessage message) async {
    appLogger.i('📞 [FCM] Handling Jitsi incoming call');
    appLogger.i(
      '📞 [FCM] initiatorName from FCM: ${message.data['initiatorName']}',
    );

    final callId = message.data['callId'] as String;

    // Navigate to LiveKit incoming call screen (legacy Jitsi redirects to LiveKit)
    Future.delayed(const Duration(milliseconds: 300), () async {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        appLogger.i(
          '✅ Redirecting legacy Jitsi call to LiveKit incoming call screen',
        );

        try {
          // Fetch call details from Firestore
          final callDoc = await FirebaseFirestore.instance
              .collection('calls')
              .doc(callId)
              .get();

          if (callDoc.exists && context.mounted) {
            final data = callDoc.data()!;
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) => IncomingCallScreen(
                  callId: callId,
                  callerName: data['initiatorName'] ?? 'Unknown',
                  callerAvatar: data['initiatorAvatar'],
                  callType: data['type'] ?? 'video',
                ),
              ),
            );
          }
        } catch (e) {
          appLogger.e('Error fetching call details', error: e);
        }
      } else {
        appLogger.e('❌ Navigator context not available for call');
      }
    });

    appLogger.i('✅ Call screen navigation initiated');
  }

  /// Show local notification
  Future<void> _showNotification(RemoteMessage message) async {
    try {
      final notification = message.notification;
      if (notification == null) return;

      // Determine channel based on message type
      String channelId = 'system';
      String channelName = 'System';

      final messageType = message.data['type'];

      if (messageType == 'chat_message') {
        channelId = 'chat_messages';
        channelName = 'Chat Messages';
      } else if (messageType == 'message' || messageType == 'chat') {
        channelId = 'messages';
        channelName = 'Messages';
      } else if (messageType == 'announcement') {
        channelId = 'announcements';
        channelName = 'Announcements';
      } else if (messageType == 'zealpoint_gifted' ||
          messageType == 'zealpoint_revoked') {
        channelId = 'zealpoints';
        channelName = 'ZealPoints';
      } else if (messageType == 'bill_payment_completed') {
        channelId = 'bill_payments';
        channelName = 'Bill Payments';
      }

      // Replace notification title with contact name if available (WhatsApp-style)
      String displayTitle = notification.title ?? '';

      if (messageType == 'chat_message' &&
          message.data.containsKey('sender_phone')) {
        final senderPhone = message.data['sender_phone'] as String?;
        final senderName = message.data['sender_name'] as String?;

        appLogger.d(
          '📱 Checking contact for phone: $senderPhone, name: $senderName',
        );

        if (senderPhone != null && senderPhone.isNotEmpty) {
          // Ensure contacts are initialized
          if (!ContactsService.instance.isInitialized) {
            appLogger.d(
              '⚠️ Contacts not initialized, attempting to initialize...',
            );
            await ContactsService.instance.initialize();
          }

          // Try to get contact name
          final contactName = ContactsService.instance.getContactName(
            senderPhone,
          );

          if (contactName != null) {
            // Replace with contact name
            if (displayTitle.contains(' in ')) {
              // Group chat: "Original Name in GroupName" -> "Contact Name in GroupName"
              final parts = displayTitle.split(' in ');
              if (parts.length == 2) {
                displayTitle = '$contactName in ${parts[1]}';
                appLogger.i(
                  '✅ Using contact name for group: $contactName (was: $senderName)',
                );
              }
            } else {
              // Direct chat: just use contact name
              displayTitle = contactName;
              appLogger.i(
                '✅ Using contact name: $contactName (was: $senderName)',
              );
            }
          } else {
            appLogger.w(
              '⚠️ No contact found for $senderPhone (${ContactsService.instance.cachedContactsCount} contacts cached), using: $senderName',
            );
          }
        }
      }

      // Handle image for foreground notifications (especially announcements)
      BigPictureStyleInformation? bigPictureStyle;
      final imageUrl = message.data['image_url'] as String?;

      if (imageUrl != null && imageUrl.isNotEmpty) {
        try {
          appLogger.d('📸 Downloading image for notification: $imageUrl');
          final response = await http.get(Uri.parse(imageUrl));

          if (response.statusCode == 200) {
            final byteArray = response.bodyBytes;
            bigPictureStyle = BigPictureStyleInformation(
              ByteArrayAndroidBitmap(byteArray),
              largeIcon: ByteArrayAndroidBitmap(byteArray),
              contentTitle: displayTitle,
              summaryText: notification.body,
            );
            appLogger.i('✅ Image downloaded successfully for notification');
          } else {
            appLogger.w(
              '⚠️ Failed to download image: HTTP ${response.statusCode}',
            );
          }
        } catch (e) {
          appLogger.e('❌ Error downloading notification image: $e');
        }
      }

      // Create notification details with reply action for chat messages
      AndroidNotificationDetails androidDetails;
      
      if (messageType == 'chat_message') {
        // Add inline reply action for chat messages
        final conversationId = message.data['conversation_id'] as String?;
        
        androidDetails = AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: notification.body,
          importance: Importance.high,
          priority: Priority.high,
          ticker: displayTitle,
          styleInformation: bigPictureStyle, // Add image style if available
          actions: conversationId != null ? [
            AndroidNotificationAction(
              'reply',
              'Reply',
              icon: const DrawableResourceAndroidIcon('ic_reply'),
              inputs: [
                AndroidNotificationActionInput(
                  label: 'Reply to $displayTitle',
                ),
              ],
            ),
          ] : null,
        );
      } else {
        // No reply action for non-chat notifications
        androidDetails = AndroidNotificationDetails(
          channelId,
          channelName,
          channelDescription: notification.body,
          importance: Importance.high,
          priority: Priority.high,
          ticker: displayTitle,
          styleInformation: bigPictureStyle,
        );
      }

      const iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await _localNotifications.show(
        id: message.hashCode,
        title: displayTitle,
        body: notification.body,
        notificationDetails: details,
        payload: message.data.toString(),
      );

      appLogger.i('✅ Local notification displayed');
    } catch (e) {
      appLogger.e('Failed to show notification', error: e);
    }
  }

  /// Handle notification tap (from background/terminated state)
  void _handleNotificationTap(RemoteMessage message) {
    appLogger.i('========================================');
    appLogger.i('👆 NOTIFICATION TAPPED');
    appLogger.i('========================================');
    appLogger.i('Message ID: ${message.messageId}');
    appLogger.i('Notification Title: ${message.notification?.title}');
    appLogger.i('Notification Body: ${message.notification?.body}');
    appLogger.i('Data Keys: ${message.data.keys.join(", ")}');
    appLogger.i('Full Data: ${message.data}');
    appLogger.i('========================================');

    final type = message.data['type'];
    appLogger.i('📋 Notification type: $type');

    // Handle incoming call notifications
    if (type == 'incoming_call') {
      appLogger.i('📞 Incoming call notification tapped');
      final callId = message.data['callId'];
      final sdkType =
          message.data['sdkType'] ??
          'jitsi'; // Default to jitsi for backward compatibility

      if (callId != null && callId.isNotEmpty) {
        if (sdkType == 'livekit') {
          appLogger.i(
            '✅ Valid LiveKit call ID, navigating to incoming call screen...',
          );
          _navigateToLiveKitIncomingCall(message.data);
        } else {
          appLogger.i(
            '✅ Valid call ID, navigating to Jitsi incoming call screen...',
          );
          _navigateToJitsiIncomingCall(callId);
        }
      } else {
        appLogger.e('❌ Call ID is null or empty!');
      }
    }
    // Handle chat message notifications
    else if (type == 'chat_message') {
      final conversationId = message.data['conversation_id'];
      appLogger.i('💬 Chat message notification');
      appLogger.i('   Conversation ID: $conversationId');

      if (conversationId != null && conversationId.isNotEmpty) {
        appLogger.i('✅ Valid conversation ID, navigating...');
        _navigateToChat(conversationId);
      } else {
        appLogger.e('❌ Conversation ID is null or empty!');
      }
    } else if (type == 'message' || type == 'chat') {
      final chatId = message.data['chat_id'] ?? message.data['conversation_id'];
      appLogger.i('💬 Legacy message notification');
      appLogger.i('   Chat ID: $chatId');

      if (chatId != null && chatId.isNotEmpty) {
        appLogger.i('✅ Valid chat ID, navigating...');
        _navigateToChat(chatId);
      } else {
        appLogger.e('❌ Chat ID is null or empty!');
      }
    } else if (type == 'announcement') {
      final announcementId = message.data['announcement_id'];
      appLogger.i('📢 Announcement tapped: $announcementId');
      _navigateToAnnouncement(announcementId);
    } else if (type == 'zealpoint_gifted' || type == 'zealpoint_revoked') {
      appLogger.i('⭐ ZealPoints notification tapped: $type');
      _navigateToZealPoints();
    } else if (type == 'bill_payment_completed') {
      appLogger.i('💳 Bill payment notification tapped');
      _navigateToAdminDashboard();
    } else {
      appLogger.w('⚠️ Unknown notification type: $type');
      appLogger.i('📊 Available data: ${message.data}');
    }
  }

  /// Navigate to LiveKit incoming call screen
  void _navigateToLiveKitIncomingCall(Map<String, dynamic> data) {
    try {
      final callId = data['callId'];
      final callerName = data['callerName'] ?? 'Unknown';
      final callerAvatar = data['callerAvatar'];
      final callType = data['callType'] ?? 'video'; // 'audio' or 'video'

      appLogger.i(
        '🚀 Attempting to navigate to LiveKit incoming call: $callId',
      );

      // Use multiple delays to ensure app is fully initialized
      Future.delayed(const Duration(milliseconds: 300), () {
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          _doNavigateToLiveKitCall(
            context,
            callId,
            callerName,
            callerAvatar,
            callType,
          );
        } else {
          appLogger.w('⚠️ Context not ready at 300ms, retrying...');

          // Retry after 1 second
          Future.delayed(const Duration(milliseconds: 700), () {
            final retryContext = navigatorKey.currentContext;
            if (retryContext != null && retryContext.mounted) {
              _doNavigateToLiveKitCall(
                retryContext,
                callId,
                callerName,
                callerAvatar,
                callType,
              );
            } else {
              appLogger.w('⚠️ Context not ready at 1000ms, final retry...');

              // Final retry after 2 seconds
              Future.delayed(const Duration(milliseconds: 1000), () {
                final finalContext = navigatorKey.currentContext;
                if (finalContext != null && finalContext.mounted) {
                  _doNavigateToLiveKitCall(
                    finalContext,
                    callId,
                    callerName,
                    callerAvatar,
                    callType,
                  );
                } else {
                  appLogger.e(
                    '❌ Navigator context never became available for LiveKit call',
                  );
                }
              });
            }
          });
        }
      });
    } catch (e, stackTrace) {
      appLogger.e(
        'Failed to navigate to LiveKit call',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Actually perform the LiveKit call navigation
  void _doNavigateToLiveKitCall(
    BuildContext context,
    String callId,
    String callerName,
    String? callerAvatar,
    String callType,
  ) {
    try {
      appLogger.i(
        '✅ Context is ready, navigating to LiveKit incoming call: $callId',
      );

      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => IncomingCallScreen(
            callId: callId,
            callerName: callerName,
            callerAvatar: callerAvatar,
            callType: callType,
          ),
        ),
      );

      appLogger.i('🎯 LiveKit call navigation executed successfully');
    } catch (e, stackTrace) {
      appLogger.e(
        '❌ LiveKit call navigation failed',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Navigate to Jitsi incoming call screen (legacy - now redirects to LiveKit)
  void _navigateToJitsiIncomingCall(String callId) {
    try {
      appLogger.i(
        '🚀 Legacy Jitsi call detected, redirecting to LiveKit incoming call: $callId',
      );

      // Redirect to LiveKit incoming call screen
      Future.delayed(const Duration(milliseconds: 300), () async {
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          // Fetch call details from Firestore
          try {
            final callDoc = await FirebaseFirestore.instance
                .collection('calls')
                .doc(callId)
                .get();

            if (callDoc.exists) {
              final data = callDoc.data()!;
              _doNavigateToLiveKitCall(
                context,
                callId,
                data['initiatorName'] ?? 'Unknown',
                data['initiatorAvatar'],
                data['type'] ?? 'video',
              );
            }
          } catch (e) {
            appLogger.e('Failed to fetch call details', error: e);
          }
        }
      });
    } catch (e, stackTrace) {
      appLogger.e(
        'Failed to navigate to Jitsi call',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Navigate to chat conversation screen
  void _navigateToChat(String conversationId) {
    try {
      appLogger.i('🚀 Attempting to navigate to chat: $conversationId');

      // Use multiple delays to ensure app is fully initialized
      // First check after 300ms
      Future.delayed(const Duration(milliseconds: 300), () {
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          _doNavigateToChat(context, conversationId);
        } else {
          appLogger.w('⚠️ Context not ready at 300ms, retrying...');

          // Retry after 1 second
          Future.delayed(const Duration(milliseconds: 700), () {
            final retryContext = navigatorKey.currentContext;
            if (retryContext != null && retryContext.mounted) {
              _doNavigateToChat(retryContext, conversationId);
            } else {
              appLogger.w('⚠️ Context not ready at 1000ms, final retry...');

              // Final retry after 2 seconds
              Future.delayed(const Duration(milliseconds: 1000), () {
                final finalContext = navigatorKey.currentContext;
                if (finalContext != null && finalContext.mounted) {
                  _doNavigateToChat(finalContext, conversationId);
                } else {
                  appLogger.e('❌ Navigator context never became available');
                }
              });
            }
          });
        }
      });
    } catch (e, stackTrace) {
      appLogger.e(
        'Failed to navigate to chat',
        error: e,
        stackTrace: stackTrace,
      );
    }
  }

  /// Actually perform the navigation
  void _doNavigateToChat(BuildContext context, String conversationId) {
    try {
      appLogger.i('✅ Context is ready, navigating to: /chats/$conversationId');

      // Use go instead of push to replace entire navigation stack
      context.go('/chats/$conversationId');

      appLogger.i('🎯 Navigation command executed successfully');
    } catch (e, stackTrace) {
      appLogger.e('❌ Navigation failed', error: e, stackTrace: stackTrace);

      // Fallback: Try to navigate to chats list at least
      try {
        appLogger.i('🔄 Attempting fallback navigation to /chats');
        context.go('/chats');
      } catch (fallbackError) {
        appLogger.e('❌ Fallback navigation also failed', error: fallbackError);
      }
    }
  }

  /// Navigate to announcement
  void _navigateToAnnouncement(String? announcementId) {
    try {
      Future.delayed(const Duration(milliseconds: 500), () {
        try {
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            appLogger.i('✅ Navigating to announcements');
            // Navigate to announcements screen
            context.go('/announcements');
          } else {
            appLogger.w(
              '⚠️ Navigator context not available for announcement navigation',
            );
          }
        } catch (e) {
          appLogger.e('Failed to navigate to announcement', error: e);
        }
      });
    } catch (e) {
      appLogger.e('Failed to navigate to announcement', error: e);
    }
  }

  /// Handle local notification tap
  void _onLocalNotificationTap(NotificationResponse response) {
    appLogger.i('👆 Local notification tapped');
    appLogger.i('   Payload: ${response.payload}');
    appLogger.i('   Action ID: ${response.actionId}');
    appLogger.i('   Input: ${response.input}');

    // Handle reply action from inline notification
    if (response.actionId == 'reply') {
      final replyText = response.input;
      
      if (replyText != null && replyText.isNotEmpty) {
        appLogger.i('💬 Reply action triggered with text: $replyText');
        
        // Extract conversation ID from payload
        // Payload format: "{type: chat_message, conversation_id: xxx, ...}"
        try {
          final payload = response.payload;
          if (payload != null && payload.contains('conversation_id')) {
            // Simple regex to extract conversation_id value
            final regex = RegExp(r'conversation_id:\s*([^,}]+)');
            final match = regex.firstMatch(payload);
            
            if (match != null) {
              final conversationId = match.group(1)?.trim();
              appLogger.i('   Extracted conversation ID: $conversationId');
              
              if (conversationId != null && conversationId.isNotEmpty) {
                // Send the reply via NotificationReplyHandler
                NotificationReplyHandler.instance.sendReply(
                  conversationId: conversationId,
                  replyText: replyText,
                );
                return;
              }
            }
          }
          
          appLogger.e('❌ Failed to extract conversation ID from payload');
        } catch (e) {
          appLogger.e('❌ Error handling reply action', error: e);
        }
      } else {
        appLogger.w('⚠️ Reply action triggered but input is empty');
      }
      return;
    }

    // Parse payload for normal notification tap (not reply action)
    if (response.payload != null) {
      try {
        // Payload might be in format: "chat:conversationId" or "announcement:id"
        final parts = response.payload!.split(':');
        if (parts.length >= 2) {
          final type = parts[0];
          final id = parts[1];

          if (type == 'chat') {
            _navigateToChat(id);
          } else if (type == 'announcement') {
            _navigateToAnnouncement(id);
          }
        }
      } catch (e) {
        appLogger.e('Failed to parse notification payload', error: e);
      }
    }
  }

  /// Navigate to ZealPoints screen
  void _navigateToZealPoints() {
    try {
      Future.delayed(const Duration(milliseconds: 500), () {
        try {
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            appLogger.i('✅ Navigating to ZealPoints');
            context.go('/zealpoints');
          } else {
            appLogger.w(
              '⚠️ Navigator context not available for ZealPoints navigation',
            );
          }
        } catch (e) {
          appLogger.e('Failed to navigate to ZealPoints', error: e);
        }
      });
    } catch (e) {
      appLogger.e('Failed to navigate to ZealPoints', error: e);
    }
  }

  /// Navigate to admin dashboard
  void _navigateToAdminDashboard() {
    try {
      Future.delayed(const Duration(milliseconds: 500), () {
        try {
          final context = navigatorKey.currentContext;
          if (context != null && context.mounted) {
            appLogger.i('✅ Navigating to admin dashboard');
            context.go('/admin');
          } else {
            appLogger.w(
              '⚠️ Navigator context not available for admin navigation',
            );
          }
        } catch (e) {
          appLogger.e('Failed to navigate to admin dashboard', error: e);
        }
      });
    } catch (e) {
      appLogger.e('Failed to navigate to admin dashboard', error: e);
    }
  }

  /// Subscribe to topic
  Future<void> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      appLogger.i('✅ Subscribed to topic: $topic');
    } catch (e) {
      appLogger.e('Failed to subscribe to topic: $topic', error: e);
    }
  }

  /// Unsubscribe from topic
  Future<void> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      appLogger.i('✅ Unsubscribed from topic: $topic');
    } catch (e) {
      appLogger.e('Failed to unsubscribe from topic: $topic', error: e);
    }
  }

  /// Send FCM notification to a topic via Cloud Function
  /// This writes to fcm_topic_notifications collection which triggers the Cloud Function
  Future<void> sendToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      final notificationData = {
        'topic': topic,
        'title': title,
        'body': body,
        'data': data ?? {},
        'created_at': FieldValue.serverTimestamp(),
      };

      await _firestore
          .collection('fcm_topic_notifications')
          .add(notificationData);
      appLogger.i('✅ Queued topic notification for: $topic');
    } catch (e) {
      appLogger.e('Failed to queue topic notification', error: e);
      rethrow;
    }
  }

  /// Re-subscribe to role-based topics (useful after role changes)
  Future<void> resubscribeToRoleTopics() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        appLogger.w(
          '⚠️ [FCM] No user logged in, skipping topic re-subscription',
        );
        return;
      }

      appLogger.i('🔄 [FCM] Re-subscribing to role-based topics...');
      await _subscribeToAdminTopicIfNeeded(user.uid);
      appLogger.i('✅ [FCM] Re-subscribed to role-based topics');
    } catch (e) {
      appLogger.e(
        '❌ [FCM] Failed to re-subscribe to role-based topics',
        error: e,
      );
    }
  }

  /// Manually update admin topic subscription based on current user role
  /// Call this when user role changes
  Future<void> updateAdminTopicSubscription() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        appLogger.w('⚠️ [FCM] No user logged in');
        return;
      }

      await _subscribeToAdminTopicIfNeeded(user.uid);
    } catch (e) {
      appLogger.e(
        '❌ [FCM] Failed to update admin topic subscription',
        error: e,
      );
    }
  }

  /// Delete FCM token
  Future<void> deleteToken() async {
    try {
      await _messaging.deleteToken();
      _fcmToken = null;
      appLogger.i('✅ FCM token deleted');
    } catch (e) {
      appLogger.e('Failed to delete FCM token', error: e);
    }
  }
}

/// Background message handler
///
/// Must be a top-level function (not inside a class)
/// This handler runs EVEN WHEN THE APP IS CLOSED or in the background
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  appLogger.i('🔔 Background message received: ${message.messageId}');
  appLogger.d('Title: ${message.notification?.title}');
  appLogger.d('Body: ${message.notification?.body}');
  appLogger.d('Data: ${message.data}');

  final type = message.data['type'];

  // Handle different notification types
  if (type == 'incoming_call') {
    appLogger.i('📞 Jitsi incoming call notification in background');
    final callId = message.data['callId'];
    final initiatorName = message.data['initiatorName'];
    final callType = message.data['callType'];

    appLogger.i('  Call ID: $callId');
    appLogger.i('  From: $initiatorName');
    appLogger.i('  Type: $callType');

    // The notification will be shown by the system
    // When tapped, _handleNotificationTap will navigate to JitsiIncomingCallScreen
  } else if (type == 'chat_message') {
    appLogger.i('💬 Chat message notification in background');
    final conversationId = message.data['conversation_id'];
    final messageId = message.data['message_id'];
    final senderName = message.data['sender_name'];

    appLogger.i('  Conversation: $conversationId');
    appLogger.i('  Message: $messageId');
    appLogger.i('  From: $senderName');

    // The app will sync messages when opened
  } else if (type == 'message' || type == 'chat') {
    appLogger.i('💬 Chat message in background');
    // The app will sync messages when opened
  } else if (type == 'announcement') {
    appLogger.i('📢 Announcement received in background');
    final announcementId = message.data['announcement_id'];
    final title = message.notification?.title ?? 'New Announcement';
    final body = message.notification?.body ?? '';

    appLogger.i('  Announcement ID: $announcementId');
    appLogger.i('  Title: $title');
    appLogger.i('  Body: $body');
  } else {
    appLogger.i('🔔 Generic notification in background');
  }
}
