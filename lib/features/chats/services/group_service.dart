import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/utils/logger.dart';

/// Service for managing group chat operations
class GroupService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Mute a conversation for the current user
  /// 
  /// [conversationId] - The conversation to mute
  /// [userId] - The current user ID
  /// [duration] - Duration to mute (null = forever)
  Future<void> muteConversation({
    required String conversationId,
    required String userId,
    Duration? duration,
  }) async {
    appLogger.i('ðŸ”‡ Muting conversation $conversationId for user $userId');
    
    try {
      final DateTime? mutedUntil = duration != null 
          ? DateTime.now().add(duration)
          : null;
      
      appLogger.d('   Muted until: ${mutedUntil ?? "forever"}');
      
      // Update the ConversationMember document
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .update({
        'is_muted': true,
        'muted_until': mutedUntil != null 
            ? Timestamp.fromDate(mutedUntil)
            : null,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      appLogger.i('âœ… Conversation muted successfully');
    } catch (e) {
      appLogger.e('âŒ Error muting conversation', error: e);
      rethrow;
    }
  }

  /// Unmute a conversation for the current user
  /// 
  /// [conversationId] - The conversation to unmute
  /// [userId] - The current user ID
  Future<void> unmuteConversation({
    required String conversationId,
    required String userId,
  }) async {
    appLogger.i('ðŸ”” Unmuting conversation $conversationId for user $userId');
    
    try {
      // Update the ConversationMember document
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .update({
        'is_muted': false,
        'muted_until': null,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      appLogger.i('âœ… Conversation unmuted successfully');
    } catch (e) {
      appLogger.e('âŒ Error unmuting conversation', error: e);
      rethrow;
    }
  }

  /// Leave a group conversation
  /// 
  /// [conversationId] - The group to leave
  /// [userId] - The current user ID
  /// [userName] - The user's display name (for system message)
  Future<void> leaveGroup({
    required String conversationId,
    required String userId,
    required String userName,
  }) async {
    appLogger.i('ðŸšª User $userId leaving group $conversationId');
    
    try {
      // Get the conversation to check if user is owner
      final conversationDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      
      if (!conversationDoc.exists) {
        throw Exception('Conversation not found');
      }
      
      final conversationData = conversationDoc.data()!;
      final participantIds = List<String>.from(conversationData['participant_ids'] ?? []);
      final createdBy = conversationData['created_by'] as String?;
      
      // Check if user is the owner
      if (createdBy == userId) {
        throw Exception('Owner cannot leave the group. Please transfer ownership or delete the group.');
      }
      
      // Check if user is in the group
      if (!participantIds.contains(userId)) {
        throw Exception('You are not a member of this group');
      }
      
      appLogger.d('   Removing user from participant list');
      
      // Remove user from participant_ids
      participantIds.remove(userId);
      
      // Update conversation
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'participant_ids': participantIds,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Delete the user's ConversationMember document
      appLogger.d('   Deleting member document');
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .delete();
      
      // Add system message
      appLogger.d('   Adding system message');
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'type': 'system',
        'content': '$userName left the group',
        'sender_id': userId,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… User left group successfully');
    } catch (e) {
      appLogger.e('âŒ Error leaving group', error: e);
      rethrow;
    }
  }

  /// Add members to a group
  /// 
  /// [conversationId] - The group to add members to
  /// [userIds] - List of user IDs to add
  /// [addedBy] - User ID of the person adding members
  /// [addedByName] - Name of the person adding members (for system message)
  Future<void> addMembers({
    required String conversationId,
    required List<String> userIds,
    required String addedBy,
    required String addedByName,
  }) async {
    appLogger.i('âž• Adding ${userIds.length} members to group $conversationId');
    
    try {
      // Get the conversation
      final conversationDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      
      if (!conversationDoc.exists) {
        throw Exception('Conversation not found');
      }
      
      final conversationData = conversationDoc.data()!;
      final participantIds = List<String>.from(conversationData['participant_ids'] ?? []);
      
      // Filter out users already in the group
      final newUserIds = userIds.where((id) => !participantIds.contains(id)).toList();
      
      if (newUserIds.isEmpty) {
        appLogger.w('âš ï¸ All users are already in the group');
        return;
      }
      
      appLogger.d('   Adding ${newUserIds.length} new members');
      
      // Add new members to participant_ids
      participantIds.addAll(newUserIds);
      
      // Update conversation
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'participant_ids': participantIds,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Create ConversationMember documents for new members
      final batch = _firestore.batch();
      
      for (final userId in newUserIds) {
        final memberRef = _firestore
            .collection('conversations')
            .doc(conversationId)
            .collection('members')
            .doc(userId);
        
        batch.set(memberRef, {
          'conversation_id': conversationId,
          'user_id': userId,
          'role': 'member',
          'is_pinned': false,
          'is_archived': false,
          'is_muted': false,
          'joined_at': FieldValue.serverTimestamp(),
        });
      }
      
      await batch.commit();
      
      // Add system message
      final addedNames = newUserIds.length == 1 
          ? '1 member'
          : '${newUserIds.length} members';
      
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'type': 'system',
        'content': '$addedByName added $addedNames',
        'sender_id': addedBy,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Members added successfully');
    } catch (e) {
      appLogger.e('âŒ Error adding members', error: e);
      rethrow;
    }
  }

  /// Remove a member from a group
  /// 
  /// [conversationId] - The group to remove member from
  /// [userId] - User ID to remove
  /// [removedBy] - User ID of the person removing the member
  /// [removedByName] - Name of the person removing
  /// [removedUserName] - Name of the person being removed (for system message)
  Future<void> removeMember({
    required String conversationId,
    required String userId,
    required String removedBy,
    required String removedByName,
    required String removedUserName,
  }) async {
    appLogger.i('âž– Removing user $userId from group $conversationId');
    
    try {
      // Get the conversation
      final conversationDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      
      if (!conversationDoc.exists) {
        throw Exception('Conversation not found');
      }
      
      final conversationData = conversationDoc.data()!;
      final participantIds = List<String>.from(conversationData['participant_ids'] ?? []);
      final createdBy = conversationData['created_by'] as String?;
      
      // Cannot remove the owner
      if (createdBy == userId) {
        throw Exception('Cannot remove the group owner');
      }
      
      // Check if user is in the group
      if (!participantIds.contains(userId)) {
        throw Exception('User is not a member of this group');
      }
      
      // Remove user from participant_ids
      participantIds.remove(userId);
      
      // Update conversation
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'participant_ids': participantIds,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Delete the user's ConversationMember document
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .delete();
      
      // Add system message
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'type': 'system',
        'content': '$removedUserName was removed by $removedByName',
        'sender_id': removedBy,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Member removed successfully');
    } catch (e) {
      appLogger.e('âŒ Error removing member', error: e);
      rethrow;
    }
  }

  /// Check if current user's mute has expired and update if needed
  /// Returns true if conversation is currently muted
  Future<bool> checkAndUpdateMuteStatus({
    required String conversationId,
    required String userId,
  }) async {
    try {
      final memberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .get();
      
      if (!memberDoc.exists) return false;
      
      final data = memberDoc.data()!;
      final isMuted = data['is_muted'] as bool? ?? false;
      final mutedUntil = data['muted_until'] as Timestamp?;
      
      if (!isMuted) return false;
      
      // If muted forever (mutedUntil is null), return true
      if (mutedUntil == null) return true;
      
      // Check if mute has expired
      final now = DateTime.now();
      final muteExpiry = mutedUntil.toDate();
      
      if (now.isAfter(muteExpiry)) {
        // Mute has expired, unmute automatically
        appLogger.d('ðŸ”” Mute expired for conversation $conversationId, unmuting');
        await unmuteConversation(
          conversationId: conversationId,
          userId: userId,
        );
        return false;
      }
      
      return true;
    } catch (e) {
      appLogger.e('âŒ Error checking mute status', error: e);
      return false;
    }
  }

  /// Edit group name (owner/admin only)
  /// 
  /// [conversationId] - The group to edit
  /// [newName] - The new group name
  /// [userId] - The current user ID
  /// [userName] - The user's display name (for system message)
  Future<void> editGroupName({
    required String conversationId,
    required String newName,
    required String userId,
    required String userName,
  }) async {
    appLogger.i('âœï¸ Editing group name for $conversationId');
    
    try {
      // Check if user is owner or admin
      final memberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .get();
      
      if (!memberDoc.exists) {
        throw Exception('User is not a member of this group');
      }
      
      final role = memberDoc.data()?['role'] as String?;
      if (role != 'owner' && role != 'admin') {
        throw Exception('Only owners and admins can edit group name');
      }
      
      // Get old name for system message
      final conversationDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      
      final oldName = conversationDoc.data()?['name'] as String? ?? 'Group';
      
      // Update conversation name
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'name': newName,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Add system message
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'sender_id': userId,
        'type': 'system',
        'content': '$userName changed the group name from "$oldName" to "$newName"',
        'created_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Group name updated successfully');
    } catch (e) {
      appLogger.e('âŒ Error editing group name', error: e);
      rethrow;
    }
  }

  /// Edit group picture (owner/admin only)
  /// 
  /// [conversationId] - The group to edit
  /// [newAvatarUrl] - The new avatar URL (from storage), empty string to remove
  /// [userId] - The current user ID
  /// [userName] - The user's display name (for system message)
  Future<void> editGroupPicture({
    required String conversationId,
    required String newAvatarUrl,
    required String userId,
    required String userName,
  }) async {
    appLogger.i('ðŸ–¼ï¸ Editing group picture for $conversationId');
    
    try {
      // Check if user is owner or admin
      final memberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .get();
      
      if (!memberDoc.exists) {
        throw Exception('User is not a member of this group');
      }
      
      final role = memberDoc.data()?['role'] as String?;
      if (role != 'owner' && role != 'admin') {
        throw Exception('Only owners and admins can edit group picture');
      }
      
      final bool isRemoving = newAvatarUrl.isEmpty;
      
      // Update conversation avatar
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'avatar_url': isRemoving ? FieldValue.delete() : newAvatarUrl,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Add system message
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'sender_id': userId,
        'type': 'system',
        'content': isRemoving
            ? '$userName removed the group picture'
            : '$userName changed the group picture',
        'created_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Group picture updated successfully');
    } catch (e) {
      appLogger.e('âŒ Error editing group picture', error: e);
      rethrow;
    }
  }

  /// Toggle send-only mode (mute all members except admins/owner)
  /// Only owner/admin can perform this action
  Future<void> toggleSendOnlyMode({
    required String conversationId,
    required bool enableSendOnly,
    required String userId,
    required String userName,
  }) async {
    try {
      appLogger.i('ðŸ”‡ Toggling send-only mode: $enableSendOnly');
      
      // Get member document to check role
      final memberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .get();
      
      if (!memberDoc.exists) {
        throw Exception('You are not a member of this group');
      }
      
      final role = memberDoc.data()?['role'] as String?;
      if (role != 'owner' && role != 'admin') {
        throw Exception('Only admins and owners can toggle send-only mode');
      }
      
      // Update send_only_mode field
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'send_only_mode': enableSendOnly,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Post system message
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'sender_id': userId,
        'type': 'system',
        'content': enableSendOnly
            ? '$userName enabled send-only mode. Only admins can send messages.'
            : '$userName disabled send-only mode. All members can send messages.',
        'created_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Send-only mode toggled successfully');
    } catch (e) {
      appLogger.e('âŒ Error toggling send-only mode', error: e);
      rethrow;
    }
  }

  /// Mute/unmute a specific member
  /// Only owner/admin can perform this action
  Future<void> toggleMuteMember({
    required String conversationId,
    required String targetUserId,
    required bool mute,
    required String userId,
    required String userName,
    required String targetUserName,
  }) async {
    try {
      appLogger.i('ðŸ”‡ ${mute ? "Muting" : "Unmuting"} member: $targetUserId');
      
      // Get member document to check role
      final memberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .get();
      
      if (!memberDoc.exists) {
        throw Exception('You are not a member of this group');
      }
      
      final role = memberDoc.data()?['role'] as String?;
      if (role != 'owner' && role != 'admin') {
        throw Exception('Only admins and owners can mute members');
      }
      
      // Get target member to check their role
      final targetMemberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(targetUserId)
          .get();
      
      if (!targetMemberDoc.exists) {
        throw Exception('Target user is not a member of this group');
      }
      
      final targetRole = targetMemberDoc.data()?['role'] as String?;
      if (targetRole == 'owner' || targetRole == 'admin') {
        throw Exception('Cannot mute admins or owner');
      }
      
      // Update muted_members array
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'muted_members': mute
            ? FieldValue.arrayUnion([targetUserId])
            : FieldValue.arrayRemove([targetUserId]),
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Post system message
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'sender_id': userId,
        'type': 'system',
        'content': mute
            ? '$userName muted $targetUserName'
            : '$userName unmuted $targetUserName',
        'created_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Member mute status toggled successfully');
    } catch (e) {
      appLogger.e('âŒ Error toggling member mute status', error: e);
      rethrow;
    }
  }

  /// Generate a unique invite code for the group
  /// Any member can generate/view the invite code
  Future<String> generateInviteCode({
    required String conversationId,
    required String userId,
  }) async {
    try {
      appLogger.i('ðŸ”— Generating/fetching invite code for group');
      
      // Get conversation to check if user is a member and if code already exists
      final convDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .get();
      
      if (!convDoc.exists) {
        throw Exception('Conversation not found');
      }
      
      // Check if user is a member
      final memberDoc = await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .get();
      
      if (!memberDoc.exists) {
        throw Exception('You are not a member of this group');
      }
      
      // Check if invite code already exists
      final existingCode = convDoc.data()?['invite_code'] as String?;
      if (existingCode != null && existingCode.isNotEmpty) {
        appLogger.i('âœ… Returning existing invite code: $existingCode');
        return existingCode;
      }
      
      // Generate a 8-character alphanumeric code
      const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
      final random = DateTime.now().millisecondsSinceEpoch;
      final code = List.generate(
        8,
        (index) => chars[(random + index) % chars.length],
      ).join();
      
      // Update invite_code field
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'invite_code': code,
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      appLogger.i('âœ… Invite code generated: $code');
      return code;
    } catch (e) {
      appLogger.e('âŒ Error generating invite code', error: e);
      rethrow;
    }
  }

  /// Join a group using an invite code
  Future<String> joinGroupByInviteCode({
    required String inviteCode,
    required String userId,
    required String userName,
    String? userAvatar,
  }) async {
    try {
      appLogger.i('ðŸ”— Attempting to join group with invite code: $inviteCode');
      
      // Find conversation with this invite code
      final querySnapshot = await _firestore
          .collection('conversations')
          .where('invite_code', isEqualTo: inviteCode.toUpperCase())
          .where('type', isEqualTo: 'group')
          .limit(1)
          .get();
      
      if (querySnapshot.docs.isEmpty) {
        throw Exception('Invalid invite code');
      }
      
      final convDoc = querySnapshot.docs.first;
      final conversationId = convDoc.id;
      final members = List<Map<String, dynamic>>.from(
        convDoc.data()['members'] ?? []
      );
      
      // Check if user is already a member
      final isAlreadyMember = members.any((m) => m['user_id'] == userId);
      if (isAlreadyMember) {
        throw Exception('You are already a member of this group');
      }
      
      // Add user to members subcollection
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('members')
          .doc(userId)
          .set({
        'conversation_id': conversationId,
        'user_id': userId,
        'role': 'member',
        'is_pinned': false,
        'is_archived': false,
        'is_muted': false,
        'joined_at': FieldValue.serverTimestamp(),
      });
      
      // Add user to conversation document
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .update({
        'participant_ids': FieldValue.arrayUnion([userId]),
        'updated_at': FieldValue.serverTimestamp(),
      });
      
      // Post system message
      await _firestore
          .collection('conversations')
          .doc(conversationId)
          .collection('messages')
          .doc()
          .set({
        'sender_id': userId,
        'type': 'system',
        'content': '$userName joined using invite link',
        'created_at': FieldValue.serverTimestamp(),
        'deleted_by': [],
        'read_by': [],
        'media_urls': [],
        'skip_notification': true,
      });
      
      appLogger.i('âœ… Successfully joined group');
      return conversationId;
    } catch (e) {
      appLogger.e('âŒ Error joining group by invite code', error: e);
      rethrow;
    }
  }
}
