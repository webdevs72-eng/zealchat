import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/constants/app_theme.dart';
import '../core/utils/logger.dart';
import '../features/authentication/models/user_profile.dart';
import '../features/authentication/providers/auth_providers.dart';
import '../features/profile/providers/profile_providers.dart';
import '../features/merchants/providers/merchant_providers.dart';
import '../features/merchants/models/merchant.dart';
import '../features/categories/providers/category_providers.dart';
import '../features/categories/models/category.dart';
import '../features/products/providers/product_providers.dart';
import '../features/products/models/product.dart';
import '../features/chats/providers/chat_providers.dart';
import '../features/chats/models/conversation.dart';
import '../features/chats/screens/chat_screens.dart';
import '../features/status/screens/status_screens.dart';
import '../features/notifications/providers/notification_providers.dart';
import '../features/notifications/providers/announcement_providers.dart';
import '../features/notifications/services/local_push_notification_service.dart';
import '../features/notifications/services/notification_stream_watcher.dart';
import '../features/admin/providers/admin_providers.dart';
import '../features/admin/widgets/pinned_announcement_banner.dart';
import '../features/bill_payments/screens/bill_payments_screen.dart';
import '../core/services/contacts_service.dart';
import '../core/services/conversation_tags_service.dart';
import '../features/calls/services/jitsi_call_handler.dart';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';

const _branchPaths = ['/chats', '/status', '/bills', '/home', '/profile'];

class MainScreen extends ConsumerStatefulWidget {
  final StatefulNavigationShell navigationShell;
  final int initialIndex;

  const MainScreen({
    super.key,
    required this.navigationShell,
    this.initialIndex = 0,
  });

  @override
  ConsumerState<MainScreen> createState() => _MainScreenState();
}

class MainScreenTab extends StatelessWidget {
  final int index;
  const MainScreenTab({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    switch (index) {
      case 0:
        return const _ChatsTabWrapper();
      case 1:
        return const StatusTabScreen();
      case 2:
        return const BillPaymentsScreen();
      case 3:
        return const _HomeTabScreen();
      case 4:
        return const _ProfileTabScreen();
      default:
        return const _ChatsTabWrapper();
    }
  }
}

class _MainScreenState extends ConsumerState<MainScreen> {
  late int _currentIndex;
  final _watcher = NotificationStreamWatcher();
  final _pushService = LocalPushNotificationService();

  static const _tabs = [
    _TabItem(
      icon: Icons.chat_bubble_outline_rounded,
      activeIcon: Icons.chat_bubble_rounded,
      label: 'Chats',
    ),
    _TabItem(
      icon: Icons.radio_button_unchecked_rounded,
      activeIcon: Icons.radio_button_checked_rounded,
      label: 'Status',
    ),
    _TabItem(
      icon: Icons.receipt_long_outlined,
      activeIcon: Icons.receipt_long_rounded,
      label: 'Bills',
    ),
    _TabItem(
      icon: Icons.shopping_bag_outlined,
      activeIcon: Icons.shopping_bag_rounded,
      label: 'Shop',
    ),
    _TabItem(
      icon: Icons.person_outline_rounded,
      activeIcon: Icons.person_rounded,
      label: 'Profile',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;

      // 🔥 CRITICAL: Request permissions FIRST (Android 13+/17+)
      await _requestCriticalPermissions();

      // Initialize local push notification channels
      _pushService.init();

      // Start the Firestore notification stream watcher
      final user = ref.read(currentUserProvider);
      if (user != null) {
        _watcher.start(user.uid);
      }

      // Initialize order auto-complete checks on app launch
      // ref.read(orderAutoCompleteInitProvider); // Provider no longer exists

      // Initialize contacts service for WhatsApp-style contact matching
      ContactsService.instance.initialize().then((success) {
        if (!mounted) return;
        if (success) {
          appLogger.i(
            '✅ Contacts service initialized with ${ContactsService.instance.cachedContactsCount} contacts',
          );
        } else {
          appLogger.w(
            '⚠️ Contacts service initialization failed or permission denied',
          );
        }
      });

      // Process pending call if app was opened from terminated state
      // DISABLED: This causes phantom calls from old CallKit notifications
      // if (mounted) {
      //   await JitsiCallHandler.processPendingCall(context);
      // }
    });
  }

  /// Request critical permissions for Android 13+ and Android 17+
  /// Must be called BEFORE showing any notifications or starting calls
  Future<void> _requestCriticalPermissions() async {
    if (!Platform.isAndroid) return;

    try {
      final androidInfo = await DeviceInfoPlugin().androidInfo;
      final sdkInt = androidInfo.version.sdkInt;

      appLogger.i('📱 Android SDK: $sdkInt (${androidInfo.version.release})');

      // Android 13+ (API 33+): POST_NOTIFICATIONS permission required
      if (sdkInt >= 33) {
        final notificationStatus = await Permission.notification.status;

        if (!notificationStatus.isGranted) {
          appLogger.i(
            '🔔 Requesting POST_NOTIFICATIONS permission (Android 13+)',
          );
          final result = await Permission.notification.request();

          if (result.isGranted) {
            appLogger.i('✅ Notification permission granted');
          } else if (result.isDenied) {
            appLogger.w(
              '⚠️ Notification permission denied - calls will not show notifications',
            );
          } else if (result.isPermanentlyDenied) {
            appLogger.w(
              '⚠️ Notification permission permanently denied - user must enable in Settings',
            );
          }
        } else {
          appLogger.i('✅ Notification permission already granted');
        }
      }

      // Android 17+ (API 37+): ACCESS_LOCAL_NETWORK permission for WebRTC/HMS
      if (sdkInt >= 37) {
        // This is part of NEARBY_DEVICES group, so we request nearbyWifiDevices
        final localNetworkStatus = await Permission.nearbyWifiDevices.status;

        if (!localNetworkStatus.isGranted) {
          appLogger.i(
            '🌐 Requesting ACCESS_LOCAL_NETWORK permission (Android 17+)',
          );
          final result = await Permission.nearbyWifiDevices.request();

          if (result.isGranted) {
            appLogger.i('✅ Local network permission granted');
          } else {
            appLogger.w(
              '⚠️ Local network permission denied - WebRTC connections may fail',
            );
          }
        } else {
          appLogger.i('✅ Local network permission already granted');
        }
      }
    } catch (e, stackTrace) {
      appLogger.e('❌ Error requesting critical permissions: $e');
      appLogger.e('Stack trace: $stackTrace');
    }
  }

  @override
  void dispose() {
    _watcher.stop();
    super.dispose();
  }

  @override
  void didUpdateWidget(MainScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialIndex != oldWidget.initialIndex) {
      _currentIndex = widget.initialIndex;
    }
  }

  void _onItemTapped(int index) {
    setState(() => _currentIndex = index);
    final location = _branchPaths[index];
    if (GoRouterState.of(context).uri.path != location) {
      context.go(location);
    }
  }

  Future<void> _handleBackButton(BuildContext context) async {
    final router = GoRouter.of(context);
    final path = router.routerDelegate.currentConfiguration.uri.path;
    const shellRoots = ['/chats', '/status', '/bills', '/home', '/profile'];

    appLogger.d(
      '🔙 [BACK-BUTTON] Pressed. Current path: $path, canPop: ${router.canPop()}',
    );

    if (router.canPop()) {
      appLogger.d('🔙 [BACK-BUTTON] Popping navigation stack');
      router.pop();
      return;
    }

    if (shellRoots.contains(path)) {
      appLogger.d('🔙 [BACK-BUTTON] At root level, showing exit dialog');
      final shouldExit = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Exit ZealChat?'),
          content: const Text('Are you sure you want to exit?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Exit'),
            ),
          ],
        ),
      );
      if (shouldExit == true) {
        appLogger.d(
          '🔙 [BACK-BUTTON] User confirmed exit, calling SystemNavigator.pop()',
        );
        SystemNavigator.pop();
      } else {
        appLogger.d('🔙 [BACK-BUTTON] User cancelled exit');
      }
      return;
    }

    // CRITICAL FIX: Don't automatically exit if we're not at a shell root
    // This was causing the app to close when minimized from non-root screens
    appLogger.w(
      '🔙 [BACK-BUTTON] Not at a shell root and can\'t pop. Path: $path. Ignoring back button.',
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(currentUserProvider);
    // Re-start watcher whenever the logged-in user changes
    ref.listen(currentUserProvider, (previous, next) {
      if (!mounted) return;
      if (next != null && next.uid != previous?.uid) {
        _watcher.start(next.uid);
      } else if (next == null) {
        _watcher.stop();
      }
    });

    // ✋ DISABLED: CallKit now handles ALL incoming calls (foreground, background, terminated)
    // The custom modal is no longer needed and causes race conditions
    // When user accepts from CallKit, CallKitEventHandler updates RTDB → app navigates to ActiveCallScreen
    /*
    // OLD CODE - Listen for incoming calls via Firestore
    final currentUser = ref.watch(currentUserProvider);
    if (currentUser != null) {
      appLogger.d('📞 [MainScreen.build] Setting up incoming call listener for user: ${currentUser.uid}');
      ref.listen(
        incomingCallsProvider(currentUser.uid),
        (previous, next) {
          // ... custom modal logic ...
        },
      );
    }
    */

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bg = isDark ? AppColors.surfaceDark : AppColors.surfaceLight;
    final border = isDark ? AppColors.borderDark : AppColors.borderLight;

    return Stack(
      children: [
        PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) _handleBackButton(context);
          },
          child: Scaffold(
            body: Column(children: [Expanded(child: widget.navigationShell)]),
            bottomNavigationBar: Container(
              decoration: BoxDecoration(
                color: bg,
                border: Border(top: BorderSide(color: border, width: 1)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.06),
                    blurRadius: 20,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  height: 60,
                  child: Row(
                    children: List.generate(_tabs.length, (i) {
                      final selected = _currentIndex == i;
                      final color = selected
                          ? (isDark
                                ? AppColors.primaryLight
                                : AppColors.primary)
                          : (isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textHint);
                      return Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _onItemTapped(i),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedSwitcher(
                                duration: const Duration(milliseconds: 200),
                                child: Icon(
                                  selected
                                      ? _tabs[i].activeIcon
                                      : _tabs[i].icon,
                                  key: ValueKey(selected),
                                  color: color,
                                  size: 24,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                _tabs[i].label,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: selected
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                  color: color,
                                  letterSpacing: 0.1,
                                ),
                              ),
                              const SizedBox(height: 2),
                              AnimatedContainer(
                                duration: const Duration(milliseconds: 250),
                                curve: Curves.easeOutCubic,
                                height: 3,
                                width: selected ? 20 : 0,
                                decoration: BoxDecoration(
                                  color: color,
                                  borderRadius: BorderRadius.circular(2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ),

        // Minimized call overlay removed - LiveKit uses full-screen calls
      ],
    );
  }
}

class _ChatsTabWrapper extends ConsumerStatefulWidget {
  const _ChatsTabWrapper();

  @override
  ConsumerState<_ChatsTabWrapper> createState() => _ChatsTabWrapperState();
}

class _ChatsTabWrapperState extends ConsumerState<_ChatsTabWrapper> {
  String _filter = 'all'; // all, unread, group, blocked, or custom tag name
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();
  List<String> _customTags = [];

  // Multi-select mode
  bool _isSelectionMode = false;
  final Set<String> _selectedConversationIds = {};

  @override
  void initState() {
    super.initState();
    _loadCustomTags();
  }

  Future<void> _loadCustomTags() async {
    final tags = await ConversationTagsService.getTags();
    if (mounted) {
      setState(() => _customTags = tags);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _enterSelectionMode(String conversationId) {
    setState(() {
      _isSelectionMode = true;
      _selectedConversationIds.clear();
      _selectedConversationIds.add(conversationId);
    });
  }

  void _exitSelectionMode() {
    setState(() {
      _isSelectionMode = false;
      _selectedConversationIds.clear();
    });
  }

  void _toggleSelection(String conversationId) {
    setState(() {
      if (_selectedConversationIds.contains(conversationId)) {
        _selectedConversationIds.remove(conversationId);
        if (_selectedConversationIds.isEmpty) {
          _isSelectionMode = false;
        }
      } else {
        _selectedConversationIds.add(conversationId);
      }
    });
  }

  void _markAllAsRead() {
    // Mark all conversations as read
    final currentUid = ref.read(currentUserProvider)?.uid;
    if (currentUid == null) return;

    print('🔔 [MainScreen] Marking all chats as read for user: $currentUid');

    final conversationsAsync = ref.read(conversationsProvider);
    conversationsAsync.whenData((conversations) {
      int markedCount = 0;
      for (final conv in conversations) {
        if (conv.unreadCount > 0) {
          print(
            '🔔 [MainScreen] Marking conversation ${conv.id} as read (unread: ${conv.unreadCount})',
          );
          ref.read(chatRepositoryProvider).markRead(conv.id, currentUid);
          markedCount++;
        }
      }
      print('🔔 [MainScreen] Marked $markedCount conversations as read');

      // Show confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              markedCount > 0
                  ? 'Marked $markedCount chat${markedCount > 1 ? 's' : ''} as read'
                  : 'All chats already read',
            ),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    });
  }

  void _createNewGroup() {
    // Navigate to new chat screen with group tab selected
    context.push('/chats/new?tab=1');
  }

  Future<void> _tagSelectedConversations(bool isDark) async {
    if (_selectedConversationIds.isEmpty) return;

    await _showBulkTagDialog(
      context,
      _selectedConversationIds.toList(),
      isDark,
    );
    _exitSelectionMode();
  }

  Future<void> _markSelectedAsRead() async {
    final currentUid = ref.read(currentUserProvider)?.uid;
    if (currentUid == null) return;

    for (final convId in _selectedConversationIds) {
      await ref.read(chatRepositoryProvider).markRead(convId, currentUid);
    }

    _exitSelectionMode();

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${_selectedConversationIds.length} chats marked as read',
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _deleteSelectedConversations(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) {
        final isDark = Theme.of(context).brightness == Brightness.dark;
        return AlertDialog(
          backgroundColor: isDark ? AppColors.surfaceDark : Colors.white,
          title: Text(
            'Delete Chats',
            style: TextStyle(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          content: Text(
            'Delete ${_selectedConversationIds.length} selected chats?',
            style: TextStyle(
              color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              child: const Text(
                'Delete',
                style: TextStyle(color: Colors.white),
              ),
            ),
          ],
        );
      },
    );

    if (confirm == true) {
      final currentUid = ref.read(currentUserProvider)?.uid;
      if (currentUid == null) return;

      for (final convId in _selectedConversationIds) {
        await ref
            .read(chatRepositoryProvider)
            .deleteConversation(convId, currentUid);
      }

      _exitSelectionMode();
      ref.invalidate(conversationsProvider);
    }
  }

  Future<void> _showBulkTagDialog(
    BuildContext context,
    List<String> conversationIds,
    bool isDark,
  ) async {
    await showDialog(
      context: context,
      builder: (context) {
        // Use StatefulBuilder to update checkboxes in real-time
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return FutureBuilder<Map<String, int>>(
              // Count how many conversations have each tag
              future: _getTagCounts(conversationIds),
              builder: (context, snapshot) {
                final tagCounts = snapshot.data ?? {};

                return AlertDialog(
                  backgroundColor: isDark
                      ? AppColors.surfaceDark
                      : Colors.white,
                  title: Text(
                    'Tag ${conversationIds.length} Conversations',
                    style: TextStyle(
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                    ),
                  ),
                  content: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (_customTags.isEmpty)
                          Text(
                            'No tags available. Create tags first.',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.textSecondaryDark
                                  : AppColors.textSecondary,
                            ),
                          )
                        else
                          ..._customTags.map((tag) {
                            final count = tagCounts[tag] ?? 0;
                            final isFullyTagged =
                                count == conversationIds.length;
                            final isPartiallyTagged =
                                count > 0 && count < conversationIds.length;

                            return CheckboxListTile(
                              title: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      tag,
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.textPrimaryDark
                                            : AppColors.textPrimary,
                                      ),
                                    ),
                                  ),
                                  if (isPartiallyTagged)
                                    Text(
                                      '($count/${conversationIds.length})',
                                      style: TextStyle(
                                        color: isDark
                                            ? AppColors.textSecondaryDark
                                            : AppColors.textSecondary,
                                        fontSize: 12,
                                      ),
                                    ),
                                ],
                              ),
                              value: isFullyTagged,
                              tristate: isPartiallyTagged,
                              activeColor: AppColors.primary,
                              onChanged: (value) async {
                                if (value == true) {
                                  // Add tag to all selected conversations
                                  for (final convId in conversationIds) {
                                    await ConversationTagsService.addTagToConversation(
                                      convId,
                                      tag,
                                    );
                                  }
                                } else {
                                  // Remove tag from all selected conversations
                                  for (final convId in conversationIds) {
                                    await ConversationTagsService.removeTagFromConversation(
                                      convId,
                                      tag,
                                    );
                                  }
                                }
                                // Refresh the dialog to show updated counts
                                setDialogState(() {});
                              },
                            );
                          }),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        'Done',
                        style: TextStyle(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );

    // Tags will update automatically via stream listener in ConversationTile
    // No need to call setState() here
  }

  // Helper to count how many conversations have each tag
  Future<Map<String, int>> _getTagCounts(List<String> conversationIds) async {
    final Map<String, int> counts = {};

    for (final tag in _customTags) {
      int count = 0;
      for (final convId in conversationIds) {
        final tags = await ConversationTagsService.getConversationTags(convId);
        if (tags.contains(tag)) {
          count++;
        }
      }
      counts[tag] = count;
    }

    return counts;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final conversationsAsync = ref.watch(conversationsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: isDark
            ? AppColors.surfaceDark
            : AppColors.surfaceLight,
        leading: _isSelectionMode
            ? IconButton(
                icon: const Icon(Icons.close_rounded),
                onPressed: _exitSelectionMode,
              )
            : null,
        title: _isSelectionMode
            ? Text(
                '${_selectedConversationIds.length} selected',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 18,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
              )
            : Text(
                'ZealChat',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 22,
                  letterSpacing: -0.5,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
              ),
        actions: _isSelectionMode
            ? [
                // Tag selected
                IconButton(
                  icon: const Icon(Icons.label_outline_rounded),
                  onPressed: () => _tagSelectedConversations(isDark),
                  tooltip: 'Tag',
                ),
                // Mark as read
                IconButton(
                  icon: const Icon(Icons.done_all_rounded),
                  onPressed: _markSelectedAsRead,
                  tooltip: 'Mark as read',
                ),
                // Delete selected
                IconButton(
                  icon: const Icon(Icons.delete_outline_rounded),
                  onPressed: () => _deleteSelectedConversations(context),
                  tooltip: 'Delete',
                ),
              ]
            : [
                PopupMenuButton<String>(
                  icon: Icon(
                    Icons.more_vert_rounded,
                    color: isDark
                        ? AppColors.textPrimaryDark
                        : AppColors.textPrimary,
                  ),
                  onSelected: (value) {
                    if (value == 'mark_all_read') {
                      _markAllAsRead();
                    } else if (value == 'new_group') {
                      _createNewGroup();
                    } else if (value == 'edit_tags') {
                      context
                          .push('/chats/tags')
                          .then((_) => _loadCustomTags());
                    }
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(
                      value: 'mark_all_read',
                      child: Row(
                        children: [
                          Icon(
                            Icons.done_all_rounded,
                            size: 20,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Mark all as read',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'new_group',
                      child: Row(
                        children: [
                          Icon(
                            Icons.group_add_rounded,
                            size: 20,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'New group',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'edit_tags',
                      child: Row(
                        children: [
                          Icon(
                            Icons.label_outline_rounded,
                            size: 20,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                          const SizedBox(width: 12),
                          Text(
                            'Edit tags',
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.textPrimaryDark
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 4),
              ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/chats/new'),
        backgroundColor: AppColors.primary,
        child: const Icon(Icons.add_rounded, color: Colors.white),
      ),
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(
              isDark
                  ? 'assets/images/chat_bg_dark.jpg'
                  : 'assets/images/chat_bg_light.jpg',
            ),
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          children: [
            // Search field
            Container(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              color: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
              child: TextField(
                controller: _searchController,
                autofocus: false,
                enableInteractiveSelection: true,
                onChanged: (value) {
                  setState(() => _searchQuery = value.toLowerCase());
                },
                style: TextStyle(
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                ),
                decoration: InputDecoration(
                  hintText: 'Search conversations...',
                  hintStyle: TextStyle(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                  ),
                  suffixIcon: _searchQuery.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            Icons.clear_rounded,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _searchQuery = '');
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: isDark ? AppColors.bgDark : AppColors.bgLight,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
              ),
            ),
            // Filter chips
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _FilterChip(
                      label: 'All',
                      selected: _filter == 'all',
                      onTap: () => setState(() => _filter = 'all'),
                      isDark: isDark,
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Unread',
                      selected: _filter == 'unread',
                      onTap: () => setState(() => _filter = 'unread'),
                      isDark: isDark,
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Groups',
                      selected: _filter == 'group',
                      onTap: () => setState(() => _filter = 'group'),
                      isDark: isDark,
                    ),
                    const SizedBox(width: 8),
                    _FilterChip(
                      label: 'Blocked',
                      selected: _filter == 'blocked',
                      onTap: () => setState(() => _filter = 'blocked'),
                      isDark: isDark,
                    ),
                    // Custom tags
                    ..._customTags.map(
                      (tag) => Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: _FilterChip(
                          label: tag,
                          selected: _filter == tag,
                          onTap: () => setState(() => _filter = tag),
                          isDark: isDark,
                        ),
                      ),
                    ),
                    // Add tag button
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () {
                        context
                            .push('/chats/tags')
                            .then((_) => _loadCustomTags());
                      },
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: AppColors.primary.withValues(alpha: 0.3),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            Icon(
                              Icons.add_rounded,
                              size: 16,
                              color: AppColors.primary,
                            ),
                            SizedBox(width: 4),
                            Text(
                              'Tag',
                              style: TextStyle(
                                color: AppColors.primary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Conversations list
            Expanded(
              child: RefreshIndicator(
                color: AppColors.primary,
                onRefresh: () async => ref.invalidate(conversationsProvider),
                child: conversationsAsync.when(
                  loading: () => ConversationsSkeleton(isDark: isDark),
                  error: (e, _) => ChatsErrorView(
                    isDark: isDark,
                    message: 'Failed to load messages',
                    onRetry: () => ref.invalidate(conversationsProvider),
                  ),
                  data: (allConversations) {
                    return _buildConversationList(allConversations, isDark);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _getEmptyMessage(String filter) {
    if (_searchQuery.isNotEmpty) {
      return 'No conversations found for "$_searchQuery"';
    }

    switch (filter) {
      case 'unread':
        return 'No unread messages';
      case 'group':
        return 'No group chats';
      case 'blocked':
        return 'No blocked chats';
      default:
        return 'No messages yet';
    }
  }

  Widget _buildConversationList(
    List<Conversation> allConversations,
    bool isDark,
  ) {
    return FutureBuilder<List<Conversation>>(
      future: _filterConversations(allConversations),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return ConversationsSkeleton(isDark: isDark);
        }

        var conversations = snapshot.data!;

        // Sort: pinned first, then by last message time
        conversations.sort((a, b) {
          if (a.isPinned && !b.isPinned) return -1;
          if (!a.isPinned && b.isPinned) return 1;

          final aTime = a.lastMessageAt ?? a.updatedAt;
          final bTime = b.lastMessageAt ?? b.updatedAt;
          return bTime.compareTo(aTime);
        });

        if (conversations.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  size: 64,
                  color:
                      (isDark
                              ? AppColors.textSecondaryDark
                              : AppColors.textSecondary)
                          .withValues(alpha: 0.5),
                ),
                const SizedBox(height: 16),
                Text(
                  _getEmptyMessage(_filter),
                  style: TextStyle(
                    color: isDark
                        ? AppColors.textSecondaryDark
                        : AppColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(vertical: 8),
          itemCount: conversations.length,
          itemBuilder: (context, index) {
            final conv = conversations[index];

            return ConversationTile(
              conversation: conv,
              isDark: isDark,
              isSelected: _selectedConversationIds.contains(conv.id),
              isSelectionMode: _isSelectionMode,
              onTap: () {
                if (_isSelectionMode) {
                  _toggleSelection(conv.id);
                } else {
                  context.push('/chats/${conv.id}');
                }
              },
              onLongPress: () {
                if (!_isSelectionMode) {
                  _enterSelectionMode(conv.id);
                } else {
                  _toggleSelection(conv.id);
                }
              },
            );
          },
        );
      },
    );
  }

  Future<List<Conversation>> _filterConversations(
    List<Conversation> allConversations,
  ) async {
    var conversations = allConversations;

    // Apply search query filter
    if (_searchQuery.isNotEmpty) {
      conversations = conversations.where((c) {
        final name = c.displayName.toLowerCase();
        final lastMessage = (c.lastMessageContent ?? '').toLowerCase();
        return name.contains(_searchQuery) ||
            lastMessage.contains(_searchQuery);
      }).toList();
    }

    // Apply filter
    if (_filter == 'unread') {
      conversations = conversations.where((c) => c.unreadCount > 0).toList();
    } else if (_filter == 'group') {
      conversations = conversations.where((c) => c.isGroup).toList();
    } else if (_filter == 'blocked') {
      conversations = conversations.where((c) => c.isBlocked).toList();
    } else if (_filter == 'all') {
      // Show all non-archived, non-blocked conversations
      conversations = conversations
          .where((c) => !c.isArchived && !c.isBlocked)
          .toList();
    } else if (_customTags.contains(_filter)) {
      // Filter by custom tag
      final taggedConvIds =
          await ConversationTagsService.getConversationsWithTag(_filter);
      conversations = conversations
          .where((c) => taggedConvIds.contains(c.id))
          .toList();
    }

    return conversations;
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool isDark;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary
              : (isDark
                    ? AppColors.cardDark
                    : Colors.white.withValues(alpha: 0.7)),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected
                ? AppColors.primary
                : (isDark ? AppColors.borderDark : AppColors.borderLight),
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected
                ? Colors.white
                : (isDark ? AppColors.textPrimaryDark : AppColors.textPrimary),
            fontSize: 14,
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

class _TabItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  const _TabItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

class _HomeTabScreen extends ConsumerWidget {
  const _HomeTabScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final categoriesAsync = ref.watch(categoriesAsyncProvider);
    // Get all approved merchants to show all with featured first
    final merchantsAsync = ref.watch(approvedMerchantsProvider);
    // Get all active products to show all with featured first
    final productsAsync = ref.watch(allActiveProductsProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          ref.invalidate(categoriesAsyncProvider);
          ref.invalidate(approvedMerchantsProvider);
          ref.invalidate(allActiveProductsProvider);
          ref.invalidate(pinnedAnnouncementsProvider(null));
        },
        child: CustomScrollView(
          slivers: [
            _HomeAppBar(isDark: isDark),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: PinnedAnnouncementBanner(
                  recipientFilter:
                      null, // Show all announcements (all_users topic)
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
                child: _SectionHeader(
                  title: 'Categories',
                  onSeeAll: () => context.push('/home'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 96,
                child: categoriesAsync.when(
                  loading: () => const _ShimmerRow(itemWidth: 72, height: 96),
                  error: (e, _) {
                    appLogger.e('Categories error', error: e);
                    return _InlineError(
                      onRetry: () => ref.invalidate(categoriesAsyncProvider),
                    );
                  },
                  data: (cats) => ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    itemCount: cats.length,
                    itemBuilder: (_, i) => _CategoryPill(category: cats[i]),
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                child: _SectionHeader(
                  title: 'Featured Merchants',
                  onSeeAll: null, // Already showing all merchants
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 168,
                child: merchantsAsync.when(
                  loading: () => const _ShimmerRow(itemWidth: 200, height: 168),
                  error: (e, _) {
                    appLogger.e('Merchants error', error: e);
                    return _InlineError(
                      onRetry: () => ref.invalidate(approvedMerchantsProvider),
                    );
                  },
                  data: (merchants) {
                    // Featured merchants only
                    final featured = merchants
                        .where((m) => m.isFeatured)
                        .toList();
                    print(
                      '🟢 HOME TAB: Featured merchants: ${featured.length} out of ${merchants.length} total',
                    );
                    for (final m in featured) {
                      print(
                        '   Featured: ${m.businessName} (id: ${m.id}, rating: ${m.rating})',
                      );
                    }
                    if (featured.isEmpty) {
                      return Center(
                        child: Text(
                          'No featured merchants yet',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      );
                    }
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: featured.length,
                      itemBuilder: (_, i) =>
                          _MerchantCard(merchant: featured[i]),
                    );
                  },
                ),
              ),
            ),
            // All Merchants Section
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                child: _SectionHeader(
                  title: 'All Merchants',
                  onSeeAll: () => context.push('/merchants'),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 168,
                child: merchantsAsync.when(
                  loading: () => const _ShimmerRow(itemWidth: 200, height: 168),
                  error: (e, _) {
                    appLogger.e('All Merchants error', error: e);
                    return _InlineError(
                      onRetry: () => ref.invalidate(approvedMerchantsProvider),
                    );
                  },
                  data: (merchants) {
                    print(
                      '🔵 HOME TAB: All merchants loaded: ${merchants.length}',
                    );
                    for (final m in merchants) {
                      print(
                        '   Merchant: ${m.businessName} (id: ${m.id}, isFeatured: ${m.isFeatured}, rating: ${m.rating})',
                      );
                    }
                    // Sort: featured first, then by rating (descending)
                    final sorted = [...merchants]
                      ..sort((a, b) {
                        if (a.isFeatured && !b.isFeatured) return -1;
                        if (!a.isFeatured && b.isFeatured) return 1;
                        return b.rating.compareTo(a.rating);
                      });
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: sorted.length,
                      itemBuilder: (_, i) => _MerchantCard(merchant: sorted[i]),
                    );
                  },
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 12),
                child: _SectionHeader(
                  title: 'Featured Products',
                  onSeeAll: null, // Already showing all products
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 220,
                child: productsAsync.when(
                  loading: () => const _ShimmerRow(itemWidth: 160, height: 220),
                  error: (e, _) {
                    appLogger.e('Products error', error: e);
                    return _InlineError(
                      onRetry: () => ref.invalidate(allActiveProductsProvider),
                    );
                  },
                  data: (products) {
                    // Sort: featured first, then by rating (descending)
                    final sorted = [...products]
                      ..sort((a, b) {
                        if (a.isFeatured && !b.isFeatured) return -1;
                        if (!a.isFeatured && b.isFeatured) return 1;
                        return b.rating.compareTo(a.rating);
                      });
                    return ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: sorted.length,
                      itemBuilder: (_, i) => _ProductCard(product: sorted[i]),
                    );
                  },
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 24)),
          ],
        ),
      ),
    );
  }
}

class _HomeAppBar extends ConsumerWidget {
  final bool isDark;
  const _HomeAppBar({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profile = ref.watch(currentUserProfileProvider).valueOrNull;
    final unread = ref.watch(unreadNotificationsCountProvider).valueOrNull ?? 0;

    return SliverAppBar(
      pinned: true,
      backgroundColor: isDark ? AppColors.surfaceDark : AppColors.surfaceLight,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      titleSpacing: 16,
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppColors.gradientPrimary,
              borderRadius: BorderRadius.circular(10),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/icons/app_icon.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) {
                  // Fallback to 'Z' if image fails to load
                  return const Center(
                    child: Text(
                      'Z',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Good ${_greeting()},',
                style: TextStyle(
                  fontSize: 11,
                  color: isDark
                      ? AppColors.textSecondaryDark
                      : AppColors.textSecondary,
                  fontWeight: FontWeight.w400,
                ),
              ),
              Text(
                profile?.fullName.split(' ').first ?? 'there',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? AppColors.textPrimaryDark
                      : AppColors.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
            Icons.search_rounded,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
          ),
          onPressed: () => context.push('/search'),
        ),
        Stack(
          children: [
            IconButton(
              icon: Icon(
                Icons.notifications_none_rounded,
                color: isDark
                    ? AppColors.textPrimaryDark
                    : AppColors.textPrimary,
              ),
              onPressed: () => context.push('/notifications'),
            ),
            if (unread > 0)
              Positioned(
                right: 8,
                top: 8,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: AppColors.danger,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 16,
                    minHeight: 16,
                  ),
                  child: Text(
                    unread > 9 ? '9+' : '$unread',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAll;
  const _SectionHeader({required this.title, this.onSeeAll});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w700,
            color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
            letterSpacing: -0.3,
          ),
        ),
        if (onSeeAll != null)
          GestureDetector(
            onTap: onSeeAll,
            child: Text(
              'See all',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.primaryLight : AppColors.primary,
              ),
            ),
          ),
      ],
    );
  }
}

class _CategoryPill extends StatelessWidget {
  final Category category;
  const _CategoryPill({required this.category});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => context.push('/category/${category.id}'),
      child: Container(
        width: 72,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: isDark ? AppColors.cardDark : AppColors.primarySurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isDark ? AppColors.borderDark : AppColors.borderLight,
                ),
              ),
              child: category.iconUrl != null
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(15),
                      child: CachedNetworkImage(
                        imageUrl: category.iconUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (_, __, ___) => Icon(
                          Icons.category_rounded,
                          size: 26,
                          color: isDark
                              ? AppColors.primaryLight
                              : AppColors.primary,
                        ),
                      ),
                    )
                  : Icon(
                      Icons.category_rounded,
                      size: 26,
                      color: isDark
                          ? AppColors.primaryLight
                          : AppColors.primary,
                    ),
            ),
            const SizedBox(height: 6),
            Text(
              category.name,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: isDark
                    ? AppColors.textSecondaryDark
                    : AppColors.textSecondary,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MerchantCard extends StatelessWidget {
  final Merchant merchant;
  const _MerchantCard({required this.merchant});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return GestureDetector(
      onTap: () => context.push('/store/${merchant.id}'),
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          boxShadow: isDark
              ? AppColors.cardShadowDark
              : AppColors.cardShadowLight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(15),
              ),
              child: merchant.businessBannerUrl != null
                  ? CachedNetworkImage(
                      imageUrl: merchant.businessBannerUrl!,
                      height: 90,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          _MerchantBannerPlaceholder(isDark: isDark),
                    )
                  : _MerchantBannerPlaceholder(isDark: isDark),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 14,
                    backgroundColor: isDark
                        ? AppColors.borderDark
                        : AppColors.primarySurface,
                    backgroundImage: merchant.businessLogoUrl != null
                        ? NetworkImage(merchant.businessLogoUrl!)
                        : null,
                    child: merchant.businessLogoUrl == null
                        ? Icon(
                            Icons.store_rounded,
                            size: 14,
                            color: isDark
                                ? AppColors.primaryLight
                                : AppColors.primary,
                          )
                        : null,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          merchant.businessName,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        Row(
                          children: [
                            const Icon(
                              Icons.star_rounded,
                              size: 12,
                              color: AppColors.warning,
                            ),
                            const SizedBox(width: 2),
                            Text(
                              merchant.rating.toStringAsFixed(1),
                              style: TextStyle(
                                fontSize: 11,
                                color: isDark
                                    ? AppColors.textSecondaryDark
                                    : AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MerchantBannerPlaceholder extends StatelessWidget {
  final bool isDark;
  const _MerchantBannerPlaceholder({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 90,
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [AppColors.cardDark, AppColors.borderDark],
              )
            : const LinearGradient(
                colors: [AppColors.primarySurface, AppColors.borderLight],
              ),
      ),
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          size: 32,
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
    );
  }
}

class _ProductCard extends StatelessWidget {
  final Product product;
  const _ProductCard({required this.product});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final imageUrl = product.images.isNotEmpty ? product.images.first : null;
    return GestureDetector(
      onTap: () => context.push('/product/${product.id}'),
      child: Container(
        width: 160,
        margin: const EdgeInsets.only(right: 14),
        decoration: BoxDecoration(
          color: isDark ? AppColors.cardDark : AppColors.cardLight,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? AppColors.borderDark : AppColors.borderLight,
          ),
          boxShadow: isDark
              ? AppColors.cardShadowDark
              : AppColors.cardShadowLight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(15),
              ),
              child: imageUrl != null
                  ? CachedNetworkImage(
                      imageUrl: imageUrl,
                      height: 120,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) =>
                          _ProductImagePlaceholder(isDark: isDark),
                    )
                  : _ProductImagePlaceholder(isDark: isDark),
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₦${NumberFormat('#,##0').format(product.price)}',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.primaryLight
                          : AppColors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProductImagePlaceholder extends StatelessWidget {
  final bool isDark;
  const _ProductImagePlaceholder({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 120,
      color: isDark ? AppColors.borderDark : AppColors.primarySurface,
      child: Center(
        child: Icon(
          Icons.shopping_bag_outlined,
          size: 32,
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
        ),
      ),
    );
  }
}

class _ShimmerRow extends StatelessWidget {
  final double itemWidth;
  final double height;
  const _ShimmerRow({required this.itemWidth, required this.height});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      itemCount: 5,
      itemBuilder: (_, __) => Shimmer.fromColors(
        baseColor: isDark ? AppColors.cardDark : const Color(0xFFEEEEEE),
        highlightColor: isDark ? AppColors.borderDark : const Color(0xFFF5F5F5),
        child: Container(
          width: itemWidth,
          height: height,
          margin: const EdgeInsets.only(right: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

class _InlineError extends StatelessWidget {
  final VoidCallback onRetry;
  const _InlineError({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton.icon(
        onPressed: onRetry,
        icon: const Icon(Icons.refresh_rounded, size: 16),
        label: const Text('Retry'),
      ),
    );
  }
}

class _ProfileTabScreen extends ConsumerWidget {
  const _ProfileTabScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final profileAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      body: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: () async {
          // Refresh all profile-related data including merchant status
          ref.invalidate(currentUserProfileProvider);
          ref.invalidate(currentMerchantProvider);
          // Wait a moment to allow refresh to complete
          await Future.delayed(const Duration(milliseconds: 500));
        },
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: _ProfileHeader(profileAsync: profileAsync, isDark: isDark),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                child: Column(
                  children: [
                    _MenuSection(
                      isDark: isDark,
                      title: 'Account',
                      items: [
                        _MenuItem(
                          icon: Icons.edit_outlined,
                          label: 'Edit Profile',
                          onTap: () => context.push('/profile/edit'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _MenuSection(
                      isDark: isDark,
                      title: 'Finance',
                      items: [
                        _MenuItem(
                          icon: Icons.account_balance_wallet_outlined,
                          label: 'My Wallet',
                          onTap: () => context.push('/wallet'),
                        ),
                        _MenuItem(
                          icon: Icons.history_rounded,
                          label: 'Transaction History',
                          onTap: () => context.push('/wallet/transactions'),
                        ),
                        _MenuItem(
                          icon: Icons.receipt_long_outlined,
                          label: 'Pay Bills',
                          onTap: () => context.push('/bills'),
                        ),
                        _MenuItem(
                          icon: Icons.shopping_bag_outlined,
                          label: 'My Orders',
                          onTap: () => context.push('/orders'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _MenuSection(
                      isDark: isDark,
                      title: 'Shopping',
                      items: [
                        _MenuItem(
                          icon: Icons.favorite_border_rounded,
                          label: 'My Wishlist',
                          onTap: () => context.push('/wishlist'),
                        ),
                        _MenuItem(
                          icon: Icons.location_on_outlined,
                          label: 'Saved Addresses',
                          onTap: () => context.push('/addresses'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _MenuSection(
                      isDark: isDark,
                      title: 'Engagement',
                      items: [
                        _MenuItem(
                          icon: Icons.call_outlined,
                          label: 'Call History',
                          onTap: () => context.push('/calls/history'),
                        ),
                        _MenuItem(
                          icon: Icons.card_giftcard_outlined,
                          label: 'Referral Program',
                          onTap: () => context.push('/referral'),
                        ),
                        _MenuItem(
                          icon: Icons.notifications_none_rounded,
                          label: 'Notifications',
                          onTap: () => context.push('/notifications'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _MerchantMenuSection(isDark: isDark),
                    const SizedBox(height: 12),
                    _AdminMenuSection(isDark: isDark),
                    const SizedBox(height: 12),
                    _MenuSection(
                      isDark: isDark,
                      title: 'General',
                      items: [
                        _MenuItem(
                          icon: Icons.settings_outlined,
                          label: 'Settings',
                          onTap: () => context.push('/settings'),
                        ),
                        _MenuItem(
                          icon: Icons.help_outline_rounded,
                          label: 'Help & Support',
                          onTap: () => context.push('/help'),
                        ),
                        _MenuItem(
                          icon: Icons.info_outline_rounded,
                          label: 'About',
                          onTap: () => context.push('/about'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    _SignOutButton(isDark: isDark),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  final AsyncValue<UserProfile?> profileAsync;
  final bool isDark;

  const _ProfileHeader({required this.profileAsync, required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [AppColors.surfaceDark, AppColors.bgDark],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              )
            : const LinearGradient(
                colors: [AppColors.primarySurface, AppColors.bgLight],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
          child: profileAsync.when(
            loading: () {
              appLogger.d('📊 [ProfileHeader] Loading profile...');
              return _ProfileHeaderSkeleton(isDark: isDark);
            },
            error: (e, stack) {
              appLogger.e(
                '❌ [ProfileHeader] Error loading profile: $e',
                error: e,
                stackTrace: stack,
              );
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.danger,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Failed to load profile',
                      style: TextStyle(
                        color: isDark
                            ? AppColors.textPrimaryDark
                            : AppColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      e.toString(),
                      style: TextStyle(
                        color: isDark
                            ? AppColors.textSecondaryDark
                            : AppColors.textSecondary,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              );
            },
            data: (profile) {
              appLogger.d(
                '📊 [ProfileHeader] Profile data received: ${profile != null ? profile.fullName : 'NULL'}',
              );
              if (profile == null) {
                appLogger.w(
                  '⚠️ [ProfileHeader] Profile is null - showing KYC prompt',
                );
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color:
                                (isDark ? AppColors.primary : AppColors.primary)
                                    .withValues(alpha: 0.1),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_add_outlined,
                            size: 48,
                            color: AppColors.primary,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Complete Your Profile',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.textPrimaryDark
                                : AppColors.textPrimary,
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Please complete your profile to continue using ZealChat',
                          style: TextStyle(
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textSecondary,
                            fontSize: 14,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () {
                              // Navigate to KYC/Profile setup
                              context.push('/profile/setup');
                            },
                            icon: const Icon(Icons.arrow_forward),
                            label: const Text('Complete Profile (KYC Step 1)'),
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              return Column(
                children: [
                  GestureDetector(
                    onTap: () {
                      // Navigate to edit profile screen
                      context.push('/profile/edit');
                    },
                    child: Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                              width: 2.5,
                            ),
                          ),
                          child: CircleAvatar(
                            radius: 44,
                            backgroundColor: isDark
                                ? AppColors.cardDark
                                : AppColors.primarySurface,
                            backgroundImage: profile.avatarUrl != null
                                ? CachedNetworkImageProvider(profile.avatarUrl!)
                                : null,
                            child: profile.avatarUrl == null
                                ? Text(
                                    profile.fullName.isNotEmpty
                                        ? profile.fullName[0].toUpperCase()
                                        : 'U',
                                    style: TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w700,
                                      color: isDark
                                          ? AppColors.primaryLight
                                          : AppColors.primary,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppColors.primaryLight
                                : AppColors.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isDark
                                  ? AppColors.bgDark
                                  : AppColors.bgLight,
                              width: 2,
                            ),
                          ),
                          child: const Icon(
                            Icons.edit_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    profile.fullName,
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? AppColors.textPrimaryDark
                          : AppColors.textPrimary,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '@${profile.username}',
                    style: TextStyle(
                      fontSize: 14,
                      color: isDark
                          ? AppColors.textSecondaryDark
                          : AppColors.textSecondary,
                    ),
                  ),
                  if (profile.isMerchant) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color:
                            (isDark
                                    ? AppColors.primaryLight
                                    : AppColors.primary)
                                .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color:
                              (isDark
                                      ? AppColors.primaryLight
                                      : AppColors.primary)
                                  .withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_rounded,
                            size: 13,
                            color: isDark
                                ? AppColors.primaryLight
                                : AppColors.primary,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Merchant',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ProfileHeaderSkeleton extends StatelessWidget {
  final bool isDark;
  const _ProfileHeaderSkeleton({required this.isDark});

  @override
  Widget build(BuildContext context) {
    return Shimmer.fromColors(
      baseColor: isDark ? AppColors.cardDark : const Color(0xFFEEEEEE),
      highlightColor: isDark ? AppColors.borderDark : const Color(0xFFF5F5F5),
      child: Column(
        children: [
          const CircleAvatar(radius: 44),
          const SizedBox(height: 12),
          Container(
            height: 20,
            width: 140,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            height: 14,
            width: 90,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
            ),
          ),
        ],
      ),
    );
  }
}

class _MenuSection extends StatelessWidget {
  final String title;
  final List<_MenuItem> items;
  final bool isDark;

  const _MenuSection({
    required this.title,
    required this.items,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondary,
              letterSpacing: 0.8,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.cardDark : AppColors.cardLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isDark ? AppColors.borderDark : AppColors.borderLight,
            ),
          ),
          child: Column(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isLast = i == items.length - 1;
              return Column(
                children: [
                  InkWell(
                    onTap: item.onTap,
                    borderRadius: BorderRadius.vertical(
                      top: i == 0 ? const Radius.circular(16) : Radius.zero,
                      bottom: isLast ? const Radius.circular(16) : Radius.zero,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 14,
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? AppColors.primarySurfaceDark
                                  : AppColors.primarySurface,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              item.icon,
                              size: 18,
                              color: isDark
                                  ? AppColors.primaryLight
                                  : AppColors.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                                color: isDark
                                    ? AppColors.textPrimaryDark
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: isDark
                                ? AppColors.textSecondaryDark
                                : AppColors.textHint,
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      color: isDark
                          ? AppColors.borderDark
                          : AppColors.borderLight,
                      indent: 64,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _MenuItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _MerchantMenuSection extends ConsumerWidget {
  final bool isDark;
  const _MerchantMenuSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final merchantAsync = ref.watch(currentMerchantProvider);

    // This will handle the display based on merchant status
    return merchantAsync.when(
      loading: () => _MenuSection(
        isDark: isDark,
        title: 'Merchant',
        items: [
          _MenuItem(
            icon: Icons.storefront_outlined,
            label: 'Merchant...', // Loading state
            onTap: () => context.push('/profile/merchant/apply'),
          ),
        ],
      ),
      error: (e, st) {
        // On error, check if user has a merchant by trying to navigate
        // Show "Become a Merchant" option as fallback
        return _MenuSection(
          isDark: isDark,
          title: 'Merchant',
          items: [
            _MenuItem(
              icon: Icons.storefront_outlined,
              label: 'Become a Merchant',
              onTap: () => context.push('/profile/merchant/apply'),
            ),
          ],
        );
      },
      data: (merchant) {
        if (merchant == null) {
          return _MenuSection(
            isDark: isDark,
            title: 'Merchant',
            items: [
              _MenuItem(
                icon: Icons.storefront_outlined,
                label: 'Become a Merchant',
                onTap: () => context.push('/profile/merchant/apply'),
              ),
            ],
          );
        }

        // Check merchant status and show appropriate button
        switch (merchant.status) {
          case MerchantStatus.approved:
            return _MenuSection(
              isDark: isDark,
              title: 'Merchant',
              items: [
                _MenuItem(
                  icon: Icons.dashboard_outlined,
                  label: 'Merchant Dashboard',
                  onTap: () => context.push('/profile/merchant/dashboard'),
                ),
              ],
            );

          case MerchantStatus.pending:
          case MerchantStatus.pendingVerification:
          case MerchantStatus.underReview:
            return _MenuSection(
              isDark: isDark,
              title: 'Merchant',
              items: [
                _MenuItem(
                  icon: Icons.pending_outlined,
                  label: 'Application Pending',
                  onTap: () =>
                      context.push('/profile/merchant/application-status'),
                ),
              ],
            );

          case MerchantStatus.rejected:
          case MerchantStatus.suspended:
          default:
            return _MenuSection(
              isDark: isDark,
              title: 'Merchant',
              items: [
                _MenuItem(
                  icon: Icons.storefront_outlined,
                  label: 'Application Status',
                  onTap: () =>
                      context.push('/profile/merchant/application-status'),
                ),
              ],
            );
        }
      },
    );
  }
}

class _AdminMenuSection extends ConsumerWidget {
  final bool isDark;
  const _AdminMenuSection({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check Firestore for is_admin field, not just state provider
    final currentUser = ref.watch(currentUserProvider);

    if (currentUser == null) return const SizedBox.shrink();

    // Fetch admin status from users collection
    return FutureBuilder<bool>(
      future: _checkIfAdmin(currentUser.uid),
      builder: (context, snapshot) {
        final userIsAdmin = snapshot.data ?? false;

        if (!userIsAdmin) {
          return const SizedBox.shrink();
        }

        return _MenuSection(
          isDark: isDark,
          title: 'Admin',
          items: [
            _MenuItem(
              icon: Icons.admin_panel_settings_outlined,
              label: 'Admin Dashboard',
              onTap: () => context.push('/admin/bill-dashboard'),
            ),
          ],
        );
      },
    );
  }

  Future<bool> _checkIfAdmin(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .get();
      return doc.data()?['is_admin'] ?? false;
    } catch (e) {
      return false;
    }
  }
}

class _SignOutButton extends ConsumerWidget {
  final bool isDark;
  const _SignOutButton({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: () async {
          await ref.read(authRepositoryProvider).signOut();
          if (context.mounted) context.go('/login');
        },
        icon: const Icon(Icons.logout_rounded, size: 18),
        label: const Text('Sign Out'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: BorderSide(color: AppColors.danger.withValues(alpha: 0.4)),
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
