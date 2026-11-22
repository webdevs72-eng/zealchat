import 'dart:io';
import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/services/lifecycle_service.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../authentication/models/user_profile.dart';
import '../../profile/providers/profile_providers.dart';
import '../models/status.dart';
import '../providers/status_providers.dart';
import '../repositories/status_repository.dart';

// ── Status View Model ──────────────────────────────────────────────────────

class StatusView {
  final String userId;
  final String? userName;
  final String? userAvatar;
  final DateTime viewedAt;

  StatusView({
    required this.userId,
    this.userName,
    this.userAvatar,
    required this.viewedAt,
  });
}

// ── Main Status Tab Screen ─────────────────────────────────────────────────

class StatusTabScreen extends ConsumerWidget {
  const StatusTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final statusAsync = ref.watch(statusUpdatesProvider);
    final myStatusAsync = ref.watch(myStatusUpdatesProvider);
    final currentUserId = ref.watch(currentUserProvider)?.uid;

    appLogger.i('🔍 Building StatusTabScreen');
    appLogger.i('📋 currentUserId: $currentUserId');
    appLogger.i('👤 myStatusAsync state: ${myStatusAsync.asData?.value.length ?? 0} my statuses');
    appLogger.i('👥 statusAsync state: ${statusAsync.asData?.value.length ?? 0} other statuses');

    return Scaffold(
      appBar: AppBar(
        title: const Text('Status'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(statusUpdatesProvider);
          ref.read(myStatusUpdatesProvider.notifier).refresh();
        },
        child: ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // My Status Section
            _MyStatusSection(currentUserId: currentUserId),
            const Divider(height: 1),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Text(
                'Recent updates',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
            // Other Users' Statuses
            statusAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (e, _) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text('Failed to load statuses: $e'),
                ),
              ),
              data: (statuses) {
                final others = statuses.where((s) => s.id != currentUserId).toList();
                if (others.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(48),
                    child: Center(
                      child: Column(
                        children: [
                          Icon(Icons.update, size: 64, color: Colors.grey[400]),
                          const SizedBox(height: 16),
                          Text('No recent updates',
                              style: TextStyle(fontSize: 16, color: Colors.grey[600])),
                        ],
                      ),
                    ),
                  );
                }
                
                // Group statuses by user and get the latest one per user
                final Map<String, List<Status>> groupedByUser = {};
                for (final status in others) {
                  if (!groupedByUser.containsKey(status.userId)) {
                    groupedByUser[status.userId] = [];
                  }
                  groupedByUser[status.userId]!.add(status);
                }
                
                // Get the latest status for each user
                final userStatuses = groupedByUser.entries.map((entry) {
                  final statusList = entry.value;
                  statusList.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                  return statusList.first;
                }).toList();
                
                // Sort by creation time descending
                userStatuses.sort((a, b) => b.createdAt.compareTo(a.createdAt));
                
                return Column(
                  children: userStatuses.map((status) {
                    // Count total statuses for this user
                    final userAllStatuses = groupedByUser[status.userId] ?? [];
                    final totalStatusCount = userAllStatuses.length;
                    
                    return ListTile(
                      leading: CircleAvatar(
                        radius: 28,
                        backgroundColor: AppTheme.primaryColor,
                        child: CircleAvatar(
                          radius: 26,
                          backgroundImage: status.userAvatar != null
                              ? NetworkImage(status.userAvatar!)
                              : null,
                          backgroundColor: Colors.grey[300],
                          child: status.userAvatar == null
                              ? Text(status.userName?[0].toUpperCase() ?? '?',
                                  style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))
                              : null,
                        ),
                      ),
                      title: Text(status.userName ?? 'Unknown',
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      subtitle: Text(_formatTime(status.createdAt),
                          style: TextStyle(color: Colors.grey[600], fontSize: 13)),
                      trailing: totalStatusCount > 1
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppTheme.primaryColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '$totalStatusCount',
                                style: const TextStyle(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            )
                          : null,
                      onTap: () {
                        // Open status viewer with the list of all statuses from this user
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StatusViewerScreenWithList(
                              statuses: userAllStatuses,
                              initialIndex: 0,
                            ),
                          ),
                        );
                      },
                    );
                  }).toList(),
                );
              },
            ),
          ],
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: 'status_text',
            onPressed: () => _showAddTextStatusSheet(context, ref),
            backgroundColor: Colors.grey[200],
            child: const Icon(Icons.edit, color: AppTheme.primaryColor),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'status_camera',
            onPressed: () => _pickMediaStatus(context, ref),
            backgroundColor: AppTheme.primaryColor,
            child: const Icon(Icons.camera_alt, color: Colors.white),
          ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(dt);
  }

  void _showAddTextStatusSheet(BuildContext context, WidgetRef ref) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (_) => _AddTextStatusSheet(
        onPosted: () {
          ref.invalidate(statusUpdatesProvider);
          ref.read(myStatusUpdatesProvider.notifier).refresh();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Status posted!'), backgroundColor: Colors.green),
          );
        },
      ),
    );
  }

  Future<void> _pickMediaStatus(BuildContext context, WidgetRef ref) async {
    final picker = ImagePicker();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt),
              title: const Text('Camera'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !context.mounted) return;

    // CRITICAL: Set picker active flag BEFORE opening picker to prevent lifecycle restart
    LifecycleService.setImagePickerActive(true);
    appLogger.d('📸 [IMAGE-PICKER] Opening ${source == ImageSource.camera ? "camera" : "gallery"}');
    
    try {
      final file = await picker.pickImage(source: source);
      
      // Reset flag after picker closes
      LifecycleService.setImagePickerActive(false);
      appLogger.d('📸 [IMAGE-PICKER] Picker closed, file selected: ${file != null}');
      
      if (file == null || !context.mounted) return;

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => _MediaStatusPreviewScreen(
            file: file,
            onPosted: () {
              ref.invalidate(statusUpdatesProvider);
              ref.read(myStatusUpdatesProvider.notifier).refresh();
            },
          ),
        ),
      );
    } catch (e) {
      // Ensure flag is reset even on error
      LifecycleService.setImagePickerActive(false);
      appLogger.e('📸 [IMAGE-PICKER] Error: $e');
      rethrow;
    }
  }
}

// ── My Status Section Widget ──────────────────────────────────────────────

class _MyStatusSection extends ConsumerWidget {
  final String? currentUserId;
  const _MyStatusSection({required this.currentUserId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final myStatusAsync = ref.watch(myStatusUpdatesProvider);
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;

    return myStatusAsync.when(
      loading: () => const ListTile(
        leading: CircleAvatar(radius: 28, backgroundColor: Colors.grey),
        title: Text('Loading...'),
      ),
      error: (_, _) => const ListTile(
        leading: CircleAvatar(radius: 28, child: Icon(Icons.error)),
        title: Text('Error loading'),
      ),
      data: (myStatuses) {
        final hasStatus = myStatuses.isNotEmpty;
        return ListTile(
          leading: Stack(
            children: [
              CircleAvatar(
                radius: 28,
                backgroundImage: profile?.avatarUrl != null
                    ? NetworkImage(profile!.avatarUrl!)
                    : null,
                backgroundColor: Colors.grey[300],
                child: profile?.avatarUrl == null
                    ? Text(profile?.fullName[0].toUpperCase() ?? 'U',
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))
                    : null,
              ),
              Positioned(
                right: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    color: hasStatus ? Colors.green : AppTheme.primaryColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 2),
                  ),
                  padding: const EdgeInsets.all(4),
                  child: Icon(
                    hasStatus ? Icons.refresh : Icons.add,
                    size: 12,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          title: const Text('My Status', style: TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            hasStatus ? 'Tap to view or add' : 'Tap to add status update',
            style: TextStyle(color: Colors.grey[600], fontSize: 13),
          ),
          onTap: () {
            if (hasStatus) {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => _MyStatusListScreen(statuses: myStatuses, profile: profile),
                ),
              );
            } else {
              // Show add status dialog
              showModalBottomSheet(
                context: context,
                isScrollControlled: true,
                builder: (_) => _AddTextStatusSheet(
                  onPosted: () {
                    ref.invalidate(statusUpdatesProvider);
                    ref.read(myStatusUpdatesProvider.notifier).refresh();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Status posted!'), backgroundColor: Colors.green),
                    );
                  },
                ),
              );
            }
          },
        );
      },
    );
  }
}

// ── My Status List Screen ─────────────────────────────────────────────────

class _MyStatusListScreen extends ConsumerWidget {
  final List<Status> statuses;
  final UserProfile? profile;

  const _MyStatusListScreen({required this.statuses, required this.profile});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Status'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
      ),
      body: ListView.builder(
        itemCount: statuses.length,
        itemBuilder: (context, index) {
          final status = statuses[index];
          return ListTile(
            leading: _buildThumbnail(status),
            title: Row(
              children: [
                Icon(_getIcon(status.type), size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(status.type.isNotEmpty 
                    ? status.type[0].toUpperCase() + status.type.substring(1)
                    : '',
                    style: const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
            subtitle: Text(status.content ?? 'Media',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                FutureBuilder<int>(
                  future: ref.read(statusRepositoryProvider).getStatusViewCount(status.id),
                  builder: (context, snapshot) {
                    return Text('${snapshot.data ?? 0} views',
                        style: const TextStyle(fontSize: 12, color: Colors.grey));
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteStatus(context, ref, status),
                ),
              ],
            ),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => StatusViewerScreen(status: status)),
            ),
          );
        },
      ),
    );
  }

  Widget _buildThumbnail(Status status) {
    if (status.type == 'text') {
      return CircleAvatar(
        backgroundColor: _parseColor(status.backgroundColor),
        child: const Icon(Icons.format_quote, color: Colors.white),
      );
    } else if (status.mediaUrl != null) {
      return CircleAvatar(
        backgroundImage: NetworkImage(status.mediaUrl!),
      );
    }
    return const CircleAvatar(child: Icon(Icons.image));
  }

  IconData _getIcon(String type) {
    switch (type) {
      case 'image':
        return Icons.image;
      case 'video':
        return Icons.videocam;
      default:
        return Icons.format_quote;
    }
  }

  Color _parseColor(String? colorHex) {
    if (colorHex == null) return AppTheme.primaryColor;
    try {
      return Color(int.parse(colorHex.replaceFirst('#', '0xFF')));
    } catch (_) {
      return AppTheme.primaryColor;
    }
  }

  Future<void> _deleteStatus(BuildContext context, WidgetRef ref, Status status) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Status?'),
        content: const Text('This status will be permanently deleted.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;

    try {
      final userId = ref.read(currentUserProvider)?.uid;
      if (userId == null) return;
      await ref.read(statusRepositoryProvider).deleteStatus(status.id, userId);
      if (context.mounted) {
        ref.invalidate(statusUpdatesProvider);
        ref.read(myStatusUpdatesProvider.notifier).refresh();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status deleted'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to delete: $e')),
        );
      }
    }
  }
}

// ── Add Text Status Sheet ──────────────────────────────────────────────────

class _AddTextStatusSheet extends ConsumerStatefulWidget {
  final VoidCallback onPosted;
  const _AddTextStatusSheet({required this.onPosted});

  @override
  ConsumerState<_AddTextStatusSheet> createState() => _AddTextStatusSheetState();
}

class _AddTextStatusSheetState extends ConsumerState<_AddTextStatusSheet> {
  final _controller = TextEditingController();
  Color _bgColor = const Color(0xFF6366F1);
  bool _posting = false;

  static const _colors = [
    Color(0xFF6366F1),
    Color(0xFF10B981),
    Color(0xFFF59E0B),
    Color(0xFFEC4899),
    Color(0xFF3B82F6),
    Color(0xFFEF4444),
    Color(0xFF8B5CF6),
    Color(0xFF14B8A6),
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;
    setState(() => _posting = true);
    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('Not authenticated');

      await ref.read(statusRepositoryProvider).postTextStatus(
            userId: user.uid,
            content: text,
            backgroundColor: '#${_bgColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
          );

      widget.onPosted();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
        left: 16,
        right: 16,
        top: 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: _bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: TextField(
                controller: _controller,
                maxLines: 4,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w500),
                decoration: const InputDecoration(
                  hintText: 'Type your status...',
                  hintStyle: TextStyle(color: Colors.white60),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(16),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _colors.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final c = _colors[index];
                return GestureDetector(
                  onTap: () => setState(() => _bgColor = c),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: _bgColor == c ? Border.all(color: Colors.black54, width: 3) : null,
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _posting ? null : _post,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              child: _posting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('Post Status', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

// ── Media Status Preview Screen ────────────────────────────────────────────

class _MediaStatusPreviewScreen extends ConsumerStatefulWidget {
  final XFile file;
  final VoidCallback onPosted;

  const _MediaStatusPreviewScreen({required this.file, required this.onPosted});

  @override
  ConsumerState<_MediaStatusPreviewScreen> createState() => _MediaStatusPreviewScreenState();
}

class _MediaStatusPreviewScreenState extends ConsumerState<_MediaStatusPreviewScreen> {
  final _captionController = TextEditingController();
  bool _posting = false;
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _loadBytes();
  }

  Future<void> _loadBytes() async {
    final bytes = await widget.file.readAsBytes();
    if (mounted) setState(() => _bytes = bytes);
  }

  @override
  void dispose() {
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _post() async {
    if (_bytes == null || _posting) return;
    setState(() => _posting = true);
    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('Not authenticated');

      final caption = _captionController.text.trim();
      final url = await ref.read(statusRepositoryProvider).uploadImage(
            userId: user.uid,
            fileName: widget.file.name,
            bytes: _bytes!,
            localPath: kIsWeb ? null : widget.file.path,
          );

      await ref.read(statusRepositoryProvider).postImageStatus(
            userId: user.uid,
            mediaUrl: url,
            content: caption.isEmpty ? null : caption,
          );

      widget.onPosted();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Status posted!'), backgroundColor: Colors.green),
        );
        Navigator.pop(context);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _posting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        actions: [
          TextButton.icon(
            onPressed: _posting ? null : _post,
            icon: const Icon(Icons.send, color: Colors.white),
            label: const Text('SEND', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Center(
              child: _bytes == null
                  ? const CircularProgressIndicator(color: Colors.white)
                  : kIsWeb
                      ? Image.memory(_bytes!, fit: BoxFit.contain)
                      : Image.file(File(widget.file.path), fit: BoxFit.contain),
            ),
          ),
          Container(
            color: Colors.black87,
            padding: EdgeInsets.only(
              left: 16,
              right: 16,
              top: 12,
              bottom: MediaQuery.of(context).viewInsets.bottom + 16,
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _captionController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      hintText: 'Add a caption...',
                      hintStyle: TextStyle(color: Colors.white54),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Status Viewer Screen ───────────────────────────────────────────────────

class StatusViewerScreen extends ConsumerStatefulWidget {
  final Status status;
  const StatusViewerScreen({super.key, required this.status});

  @override
  ConsumerState<StatusViewerScreen> createState() => _StatusViewerScreenState();
}

class _StatusViewerScreenState extends ConsumerState<StatusViewerScreen> {
  double _progress = 0.0;
  Timer? _timer;
  final int _duration = 5;
  bool _isPaused = false;
  List<StatusView> _viewers = [];
  bool _showingViewersList = false;

  @override
  void initState() {
    super.initState();
    _startProgress();
    _recordView();
    _loadViewers();
  }

  void _startProgress() {
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _isPaused) return;
      setState(() {
        _progress += 0.05 / _duration;
        if (_progress >= 1.0) {
          _timer?.cancel();
          Navigator.pop(context);
        }
      });
    });
  }

  void _pauseTimer() {
    setState(() => _isPaused = true);
  }

  void _resumeTimer() {
    setState(() => _isPaused = false);
  }

  Future<void> _recordView() async {
    final userId = ref.read(currentUserProvider)?.uid;
    final userProfile = ref.read(currentUserProfileProvider).valueOrNull;
    
    if (userId == null) return;
    
    // Only record view if the viewer is not the status owner
    if (userId != widget.status.userId) {
      await ref.read(statusRepositoryProvider).recordView(
        widget.status.id, 
        userId,
        userProfile?.fullName ?? 'Anonymous',
        userProfile?.avatarUrl,
      );
    }
  }

  Future<void> _loadViewers() async {
    try {
      final viewers = await ref.read(statusRepositoryProvider).getStatusViews(widget.status.id);
      if (mounted) {
        setState(() => _viewers = viewers.map((v) => StatusView(
          userId: v.userId,
          userName: v.name,
          userAvatar: v.avatar,
          viewedAt: v.viewedAt,
        )).toList());
      }
    } catch (e) {
      appLogger.e('Error loading viewers', error: e);
    }
  }

  void _showViewersList() {
    _pauseTimer();
    setState(() => _showingViewersList = true);
  }

  void _hideViewersList() {
    _resumeTimer();
    setState(() => _showingViewersList = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Color get _bgColor {
    if (widget.status.backgroundColor != null) {
      try {
        return Color(int.parse(widget.status.backgroundColor!.replaceFirst('#', '0xFF')));
      } catch (_) {}
    }
    return AppTheme.primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    // Show viewers list if requested
    if (_showingViewersList) {
      return _buildViewersList();
    }

    final currentUserId = ref.watch(currentUserProvider)?.uid;
    final isOwner = currentUserId == widget.status.userId;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Background
            if (widget.status.mediaUrl != null)
              Image.network(widget.status.mediaUrl!, 
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  appLogger.e('Image load error', error: error);
                  return Container(color: _bgColor, child: const Center(child: Icon(Icons.broken_image, color: Colors.white)));
                })
            else
              Container(color: _bgColor),
            // Content
            if (widget.status.content != null && widget.status.mediaUrl == null)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    widget.status.content!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            // Header
            Positioned(
              top: 8,
              left: 8,
              right: 8,
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: _progress,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: widget.status.userAvatar != null
                            ? NetworkImage(widget.status.userAvatar!)
                            : null,
                        backgroundColor: Colors.white24,
                        child: widget.status.userAvatar == null
                            ? Text(widget.status.userName?[0].toUpperCase() ?? '?',
                                style: const TextStyle(color: Colors.white, fontSize: 14))
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(widget.status.userName ?? 'Unknown',
                                style: const TextStyle(
                                    color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                            Text(DateFormat.jm().format(widget.status.createdAt),
                                style: const TextStyle(color: Colors.white70, fontSize: 11)),
                          ],
                        ),
                      ),
                      // Viewers count button (only show to owner)
                      if (isOwner)
                        GestureDetector(
                          onTap: _showViewersList,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.visibility, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  '${_viewers.length}',
                                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Caption overlay (if media with caption)
            if (widget.status.mediaUrl != null && widget.status.content != null)
              Positioned(
                bottom: 80,
                left: 16,
                right: 16,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.black54,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    widget.status.content!,
                    style: const TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildViewersList() {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text('${_viewers.length} Views'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _hideViewersList,
        ),
      ),
      body: _viewers.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.visibility_off, size: 64, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text(
                    'No views yet',
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _viewers.length,
              itemBuilder: (context, index) {
                final viewer = _viewers[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[700],
                    backgroundImage: viewer.userAvatar != null
                        ? NetworkImage(viewer.userAvatar!)
                        : null,
                    child: viewer.userAvatar == null
                        ? Text(viewer.userName?[0].toUpperCase() ?? '?',
                            style: const TextStyle(color: Colors.white, fontSize: 14))
                        : null,
                  ),
                  title: Text(
                    viewer.userName ?? 'Unknown',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _formatViewTime(viewer.viewedAt),
                    style: TextStyle(color: Colors.grey[400], fontSize: 13),
                  ),
                );
              },
            ),
    );
  }

  String _formatViewTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(dt);
  }
}


// ── Status Viewer Screen With List (for swiping through multiple statuses) ──

class StatusViewerScreenWithList extends ConsumerStatefulWidget {
  final List<Status> statuses;
  final int initialIndex;

  const StatusViewerScreenWithList({
    super.key,
    required this.statuses,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<StatusViewerScreenWithList> createState() => _StatusViewerScreenWithListState();
}

class _StatusViewerScreenWithListState extends ConsumerState<StatusViewerScreenWithList> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentIndex < widget.statuses.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      // Last page reached, close viewer
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.statuses.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black87,
          foregroundColor: Colors.white,
          title: const Text('Status'),
        ),
        body: const Center(
          child: Text(
            'No statuses available',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Page view for swiping through statuses
          PageView.builder(
            controller: _pageController,
            onPageChanged: (index) {
              setState(() => _currentIndex = index);
            },
            itemCount: widget.statuses.length,
            itemBuilder: (context, index) {
              return _StatusViewerPage(
                status: widget.statuses[index],
                index: index,
                total: widget.statuses.length,
                onStatusComplete: _nextPage,
                onClose: () => Navigator.pop(context),
              );
            },
          ),
          // Top indicator showing progress through statuses
          if (widget.statuses.length > 1)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: List.generate(
                      widget.statuses.length,
                      (i) => Expanded(
                        child: Container(
                          height: 3,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(
                            color: i <= _currentIndex ? Colors.white : Colors.white30,
                            borderRadius: BorderRadius.circular(1.5),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ── Individual Status Page (used in PageView) ─────────────────────────────

class _StatusViewerPage extends ConsumerStatefulWidget {
  final Status status;
  final int index;
  final int total;
  final VoidCallback onStatusComplete;
  final VoidCallback onClose;

  const _StatusViewerPage({
    required this.status,
    required this.index,
    required this.total,
    required this.onStatusComplete,
    required this.onClose,
  });

  @override
  ConsumerState<_StatusViewerPage> createState() => _StatusViewerPageState();
}

class _StatusViewerPageState extends ConsumerState<_StatusViewerPage> {
  double _progress = 0.0;
  Timer? _timer;
  late int _duration;
  bool _isPaused = false;
  List<StatusView> _viewers = [];
  bool _showingViewersList = false;

  @override
  void initState() {
    super.initState();
    // Set duration based on status type: videos get 10 seconds, others get 5 seconds
    _duration = widget.status.type == 'video' ? 10 : 5;
    _startProgress();
    _recordView();
    _loadViewers();
  }

  void _startProgress() {
    _timer = Timer.periodic(const Duration(milliseconds: 50), (_) {
      if (!mounted || _isPaused) return;
      setState(() {
        _progress += 0.05 / _duration;
        if (_progress >= 1.0) {
          _timer?.cancel();
          // Move to next status or close if this is the last one
          _moveToNextStatus();
        }
      });
    });
  }

  void _moveToNextStatus() {
    // If this is the last status, close the viewer
    if (widget.index >= widget.total - 1) {
      widget.onClose();
    } else {
      // Move to next status
      widget.onStatusComplete();
    }
  }

  void _pauseTimer() {
    setState(() => _isPaused = true);
  }

  void _resumeTimer() {
    setState(() => _isPaused = false);
  }

  Future<void> _recordView() async {
    final userId = ref.read(currentUserProvider)?.uid;
    final userProfile = ref.read(currentUserProfileProvider).valueOrNull;
    
    if (userId == null) return;

    // Only record view if the viewer is not the status owner
    if (userId != widget.status.userId) {
      await ref.read(statusRepositoryProvider).recordView(
        widget.status.id, 
        userId,
        userProfile?.fullName ?? 'Anonymous',
        userProfile?.avatarUrl,
      );
    }
  }

  Future<void> _loadViewers() async {
    try {
      final viewers = await ref.read(statusRepositoryProvider).getStatusViews(widget.status.id);
      if (mounted) {
        setState(() => _viewers = viewers.map((v) => StatusView(
          userId: v.userId,
          userName: v.name,
          userAvatar: v.avatar,
          viewedAt: v.viewedAt,
        )).toList());
      }
    } catch (e) {
      appLogger.e('Error loading viewers', error: e);
    }
  }

  void _showViewersList() {
    _pauseTimer();
    setState(() => _showingViewersList = true);
  }

  void _hideViewersList() {
    _resumeTimer();
    setState(() => _showingViewersList = false);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Color get _bgColor {
    if (widget.status.backgroundColor != null) {
      try {
        return Color(int.parse(widget.status.backgroundColor!.replaceFirst('#', '0xFF')));
      } catch (_) {}
    }
    return AppTheme.primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    // Show viewers list if requested
    if (_showingViewersList) {
      return _buildViewersList();
    }

    final currentUserId = ref.watch(currentUserProvider)?.uid;
    final isOwner = currentUserId == widget.status.userId;

    return GestureDetector(
      onLongPress: _pauseTimer,
      onLongPressEnd: (_) => _resumeTimer(),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Background
          if (widget.status.mediaUrl != null)
            Image.network(
              widget.status.mediaUrl!,
              fit: BoxFit.contain,
              errorBuilder: (context, error, stackTrace) {
                appLogger.e('Image load error in list viewer', error: error);
                return Container(color: _bgColor, child: const Center(child: Icon(Icons.broken_image, color: Colors.white)));
              },
            )
          else
            Container(color: _bgColor),
          // Content
          if (widget.status.content != null && widget.status.mediaUrl == null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  widget.status.content!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          // Header
          Positioned(
            top: 8,
            left: 8,
            right: 8,
            child: SafeArea(
              bottom: false,
              child: Column(
                children: [
                  LinearProgressIndicator(
                    value: _progress,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundImage: widget.status.userAvatar != null
                            ? NetworkImage(widget.status.userAvatar!)
                            : null,
                        backgroundColor: Colors.white24,
                        child: widget.status.userAvatar == null
                            ? Text(
                                widget.status.userName?[0].toUpperCase() ?? '?',
                                style: const TextStyle(color: Colors.white, fontSize: 14),
                              )
                            : null,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              widget.status.userName ?? 'Unknown',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            Text(
                              DateFormat.jm().format(widget.status.createdAt),
                              style: const TextStyle(color: Colors.white70, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      // Viewers count button (only show to owner)
                      if (isOwner)
                        GestureDetector(
                          onTap: _showViewersList,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.white24,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.visibility, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  '${_viewers.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: widget.onClose,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Caption overlay (if media with caption)
          if (widget.status.mediaUrl != null && widget.status.content != null)
            Positioned(
              bottom: 80,
              left: 16,
              right: 16,
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.status.content!,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildViewersList() {
    return Scaffold(
      backgroundColor: Colors.black87,
      appBar: AppBar(
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
        title: Text('${_viewers.length} Views'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _hideViewersList,
        ),
      ),
      body: _viewers.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.visibility_off, size: 64, color: Colors.grey[600]),
                  const SizedBox(height: 16),
                  Text(
                    'No views yet',
                    style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                  ),
                ],
              ),
            )
          : ListView.builder(
              itemCount: _viewers.length,
              itemBuilder: (context, index) {
                final viewer = _viewers[index];
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.grey[700],
                    backgroundImage: viewer.userAvatar != null
                        ? NetworkImage(viewer.userAvatar!)
                        : null,
                    child: viewer.userAvatar == null
                        ? Text(
                            viewer.userName?[0].toUpperCase() ?? '?',
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                          )
                        : null,
                  ),
                  title: Text(
                    viewer.userName ?? 'Unknown',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(
                    _formatViewTime(viewer.viewedAt),
                    style: TextStyle(color: Colors.grey[400], fontSize: 13),
                  ),
                );
              },
            ),
    );
  }

  String _formatViewTime(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return DateFormat('MMM d').format(dt);
  }
}
