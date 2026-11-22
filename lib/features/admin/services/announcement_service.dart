import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/utils/logger.dart';
import '../../../core/services/fcm_notification_sender.dart';
import '../models/admin_models.dart';

/// Announcement Service
/// 
/// Handles creation and management of announcements with FCM push notifications.
/// When an announcement is created:
/// 1. Save announcement to Firestore
/// 2. Send FCM notifications to all users via topic subscription
/// 3. Track notification status in announcement document
class AnnouncementService {
  static final AnnouncementService _instance = AnnouncementService._internal();
  factory AnnouncementService() => _instance;
  AnnouncementService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FCMNotificationSender _fcmSender = FCMNotificationSender();

  /// Topic name for all platform announcements
  static const String announcementsTopic = 'announcements';
  
  /// Topic name for merchant announcements
  static const String merchantAnnouncementsTopic = 'announcements_merchants';
  
  /// Topic name for customer announcements
  static const String customerAnnouncementsTopic = 'announcements_customers';

  /// Create announcement and send FCM notifications
  /// 
  /// This creates an announcement and automatically sends FCM push notifications
  /// to all users subscribed to the appropriate topic.
  /// 
  /// Parameters:
  /// - [title]: Announcement title
  /// - [body]: Announcement body/content
  /// - [priority]: 'low', 'normal', or 'high'
  /// - [targetAudience]: 'all', 'customers', or 'merchants'
  /// - [isActive]: Whether announcement is immediately active
  /// - [imageUrl]: Optional announcement image
  /// - [startAt]: Optional start date/time
  /// - [endAt]: Optional end date/time
  /// - [sendNotification]: Whether to send FCM notifications (default: true)
  /// 
  /// Returns: Announcement ID
  Future<String> createAnnouncement({
    required String title,
    required String body,
    String priority = 'normal',
    String targetAudience = 'all',
    bool isActive = true,
    String? imageUrl,
    DateTime? startAt,
    DateTime? endAt,
    bool sendNotification = true,
  }) async {
    try {
      appLogger.i('🎯 Creating announcement: "$title"');
      
      final adminId = _auth.currentUser?.uid;
      if (adminId == null) {
        throw Exception('Not authenticated');
      }

      // Step 1: Create announcement document
      final announcementRef = _firestore.collection('system_announcements').doc();
      
      final announcementData = {
        'id': announcementRef.id,
        'title': title,
        'body': body,
        'image_url': imageUrl,
        'priority': priority,
        'target_audience': targetAudience,
        'is_active': isActive,
        'start_at': startAt,
        'end_at': endAt,
        'created_by': adminId,
        'created_at': FieldValue.serverTimestamp(),
        'notification_sent': false,
        'notification_sent_at': null,
        'notification_recipient_count': 0,
        'fcm_notification_id': null,
      };

      await announcementRef.set(announcementData);
      appLogger.i('✅ Announcement created with ID: ${announcementRef.id}');

      // Step 2: Send FCM notifications if active
      if (isActive && sendNotification) {
        appLogger.i('📤 Sending FCM notifications for announcement...');
        await _sendAnnouncementNotifications(
          announcementId: announcementRef.id,
          title: title,
          body: body,
          priority: priority,
          targetAudience: targetAudience,
        );
      }

      return announcementRef.id;
    } catch (e, stackTrace) {
      appLogger.e('Failed to create announcement',
          error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Create announcement with custom topic
  /// Allows admin to specify exact FCM topic
  Future<String> createAnnouncementWithCustomTopic({
    required String title,
    required String body,
    required String topic,
    String priority = 'normal',
    String targetAudience = 'all',
    bool isActive = true,
    String? imageUrl,
    DateTime? startAt,
    DateTime? endAt,
    bool sendNotification = true,
  }) async {
    try {
      appLogger.i('🎯 Creating announcement with custom topic: $topic');
      
      final adminId = _auth.currentUser?.uid;
      if (adminId == null) {
        throw Exception('Not authenticated');
      }

      // Create announcement
      final announcementRef = _firestore.collection('system_announcements').doc();
      
      final announcementData = {
        'id': announcementRef.id,
        'title': title,
        'body': body,
        'image_url': imageUrl,
        'priority': priority,
        'target_audience': targetAudience,
        'is_active': isActive,
        'start_at': startAt,
        'end_at': endAt,
        'created_by': adminId,
        'created_at': FieldValue.serverTimestamp(),
        'notification_sent': false,
        'notification_sent_at': null,
        'notification_recipient_count': 0,
        'fcm_notification_id': null,
        'custom_topic': topic, // Store custom topic
      };

      await announcementRef.set(announcementData);
      appLogger.i('✅ Announcement created with ID: ${announcementRef.id}');

      // Send FCM to custom topic
      if (isActive && sendNotification) {
        appLogger.i('📤 Sending FCM to custom topic: $topic');
        await _sendToCustomTopic(
          announcementId: announcementRef.id,
          title: title,
          body: body,
          priority: priority,
          topic: topic,
        );
      }

      return announcementRef.id;
    } catch (e, stackTrace) {
      appLogger.e('Failed to create announcement with custom topic',
          error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Send FCM to custom topic
  Future<void> _sendToCustomTopic({
    required String announcementId,
    required String title,
    required String body,
    required String priority,
    required String topic,
  }) async {
    try {
      String notificationTitle = title;
      if (priority == 'high') {
        notificationTitle = '🔴 $title';
      } else if (priority == 'low') {
        notificationTitle = '⚪ $title';
      }

      appLogger.i('Sending to topic: $topic');
      
      await _fcmSender.sendToTopic(
        topic: topic,
        title: notificationTitle,
        body: body,
        data: {
          'type': 'announcement',
          'announcement_id': announcementId,
          'priority': priority,
          'topic': topic,
          'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        },
      );

      appLogger.i('✅ FCM sent to custom topic: $topic');

      // Update announcement
      await _firestore
          .collection('system_announcements')
          .doc(announcementId)
          .update({
        'notification_sent': true,
        'notification_sent_at': FieldValue.serverTimestamp(),
        'fcm_notification_id': 'fcm_${DateTime.now().millisecondsSinceEpoch}',
      });
    } catch (e, stackTrace) {
      appLogger.e('Failed to send to custom topic',
          error: e, stackTrace: stackTrace);
    }
  }

  /// Send FCM notifications for an announcement
  /// 
  /// This sends notifications to users based on target audience:
  /// - 'all': Uses 'announcements' topic (all users must subscribe)
  /// - 'merchants': Uses 'announcements_merchants' topic
  /// - 'customers': Uses 'announcements_customers' topic
  /// 
  /// The notifications will be delivered even if the app is closed.
  Future<void> _sendAnnouncementNotifications({
    required String announcementId,
    required String title,
    required String body,
    required String priority,
    required String targetAudience,
  }) async {
    try {
      appLogger.i('📤 Starting FCM notification send...');
      appLogger.i('Announcement ID: $announcementId');
      
      // Determine topic based on target audience
      String topic = announcementsTopic;
      if (targetAudience == 'merchants') {
        topic = merchantAnnouncementsTopic;
      } else if (targetAudience == 'customers') {
        topic = customerAnnouncementsTopic;
      }

      appLogger.i('Target topic: $topic');
      
      // Create notification title with priority indicator
      String notificationTitle = title;
      if (priority == 'high') {
        notificationTitle = '🔴 $title';
      } else if (priority == 'low') {
        notificationTitle = '⚪ $title';
      }

      appLogger.i('Calling FCMNotificationSender...');
      
      // Send to topic
      await _fcmSender.sendToTopic(
        topic: topic,
        title: notificationTitle,
        body: body,
        data: {
          'type': 'announcement',
          'announcement_id': announcementId,
          'priority': priority,
          'target_audience': targetAudience,
          'click_action': 'FLUTTER_NOTIFICATION_CLICK',
        },
      );

      appLogger.i('✅ FCM notification request sent to topic: $topic');
      appLogger.i('Now updating announcement tracking...');

      // Step 3: Update announcement with notification tracking
      await _firestore
          .collection('system_announcements')
          .doc(announcementId)
          .update({
        'notification_sent': true,
        'notification_sent_at': FieldValue.serverTimestamp(),
        'fcm_notification_id': 'fcm_${DateTime.now().millisecondsSinceEpoch}',
      });

      appLogger.i('✅ Announcement notification tracking updated');
    } catch (e, stackTrace) {
      appLogger.e('Failed to send announcement notifications',
          error: e, stackTrace: stackTrace);
      // Don't throw - allow operation to continue even if FCM fails
    }
  }

  /// Resend notifications for an announcement
  /// 
  /// Useful if initial notification send failed
  Future<void> resendNotifications(String announcementId) async {
    try {
      appLogger.i('🔄 Resending notifications for announcement: $announcementId');

      // Get announcement
      final announcementDoc = await _firestore
          .collection('system_announcements')
          .doc(announcementId)
          .get();

      if (!announcementDoc.exists) {
        throw Exception('Announcement not found');
      }

      final data = announcementDoc.data() as Map<String, dynamic>;
      final announcement = Announcement.fromJson(data, announcementDoc.id);

      // Resend notifications
      await _sendAnnouncementNotifications(
        announcementId: announcementId,
        title: announcement.title,
        body: announcement.message,
        priority: 'high',
        targetAudience: announcement.recipients.toString().split('.').last,
      );

      appLogger.i('✅ Notifications resent for announcement: $announcementId');
    } catch (e, stackTrace) {
      appLogger.e('Failed to resend notifications', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Toggle announcement active status
  Future<void> toggleAnnouncement(String announcementId, bool isActive) async {
    try {
      appLogger.i('🔄 Toggling announcement: $announcementId to isActive: $isActive');

      await _firestore
          .collection('system_announcements')
          .doc(announcementId)
          .update({'is_active': isActive});

      appLogger.i('✅ Announcement toggled successfully');
    } catch (e, stackTrace) {
      appLogger.e('Failed to toggle announcement', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get single announcement
  Future<Announcement?> getAnnouncement(String announcementId) async {
    try {
      final doc = await _firestore
          .collection('system_announcements')
          .doc(announcementId)
          .get();

      if (!doc.exists) return null;

      return Announcement.fromJson(doc.data() as Map<String, dynamic>, doc.id);
    } catch (e) {
      appLogger.e('Failed to get announcement', error: e);
      return null;
    }
  }

  /// Listen to announcements stream
  Stream<List<Announcement>> listenToAnnouncements() {
    return _firestore
        .collection('system_announcements')
        .orderBy('created_at', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => Announcement.fromJson(
                doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  /// Delete announcement
  Future<void> deleteAnnouncement(String announcementId) async {
    try {
      appLogger.i('🗑️ Deleting announcement: $announcementId');

      await _firestore.collection('system_announcements').doc(announcementId).delete();

      appLogger.i('✅ Announcement deleted successfully');
    } catch (e, stackTrace) {
      appLogger.e('Failed to delete announcement', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get announcement topics for a user
  /// 
  /// Returns list of FCM topics a user should subscribe to based on their type
  static List<String> getTopicsForUser({
    required bool isMerchant,
    bool subscribeToAll = true,
  }) {
    final topics = <String>[];

    // All users get general announcements
    if (subscribeToAll) {
      topics.add(announcementsTopic);
    }

    // Add specific topics based on user type
    if (isMerchant) {
      topics.add(merchantAnnouncementsTopic);
    } else {
      topics.add(customerAnnouncementsTopic);
    }

    return topics;
  }
}
