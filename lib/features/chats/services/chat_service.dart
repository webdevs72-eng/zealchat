import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/services/profile_cache_service.dart';
import 'read_receipt_service.dart';

/// Clean Firestore chat service.
///
/// Firestore schema
/// ─────────────────────────────────────────────────────────────────
/// conversations/{convId}
///   type              : "direct" | "group"
///   participant_ids   : [uid1, uid2, ...]
///   name              : string?           (group only)
///   avatar_url        : string?           (group only)
///   last_message      : string?           (preview text)
///   last_message_at   : Timestamp?
///   created_at        : Timestamp
///   updated_at        : Timestamp
///
/// conversations/{convId}/members/{uid}
///   user_id           : string
///   role              : "member" | "owner"
///   joined_at         : Timestamp
///   last_read_at      : Timestamp?
///
/// conversations/{convId}/messages/{msgId}
///   sender_id         : string
///   type              : "text" | "image" | "file" | "voice"
///   content           : string?
///   media_url         : string?
///   reply_to_id       : string?
///   deleted_at        : Timestamp?   (deleted for everyone)
///   created_at        : Timestamp
///
/// users/{uid}
///   full_name, avatar_url, username, phone_number, ...
/// ─────────────────────────────────────────────────────────────────
class ChatService {
  final _db = FirebaseFirestore.instance;
  final _receipts = ReadReceiptService.instance;

  // Get current user ID
  String? getCurrentUserId() {
    return FirebaseAuth.instance.currentUser?.uid;
  }

  // ── Conversations ─────────────────────────────────────────────────────────

  /// Real-time stream of all conversations the user participates in.
  /// Ordered by updated_at desc so newest bubble stays at top.
  Stream<List<Map<String, dynamic>>> streamConversations(String userId) {
    print('🔍 ChatService.streamConversations: userId = $userId');
    return _db
        .collection('conversations')
        .where('participant_ids', arrayContains: userId)
        .orderBy('updated_at', descending: true)
        .snapshots()
        .map((snap) {
          return snap.docs
              .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
              .toList();
        })
        .handleError((e) {
          print('❌ ChatService: Error in conversations stream: $e');
          return <Map<String, dynamic>>[];
        });
  }

  /// One-shot fetch of a single conversation doc.
  Future<Map<String, dynamic>?> fetchConversation(String convId) async {
    final doc = await _db.collection('conversations').doc(convId).get();
    if (!doc.exists) return null;
    return <String, dynamic>{...doc.data()!, 'id': doc.id};
  }

  /// Real-time stream of a single conversation doc.
  Stream<Map<String, dynamic>?> streamConversation(String convId) {
    return _db.collection('conversations').doc(convId).snapshots().map((doc) {
      if (!doc.exists) return null;
      return <String, dynamic>{...doc.data()!, 'id': doc.id};
    });
  }

  /// Fetch all member docs for a conversation (includes user_id, last_read_at, role).
  Future<List<Map<String, dynamic>>> fetchMembers(String convId) async {
    final snap =
        await _db.collection('conversations').doc(convId).collection('members').get();
    return snap.docs.map((d) => <String, dynamic>{...d.data(), 'id': d.id}).toList();
  }

  /// Fetch a single member doc for a conversation
  Future<Map<String, dynamic>?> fetchMember(String convId, String userId) async {
    final doc = await _db
        .collection('conversations')
        .doc(convId)
        .collection('members')
        .doc(userId)
        .get();
    if (!doc.exists) return null;
    return <String, dynamic>{...doc.data()!, 'id': doc.id};
  }

  /// Fetch a profile by uid (uses global cache to reduce Firestore reads).
  Future<Map<String, dynamic>?> fetchProfile(String uid) async {
    try {
      final data = await ProfileCacheService.instance.getProfile(uid);
      if (data == null) return null;
      return <String, dynamic>{...data, 'id': uid};
    } catch (e) {
      print('❌ Error fetching profile $uid: $e');
      return null;
    }
  }

  /// Fetch all profiles for people-picker, excluding the caller.
  Future<List<Map<String, dynamic>>> fetchAllProfiles(String excludeUid) async {
    print('👥 [ChatService] fetchAllProfiles: Fetching from users collection, excluding $excludeUid');
    final snap = await _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .orderBy('full_name')
        .limit(300)
        .get();
    
    final allUsers = snap.docs
        .where((d) => d.id != excludeUid)
        .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
        .toList();
    
    print('👥 [ChatService] fetchAllProfiles: Found ${allUsers.length} users (excluding self)');
    return allUsers;
  }

  /// Find existing direct conversation between two users.
  Future<String?> findDirectConversation(String uid, String otherUid) async {
    final snap = await _db
        .collection('conversations')
        .where('type', isEqualTo: 'direct')
        .where('participant_ids', arrayContains: uid)
        .get();

    for (final doc in snap.docs) {
      final ids = List<String>.from(doc.data()['participant_ids'] as List? ?? []);
      if (ids.contains(otherUid)) return doc.id;
    }
    return null;
  }

  /// Create a direct conversation and return its id.
  /// Returns the existing conversation id if one already exists.
  Future<String> createDirectConversation(String uid, String otherUid) async {
    try {
      print('💬 [ChatService] Creating direct conversation: $uid <-> $otherUid');
      
      final existing = await findDirectConversation(uid, otherUid);
      if (existing != null) {
        print('✅ [ChatService] Existing conversation found: $existing');
        return existing;
      }

      print('📝 [ChatService] No existing conversation, creating new one...');
      final ref = _db.collection('conversations').doc();
      final batch = _db.batch();
      final now = FieldValue.serverTimestamp();

      // Main conversation document
      final conversationData = {
        'type': 'direct',
        'participant_ids': [uid, otherUid],
        'last_message': null,
        'last_message_at': null,
        'created_at': now,
        'updated_at': now,
      };
      
      print('📝 [ChatService] Writing conversation doc with participant_ids: [$uid, $otherUid]');
      batch.set(ref, conversationData);

      // Member docs for both participants
      batch.set(ref.collection('members').doc(uid), {
        'user_id': uid,
        'role': 'member',
        'joined_at': now,
        'last_read_at': now,
      });
      print('📝 [ChatService] Added member doc for $uid');
      
      batch.set(ref.collection('members').doc(otherUid), {
        'user_id': otherUid,
        'role': 'member',
        'joined_at': now,
        'last_read_at': null,
      });
      print('📝 [ChatService] Added member doc for $otherUid');

      print('🔄 [ChatService] Committing batch...');
      await batch.commit();
      print('✅ [ChatService] Batch committed successfully. New conversation ID: ${ref.id}');
      return ref.id;
    } catch (e, stack) {
      print('❌ [ChatService] Failed to create direct conversation: $e');
      print('Stack: $stack');
      rethrow;
    }
  }

  /// Create a group conversation and return its id.
  Future<String> createGroupConversation({
    required String ownerUid,
    required String name,
    required List<String> memberUids,
    String? avatarUrl,
  }) async {
    final ref = _db.collection('conversations').doc();
    final batch = _db.batch();
    final now = FieldValue.serverTimestamp();
    final allIds = [ownerUid, ...memberUids.where((id) => id != ownerUid)];

    batch.set(ref, {
      'type': 'group',
      'participant_ids': allIds,
      'name': name,
      'avatar_url': avatarUrl,
      'last_message': null,
      'last_message_at': null,
      'created_at': now,
      'updated_at': now,
    });

    for (final uid in allIds) {
      batch.set(ref.collection('members').doc(uid), {
        'user_id': uid,
        'role': uid == ownerUid ? 'owner' : 'member',
        'joined_at': now,
        'last_read_at': uid == ownerUid ? now : null,
      });
    }

    await batch.commit();
    return ref.id;
  }

  // ── Messages ──────────────────────────────────────────────────────────────

  // Pagination constants
  static const int initialMessageLimit = 50;  // Initial load
  static const int paginationLimit = 30;      // Load more chunk size

  /// [NEW] Real-time stream of RECENT messages with pagination (newest 50).
  /// This replaces the old streamMessages() for production use.
  /// Messages are ordered descending (newest first) then reversed for UI.
  Stream<List<Map<String, dynamic>>> streamRecentMessages(String convId) {
    print('🔍 ChatService.streamRecentMessages: convId = $convId (limit: $initialMessageLimit)');
    return _db
        .collection('conversations')
        .doc(convId)
        .collection('messages')
        .orderBy('created_at', descending: true)  // Newest first for limit
        .limit(initialMessageLimit)                // Only load recent 50
        .snapshots()
        .map((snap) {
          final currentUserId = getCurrentUserId();
          final messages = snap.docs
              .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
              .where((m) => m['deleted_at'] == null)
              // Filter out messages that are still uploading or cancelled (unless current user is sender)
              .where((m) {
                final uploadStatus = m['upload_status'] as String?;
                final senderId = m['sender_id'] as String?;
                
                // If upload was cancelled and user is not sender, hide it
                if (uploadStatus == 'cancelled' && senderId != currentUserId) {
                  return false;
                }
                
                // Show message if: no upload_status, or completed, or current user is sender
                return uploadStatus == null || 
                       uploadStatus == 'completed' || 
                       senderId == currentUserId;
              })
              .toList()
              .reversed  // Reverse to oldest-first for UI
              .toList();
          print('📨 ChatService.streamRecentMessages: Received ${messages.length} messages for $convId');
          return messages;
        })
        .handleError((e) {
          print('❌ ChatService: Error in recent messages stream: $e');
          return <Map<String, dynamic>>[];
        });
  }

  /// [NEW] Load older messages for pagination (scroll up to load more).
  /// Returns messages older than the given lastMessage.
  /// Call this when user scrolls to top of chat.
  Future<List<Map<String, dynamic>>> loadOlderMessages({
    required String convId,
    required Map<String, dynamic> lastMessage,
  }) async {
    try {
      print('📜 ChatService.loadOlderMessages: Loading $paginationLimit older messages before ${lastMessage['id']}');
      
      // Get the document snapshot for startAfter cursor
      final lastDoc = await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .doc(lastMessage['id'])
          .get();
      
      if (!lastDoc.exists) {
        print('⚠️ Last message document not found');
        return [];
      }
      
      final snapshot = await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .orderBy('created_at', descending: true)
          .startAfterDocument(lastDoc)  // Cursor pagination
          .limit(paginationLimit)
          .get();
      
      final currentUserId = getCurrentUserId();
      final messages = snapshot.docs
          .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
          .where((m) => m['deleted_at'] == null)
          // Filter out messages that are still uploading or cancelled (unless current user is sender)
          .where((m) {
            final uploadStatus = m['upload_status'] as String?;
            final senderId = m['sender_id'] as String?;
            
            // If upload was cancelled and user is not sender, hide it
            if (uploadStatus == 'cancelled' && senderId != currentUserId) {
              return false;
            }
            
            return uploadStatus == null || 
                   uploadStatus == 'completed' || 
                   senderId == currentUserId;
          })
          .toList()
          .reversed  // Reverse to oldest-first
          .toList();
      
      print('✅ ChatService.loadOlderMessages: Loaded ${messages.length} older messages');
      return messages;
    } catch (e) {
      print('❌ ChatService.loadOlderMessages error: $e');
      return [];
    }
  }

  /// [FALLBACK] Stream ALL messages (old behavior - keep for emergency rollback).
  /// ⚠️ WARNING: Only use this for small conversations or debugging.
  /// For production, use streamRecentMessages() + loadOlderMessages().
  Stream<List<Map<String, dynamic>>> streamAllMessages(String convId) {
    print('⚠️ ChatService.streamAllMessages: Loading ALL messages (use only for debugging!)');
    return _db
        .collection('conversations')
        .doc(convId)
        .collection('messages')
        .orderBy('created_at', descending: false)
        .snapshots()
        .map((snap) {
          final currentUserId = getCurrentUserId();
          final messages = snap.docs
              .map((d) => <String, dynamic>{...d.data(), 'id': d.id})
              .where((m) => m['deleted_at'] == null)
              // Filter out messages that are still uploading or cancelled (unless current user is sender)
              .where((m) {
                final uploadStatus = m['upload_status'] as String?;
                final senderId = m['sender_id'] as String?;
                
                // If upload was cancelled and user is not sender, hide it
                if (uploadStatus == 'cancelled' && senderId != currentUserId) {
                  return false;
                }
                
                return uploadStatus == null || 
                       uploadStatus == 'completed' || 
                       senderId == currentUserId;
              })
              .toList();
          print('📨 ChatService.streamAllMessages: Received ${messages.length} messages for $convId');
          return messages;
        })
        .handleError((e) {
          print('❌ ChatService: Error in messages stream: $e');
          return <Map<String, dynamic>>[];
        });
  }

  /// [DEPRECATED] Old streamMessages - redirects to streamRecentMessages.
  /// Kept for backward compatibility during migration.
  @Deprecated('Use streamRecentMessages() instead')
  Stream<List<Map<String, dynamic>>> streamMessages(String convId) {
    return streamRecentMessages(convId);
  }

  /// Send a message. Returns the new message map.
  Future<Map<String, dynamic>> sendMessage({
    required String convId,
    required String senderId,
    required String type,
    String? content,
    String? mediaUrl,
    String? audioUrl,
    int? durationSeconds,
    String? replyToId,
    String? messageId, // Optional predefined message ID
  }) async {
    try {
      final convRef = _db.collection('conversations').doc(convId);
      final msgRef = messageId != null 
          ? convRef.collection('messages').doc(messageId)
          : convRef.collection('messages').doc();
      
      // Use client timestamp for consistency in ordering
      final now = Timestamp.now();
      final serverTimestamp = FieldValue.serverTimestamp();

      final data = <String, dynamic>{
        'sender_id': senderId,
        'type': type,
        'content': content,
        'media_urls': mediaUrl != null ? [mediaUrl] : [], // Use empty array if no URL yet
        'audio_url': audioUrl,
        'duration_seconds': durationSeconds,
        'reply_to_id': replyToId,
        'deleted_at': null,
        'created_at': now, // Use consistent client timestamp
        'updated_at': serverTimestamp, // Server timestamp for sync tracking
        'upload_status': mediaUrl == null && (type == 'image' || type == 'video' || type == 'file') 
            ? 'uploading' 
            : 'completed', // Track upload status
      };

      final batch = _db.batch();
      batch.set(msgRef, data);
      batch.update(convRef, {
        'last_message': _messagePreview(type, content),
        'last_message_at': serverTimestamp,
        'updated_at': serverTimestamp,
      });
      
      // Just commit and return - the stream will pick up the new message
      await batch.commit();
      
      print('✅ Message sent successfully: ${msgRef.id} at ${now.toDate()}');
      
      // Return the message with the same timestamp used in Firestore
      return <String, dynamic>{
        ...data,
        'id': msgRef.id,
        'created_at': now.toDate(), // Use the same timestamp
      };
    } catch (e) {
      print('❌ Error sending message: $e');
      rethrow;
    }
  }

  /// Soft-delete a message for everyone.
  Future<void> deleteMessageForEveryone(String convId, String msgId) async {
    await _db
        .collection('conversations')
        .doc(convId)
        .collection('messages')
        .doc(msgId)
        .update({'deleted_at': FieldValue.serverTimestamp()});
  }

  /// Create a call history message in the chat (like WhatsApp).
  /// This is called when a call ends to show call status in the conversation.
  Future<Map<String, dynamic>> createCallMessage({
    required String convId,
    required String callerId,
    required String callType, // 'voice' or 'video'
    required String callStatus, // 'answered', 'missed', 'declined', 'no_answer'
    int? callDuration, // Duration in seconds (only for answered calls)
  }) async {
    try {
      final convRef = _db.collection('conversations').doc(convId);
      final msgRef = convRef.collection('messages').doc();
      final now = FieldValue.serverTimestamp();

      // Generate call message content for preview
      String previewText;
      if (callStatus == 'answered' && callDuration != null && callDuration > 0) {
        final minutes = callDuration ~/ 60;
        final seconds = callDuration % 60;
        previewText = '📞 ${callType == 'video' ? 'Video' : 'Voice'} call (${minutes}:${seconds.toString().padLeft(2, '0')})';
      } else if (callStatus == 'missed') {
        previewText = '📞 Missed call';
      } else if (callStatus == 'declined') {
        previewText = '📞 Declined call';
      } else {
        previewText = '📞 ${callType == 'video' ? 'Video' : 'Voice'} call';
      }

      final data = <String, dynamic>{
        'sender_id': callerId,
        'type': 'call',
        'call_type': callType,
        'call_status': callStatus,
        'call_duration': callDuration,
        'content': previewText, // For fallback display
        'deleted_at': null,
        'created_at': now,
      };

      final batch = _db.batch();
      batch.set(msgRef, data);
      batch.update(convRef, {
        'last_message': previewText,
        'last_message_at': now,
        'updated_at': now,
      });
      
      await batch.commit();
      
      print('✅ Call message created successfully: ${msgRef.id} (status: $callStatus)');
      
      return <String, dynamic>{
        ...data,
        'id': msgRef.id,
        'created_at': DateTime.now(),
      };
    } catch (e) {
      print('❌ Error creating call message: $e');
      rethrow;
    }
  }

  // ── Typing ────────────────────────────────────────────────────────────────

  /// Stream of user IDs currently typing in a conversation.
  /// Only returns users who have typed in the last 5 seconds (filters stale indicators).
  Stream<List<String>> streamTyping(String convId) {
    return _db
        .collection('conversations')
        .doc(convId)
        .collection('typing')
        .snapshots()
        .map((snap) {
          final now = DateTime.now();
          final activeTypers = <String>[];
          
          for (final doc in snap.docs) {
            final data = doc.data();
            final timestamp = data['at'] as Timestamp?;
            
            if (timestamp != null) {
              final typingTime = timestamp.toDate();
              final age = now.difference(typingTime);
              
              // Only consider as typing if timestamp is less than 5 seconds old
              if (age.inSeconds < 5) {
                activeTypers.add(doc.id);
              } else {
                print('🕒 Ignoring stale typing indicator for ${doc.id} (${age.inSeconds}s old)');
              }
            }
          }
          
          return activeTypers;
        });
  }

  Future<void> setTyping(String convId, String uid, bool isTyping) async {
    final ref = _db
        .collection('conversations')
        .doc(convId)
        .collection('typing')
        .doc(uid);
    if (isTyping) {
      await ref.set({'uid': uid, 'at': FieldValue.serverTimestamp()});
    } else {
      await ref.delete().catchError((_) {});
    }
  }

  // ── Read receipts (NEW - RTDB-based) ──────────────────────────────────────

  /// Update user's last read timestamp (RTDB)
  Future<void> markRead(String convId, String uid) async {
    await _receipts.updateLastReadAt(convId, uid);
  }

  /// Mark message as delivered (RTDB)
  Future<void> markMessageDelivered(String convId, String msgId, String uid) async {
    await _receipts.markMessageDelivered(
      convId: convId,
      msgId: msgId,
      userId: uid,
    );
  }

  /// Mark message as read (RTDB)
  Future<void> markMessageRead(String convId, String msgId, String userId) async {
    await _receipts.markMessageRead(
      convId: convId,
      msgId: msgId,
      userId: userId,
    );
  }

  /// Mark all messages as read (RTDB)
  Future<void> markAllMessagesRead(String convId, String userId, List<String> messageIds) async {
    await _receipts.markAllMessagesRead(
      convId: convId,
      userId: userId,
      messageIds: messageIds,
    );
  }

  /// Stream message receipts (RTDB realtime)
  Stream<Map<String, dynamic>> streamMessageReceipts(String convId, String msgId) {
    return _receipts.streamMessageReceipts(convId: convId, msgId: msgId);
  }

  /// Get user's last read timestamp (RTDB)
  Future<int?> getLastReadAt(String convId, String userId) {
    return _receipts.getLastReadAt(convId: convId, userId: userId);
  }

  /// Stream user's last read timestamp in real-time (RTDB)
  Stream<int?> streamLastReadAt(String convId, String userId) {
    return _receipts.streamLastReadAt(convId: convId, userId: userId);
  }

  /// Get ALL message receipts for conversation (BATCH - one RTDB read)
  Future<Map<String, dynamic>> getAllMessageReceipts(String convId) {
    return _receipts.getAllMessageReceipts(convId);
  }

  /// Get message receipts (one-time read from RTDB)
  Future<Map<String, dynamic>> getMessageReceipts(String convId, String msgId) {
    return _receipts.getMessageReceipts(convId: convId, msgId: msgId);
  }

  /// Stream unread count (RTDB realtime)
  Stream<int> streamUnreadCount(String convId, String userId) {
    return _receipts.streamUnreadCount(convId: convId, userId: userId);
  }

  /// Get unread count (one-time read from RTDB)
  Future<int> getUnreadCount(String convId, String userId) async {
    // For backward compatibility, return 0 - use streamUnreadCount instead
    return 0;
  }

  // ── OLD METHODS (Deprecated - kept for migration) ─────────────────────────

  // ── OLD METHODS (Deprecated - kept for migration) ─────────────────────────

  /// @deprecated Use new RTDB-based markRead() instead
  /// Count unread messages for a user in a conversation
  /// Messages are unread if created after the user's last_read_at timestamp
  @Deprecated('Use streamUnreadCount() from RTDB instead')
  Future<int> countUnreadMessages(String convId, String userId, dynamic lastReadAt) async {
    try {
      // Convert lastReadAt to Timestamp if it's not already
      Timestamp? lastReadTimestamp;
      
      if (lastReadAt == null) {
        // If never read, count all messages from other senders
        final messagesSnap = await _db
            .collection('conversations')
            .doc(convId)
            .collection('messages')
            .where('sender_id', isNotEqualTo: userId)
            .get();
        
        return messagesSnap.docs.where((doc) => doc.data()['deleted_at'] == null).length;
      }
      
      if (lastReadAt is Timestamp) {
        lastReadTimestamp = lastReadAt;
      } else if (lastReadAt is DateTime) {
        lastReadTimestamp = Timestamp.fromDate(lastReadAt);
      } else {
        print('⚠️ Invalid lastReadAt type: ${lastReadAt.runtimeType}');
        return 0;
      }
      
      // Count messages created after last_read_at from other senders
      final messagesSnap = await _db
          .collection('conversations')
          .doc(convId)
          .collection('messages')
          .where('created_at', isGreaterThan: lastReadTimestamp)
          .where('sender_id', isNotEqualTo: userId)
          .get();
      
      // Filter out deleted messages
      final unreadCount = messagesSnap.docs
          .where((doc) => doc.data()['deleted_at'] == null)
          .length;
      
      print('📊 Unread count for $convId: $unreadCount');
      return unreadCount;
      
    } catch (e) {
      print('❌ Error counting unread messages: $e');
      return 0;
    }
  }

  // ── Online Status ─────────────────────────────────────────────────────────

  /// Update user's online status
  Future<void> updateOnlineStatus(String userId, bool isOnline) async {
    try {
      await _db.collection('users').doc(userId).update({  // Changed from 'profiles' to 'users'
        'is_online': isOnline,
        'last_seen_at': FieldValue.serverTimestamp(),
      });
      print('👤 User $userId is ${isOnline ? "online" : "offline"}');
    } catch (e) {
      print('❌ Error updating online status: $e');
    }
  }

  /// Stream user's online status
  Stream<Map<String, dynamic>?> streamOnlineStatus(String userId) {
    return _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .doc(userId)
        .snapshots()
        .map((doc) {
          if (!doc.exists) return null;
          final data = doc.data()!;
          return {
            'is_online': data['is_online'] as bool? ?? false,
            'last_seen_at': data['last_seen_at'],
          };
        });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _messagePreview(String type, String? content) {
    switch (type) {
      case 'image':
        return '📷 Photo';
      case 'file':
        return '📎 File';
      case 'voice':
        return '🎙️ Voice message';
      default:
        return content ?? '';
    }
  }

  // ── Chat Management ───────────────────────────────────────────────────────

  /// Update pin status for a conversation member
  Future<void> updateMemberPin(String convId, String uid, bool pinned) async {
    await _db
        .collection('conversations')
        .doc(convId)
        .collection('members')
        .doc(uid)
        .update({'is_pinned': pinned});
  }

  /// Archive a conversation for a specific user
  Future<void> archiveConversation(String convId, String uid) async {
    await _db
        .collection('conversations')
        .doc(convId)
        .collection('members')
        .doc(uid)
        .update({'is_archived': true});
  }

  /// Block a user
  Future<void> blockUser(String blockedUid, String blockerUid) async {
    await _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .doc(blockerUid)
        .collection('blocked_users')
        .doc(blockedUid)
        .set({
      'blocked_at': FieldValue.serverTimestamp(),
    });
  }

  /// Unblock a user
  Future<void> unblockUser(String blockedUid, String blockerUid) async {
    await _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .doc(blockerUid)
        .collection('blocked_users')
        .doc(blockedUid)
        .delete();
  }

  /// Check if a user is blocked
  Future<bool> isUserBlocked(String userId, String currentUserId) async {
    final doc = await _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .doc(currentUserId)
        .collection('blocked_users')
        .doc(userId)
        .get();
    return doc.exists;
  }

  /// Get list of blocked user IDs
  Future<List<String>> getBlockedUsers(String userId) async {
    final snap = await _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .doc(userId)
        .collection('blocked_users')
        .get();
    return snap.docs.map((d) => d.id).toList();
  }

  /// Find user profile by phone number
  Future<String?> findProfileByPhone(String phoneNumber) async {
    final snap = await _db
        .collection('users')  // Changed from 'profiles' to 'users'
        .where('phone_number', isEqualTo: phoneNumber)
        .limit(1)
        .get();
    
    if (snap.docs.isEmpty) return null;
    return snap.docs.first.id;
  }
}
