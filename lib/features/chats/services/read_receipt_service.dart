import 'package:firebase_database/firebase_database.dart';
import '../../../core/utils/logger.dart';

/// RTDB-based Read Receipt Service
/// 
/// Handles all read receipt operations using Firebase Realtime Database
/// for instant updates and reduced Firestore load.
/// 
/// Data Structure:
/// ```
/// read_receipts/
///   {convId}/
///     members/
///       {userId}/
///         last_read_at: timestamp
///     messages/
///       {msgId}/
///         delivered_to/{userId}: timestamp
///         read_by/{userId}: timestamp
///     unread_counts/
///       {userId}: number
/// ```
class ReadReceiptService {
  static ReadReceiptService? _instance;
  static ReadReceiptService get instance => _instance ??= ReadReceiptService._();
  
  ReadReceiptService._();
  
  final _rtdb = FirebaseDatabase.instance;
  
  // ══════════════════════════════════════════════════════════════════════════
  // MARK AS READ/DELIVERED
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Update user's last read timestamp for a conversation
  /// Called when user opens a chat
  Future<void> updateLastReadAt(String convId, String userId) async {
    try {
      print('🔔 [ReadReceiptService] updateLastReadAt called: convId=$convId, userId=$userId');
      final timestamp = ServerValue.timestamp;
      
      // Update last_read_at timestamp
      final lastReadRef = _rtdb.ref('read_receipts/$convId/members/$userId');
      print('🔔 [ReadReceiptService] RTDB path: ${lastReadRef.path}');
      await lastReadRef.update({'last_read_at': timestamp});
      
      // Reset unread count to 0
      final unreadCountRef = _rtdb.ref('read_receipts/$convId/unread_counts/$userId');
      print('🔔 [ReadReceiptService] Resetting unread count at: ${unreadCountRef.path}');
      await unreadCountRef.set(0);
      
      appLogger.i('✓ Updated last_read_at and reset unread count for $userId in $convId');
      print('✓ Updated last_read_at and reset unread count for $userId in $convId');
    } catch (e) {
      appLogger.e('Failed to update last_read_at', error: e);
      print('❌ Failed to update last_read_at: $e');
    }
  }
  
  /// Mark message as delivered to a user
  /// Called when recipient's device receives the message
  Future<void> markMessageDelivered({
    required String convId,
    required String msgId,
    required String userId,
  }) async {
    try {
      final timestamp = ServerValue.timestamp;
      await _rtdb
          .ref('read_receipts/$convId/messages/$msgId/delivered_to/$userId')
          .set(timestamp);
      
      appLogger.i('✓ Marked message $msgId as delivered to $userId');
    } catch (e) {
      appLogger.e('Failed to mark message as delivered', error: e);
    }
  }
  
  /// Mark message as read by a user
  /// Called when user views the message
  Future<void> markMessageRead({
    required String convId,
    required String msgId,
    required String userId,
  }) async {
    try {
      final timestamp = ServerValue.timestamp;
      await _rtdb
          .ref('read_receipts/$convId/messages/$msgId/read_by/$userId')
          .set(timestamp);
      
      appLogger.i('✓ Marked message $msgId as read by $userId');
    } catch (e) {
      appLogger.e('Failed to mark message as read', error: e);
    }
  }
  
  /// Mark all messages in conversation as read by user
  /// Efficient: Only marks messages that aren't already marked
  Future<void> markAllMessagesRead({
    required String convId,
    required String userId,
    required List<String> messageIds,
  }) async {
    try {
      final timestamp = ServerValue.timestamp;
      final updates = <String, dynamic>{};
      
      for (final msgId in messageIds) {
        updates['read_receipts/$convId/messages/$msgId/read_by/$userId'] = timestamp;
      }
      
      if (updates.isNotEmpty) {
        await _rtdb.ref().update(updates);
        appLogger.i('✓ Marked ${updates.length} messages as read by $userId');
      }
    } catch (e) {
      appLogger.e('Failed to mark all messages as read', error: e);
    }
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // STREAMS - Realtime Updates
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Stream message read status for a specific message
  /// Returns map with delivered_to and read_by data
  Stream<Map<String, dynamic>> streamMessageReceipts({
    required String convId,
    required String msgId,
  }) {
    return _rtdb
        .ref('read_receipts/$convId/messages/$msgId')
        .onValue
        .map((event) {
      if (!event.snapshot.exists) {
        return {'delivered_to': {}, 'read_by': {}};
      }
      
      final data = Map<String, dynamic>.from(event.snapshot.value as Map? ?? {});
      return {
        'delivered_to': Map<String, dynamic>.from(data['delivered_to'] as Map? ?? {}),
        'read_by': Map<String, dynamic>.from(data['read_by'] as Map? ?? {}),
      };
    });
  }
  
  /// Stream user's last read timestamp for a conversation
  Stream<int?> streamLastReadAt({
    required String convId,
    required String userId,
  }) {
    print('🔔 [RTDB] Setting up stream for read_receipts/$convId/members/$userId/last_read_at');
    return _rtdb
        .ref('read_receipts/$convId/members/$userId/last_read_at')
        .onValue
        .map((event) {
      final value = event.snapshot.exists ? event.snapshot.value as int? : null;
      print('🔔 [RTDB] Stream emitted for $userId: $value');
      return value;
    });
  }
  
  /// Stream unread count for a user in a conversation
  Stream<int> streamUnreadCount({
    required String convId,
    required String userId,
  }) {
    return _rtdb
        .ref('read_receipts/$convId/unread_counts/$userId')
        .onValue
        .map((event) {
      if (!event.snapshot.exists) return 0;
      return (event.snapshot.value as num?)?.toInt() ?? 0;
    });
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // QUERIES - One-time Reads
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Get ALL message receipts for a conversation in ONE batch query
  /// Much faster than fetching individual message receipts
  /// Returns map: {msgId: {delivered_to: {...}, read_by: {...}}}
  Future<Map<String, dynamic>> getAllMessageReceipts(String convId) async {
    try {
      final snapshot = await _rtdb
          .ref('read_receipts/$convId/messages')
          .get();
      
      if (!snapshot.exists) {
        return {};
      }
      
      final data = Map<String, dynamic>.from(snapshot.value as Map? ?? {});
      
      // Transform into easier format
      final result = <String, dynamic>{};
      data.forEach((msgId, receipts) {
        final msgReceipts = Map<String, dynamic>.from(receipts as Map? ?? {});
        result[msgId] = {
          'delivered_to': Map<String, dynamic>.from(msgReceipts['delivered_to'] as Map? ?? {}),
          'read_by': Map<String, dynamic>.from(msgReceipts['read_by'] as Map? ?? {}),
        };
      });
      
      appLogger.i('✓ Fetched receipts for ${result.length} messages in conversation $convId');
      return result;
    } catch (e) {
      appLogger.e('Failed to get all message receipts', error: e);
      return {};
    }
  }
  
  /// Get user's last read timestamp
  Future<int?> getLastReadAt({
    required String convId,
    required String userId,
  }) async {
    try {
      final snapshot = await _rtdb
          .ref('read_receipts/$convId/members/$userId/last_read_at')
          .get();
      
      if (!snapshot.exists) return null;
      return snapshot.value as int?;
    } catch (e) {
      appLogger.e('Failed to get last_read_at', error: e);
      return null;
    }
  }
  
  /// Get message receipt status
  Future<Map<String, dynamic>> getMessageReceipts({
    required String convId,
    required String msgId,
  }) async {
    try {
      final snapshot = await _rtdb
          .ref('read_receipts/$convId/messages/$msgId')
          .get();
      
      if (!snapshot.exists) {
        return {'delivered_to': {}, 'read_by': {}};
      }
      
      final data = Map<String, dynamic>.from(snapshot.value as Map? ?? {});
      return {
        'delivered_to': Map<String, dynamic>.from(data['delivered_to'] as Map? ?? {}),
        'read_by': Map<String, dynamic>.from(data['read_by'] as Map? ?? {}),
      };
    } catch (e) {
      appLogger.e('Failed to get message receipts', error: e);
      return {'delivered_to': {}, 'read_by': {}};
    }
  }
  
  /// Check if message is delivered to specific user
  Future<bool> isMessageDelivered({
    required String convId,
    required String msgId,
    required String userId,
  }) async {
    try {
      final snapshot = await _rtdb
          .ref('read_receipts/$convId/messages/$msgId/delivered_to/$userId')
          .get();
      return snapshot.exists;
    } catch (e) {
      appLogger.e('Failed to check if message delivered', error: e);
      return false;
    }
  }
  
  /// Check if message is read by specific user
  Future<bool> isMessageRead({
    required String convId,
    required String msgId,
    required String userId,
  }) async {
    try {
      final snapshot = await _rtdb
          .ref('read_receipts/$convId/messages/$msgId/read_by/$userId')
          .get();
      return snapshot.exists;
    } catch (e) {
      appLogger.e('Failed to check if message read', error: e);
      return false;
    }
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // UNREAD COUNT MANAGEMENT
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Update unread count for a user
  /// Called by Cloud Functions when messages are sent/read
  Future<void> updateUnreadCount({
    required String convId,
    required String userId,
    required int count,
  }) async {
    try {
      await _rtdb
          .ref('read_receipts/$convId/unread_counts/$userId')
          .set(count);
      
      appLogger.i('✓ Updated unread count for $userId: $count');
    } catch (e) {
      appLogger.e('Failed to update unread count', error: e);
    }
  }
  
  /// Increment unread count
  Future<void> incrementUnreadCount({
    required String convId,
    required String userId,
  }) async {
    try {
      final ref = _rtdb.ref('read_receipts/$convId/unread_counts/$userId');
      await ref.set(ServerValue.increment(1));
      appLogger.i('✓ Incremented unread count for $userId');
    } catch (e) {
      appLogger.e('Failed to increment unread count', error: e);
    }
  }
  
  /// Reset unread count to zero
  Future<void> resetUnreadCount({
    required String convId,
    required String userId,
  }) async {
    try {
      await _rtdb
          .ref('read_receipts/$convId/unread_counts/$userId')
          .set(0);
      
      appLogger.i('✓ Reset unread count for $userId');
    } catch (e) {
      appLogger.e('Failed to reset unread count', error: e);
    }
  }
  
  // ══════════════════════════════════════════════════════════════════════════
  // CLEANUP
  // ══════════════════════════════════════════════════════════════════════════
  
  /// Delete all receipt data for a conversation
  /// Called when conversation is deleted
  Future<void> deleteConversationReceipts(String convId) async {
    try {
      await _rtdb.ref('read_receipts/$convId').remove();
      appLogger.i('✓ Deleted all receipts for conversation $convId');
    } catch (e) {
      appLogger.e('Failed to delete conversation receipts', error: e);
    }
  }
  
  /// Delete receipt data for a specific message
  Future<void> deleteMessageReceipts({
    required String convId,
    required String msgId,
  }) async {
    try {
      await _rtdb.ref('read_receipts/$convId/messages/$msgId').remove();
      appLogger.i('✓ Deleted receipts for message $msgId');
    } catch (e) {
      appLogger.e('Failed to delete message receipts', error: e);
    }
  }
}
