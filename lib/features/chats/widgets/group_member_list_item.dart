import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_theme.dart';
import '../providers/chat_providers.dart';

/// List item widget for displaying a group member
class GroupMemberListItem extends ConsumerWidget {
  final String userId;
  final String name;
  final String? avatarUrl;
  final String role; // owner, admin, member
  final VoidCallback? onTap;
  final VoidCallback? onRemove;
  final VoidCallback? onMute; // Callback for mute/unmute action
  final bool showRemoveButton;
  final bool showMuteButton; // Show mute button (for admins)
  final bool isCurrentUser;
  final bool isMuted; // Whether this member is muted

  const GroupMemberListItem({
    super.key,
    required this.userId,
    required this.name,
    this.avatarUrl,
    required this.role,
    this.onTap,
    this.onRemove,
    this.onMute,
    this.showRemoveButton = false,
    this.showMuteButton = false,
    this.isCurrentUser = false,
    this.isMuted = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;
    
    // Watch online status from RTDB
    final onlineStatusAsync = ref.watch(userOnlineStatusProvider(userId));
    final isOnline = onlineStatusAsync.valueOrNull ?? false;

    return ListTile(
      leading: Stack(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.primarySurface,
            backgroundImage: avatarUrl != null
                ? CachedNetworkImageProvider(avatarUrl!)
                : null,
            child: avatarUrl == null
                ? Text(
                    name.isNotEmpty ? name[0].toUpperCase() : '?',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  )
                : null,
          ),
          // Online status indicator
          if (isOnline)
            Positioned(
              right: 0,
              bottom: 0,
              child: Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: Colors.green,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
                    width: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
      title: Row(
        children: [
          Expanded(
            child: Text(
              name,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: textPrimary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (role == 'owner')
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.star,
                    size: 12,
                    color: AppColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Owner',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
            )
          else if (role == 'admin')
            Container(
              margin: const EdgeInsets.only(left: 8),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.orange.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.shield,
                    size: 12,
                    color: Colors.orange,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'Admin',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange[700],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      subtitle: Row(
        children: [
          if (isOnline)
            Text(
              'Online',
              style: TextStyle(
                fontSize: 13,
                color: Colors.green[600],
                fontWeight: FontWeight.w500,
              ),
            )
          else
            Text(
              isCurrentUser ? 'You' : 'Tap to view profile',
              style: TextStyle(
                fontSize: 13,
                color: textSecondary,
              ),
            ),
          if (isMuted) ...[
            const SizedBox(width: 8),
            Icon(
              Icons.mic_off,
              size: 14,
              color: Colors.red[400],
            ),
            const SizedBox(width: 4),
            Text(
              'Muted',
              style: TextStyle(
                fontSize: 12,
                color: Colors.red[400],
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ],
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (showMuteButton && !isCurrentUser && role != 'owner' && role != 'admin')
            IconButton(
              icon: Icon(
                isMuted ? Icons.mic : Icons.mic_off,
                color: isMuted ? Colors.green[400] : Colors.red[400],
                size: 20,
              ),
              onPressed: onMute,
              tooltip: isMuted ? 'Unmute member' : 'Mute member',
            ),
          if (showRemoveButton && !isCurrentUser && role != 'owner')
            IconButton(
              icon: Icon(
                Icons.remove_circle_outline,
                color: Colors.red[400],
              ),
              onPressed: onRemove,
              tooltip: 'Remove from group',
            ),
        ],
      ),
      onTap: onTap,
    );
  }
}
