import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/services/firebase_storage_service.dart';
import '../../authentication/providers/auth_providers.dart';
import '../providers/chat_providers.dart';

class ShareToChatScreen extends ConsumerStatefulWidget {
  final List<String> uris;
  final String contentType;

  const ShareToChatScreen({
    super.key,
    required this.uris,
    required this.contentType,
  });

  @override
  ConsumerState<ShareToChatScreen> createState() => _ShareToChatScreenState();
}

class _ShareToChatScreenState extends ConsumerState<ShareToChatScreen> {
  String _searchQuery = '';
  bool _isSending = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.bgDark : AppColors.bgLight;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textPrimary = isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary = isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final conversationsAsync = ref.watch(conversationsProvider);
    final currentUser = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.close, color: textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text(
          _getShareTitle(),
          style: TextStyle(color: textPrimary, fontSize: 18, fontWeight: FontWeight.w600),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: surface,
            padding: const EdgeInsets.all(16),
            child: TextField(
              onChanged: (value) => setState(() => _searchQuery = value.toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Search conversations...',
                hintStyle: TextStyle(color: textSecondary),
                prefixIcon: Icon(Icons.search, color: textSecondary),
                filled: true,
                fillColor: bg,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
              style: TextStyle(color: textPrimary),
            ),
          ),

          // Preview of shared content
          _buildPreview(isDark, surface, textPrimary, textSecondary),

          // Conversations list
          Expanded(
            child: conversationsAsync.when(
              loading: () => Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              ),
              error: (error, stack) => Center(
                child: Text('Error loading conversations', style: TextStyle(color: textSecondary)),
              ),
              data: (conversations) {
                final filteredConvs = conversations
                    .where((conv) => 
                      conv.otherUserName?.toLowerCase().contains(_searchQuery) ?? false)
                    .toList();

                if (filteredConvs.isEmpty) {
                  return Center(
                    child: Text(
                      _searchQuery.isEmpty ? 'No conversations yet' : 'No results found',
                      style: TextStyle(color: textSecondary),
                    ),
                  );
                }

                return ListView.builder(
                  itemCount: filteredConvs.length,
                  itemBuilder: (context, index) {
                    final conv = filteredConvs[index];
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundColor: AppColors.primary.withValues(alpha: 0.2),
                        backgroundImage: conv.otherUserAvatar != null
                            ? NetworkImage(conv.otherUserAvatar!)
                            : null,
                        child: conv.otherUserAvatar == null
                            ? Text(
                                (conv.otherUserName ?? 'U')[0].toUpperCase(),
                                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      title: Text(
                        conv.otherUserName ?? 'Unknown',
                        style: TextStyle(color: textPrimary, fontWeight: FontWeight.w600),
                      ),
                      subtitle: conv.lastMessageContent != null
                          ? Text(
                              conv.lastMessageContent!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: textSecondary, fontSize: 13),
                            )
                          : null,
                      trailing: _isSending
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: _isSending
                          ? null
                          : () => _sendToConversation(conv.id, currentUser?.uid ?? ''),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreview(bool isDark, Color surface, Color textPrimary, Color textSecondary) {
    return Container(
      color: surface,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          // Icon based on content type
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _getIconForType(),
              color: AppColors.primary,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          // Content info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getContentDescription(),
                  style: TextStyle(
                    color: textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${widget.uris.length} ${widget.uris.length == 1 ? 'item' : 'items'}',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _getShareTitle() {
    switch (widget.contentType) {
      case 'image':
      case 'images':
        return 'Share Image';
      case 'video':
        return 'Share Video';
      case 'text':
        return 'Share Text';
      default:
        return 'Share File';
    }
  }

  IconData _getIconForType() {
    switch (widget.contentType) {
      case 'image':
      case 'images':
        return Icons.image_rounded;
      case 'video':
        return Icons.videocam_rounded;
      case 'text':
        return Icons.text_fields_rounded;
      default:
        return Icons.insert_drive_file_rounded;
    }
  }

  String _getContentDescription() {
    switch (widget.contentType) {
      case 'image':
        return 'Photo';
      case 'images':
        return 'Photos';
      case 'video':
        return 'Video';
      case 'text':
        return 'Text message';
      default:
        return 'File';
    }
  }

  Future<void> _sendToConversation(String convId, String senderId) async {
    if (senderId.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User not logged in')),
      );
      return;
    }

    setState(() => _isSending = true);

    try {
      if (widget.contentType == 'text') {
        // Send text directly
        await ref.read(chatRepositoryProvider).sendMessage(
          convId: convId,
          senderId: senderId,
          type: 'text',
          content: widget.uris.first,
        );
      } else if (widget.contentType == 'image' || widget.contentType == 'images') {
        // Upload and send images
        for (final uriString in widget.uris) {
          final uri = Uri.parse(uriString);
          final file = File(uri.path);

          // Upload to Firebase Storage
          final downloadUrl = await FirebaseStorageService.uploadFile(
            filePath: file.path,
            remoteFilePath: 'chats/$convId/${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}',
          );

          // Send image message
          await ref.read(chatRepositoryProvider).sendMessage(
            convId: convId,
            senderId: senderId,
            type: 'image',
            mediaUrl: downloadUrl,
          );
        }
      } else if (widget.contentType == 'video') {
        // Upload and send video
        final uri = Uri.parse(widget.uris.first);
        final file = File(uri.path);

        final downloadUrl = await FirebaseStorageService.uploadFile(
          filePath: file.path,
          remoteFilePath: 'chats/$convId/${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}',
        );

        await ref.read(chatRepositoryProvider).sendMessage(
          convId: convId,
          senderId: senderId,
          type: 'video',
          mediaUrl: downloadUrl,
        );
      } else {
        // Upload and send generic file
        final uri = Uri.parse(widget.uris.first);
        final file = File(uri.path);

        final downloadUrl = await FirebaseStorageService.uploadFile(
          filePath: file.path,
          remoteFilePath: 'chats/$convId/${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}',
        );

        await ref.read(chatRepositoryProvider).sendMessage(
          convId: convId,
          senderId: senderId,
          type: 'file',
          mediaUrl: downloadUrl,
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Sent successfully!'),
            backgroundColor: Colors.green,
          ),
        );
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to send: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }
}
