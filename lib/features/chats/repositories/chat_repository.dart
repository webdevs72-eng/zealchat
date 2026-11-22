import 'package:rxdart/rxdart.dart';

import '../models/conversation.dart';
import '../models/message.dart';
import '../services/chat_service.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/services/profile_cache_service.dart';

/// Thin repository that maps raw Firestore maps → typed models.
/// No caching — the stream providers give real-time updates instead.
class ChatRepository {
  final ChatService _service;
  ChatRepository(this._service);

  // ── Profiles ──────────────────────────────────────────────────────────────

  Future<List<Map<String, dynamic>>> getAllProfiles(String excludeUid) =>
      _service.fetchAllProfiles(excludeUid);

  // ── Conversations ─────────────────────────────────────────────────────────

  /// Real-time stream of conversations with INSTANT enrichment from cache only.
  /// No Firestore reads - uses cached profile data for speed.
  /// NOW INCLUDES REAL-TIME UNREAD COUNTS FROM RTDB!
  Stream<List<Conversation>> watchConversations(String userId) {
    print('🔍 ChatRepository.watchConversations: userId = $userId');
    
    // Use switchMap to maintain stream continuity
    return _service.streamConversations(userId).switchMap((rawList) {
      print('📦 Got ${rawList.length} raw conversations');
      
      if (rawList.isEmpty) {
        return Stream.value([]);
      }
      
      // Create a list of conversation streams (each combined with its unread count)
      final conversationStreams = rawList.map((raw) {
        try {
          var conv = Conversation.fromJson(raw);
          
          // Stream unread count from RTDB in real-time for THIS conversation
          return streamUnreadCount(conv.id, userId).asyncMap((unreadCount) async {
            // Only enrich if it's a direct conversation
            if (!conv.isGroup) {
              final ids = List<String>.from(raw['participant_ids'] as List? ?? []);
              final otherId = ids.firstWhere((id) => id != userId, orElse: () => '');
              
              if (otherId.isNotEmpty) {
                // Get profile from CACHE ONLY (instant, no blocking)
                final profile = await ProfileCacheService.instance.getProfile(otherId);
                final phoneNumber = profile?['phone_number'] as String?;
                
                String displayName;
                String? avatarUrl = profile?['avatar_url'] as String?;
                
                // Check device contacts first (WhatsApp style)
                final contactsService = ContactsService.instance;
                final contactName = contactsService.getContactName(phoneNumber);
                
                if (contactName != null) {
                  // Use contact name from device
                  displayName = contactName;
                } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
                  // Show phone number if not in contacts
                  displayName = phoneNumber;
                } else {
                  // Fallback to profile name or generic
                  displayName = profile?['full_name'] as String? ?? 'User';
                }
                
                return conv.copyWith(
                  otherUserId: otherId,
                  otherUserName: displayName,
                  otherUserAvatar: avatarUrl,
                  unreadCount: unreadCount,
                );
              }
            }
            
            // For group chats or fallback, just add unread count
            return conv.copyWith(unreadCount: unreadCount);
          });
        } catch (e) {
          print('❌ Failed to parse conversation: $e');
          return Stream.value(Conversation.fromJson(raw));
        }
      }).toList();
      
      // Combine all conversation streams into one list stream
      return Rx.combineLatestList(conversationStreams).map((conversations) {
        print('✅ Returning ${conversations.length} enriched conversations with real-time unread counts');
        return conversations;
      });
    });
  }

  /// Stream a single conversation (for chat header) with real-time updates and full enrichment.
  Stream<Conversation?> watchConversation(String convId, String userId) {
    return _service.streamConversation(convId).asyncMap((raw) async {
      if (raw == null) return null;
      
      final participantIds = (raw['participant_ids'] as List?)?.cast<String>() ?? [];
      if (!participantIds.contains(userId)) return null;

      var conv = Conversation.fromJson(raw);

      // Enrich with contact name or phone number for direct chats
      if (!conv.isGroup) {
        final otherId = participantIds.firstWhere((id) => id != userId, orElse: () => '');

        if (otherId.isNotEmpty) {
          // Try cache first (instant), fallback to Firestore
          final profile = await ProfileCacheService.instance.getProfile(otherId);
          final phoneNumber = (profile?['phone_number'] as String?) ?? (profile?['phoneNumber'] as String?);
          final avatarUrl = (profile?['avatar_url'] as String?) ?? (profile?['avatarUrl'] as String?);
          final fullName = (profile?['full_name'] as String?) ?? (profile?['fullName'] as String?);
          
          // WhatsApp-style: Check device contacts first
          final contactsService = ContactsService.instance;
          String displayName;
          
          final contactName = contactsService.getContactName(phoneNumber);
          if (contactName != null && contactName.isNotEmpty) {
            displayName = contactName;
          } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
            displayName = phoneNumber;
          } else {
            displayName = fullName ?? 'User';
          }
          
          conv = conv.copyWith(
            otherUserId: otherId,
            otherUserName: displayName,
            otherUserAvatar: avatarUrl,
          );
        }
      }

      return conv;
    });
  }

  /// Fetch a single conversation (for chat header).
  Future<Conversation?> getConversation(String convId, String userId) async {
    final raw = await _service.fetchConversation(convId);
    if (raw == null) return null;
    
    var conv = Conversation.fromJson(raw);
    
    // Enrich with contact name or phone number for direct chats
    if (!conv.isGroup) {
      final ids = List<String>.from(conv.participantIds);
      final otherId = ids.firstWhere((id) => id != userId, orElse: () => '');

      if (otherId.isNotEmpty) {
        // Try cache first (instant), fallback to Firestore
        final profile = await ProfileCacheService.instance.getProfile(otherId);
        final phoneNumber = profile?['phone_number'] as String?;
        
        // WhatsApp-style: Check device contacts first
        final contactsService = ContactsService.instance;
        String displayName;
        
        final contactName = contactsService.getContactName(phoneNumber);
        if (contactName != null) {
          // Use contact name from device
          displayName = contactName;
        } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
          // Show phone number if not in contacts
          displayName = phoneNumber;
        } else {
          // Fallback to profile name or generic
          displayName = profile?['full_name'] as String? ?? 'User';
        }
        
        conv = conv.copyWith(
          otherUserId: otherId,
          otherUserName: displayName,
          otherUserAvatar: profile?['avatar_url'] as String?,
        );
      }
    }
    
    return conv;
  }

  /// Get enriched conversation data (call separately from UI if needed).
  Future<Conversation> getEnrichedConversation(Conversation conv, String userId) async {
    // Get member data (pin, archive status, last read time)
    final memberDoc = await _service.fetchMember(conv.id, userId);
    final isPinned = memberDoc?['is_pinned'] as bool? ?? false;
    final isArchived = memberDoc?['is_archived'] as bool? ?? false;
    
    if (!conv.isGroup) {
      // Resolve the other participant's profile (uses cache)
      final ids = List<String>.from(conv.participantIds);
      final otherId = ids.firstWhere((id) => id != userId, orElse: () => '');

      if (otherId.isNotEmpty) {
        final profile = await _service.fetchProfile(otherId);
        final phoneNumber = profile?['phone_number'] as String?;
        
        // WhatsApp-style: Check device contacts first
        final contactsService = ContactsService.instance;
        String displayName;
        
        final contactName = contactsService.getContactName(phoneNumber);
        if (contactName != null) {
          displayName = contactName;
        } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
          displayName = phoneNumber;
        } else {
          displayName = profile?['full_name'] as String? ?? 'User';
        }
        
        conv = conv.copyWith(
          otherUserId: otherId,
          otherUserName: displayName,
          otherUserAvatar: profile?['avatar_url'] as String?,
          isPinned: isPinned,
          isArchived: isArchived,
        );
      }
    } else {
      conv = conv.copyWith(
        isPinned: isPinned,
        isArchived: isArchived,
      );
    }

    return conv;
  }

  // Old method - kept for backward compatibility but deprecated
  @Deprecated('Use watchConversations() instead - this method is too slow')
  Future<Conversation> _populateConversation(
      Map<String, dynamic> raw, String userId) async {
    var conv = Conversation.fromJson(raw);

    // Get member data (pin, archive status, last read time)
    final memberDoc = await _service.fetchMember(conv.id, userId);
    final isPinned = memberDoc?['is_pinned'] as bool? ?? false;
    final isArchived = memberDoc?['is_archived'] as bool? ?? false;
    final lastReadAt = memberDoc?['last_read_at'] as dynamic;
    
    // Calculate unread count
    int unreadCount = 0;
    if (lastReadAt != null) {
      // Count messages after last_read_at
      unreadCount = await _service.countUnreadMessages(conv.id, userId, lastReadAt);
    }

    if (!conv.isGroup) {
      // Resolve the other participant's profile
      final ids = List<String>.from(raw['participant_ids'] as List? ?? []);
      final otherId = ids.firstWhere((id) => id != userId, orElse: () => '');

      if (otherId.isNotEmpty) {
        final profile = await _service.fetchProfile(otherId);
        final phoneNumber = profile?['phone_number'] as String?;
        
        // Check if user is blocked
        final isBlocked = await _service.isUserBlocked(otherId, userId);
        
        // WhatsApp-style: Check device contacts first
        final contactsService = ContactsService.instance;
        String displayName;
        
        // Try to get device contact name
        final contactName = contactsService.getContactName(phoneNumber);
        
        if (contactName != null) {
          // Use device contact name (WhatsApp style)
          displayName = contactName;
        } else if (phoneNumber != null && phoneNumber.isNotEmpty) {
          // Show phone number if not in contacts
          displayName = phoneNumber;
        } else {
          // Fallback to Firestore name or 'User'
          displayName = profile?['full_name'] as String? ?? 'User';
        }
        
        conv = conv.copyWith(
          otherUserId: otherId,
          otherUserName: displayName,
          otherUserAvatar: profile?['avatar_url'] as String?,
          isPinned: isPinned,
          isArchived: isArchived,
          isBlocked: isBlocked,
          unreadCount: unreadCount,
        );
        
        if (profile == null) {
          print('⚠️ Profile not loaded for $otherId, showing fallback name');
        }
      }
    } else {
      conv = conv.copyWith(
        isPinned: isPinned,
        isArchived: isArchived,
        unreadCount: unreadCount,
      );
    }

    return conv;
  }

  Future<String> getOrCreateDirectConversation(
          String uid, String otherUid) =>
      _service.createDirectConversation(uid, otherUid);

  Future<String> createGroupConversation({
    required String ownerUid,
    required String name,
    required List<String> memberUids,
    String? avatarUrl,
  }) =>
      _service.createGroupConversation(
        ownerUid: ownerUid,
        name: name,
        memberUids: memberUids,
        avatarUrl: avatarUrl,
      );

  // ── Messages ──────────────────────────────────────────────────────────────

  /// [NEW] Real-time stream of RECENT messages with pagination (newest 50).
  /// Use this for production - loads only recent messages for fast initial load.
  /// NOW WITH REAL-TIME READ RECEIPTS! Updates instantly when recipient reads.
  Stream<List<Message>> watchRecentMessages(String convId) {
    print('📬 ChatRepository.watchRecentMessages: Starting paginated stream for $convId');
    
    // Get current user ID
    final uid = _service.getCurrentUserId();
    
    if (uid == null) {
      print('❌ ChatRepository.watchRecentMessages: No user logged in');
      return Stream.value([]);
    }
    
    // First, get the other participant's ID (one-time async operation)
    return Stream.fromFuture(
      _service.fetchConversation(convId).then((convDoc) {
        if (convDoc == null) return '';
        final participantIds = List<String>.from(convDoc['participant_ids'] as List? ?? []);
        return participantIds.firstWhere((id) => id != uid, orElse: () => '');
      })
    ).switchMap((otherUserId) {
      if (otherUserId.isEmpty) {
        print('❌ Could not find other user');
        // No other user - just return plain messages
        return _service.streamRecentMessages(convId).map((rawList) => 
          rawList.map((raw) => Message.fromJson(raw)).toList()
        );
      }
      
      print('📨 Other user ID: $otherUserId');
      
      // Combine TWO real-time streams using combineLatest2
      // This will emit whenever EITHER stream updates
      return Rx.combineLatest2<List<Map<String, dynamic>>, int?, List<Message>>(
        _service.streamRecentMessages(convId),
        streamLastReadAt(convId, otherUserId),
        (rawList, recipientLastRead) {
          print('📨 💙 combineLatest2 emitted: ${rawList.length} messages, recipient last_read: $recipientLastRead');
          
          return rawList.map((raw) {
            try {
              var msg = Message.fromJson(raw);
              
              // Check read status: For YOUR messages, check if RECIPIENT has read them
              DateTime? readAt;
              DateTime? deliveredAt;
              
              if (msg.senderId == uid && recipientLastRead != null) {
                // This is YOUR message - check if RECIPIENT has read it
                final recipientLastReadTime = DateTime.fromMillisecondsSinceEpoch(recipientLastRead);
                
                // Message is read if recipient opened chat after message was sent
                if (msg.createdAt.isBefore(recipientLastReadTime) || msg.createdAt.isAtSameMomentAs(recipientLastReadTime)) {
                  readAt = recipientLastReadTime;
                  deliveredAt = recipientLastReadTime;
                }
              }
              
              // Return with placeholder sender info (will be enriched below)
              return Message(
                id: msg.id,
                conversationId: msg.conversationId,
                senderId: msg.senderId,
                replyToId: msg.replyToId,
                type: msg.type,
                content: msg.content,
                mediaUrls: msg.mediaUrls,
                audioUrl: msg.audioUrl,
                durationSeconds: msg.durationSeconds,
                callType: msg.callType,
                callStatus: msg.callStatus,
                callDuration: msg.callDuration,
                transferType: msg.transferType,
                amount: msg.amount,
                reference: msg.reference,
                transactionId: msg.transactionId,
                recipientId: msg.recipientId,
                recipientName: msg.recipientName,
                senderNameTransfer: msg.senderNameTransfer,
                note: msg.note,
                deletedBy: msg.deletedBy,
                deletedForEveryoneAt: msg.deletedForEveryoneAt,
                createdAt: msg.createdAt,
                updatedAt: msg.updatedAt,
                deliveredAt: deliveredAt,
                readAt: readAt,
                readBy: msg.readBy,
                senderName: msg.senderName,
                senderAvatar: msg.senderAvatar,
                isRead: msg.isRead,
                reactions: msg.reactions,
              );
            } catch (e) {
              print('❌ Error parsing message: $e');
              rethrow;
            }
          }).toList();
        },
      ).asyncMap((messages) async {
        // Enrich messages with sender info
        final senderIds = messages.map((msg) => msg.senderId).toSet();
        
        // Fetch all sender profiles in parallel
        final senderProfiles = <String, Map<String, dynamic>?>{};
        await Future.wait(senderIds.map((senderId) async {
          try {
            senderProfiles[senderId] = await _service.fetchProfile(senderId);
          } catch (e) {
            print('❌ Error fetching profile for $senderId: $e');
            senderProfiles[senderId] = null;
          }
        }));
        
        // Return enriched messages with contact names
        return messages.map((msg) {
          final senderProfile = senderProfiles[msg.senderId];
          final phoneNumber = senderProfile?['phone_number'] as String?;
          final fullName = senderProfile?['full_name'] as String?;
          final senderAvatar = senderProfile?['avatar_url'] as String?;
          
          // Priority: Contact name > Phone number > Full name
          String? displayName;
          if (phoneNumber != null) {
            // Check if this phone number is in contacts
            final contactName = ContactsService.instance.getContactName(phoneNumber);
            if (contactName != null && contactName.isNotEmpty) {
              displayName = contactName; // Use saved contact name
            } else {
              displayName = phoneNumber; // Use phone number if not in contacts
            }
          } else {
            displayName = fullName; // Fallback to full name
          }
          
          return Message(
            id: msg.id,
            conversationId: msg.conversationId,
            senderId: msg.senderId,
            replyToId: msg.replyToId,
            type: msg.type,
            content: msg.content,
            mediaUrls: msg.mediaUrls,
            audioUrl: msg.audioUrl,
            durationSeconds: msg.durationSeconds,
            callType: msg.callType,
            callStatus: msg.callStatus,
            callDuration: msg.callDuration,
            transferType: msg.transferType,
            amount: msg.amount,
            reference: msg.reference,
            transactionId: msg.transactionId,
            recipientId: msg.recipientId,
            recipientName: msg.recipientName,
            senderNameTransfer: msg.senderNameTransfer,
            note: msg.note,
            deletedBy: msg.deletedBy,
            deletedForEveryoneAt: msg.deletedForEveryoneAt,
            createdAt: msg.createdAt,
            updatedAt: msg.updatedAt,
            deliveredAt: msg.deliveredAt,
            readAt: msg.readAt,
            readBy: msg.readBy,
            senderName: displayName,
            senderAvatar: senderAvatar,
            isRead: msg.isRead,
            reactions: msg.reactions,
          );
        }).toList();
      });
    });
  }

  /// [NEW] Load older messages for pagination (scroll up to load more).
  /// Returns messages older than the given lastMessage.
  Future<List<Message>> loadOlderMessages({
    required String convId,
    required Message lastMessage,
  }) async {
    print('📜 ChatRepository.loadOlderMessages: Loading older messages before ${lastMessage.id}');
    
    final rawList = await _service.loadOlderMessages(
      convId: convId,
      lastMessage: lastMessage.toJson(),
    );
    
    // Collect unique sender IDs to fetch profiles in batch
    final senderIds = rawList.map((raw) => raw['sender_id'] as String).toSet();
    
    // Fetch all sender profiles in parallel
    final senderProfiles = <String, Map<String, dynamic>?>{};
    await Future.wait(senderIds.map((senderId) async {
      try {
        senderProfiles[senderId] = await _service.fetchProfile(senderId);
      } catch (e) {
        print('❌ Error fetching profile for $senderId: $e');
        senderProfiles[senderId] = null;
      }
    }));
    
    final messages = rawList.map((raw) {
      try {
        var msg = Message.fromJson(raw);
        
        // Enrich with sender info
        final senderProfile = senderProfiles[msg.senderId];
        final phoneNumber = senderProfile?['phone_number'] as String?;
        final fullName = senderProfile?['full_name'] as String?;
        final senderAvatar = senderProfile?['avatar_url'] as String?;
        
        // Priority: Contact name > Phone number > Full name
        String? displayName;
        if (phoneNumber != null) {
          // Check if this phone number is in contacts
          final contactName = ContactsService.instance.getContactName(phoneNumber);
          if (contactName != null && contactName.isNotEmpty) {
            displayName = contactName; // Use saved contact name
          } else {
            displayName = phoneNumber; // Use phone number if not in contacts
          }
        } else {
          displayName = fullName; // Fallback to full name
        }
        
        // Return enriched message
        return Message(
          id: msg.id,
          conversationId: msg.conversationId,
          senderId: msg.senderId,
          replyToId: msg.replyToId,
          type: msg.type,
          content: msg.content,
          mediaUrls: msg.mediaUrls,
          audioUrl: msg.audioUrl,
          durationSeconds: msg.durationSeconds,
          callType: msg.callType,
          callStatus: msg.callStatus,
          callDuration: msg.callDuration,
          transferType: msg.transferType,
          amount: msg.amount,
          reference: msg.reference,
          transactionId: msg.transactionId,
          recipientId: msg.recipientId,
          recipientName: msg.recipientName,
          senderNameTransfer: msg.senderNameTransfer,
          note: msg.note,
          deletedBy: msg.deletedBy,
          deletedForEveryoneAt: msg.deletedForEveryoneAt,
          createdAt: msg.createdAt,
          updatedAt: msg.updatedAt,
          deliveredAt: msg.deliveredAt,
          readAt: msg.readAt,
          readBy: msg.readBy,
          senderName: displayName,
          senderAvatar: senderAvatar,
          isRead: msg.isRead,
          reactions: msg.reactions,
        );
      } catch (e) {
        print('❌ Error parsing older message: $e');
        rethrow;
      }
    }).toList();
    
    print('✅ ChatRepository.loadOlderMessages: Loaded ${messages.length} older messages');
    return messages;
  }

  /// [FALLBACK] Stream ALL messages (old behavior - use only for debugging).
  /// ⚠️ WARNING: This loads the entire conversation into memory.
  /// For production, use watchRecentMessages() + loadOlderMessages().
  Stream<List<Message>> watchAllMessages(String convId) {
    print('⚠️ ChatRepository.watchAllMessages: Loading ALL messages (debugging only!)');
    
    return _service.streamAllMessages(convId).map((rawList) {
      print('📨 ChatRepository.watchAllMessages: Got ${rawList.length} messages');
      
      final messages = rawList.map((raw) {
        try {
          return Message.fromJson(raw);
        } catch (e) {
          print('❌ Error parsing message: $e');
          rethrow;
        }
      }).toList();
      
      print('✅ ChatRepository.watchAllMessages: Returning ${messages.length} messages');
      return messages;
    });
  }

  /// [DEPRECATED] Real-time stream of messages for a conversation.
  /// Now redirects to watchRecentMessages() with pagination.
  @Deprecated('Use watchRecentMessages() + loadOlderMessages() instead')
  Stream<List<Message>> watchMessages(String convId) {
    return watchRecentMessages(convId);
  }

  Future<Message> sendMessage({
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
    final raw = await _service.sendMessage(
      convId: convId,
      senderId: senderId,
      type: type,
      content: content,
      mediaUrl: mediaUrl,
      audioUrl: audioUrl,
      durationSeconds: durationSeconds,
      replyToId: replyToId,
      messageId: messageId,
    );
    return Message.fromJson(raw);
  }

  /// Convenience method for sending voice messages
  Future<Message> sendVoiceMessage({
    required String convId,
    required String senderId,
    required String audioUrl,
    required int durationSeconds,
    String? replyToId,
  }) {
    return sendMessage(
      convId: convId,
      senderId: senderId,
      type: 'voice',
      audioUrl: audioUrl,
      durationSeconds: durationSeconds,
      replyToId: replyToId,
    );
  }

  Future<void> deleteMessage(String convId, String msgId) =>
      _service.deleteMessageForEveryone(convId, msgId);

  // ── Typing ────────────────────────────────────────────────────────────────

  Stream<List<String>> watchTyping(String convId) =>
      _service.streamTyping(convId);

  Future<void> setTyping(String convId, String uid, bool typing) =>
      _service.setTyping(convId, uid, typing);

  // ── Read receipts (NEW - RTDB-based) ─────────────────────────────────────

  Future<void> markRead(String convId, String uid) =>
      _service.markRead(convId, uid);

  /// Stream user's last read timestamp in real-time (RTDB)
  Stream<int?> streamLastReadAt(String convId, String userId) =>
      _service.streamLastReadAt(convId, userId);

  /// Mark message as delivered to specific user (RTDB)
  Future<void> markMessageDelivered(String convId, String msgId, String uid) =>
      _service.markMessageDelivered(convId, msgId, uid);

  /// Mark message as read by specific user (RTDB)
  Future<void> markMessageRead(String convId, String msgId, String uid) =>
      _service.markMessageRead(convId, msgId, uid);

  /// Mark all messages in conversation as read (RTDB)
  Future<void> markAllMessagesRead(String convId, String uid, List<String> messageIds) =>
      _service.markAllMessagesRead(convId, uid, messageIds);

  /// Stream message receipts in realtime (RTDB)
  Stream<Map<String, dynamic>> streamMessageReceipts(String convId, String msgId) =>
      _service.streamMessageReceipts(convId, msgId);

  /// Stream unread count in realtime (RTDB)
  Stream<int> streamUnreadCount(String convId, String uid) =>
      _service.streamUnreadCount(convId, uid);

  // ── Online Status ─────────────────────────────────────────────────────────

  /// Update user's online status
  Future<void> updateOnlineStatus(String userId, bool isOnline) =>
      _service.updateOnlineStatus(userId, isOnline);

  /// Stream user's online status
  Stream<Map<String, dynamic>?> streamOnlineStatus(String userId) =>
      _service.streamOnlineStatus(userId);

  // ── Chat Management ───────────────────────────────────────────────────────

  /// Pin/unpin a conversation for the current user
  Future<void> togglePin(String convId, String uid, bool pinned) =>
      _service.updateMemberPin(convId, uid, pinned);

  /// Block a user (prevents messages and notifications)
  Future<void> blockUser(String blockedUid, String blockerUid) =>
      _service.blockUser(blockedUid, blockerUid);

  /// Unblock a user
  Future<void> unblockUser(String blockedUid, String blockerUid) =>
      _service.unblockUser(blockedUid, blockerUid);

  /// Check if a user is blocked
  Future<bool> isBlocked(String userId, String currentUserId) =>
      _service.isUserBlocked(userId, currentUserId);

  /// Get list of blocked user IDs
  Future<List<String>> getBlockedUsers(String userId) =>
      _service.getBlockedUsers(userId);

  /// Delete conversation for the current user (soft delete - archives it)
  Future<void> deleteConversation(String convId, String uid) =>
      _service.archiveConversation(convId, uid);

  /// Start chat with phone number
  Future<String?> findUserByPhoneNumber(String phoneNumber) =>
      _service.findProfileByPhone(phoneNumber);
}
