import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';

/// FCM Notification Sender
/// 
/// Helper service to send FCM push notifications to users.
/// This works alongside the existing NotificationService to ensure
/// users receive notifications even when the app is in background/terminated.
/// 
/// Note: Actual FCM sending happens on the backend via Cloud Functions
/// or admin SDK. This service triggers those backend functions.
class FCMNotificationSender {
  static final FCMNotificationSender _instance =
      FCMNotificationSender._internal();
  factory FCMNotificationSender() => _instance;
  FCMNotificationSender._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Send FCM notification to a specific user
  /// 
  /// This creates a document in a special Firestore collection that triggers
  /// a Cloud Function to send the actual FCM notification.
  /// 
  /// Parameters:
  /// - [userId]: Target user ID
  /// - [title]: Notification title
  /// - [body]: Notification body
  /// - [type]: Notification type (message, call, system, etc.)
  /// - [data]: Additional data payload
  Future<void> sendToUser({
    required String userId,
    required String title,
    required String body,
    String type = 'message',
    Map<String, dynamic>? data,
  }) async {
    try {
      print('📤 [DEBUG-FCM] sendToUser() called');
      print('📤 [DEBUG-FCM] User ID: $userId');
      print('📤 [DEBUG-FCM] Title: $title');
      print('📤 [DEBUG-FCM] Body: $body');
      print('📤 [DEBUG-FCM] Type: $type');
      print('📤 [DEBUG-FCM] Data: $data');
      
      appLogger.i('📤 Sending FCM notification to user: $userId');

      // Get user's FCM token from Firestore (check both formats for compatibility)
      print('📤 [DEBUG-FCM] Fetching FCM token for user from Firestore...');
      final userDoc = await _firestore.collection('users').doc(userId).get();
      final userData = userDoc.data();
      
      // Try snake_case first (new format), then camelCase (old format)
      final fcmToken = (userData?['fcm_token'] as String?) ?? (userData?['fcmToken'] as String?);

      if (fcmToken == null || fcmToken.isEmpty) {
        print('❌ [DEBUG-FCM] User has NO FCM token!');
        print('❌ [DEBUG-FCM] User data: ${userDoc.data()}');
        appLogger.w('⚠️ User $userId has no FCM token, skipping push notification');
        return;
      }

      print('✅ [DEBUG-FCM] FCM token found: ${fcmToken.substring(0, 20)}...');

      // Create a notification request document
      // This will be picked up by a Cloud Function that sends the actual FCM
      final notificationData = {
        'user_id': userId,
        'fcm_token': fcmToken,
        'title': title,
        'body': body,
        'type': type,
        'data': data ?? {},
        'status': 'pending',
        'created_at': FieldValue.serverTimestamp(),
      };
      
      print('📤 [DEBUG-FCM] Creating notification document in fcm_notifications collection...');
      print('📤 [DEBUG-FCM] Notification data: $notificationData');
      
      final docRef = await _firestore.collection('fcm_notifications').add(notificationData);
      
      print('✅ [DEBUG-FCM] FCM notification document created: ${docRef.id}');
      print('✅ [DEBUG-FCM] Collection: fcm_notifications/${docRef.id}');
      print('✅ [DEBUG-FCM] Cloud Function should trigger now...');

      appLogger.i('✅ FCM notification request created for user: $userId');
    } catch (e, stackTrace) {
      print('❌ [DEBUG-FCM] Error sending FCM notification: $e');
      print('❌ [DEBUG-FCM] Stack trace: $stackTrace');
      appLogger.e('❌ Failed to send FCM notification',
          error: e, stackTrace: stackTrace);
      // Don't throw - allow the app to continue even if FCM fails
    }
  }

  /// Send FCM notification for a new chat message
  Future<void> sendChatMessageNotification({
    required String receiverId,
    required String senderName,
    required String messagePreview,
    required String chatId,
    required String senderId,
  }) async {
    await sendToUser(
      userId: receiverId,
      title: senderName,
      body: messagePreview,
      type: 'message',
      data: {
        'type': 'message',
        'chat_id': chatId,
        'sender_id': senderId,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send FCM notification for an incoming call
  Future<void> sendCallNotification({
    required String receiverId,
    required String callerName,
    required String callId,
    required String callerId,
    required String callType, // 'voice' or 'video'
  }) async {
    print('📤 [DEBUG-FCM] ═══════════════════════════════════════');
    print('📤 [DEBUG-FCM] sendCallNotification() called');
    print('📤 [DEBUG-FCM] Receiver ID: $receiverId');
    print('📤 [DEBUG-FCM] Caller Name: $callerName');
    print('📤 [DEBUG-FCM] Call ID: $callId');
    print('📤 [DEBUG-FCM] Caller ID: $callerId');
    print('📤 [DEBUG-FCM] Call Type: $callType');
    
    await sendToUser(
      userId: receiverId,
      title: 'Incoming ${callType == 'video' ? 'Video' : 'Voice'} Call',
      body: '$callerName is calling you',
      type: 'incoming_call',  // Changed from 'call' to 'incoming_call'
      data: {
        'type': 'incoming_call',  // Changed from 'call' to 'incoming_call'
        'call_id': callId,
        'caller_id': callerId,
        'caller_name': callerName,
        'call_type': callType,
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
    
    print('📤 [DEBUG-FCM] sendCallNotification() completed');
    print('📤 [DEBUG-FCM] ═══════════════════════════════════════');
  }

  /// Send FCM notification for a system message
  Future<void> sendSystemNotification({
    required String userId,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    await sendToUser(
      userId: userId,
      title: title,
      body: body,
      type: 'system',
      data: {
        ...?data,
        'type': 'system',
        'click_action': 'FLUTTER_NOTIFICATION_CLICK',
      },
    );
  }

  /// Send FCM notification to multiple users (topic or device group)
  Future<void> sendToMultipleUsers({
    required List<String> userIds,
    required String title,
    required String body,
    String type = 'system',
    Map<String, dynamic>? data,
  }) async {
    try {
      appLogger.i('📤 Sending FCM notification to ${userIds.length} users');

      // Send to each user individually
      for (final userId in userIds) {
        await sendToUser(
          userId: userId,
          title: title,
          body: body,
          type: type,
          data: data,
        );
      }

      appLogger.i('✅ FCM notifications sent to ${userIds.length} users');
    } catch (e, stackTrace) {
      appLogger.e('❌ Failed to send bulk FCM notifications',
          error: e, stackTrace: stackTrace);
    }
  }

  /// Send FCM notification to a topic
  /// 
  /// Useful for broadcasting announcements to all users subscribed to a topic
  Future<void> sendToTopic({
    required String topic,
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    try {
      appLogger.i('📤 FCMNotificationSender.sendToTopic() called');
      appLogger.i('  Topic: $topic');
      appLogger.i('  Title: $title');
      appLogger.i('  Body: $body');
      appLogger.i('  Data: $data');

      // Create a topic notification request
      final docData = {
        'topic': topic,
        'title': title,
        'body': body,
        'data': data ?? {},
        'status': 'pending',
        'created_at': FieldValue.serverTimestamp(),
      };

      appLogger.i('Writing to fcm_topic_notifications collection...');
      
      final docRef = await _firestore.collection('fcm_topic_notifications').add(docData);

      appLogger.i('✅ FCM topic notification request created');
      appLogger.i('  Document ID: ${docRef.id}');
      appLogger.i('  Collection: fcm_topic_notifications');
      appLogger.i('  Status: pending');
      appLogger.i('  Cloud Function should trigger now...');
    } catch (e, stackTrace) {
      appLogger.e('❌ Failed to send FCM topic notification',
          error: e, stackTrace: stackTrace);
      
      appLogger.e('');
      appLogger.e('🚨 COMMON ISSUE: Cloud Functions IAM Permission');
      appLogger.e('If you see "permission denied" or "mismatched-credential" in Cloud Functions logs:');
      appLogger.e('');
      appLogger.e('FIX: Grant FCM permission to Cloud Functions service account');
      appLogger.e('     See FCM_PERMISSION_FIX.md for step-by-step instructions');
      appLogger.e('');
      appLogger.e('Quick fix: https://console.cloud.google.com/iam-admin/iam');
      appLogger.e('Add role: Firebase Cloud Messaging API Admin');
      appLogger.e('To service account: {your-project}@appspot.gserviceaccount.com');
      
      // Re-throw so calling code knows it failed
      rethrow;
    }
  }
}
