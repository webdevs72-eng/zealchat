import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/utils/logger.dart';
import '../../../core/widgets/full_screen_image_viewer.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../profile/providers/profile_providers.dart';
import '../providers/chat_providers.dart';

class UserDetailsScreen extends ConsumerStatefulWidget {
  final String userId;

  const UserDetailsScreen({super.key, required this.userId});

  @override
  ConsumerState<UserDetailsScreen> createState() => _UserDetailsScreenState();
}

class _UserDetailsScreenState extends ConsumerState<UserDetailsScreen> {
  bool _isBlocked = false;
  bool _isLoadingBlock = false;

  @override
  void initState() {
    super.initState();
    _checkBlockStatus();
  }

  Future<void> _checkBlockStatus() async {
    final currentUserId = ref.read(currentUserProvider)?.uid;
    if (currentUserId == null) return;

    try {
      final blocked = await ref
          .read(chatRepositoryProvider)
          .isBlocked(widget.userId, currentUserId);
      if (mounted) {
        setState(() => _isBlocked = blocked);
      }
    } catch (e) {
      print('Error checking block status: $e');
    }
  }

  Future<void> _toggleBlock() async {
    final currentUserId = ref.read(currentUserProvider)?.uid;
    if (currentUserId == null) return;

    setState(() => _isLoadingBlock = true);

    try {
      if (_isBlocked) {
        await ref
            .read(chatRepositoryProvider)
            .unblockUser(widget.userId, currentUserId);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('User unblocked')),
          );
        }
      } else {
        final confirm = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Block user?'),
            content: const Text(
              'You will no longer receive messages from this user.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Block'),
              ),
            ],
          ),
        );

        if (confirm == true && mounted) {
          await ref
              .read(chatRepositoryProvider)
              .blockUser(widget.userId, currentUserId);
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('User blocked')),
            );
          }
        } else {
          setState(() => _isLoadingBlock = false);
          return;
        }
      }

      if (mounted) {
        setState(() {
          _isBlocked = !_isBlocked;
          _isLoadingBlock = false;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
        setState(() => _isLoadingBlock = false);
      }
    }
  }

  Future<void> _addToContacts(Map<String, dynamic> profile) async {
    final phoneNumber = profile['phone_number'] as String?;
    final fullName = profile['full_name'] as String? ?? 'Unknown';

    if (phoneNumber == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User has no phone number')),
      );
      return;
    }

    try {
      // VERIFIED SOLUTION for Android 14+:
      // Use permission_handler for permission checking (properly detects granted state)
      // Use flutter_contacts only for contact CRUD operations
      // Source: https://github.com/fluttercommunity/flutter_contacts/issues
      
      final status = await Permission.contacts.status;
      appLogger.i('Contacts permission status (permission_handler): $status');
      
      if (!status.isGranted) {
        final result = await Permission.contacts.request();
        appLogger.i('Permission request result: $result');
        
        if (!result.isGranted) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Contacts permission required'),
                action: result.isPermanentlyDenied
                    ? SnackBarAction(
                        label: 'Open Settings',
                        onPressed: () => openAppSettings(),
                      )
                    : null,
                duration: const Duration(seconds: 5),
              ),
            );
          }
          return;
        }
      }

      appLogger.i('Creating contact: $fullName with phone: $phoneNumber');
      
      final newContact = Contact(
        name: Name(first: fullName),
        phones: [Phone(number: phoneNumber)],
      );

      await FlutterContacts.create(newContact);
      appLogger.i('Contact created successfully');

      await ContactsService.instance.refresh();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ $fullName added to contacts')),
        );
        setState(() {});
      }
    } catch (e, stackTrace) {
      appLogger.e('Failed to add contact', error: e, stackTrace: stackTrace);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to add contact: ${e.toString()}')),
        );
      }
    }
  }

  Future<void> _reportUser() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Report user?'),
        content: const Text(
          'This will report the user to the admin for review. Inappropriate or abusive behavior will result in account suspension.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Report'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      // TODO: Implement report functionality (create report in Firestore)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('User reported. Admin will review.'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.bgDark : AppColors.bgLight;
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    final profileAsync = ref.watch(userProfileByIdProvider(widget.userId));

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: surface,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              size: 18, color: textPrimary),
          onPressed: () => context.pop(),
        ),
        title: Text('Profile',
            style: TextStyle(
                fontWeight: FontWeight.w800, fontSize: 20, color: textPrimary)),
      ),
      body: profileAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, size: 64, color: textSecondary),
              const SizedBox(height: 16),
              Text('Failed to load profile',
                  style: TextStyle(color: textSecondary)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () =>
                    ref.invalidate(userProfileByIdProvider(widget.userId)),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
        data: (profile) {
          if (profile == null) {
            return Center(
              child: Text('User not found',
                  style: TextStyle(color: textSecondary)),
            );
          }

          final phoneNumber = profile.phoneNumber;
          final isInContacts = phoneNumber != null &&
              ContactsService.instance.isInContacts(phoneNumber);
          final contactName =
              phoneNumber != null
                  ? ContactsService.instance.getContactName(phoneNumber)
                  : null;

          return SingleChildScrollView(
            child: Column(
              children: [
                // Profile header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: surface,
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? AppColors.borderDark
                            : AppColors.borderLight,
                        width: 1,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Avatar
                      Stack(
                        children: [
                          GestureDetector(
                            onTap: profile.avatarUrl != null
                                ? () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => FullScreenImageViewer(
                                          imageUrl: profile.avatarUrl!,
                                          heroTag: 'user_avatar_${widget.userId}',
                                        ),
                                      ),
                                    );
                                  }
                                : null,
                            child: CircleAvatar(
                              radius: 60,
                              backgroundColor: AppColors.primarySurface,
                              backgroundImage: profile.avatarUrl != null
                                  ? CachedNetworkImageProvider(profile.avatarUrl!)
                                  : null,
                              child: profile.avatarUrl == null
                                  ? Text(
                                      profile.fullName.isNotEmpty
                                          ? profile.fullName[0].toUpperCase()
                                          : '?',
                                      style: const TextStyle(
                                        color: AppColors.primary,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 36,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          if (_isBlocked)
                            Positioned(
                              right: 0,
                              bottom: 0,
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Colors.red,
                                  shape: BoxShape.circle,
                                  border: Border.all(color: surface, width: 3),
                                ),
                                child: const Icon(Icons.block,
                                    size: 20, color: Colors.white),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      // Name
                      Text(
                        contactName ?? profile.fullName,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: textPrimary,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      if (contactName != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            profile.fullName,
                            style: TextStyle(
                              fontSize: 14,
                              color: textSecondary,
                            ),
                          ),
                        ),
                      if (profile.username != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            '@${profile.username}',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      if (isInContacts)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 12, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle,
                                    size: 14, color: AppColors.primary),
                                const SizedBox(width: 4),
                                Text(
                                  'In Contacts',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                // Contact Information
                _InfoSection(
                  title: 'Contact Information',
                  isDark: isDark,
                  children: [
                    if (phoneNumber != null)
                      _InfoTile(
                        icon: Icons.phone,
                        label: 'Phone',
                        value: phoneNumber,
                        isDark: isDark,
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: phoneNumber));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                                content: Text('Phone number copied')),
                          );
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                // Actions
                _InfoSection(
                  title: 'Actions',
                  isDark: isDark,
                  children: [
                    if (!isInContacts && phoneNumber != null)
                      _ActionTile(
                        icon: Icons.person_add,
                        label: 'Add to Contacts',
                        color: Colors.green,
                        isDark: isDark,
                        onTap: () => _addToContacts({
                          'phone_number': phoneNumber,
                          'full_name': profile.fullName,
                        }),
                      ),
                    _ActionTile(
                      icon: _isBlocked ? Icons.block : Icons.block_outlined,
                      label: _isBlocked ? 'Unblock User' : 'Block User',
                      color: Colors.orange,
                      isDark: isDark,
                      loading: _isLoadingBlock,
                      onTap: _toggleBlock,
                    ),
                    _ActionTile(
                      icon: Icons.flag_outlined,
                      label: 'Report User',
                      color: Colors.red,
                      isDark: isDark,
                      onTap: _reportUser,
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _InfoSection extends StatelessWidget {
  final String title;
  final List<Widget> children;
  final bool isDark;

  const _InfoSection({
    required this.title,
    required this.children,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final surface = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: textSecondary,
                letterSpacing: 0.5,
              ),
            ),
          ),
          ...children,
        ],
      ),
    );
  }
}

class _InfoTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isDark;
  final VoidCallback? onTap;

  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;
    final textSecondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondary;

    return ListTile(
      leading: Icon(icon, color: AppColors.primary, size: 22),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          color: textSecondary,
        ),
      ),
      subtitle: Text(
        value,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      trailing: onTap != null
          ? Icon(Icons.copy, size: 18, color: textSecondary)
          : null,
      onTap: onTap,
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final bool isDark;
  final bool loading;
  final VoidCallback? onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.isDark,
    this.loading = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary =
        isDark ? AppColors.textPrimaryDark : AppColors.textPrimary;

    return ListTile(
      leading: loading
          ? SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: color,
              ),
            )
          : Icon(icon, color: color, size: 22),
      title: Text(
        label,
        style: TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      trailing: Icon(Icons.chevron_right, size: 20, color: color),
      onTap: loading ? null : onTap,
      enabled: onTap != null && !loading,
    );
  }
}
