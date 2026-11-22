import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/widgets/full_screen_image_viewer.dart';
import '../../../core/services/firebase_storage_service.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../profile/providers/profile_providers.dart';
import '../models/conversation.dart';
import '../services/group_service.dart';
import '../widgets/group_member_list_item.dart';
import '../widgets/mute_options_modal.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Screen displaying group information, members, and settings
class GroupInfoScreen extends ConsumerStatefulWidget {
  final String conversationId;

  const GroupInfoScreen({
    super.key,
    required this.conversationId,
  });

  @override
  ConsumerState<GroupInfoScreen> createState() => _GroupInfoScreenState();
}

class _GroupInfoScreenState extends ConsumerState<GroupInfoScreen> {
  final GroupService _groupService = GroupService();
  bool _isLoading = false;
  
  Conversation? _conversation;
  List<ConversationMember> _members = [];
  ConversationMember? _currentUserMember;

  @override
  void initState() {
    super.initState();
    _loadGroupInfo();
  }

  Future<void> _loadGroupInfo() async {
    try {
      appLogger.i('📋 Loading group info for: ${widget.conversationId}');
      final firestore = FirebaseFirestore.instance;
      
      // Load conversation
      appLogger.i('📋 Fetching conversation document...');
      final convDoc = await firestore
          .collection('conversations')
          .doc(widget.conversationId)
          .get();
      
      if (!convDoc.exists) {
        appLogger.e('❌ Conversation document does not exist');
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Group not found')),
          );
          context.pop();
        }
        return;
      }
      
      appLogger.i('✅ Conversation document fetched successfully');
      appLogger.i('📋 Conversation data: ${convDoc.data()}');
      
      _conversation = Conversation.fromJson({
        'id': convDoc.id,
        ...convDoc.data()!,
      });
      
      appLogger.i('📋 Parsed conversation: ${_conversation?.name}, type: ${_conversation?.type}');
      
      // Load members
      appLogger.i('📋 Fetching members...');
      final membersSnapshot = await firestore
          .collection('conversations')
          .doc(widget.conversationId)
          .collection('members')
          .get();
      
      appLogger.i('✅ Found ${membersSnapshot.docs.length} members');
      
      _members = membersSnapshot.docs
          .map((doc) => ConversationMember.fromJson({
                'id': doc.id,
                ...doc.data(),
              }))
          .toList();
      
      // Find current user's member document
      final currentUserId = ref.read(currentUserProvider)?.uid;
      appLogger.i('📋 Current user ID: $currentUserId');
      
      _currentUserMember = _members.firstWhere(
        (m) => m.userId == currentUserId,
        orElse: () => _members.first,
      );
      
      appLogger.i('📋 Current user role: ${_currentUserMember?.role}');
      
      // Sort members: owner first, then admins, then members
      _members.sort((a, b) {
        const roleOrder = {'owner': 0, 'admin': 1, 'member': 2};
        return (roleOrder[a.role] ?? 2).compareTo(roleOrder[b.role] ?? 2);
      });
      
      appLogger.i('✅ Group info loaded successfully');
      if (mounted) setState(() {});
    } catch (e, stackTrace) {
      appLogger.e('❌ Error loading group info', error: e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error loading group: $e')),
        );
      }
    }
  }

  Future<void> _handleMute(Duration? duration) async {
    setState(() => _isLoading = true);
    
    try {
      final currentUserId = ref.read(currentUserProvider)?.uid;
      if (currentUserId == null) return;
      
      if (duration == Duration.zero) {
        // Unmute
        await _groupService.unmuteConversation(
          conversationId: widget.conversationId,
          userId: currentUserId,
        );
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('🔔 Notifications turned on'),
              backgroundColor: Colors.green,
            ),
          );
        }
      } else {
        // Mute
        await _groupService.muteConversation(
          conversationId: widget.conversationId,
          userId: currentUserId,
          duration: duration,
        );
        
        final muteText = duration == null
            ? 'forever'
            : duration.inHours < 24
                ? '${duration.inHours} hours'
                : '${duration.inDays} days';
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('🔇 Notifications muted for $muteText'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
      
      // Reload to update mute status
      await _loadGroupInfo();
    } catch (e) {
      appLogger.e('Error updating mute status', error: e);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _handleLeaveGroup() async {
    // Check if user is owner
    if (_currentUserMember?.role == 'owner') {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Owner cannot leave. Please transfer ownership or delete the group.'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }
    
    // Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave Group?'),
        content: Text('Are you sure you want to leave "${_conversation?.name ?? 'this group'}"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    
    if (confirmed != true || !mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      final currentUserId = ref.read(currentUserProvider)?.uid;
      if (currentUserId == null) return;
      
      // Fetch user name from Firestore to ensure we have it
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();
      
      final userName = userDoc.data()?['full_name'] as String? ?? 'Unknown';
      
      await _groupService.leaveGroup(
        conversationId: widget.conversationId,
        userId: currentUserId,
        userName: userName,
      );
      
      if (mounted) {
        // Navigate back to chat list
        context.go('/chats');
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ You left the group'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error leaving group', error: e);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleToggleSendOnlyMode() async {
    final currentMode = _conversation?.sendOnlyMode ?? false;
    final newMode = !currentMode;
    
    // Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(newMode ? 'Enable Send-Only Mode?' : 'Disable Send-Only Mode?'),
        content: Text(
          newMode
              ? 'Only admins and owner will be able to send messages. Regular members will only be able to read.'
              : 'All members will be able to send messages again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(newMode ? 'Enable' : 'Disable'),
          ),
        ],
      ),
    );
    
    if (confirmed != true || !mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      final currentUserId = ref.read(currentUserProvider)?.uid;
      if (currentUserId == null) return;
      
      // Fetch user name from Firestore to ensure we have it
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();
      
      final userName = userDoc.data()?['full_name'] as String? ?? 'Unknown';
      
      await _groupService.toggleSendOnlyMode(
        conversationId: widget.conversationId,
        enableSendOnly: newMode,
        userId: currentUserId,
        userName: userName,
      );
      
      // Refresh group info
      await _loadGroupInfo();
      
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newMode
                  ? '✅ Send-only mode enabled'
                  : '✅ Send-only mode disabled',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error toggling send-only mode', error: e);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleShareInviteLink() async {
    setState(() => _isLoading = true);
    
    try {
      final currentUserId = ref.read(currentUserProvider)?.uid;
      if (currentUserId == null) return;
      
      // Generate or get existing invite code
      String inviteCode;
      if (_conversation?.inviteCode != null && _conversation!.inviteCode!.isNotEmpty) {
        inviteCode = _conversation!.inviteCode!;
      } else {
        inviteCode = await _groupService.generateInviteCode(
          conversationId: widget.conversationId,
          userId: currentUserId,
        );
        // Refresh to show the new code
        await _loadGroupInfo();
      }
      
      if (mounted) {
        setState(() => _isLoading = false);
        
        // Show dialog with invite code
        await showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Group Invite Link'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Share this code with others to invite them:'),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          inviteCode,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 2,
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.copy),
                        onPressed: () async {
                          // Copy to clipboard
                          await Clipboard.setData(ClipboardData(text: inviteCode));
                          if (context.mounted) {
                            Navigator.pop(context);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('✅ Invite code copied to clipboard'),
                                backgroundColor: Colors.green,
                              ),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Anyone with this code can join the group.',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error generating invite link', error: e);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _handleToggleMuteMember(String targetUserId, String targetUserName, bool currentlyMuted) async {
    final newMutedState = !currentlyMuted;
    
    // Confirm dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(newMutedState ? 'Mute Member?' : 'Unmute Member?'),
        content: Text(
          newMutedState
              ? '$targetUserName will not be able to send messages.'
              : '$targetUserName will be able to send messages again.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(newMutedState ? 'Mute' : 'Unmute'),
          ),
        ],
      ),
    );
    
    if (confirmed != true || !mounted) return;
    
    setState(() => _isLoading = true);
    
    try {
      final currentUserId = ref.read(currentUserProvider)?.uid;
      if (currentUserId == null) return;
      
      // Fetch user name from Firestore to ensure we have it
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(currentUserId)
          .get();
      
      final userName = userDoc.data()?['full_name'] as String? ?? 'Unknown';
      
      await _groupService.toggleMuteMember(
        conversationId: widget.conversationId,
        targetUserId: targetUserId,
        mute: newMutedState,
        userId: currentUserId,
        userName: userName,
        targetUserName: targetUserName,
      );
      
      // Refresh group info
      await _loadGroupInfo();
      
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              newMutedState
                  ? '✅ $targetUserName muted'
                  : '✅ $targetUserName unmuted',
            ),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error toggling member mute', error: e);
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    
    if (_conversation == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('Group Info'),
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Group Info'),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Group header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              ),
              child: Column(
                children: [
                  // Group avatar
                  GestureDetector(
                    onTap: () {
                      // For owner/admin: show options (view full screen or change picture)
                      if (_currentUserMember?.role == 'owner' || _currentUserMember?.role == 'admin') {
                        _showAvatarOptions(context);
                      } 
                      // For regular members: just view full screen if avatar exists
                      else if (_conversation!.avatarUrl != null) {
                        showFullScreenImage(
                          context,
                          imageUrl: _conversation!.avatarUrl!,
                          heroTag: 'group_avatar_${_conversation!.id}',
                          title: _conversation!.name ?? 'Group',
                        );
                      }
                    },
                    child: Stack(
                      children: [
                        Hero(
                          tag: 'group_avatar_${_conversation!.id}',
                          child: CircleAvatar(
                            radius: 60,
                            backgroundColor: AppColors.primarySurface,
                            backgroundImage: _conversation!.avatarUrl != null
                                ? CachedNetworkImageProvider(_conversation!.avatarUrl!)
                                : null,
                            child: _conversation!.avatarUrl == null
                                ? Icon(
                                    Icons.group,
                                    size: 60,
                                    color: Colors.white.withValues(alpha: 0.8),
                                  )
                                : null,
                          ),
                        ),
                        // Edit icon for owner/admin
                        if (_currentUserMember?.role == 'owner' || _currentUserMember?.role == 'admin')
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primary,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                                  width: 2,
                                ),
                              ),
                              child: const Icon(Icons.camera_alt, size: 20, color: Colors.white),
                            ),
                          ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Group name (tappable for owner/admin)
                  GestureDetector(
                    onTap: _currentUserMember?.role == 'owner' || _currentUserMember?.role == 'admin'
                        ? () => _showEditGroupNameDialog(context)
                        : null,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          _conversation!.name ?? 'Group',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: textPrimary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        if (_currentUserMember?.role == 'owner' || _currentUserMember?.role == 'admin') ...[
                          const SizedBox(width: 8),
                          Icon(Icons.edit, size: 18, color: AppColors.primary),
                        ],
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 8),
                  
                  // Member count
                  Text(
                    '${_members.length} ${_members.length == 1 ? 'member' : 'members'}',
                    style: TextStyle(
                      fontSize: 14,
                      color: textSecondary,
                    ),
                  ),
                  
                  if (_conversation!.description != null && _conversation!.description!.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      _conversation!.description!,
                      style: TextStyle(
                        fontSize: 14,
                        color: textSecondary,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ],
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Actions section
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  ListTile(
                    leading: Icon(
                      _currentUserMember?.isMuted == true
                          ? Icons.notifications_off
                          : Icons.notifications,
                      color: AppColors.primary,
                    ),
                    title: Text(
                      _currentUserMember?.isMuted == true
                          ? 'Notifications muted'
                          : 'Mute notifications',
                    ),
                    subtitle: _currentUserMember?.isMuted == true &&
                            _currentUserMember?.mutedUntil != null
                        ? Text(
                            'Until ${_formatMutedUntil(_currentUserMember!.mutedUntil!)}',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          )
                        : null,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => showMuteOptionsModal(
                      context: context,
                      isCurrentlyMuted: _currentUserMember?.isMuted ?? false,
                      mutedUntil: _currentUserMember?.mutedUntil,
                      onMuteSelected: _handleMute,
                    ),
                  ),
                  
                  // Admin/Owner only actions
                  if (_currentUserMember?.role == 'owner' ||
                      _currentUserMember?.role == 'admin') ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: Icon(
                        (_conversation?.sendOnlyMode ?? false)
                            ? Icons.lock_open
                            : Icons.lock,
                        color: AppColors.primary,
                      ),
                      title: Text(
                        (_conversation?.sendOnlyMode ?? false)
                            ? 'Disable send-only mode'
                            : 'Enable send-only mode',
                      ),
                      subtitle: const Text(
                        'Only admins can send messages',
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: _handleToggleSendOnlyMode,
                    ),
                  ],
                  
                  // Share invite link - available to ALL members
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.share,
                      color: AppColors.primary,
                    ),
                    title: const Text('Share invite link'),
                    subtitle: _conversation?.inviteCode != null
                        ? Text(
                            'Code: ${_conversation!.inviteCode}',
                            style: const TextStyle(fontSize: 12, color: Colors.grey),
                          )
                        : null,
                    trailing: const Icon(Icons.chevron_right),
                    onTap: _handleShareInviteLink,
                  ),
                  
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(
                      Icons.exit_to_app,
                      color: Colors.red,
                    ),
                    title: const Text(
                      'Leave group',
                      style: TextStyle(color: Colors.red),
                    ),
                    trailing: const Icon(Icons.chevron_right, color: Colors.red),
                    onTap: _handleLeaveGroup,
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Members section
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    'Members',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: textPrimary,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '(${_members.length})',
                    style: TextStyle(
                      fontSize: 16,
                      color: textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 8),
            
            // Member list
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: _members.length,
                separatorBuilder: (context, index) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final member = _members[index];
                  final currentUserId = ref.read(currentUserProvider)?.uid;
                  final isCurrentUser = member.userId == currentUserId;
                  
                  // Get user profile
                  final userProfileAsync = ref.watch(
                    userProfileByIdProvider(member.userId),
                  );
                  
                  return userProfileAsync.when(
                    data: (profile) {
                      final isMuted = _conversation?.mutedMembers?.contains(member.userId) ?? false;
                      final isOwnerOrAdmin = _currentUserMember?.role == 'owner' || _currentUserMember?.role == 'admin';
                      
                      return GroupMemberListItem(
                        userId: member.userId,
                        name: profile?.fullName ?? 'Unknown',
                        avatarUrl: profile?.avatarUrl,
                        role: member.role,
                        isCurrentUser: isCurrentUser,
                        isMuted: isMuted,
                        showMuteButton: isOwnerOrAdmin,
                        onTap: isCurrentUser
                            ? null
                            : () => context.push('/chats/user/${member.userId}'),
                        onMute: isOwnerOrAdmin && !isCurrentUser && member.role != 'owner' && member.role != 'admin'
                            ? () => _handleToggleMuteMember(
                                  member.userId,
                                  profile?.fullName ?? 'Unknown',
                                  isMuted,
                                )
                            : null,
                      );
                    },
                    loading: () => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primarySurface,
                        child: const Icon(Icons.person, color: Colors.white),
                      ),
                      title: const Text('Loading...'),
                    ),
                    error: (error, stack) => ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primarySurface,
                        child: const Icon(Icons.person, color: Colors.white),
                      ),
                      title: Text(member.userId),
                      subtitle: const Text('Error loading profile'),
                    ),
                  );
                },
              ),
            ),
            
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  String _formatMutedUntil(DateTime mutedUntil) {
    final now = DateTime.now();
    final difference = mutedUntil.difference(now);
    
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} min';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h';
    } else if (difference.inDays == 1) {
      return 'tomorrow';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d';
    } else {
      return '${mutedUntil.day}/${mutedUntil.month}/${mutedUntil.year}';
    }
  }

  /// Show dialog to edit group name
  void _showEditGroupNameDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textController = TextEditingController(text: _conversation?.name ?? '');
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
        title: Text(
          'Edit Group Name',
          style: TextStyle(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        content: TextField(
          controller: textController,
          autofocus: true,
          maxLength: 50,
          decoration: InputDecoration(
            hintText: 'Enter group name',
            hintStyle: TextStyle(
              color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(color: AppColors.primary, width: 2),
            ),
          ),
          style: TextStyle(
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: TextStyle(
                color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () async {
              final newName = textController.text.trim();
              if (newName.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Group name cannot be empty')),
                );
                return;
              }
              
              Navigator.of(context).pop();
              
              try {
                final currentUser = ref.read(currentUserProvider);
                if (currentUser == null) return;
                
                // Get user profile for display name
                final profileAsync = await ref.read(userProfileByIdProvider(currentUser.uid).future);
                final userName = profileAsync?.fullName ?? 'User';
                
                await GroupService().editGroupName(
                  conversationId: widget.conversationId,
                  newName: newName,
                  userId: currentUser.uid,
                  userName: userName,
                );
                
                // Refresh conversation data
                _loadGroupInfo();
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('✅ Group name updated'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                appLogger.e('Error editing group name', error: e);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to update group name: ${e.toString()}'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  /// Show avatar options (view or change)
  void _showAvatarOptions(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_conversation!.avatarUrl != null)
              ListTile(
                leading: const Icon(Icons.visibility, color: AppColors.primary),
                title: Text(
                  'View Photo',
                  style: TextStyle(
                    color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                  ),
                ),
                onTap: () {
                  Navigator.pop(context);
                  showFullScreenImage(
                    context,
                    imageUrl: _conversation!.avatarUrl!,
                    heroTag: 'group_avatar_${_conversation!.id}',
                    title: _conversation!.name ?? 'Group',
                  );
                },
              ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primary),
              title: Text(
                'Choose from Gallery',
                style: TextStyle(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _changeGroupPicture(ImageSource.gallery);
              },
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: AppColors.primary),
              title: Text(
                'Take Photo',
                style: TextStyle(
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
              ),
              onTap: () {
                Navigator.pop(context);
                _changeGroupPicture(ImageSource.camera);
              },
            ),
            if (_conversation!.avatarUrl != null)
              ListTile(
                leading: const Icon(Icons.delete, color: Colors.red),
                title: const Text(
                  'Remove Photo',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _removeGroupPicture();
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Change group picture
  Future<void> _changeGroupPicture(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: source,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );
      
      if (pickedFile == null) return;
      
      if (!mounted) return;
      
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
      
      // Upload to Firebase Storage
      final file = File(pickedFile.path);
      final fileName = 'group_avatars/${widget.conversationId}_${DateTime.now().millisecondsSinceEpoch}.jpg';
      
      final downloadUrl = await FirebaseStorageService.uploadFile(
        filePath: file.path,
        remoteFilePath: fileName,
      );
      
      // Update group picture
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) return;
      
      final profileAsync = await ref.read(userProfileByIdProvider(currentUser.uid).future);
      final userName = profileAsync?.fullName ?? 'User';
      
      await GroupService().editGroupPicture(
        conversationId: widget.conversationId,
        newAvatarUrl: downloadUrl,
        userId: currentUser.uid,
        userName: userName,
      );
      
      // Refresh conversation data
      _loadGroupInfo();
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Group picture updated'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error changing group picture', error: e);
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update picture: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Remove group picture
  Future<void> _removeGroupPicture() async {
    try {
      // Show loading
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(),
        ),
      );
      
      final currentUser = ref.read(currentUserProvider);
      if (currentUser == null) return;
      
      final profileAsync = await ref.read(userProfileByIdProvider(currentUser.uid).future);
      final userName = profileAsync?.fullName ?? 'User';
      
      // Set avatar to null
      await GroupService().editGroupPicture(
        conversationId: widget.conversationId,
        newAvatarUrl: '',
        userId: currentUser.uid,
        userName: userName,
      );
      
      // Refresh conversation data
      _loadGroupInfo();
      
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Group picture removed'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      appLogger.e('Error removing group picture', error: e);
      if (mounted) {
        Navigator.pop(context); // Close loading dialog
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to remove picture: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
