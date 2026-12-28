import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../utils/logger.dart';

/// Handles direct replies from notifications
/// 
/// When user replies to a notification without opening the app,
/// this service sends the message to Firestore.
class NotificationReplyHandler {
  static final NotificationReplyHandler _instance = NotificationReplyHandler._internal();
  factory NotificationReplyHandler() => _instance;
  static NotificationReplyHandler get instance => _instance;
  
  NotificationReplyHandler._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Send a direct reply message from notification
  Future<bool> sendReply({
    required String conversationId,
    required String replyText,
  }) async {
    try {
      appLogger.i('📤 [NotificationReply] Sending direct reply...');
      appLogger.i('   Conversation: $conversationId');
      appLogger.i('   Text: $replyText');
      
      final currentUser = _auth.currentUser;
      if (currentUser == null) {
        appLogger.e('❌ [NotificationReply] Cannot send reply: user not logged in');
        return false;
      }
      
      // Send message to Firestore (same format as ChatService)
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .add({
        'sender_id': currentUser.uid,
        'type': 'text',
        'content': replyText,
        'created_at': FieldValue.serverTimestamp(),
        'deleted_at': null,
        'media_urls': [],
        'reply_to_id': null,
      });
      
      appLogger.i('✅ [NotificationReply] Direct reply sent successfully');
      return true;
      
    } catch (e, stackTrace) {
      appLogger.e(
        '❌ [NotificationReply] Failed to send direct reply',
        error: e,
        stackTrace: stackTrace,
      );
      return false;
    }
  }
}
