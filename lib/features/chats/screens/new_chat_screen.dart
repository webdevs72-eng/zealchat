import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart' hide PermissionStatus;
import '../../../core/constants/app_theme.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/utils/logger.dart';
import '../../authentication/providers/auth_providers.dart';
import '../providers/chat_providers.dart';

class NewChatScreen extends ConsumerStatefulWidget {
  final int initialTabIndex;
  
  const NewChatScreen({super.key, this.initialTabIndex = 0});
  
  @override
  ConsumerState<NewChatScreen> createState() => _NewChatScreenState();
}

class _NewChatScreenState extends ConsumerState<NewChatScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;
  final _searchCtrl = TextEditingController();
  final _groupNameCtrl = TextEditingController();
  final Set<String> _groupSelected = {};
  bool _creating = false;
  String _query = '';
  bool _contactsLoaded = false;
  bool _checkingPermission = true;
  List<Contact> _deviceContacts = [];

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 2, vsync: this, initialIndex: widget.initialTabIndex);
    _searchCtrl.addListener(
        () => setState(() => _query = _searchCtrl.text.trim().toLowerCase()));
    _checkContactsPermission();
  }

  Future<void> _checkContactsPermission() async {
    final hasPermission = await ContactsService.instance.hasPermission();
    
    if (hasPermission) {
      if (!ContactsService.instance.isInitialized) {
        await ContactsService.instance.initialize();
      }
      await _loadDeviceContacts();
      if (mounted) {
        setState(() {
          _contactsLoaded = true;
          _checkingPermission = false;
        });
      }
    } else {
      if (mounted) {
        setState(() {
          _contactsLoaded = false;
          _checkingPermission = false;
        });
      }
    }
  }

  Future<void> _loadDeviceContacts() async {
    try {
      final contacts = await FlutterContacts.getAll(
        properties: {ContactProperty.name, ContactProperty.phone},
      );
      if (mounted) {
        setState(() {
          _deviceContacts = contacts.where((c) => c.phones.isNotEmpty).toList();
        });
      }
    } catch (e) {
      appLogger.e('Error loading device contacts: $e');
    }
  }

  Future<void> _loadContacts() async {
    setState(() => _checkingPermission = true);
    
    final hasPermission = await ContactsService.instance.hasPermission();
    
    if (!hasPermission) {
      final success = await ContactsService.instance.initialize();
      if (success) {
        await _loadDeviceContacts();
      }
      if (mounted) {
        setState(() {
          _contactsLoaded = success;
          _checkingPermission = false;
        });
      }
      
      if (!success && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Contacts permission denied. Please enable it in Settings.'),
            duration: Duration(seconds: 4),
            action: SnackBarAction(
              label: 'Settings',
              onPressed: openAppSettings,
            ),
          ),
        );
      }
    } else {
      if (!ContactsService.instance.isInitialized) {
        await ContactsService.instance.initialize();
      } else {
        await ContactsService.instance.refresh();
      }
      await _loadDeviceContacts();
      
      if (mounted) {
        setState(() {
          _contactsLoaded = true;
          _checkingPermission = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _tabs.dispose();
    _searchCtrl.dispose();
    _groupNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _startDirect(String otherUid) async {
    if (_creating) return;
    final me = ref.read(currentUserProvider)?.uid;
    if (me == null) return;
    setState(() => _creating = true);
    try {
      appLogger.i('💬 Starting direct chat: me=$me, other=$otherUid');
      final convId = await ref
          .read(chatRepositoryProvider)
          .getOrCreateDirectConversation(me, otherUid);
      appLogger.i('✅ Direct chat created: $convId');
      if (mounted) context.go('/chats/$convId');
    } catch (e, stack) {
      appLogger.e('❌ Failed to start chat: $e', stackTrace: stack);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to start chat: $e')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _createGroup() async {
    final me = ref.read(currentUserProvider)?.uid;
    final name = _groupNameCtrl.text.trim();
    if (me == null || name.isEmpty || _groupSelected.isEmpty || _creating) return;
    setState(() => _creating = true);
    try {
      final convId = await ref
          .read(chatRepositoryProvider)
          .createGroupConversation(
            ownerUid: me,
            name: name,
            memberUids: _groupSelected.toList(),
          );
      if (mounted) context.go('/chats/$convId');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Failed to create group: $e')));
      }
    } finally {
      if (mounted) setState(() => _creating = false);
    }
  }

  Future<void> _inviteContact(Contact contact) async {
    const message = 'Hey! Join me on ZealChat - a secure messaging platform. '
        'Download now: https://zealchat.app';
    
    try {
      // Use Android native sharing via method channel
      const platform = MethodChannel('com.zealchat.share');
      await platform.invokeMethod('share', {
        'text': message,
        'subject': 'Join me on ZealChat',
      });
    } catch (e) {
      appLogger.e('Failed to share invite: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to share: $e')),
        );
      }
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
    final profilesAsync = ref.watch(allProfilesProvider);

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
        title: Text('New Chat',
            style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: textPrimary,
                letterSpacing: -0.5)),
        bottom: TabBar(
          controller: _tabs,
          labelColor: AppColors.primary,
          unselectedLabelColor: textSecondary,
          indicatorColor: AppColors.primary,
          indicatorWeight: 3,
          tabs: const [
            Tab(text: 'Direct'),
            Tab(text: 'Group'),
          ],
        ),
      ),
      body: Column(
        children: [
          // Contacts permission warning
          if (!_checkingPermission && !_contactsLoaded)
            Container(
              color: Colors.orange[100],
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.info_outline_rounded, color: Colors.orange[900], size: 20),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Grant contacts permission to see users from your phonebook',
                      style: TextStyle(
                        color: Colors.orange[900],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _loadContacts,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange[700],
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Grant',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          
          // Search bar
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchCtrl,
              style: TextStyle(color: textPrimary),
              decoration: InputDecoration(
                hintText: 'Search contacts…',
                hintStyle: TextStyle(color: textSecondary),
                prefixIcon:
                    Icon(Icons.search_rounded, color: textSecondary, size: 20),
                filled: true,
                fillColor: surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          
          // Tab views
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                // ── Direct tab (WhatsApp-like) ──────────────────────────
                _buildDirectTab(profilesAsync, isDark, textPrimary, textSecondary, surface),
                
                // ── Group tab ───────────────────────────────────────────
                _buildGroupTab(profilesAsync, isDark, textPrimary, textSecondary, surface),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectTab(
    AsyncValue<List<Map<String, dynamic>>> profilesAsync,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surface,
  ) {
    return profilesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
          child: Text('Error: $e', style: TextStyle(color: textSecondary))),
      data: (allProfiles) {
        if (!_contactsLoaded || _deviceContacts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.contacts_outlined,
                      size: 64, color: textSecondary.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  Text(
                    'No contacts loaded',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Grant contacts permission to see your phonebook',
                    style: TextStyle(
                      color: textSecondary.withOpacity(0.7),
                      fontSize: 14,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        }

        // Build map of phone number -> user profile
        final Map<String, Map<String, dynamic>> phoneToProfile = {};
        for (final profile in allProfiles) {
          final phone = profile['phone_number'] as String?;
          if (phone != null) {
            final normalized = _normalizePhoneNumber(phone);
            phoneToProfile[normalized] = profile;
          }
        }

        // Categorize contacts
        final registeredContacts = <_ContactItem>[];
        final unregisteredContacts = <_ContactItem>[];

        for (final contact in _deviceContacts) {
          final displayName = contact.displayName;
          if (displayName == null || displayName.isEmpty) continue;

          // Check if any phone number matches a registered user
          Map<String, dynamic>? matchedProfile;
          String? matchedPhone;
          
          for (final phone in contact.phones) {
            final normalized = _normalizePhoneNumber(phone.number);
            if (phoneToProfile.containsKey(normalized)) {
              matchedProfile = phoneToProfile[normalized];
              matchedPhone = phone.number;
              break;
            }
          }

          final item = _ContactItem(
            contact: contact,
            profile: matchedProfile,
            phoneNumber: matchedPhone,
          );

          if (matchedProfile != null) {
            registeredContacts.add(item);
          } else {
            unregisteredContacts.add(item);
          }
        }

        // Sort alphabetically
        registeredContacts.sort((a, b) =>
            a.contact.displayName!.compareTo(b.contact.displayName!));
        unregisteredContacts.sort((a, b) =>
            a.contact.displayName!.compareTo(b.contact.displayName!));

        // Apply search filter
        if (_query.isNotEmpty) {
          registeredContacts.removeWhere((item) =>
              !item.contact.displayName!.toLowerCase().contains(_query));
          unregisteredContacts.removeWhere((item) =>
              !item.contact.displayName!.toLowerCase().contains(_query));
        }

        if (registeredContacts.isEmpty && unregisteredContacts.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off_rounded,
                      size: 64, color: textSecondary.withOpacity(0.5)),
                  const SizedBox(height: 16),
                  Text(
                    'No results for "$_query"',
                    style: TextStyle(
                      color: textSecondary,
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          children: [
            // Registered users section
            if (registeredContacts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Text(
                  'Contacts on ZealChat',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              ...registeredContacts.map((item) => _ContactTile(
                    contactItem: item,
                    isDark: isDark,
                    isRegistered: true,
                    onTap: () => _startDirect(item.profile!['id'] as String),
                    onInvite: null,
                    creating: _creating,
                  )),
            ],
            
            // Unregistered contacts section
            if (unregisteredContacts.isNotEmpty) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Invite to ZealChat',
                  style: TextStyle(
                    color: textSecondary,
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              ...unregisteredContacts.map((item) => _ContactTile(
                    contactItem: item,
                    isDark: isDark,
                    isRegistered: false,
                    onTap: null,
                    onInvite: () => _inviteContact(item.contact),
                    creating: false,
                  )),
            ],
          ],
        );
      },
    );
  }

  Widget _buildGroupTab(
    AsyncValue<List<Map<String, dynamic>>> profilesAsync,
    bool isDark,
    Color textPrimary,
    Color textSecondary,
    Color surface,
  ) {
    return profilesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(
          child: Text('Error: $e', style: TextStyle(color: textSecondary))),
      data: (allProfiles) {
        // Filter to only registered users from contacts
        final registeredFromContacts = <Map<String, dynamic>>[];
        
        for (final profile in allProfiles) {
          final phone = profile['phone_number'] as String?;
          if (phone != null && ContactsService.instance.isInContacts(phone)) {
            registeredFromContacts.add(profile);
          }
        }

        // Apply search filter
        final filtered = _query.isEmpty
            ? registeredFromContacts
            : registeredFromContacts.where((p) {
                final phone = p['phone_number'] as String?;
                final contactName = phone != null
                    ? ContactsService.instance.getContactName(phone)
                    : null;
                final name = contactName ?? (p['full_name'] as String? ?? '');
                return name.toLowerCase().contains(_query);
              }).toList();

        return Column(
          children: [
            // Join Group button
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: Material(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  onTap: () => context.push('/chats/join-group'),
                  borderRadius: BorderRadius.circular(12),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppColors.primary,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.link,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Join Group via Invite Link',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: textPrimary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Enter an invite code to join a group',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right,
                          color: textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: TextField(
                controller: _groupNameCtrl,
                style: TextStyle(color: textPrimary),
                decoration: InputDecoration(
                  hintText: 'Group name',
                  hintStyle: TextStyle(color: textSecondary),
                  filled: true,
                  fillColor: surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
              ),
            ),
            if (_groupSelected.isNotEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Row(
                  children: [
                    Text(
                      '${_groupSelected.length} member(s) selected',
                      style: TextStyle(
                          color: AppColors.primary, fontWeight: FontWeight.w600),
                    ),
                    const Spacer(),
                    ElevatedButton(
                      onPressed: _creating ? null : _createGroup,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: _creating
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text('Create'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        _query.isEmpty
                            ? 'No contacts on ZealChat'
                            : 'No results',
                        style: TextStyle(color: textSecondary),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final p = filtered[i];
                        final uid = p['id'] as String;
                        final selected = _groupSelected.contains(uid);
                        final phoneNumber = p['phone_number'] as String?;
                        final contactName = phoneNumber != null
                            ? ContactsService.instance.getContactName(phoneNumber)
                            : null;
                        
                        return _PersonTile(
                          profile: p,
                          contactName: contactName,
                          isDark: isDark,
                          trailing: Checkbox(
                            value: selected,
                            activeColor: AppColors.primary,
                            onChanged: (_) => setState(() {
                              selected
                                  ? _groupSelected.remove(uid)
                                  : _groupSelected.add(uid);
                            }),
                          ),
                          onTap: () => setState(() {
                            selected
                                ? _groupSelected.remove(uid)
                                : _groupSelected.add(uid);
                          }),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }

  String _normalizePhoneNumber(String phoneNumber) {
    String normalized = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    
    if (normalized.startsWith('+')) {
      normalized = normalized.substring(1);
    }
    
    if (normalized.startsWith('234') && normalized.length > 10) {
      normalized = normalized.substring(3);
    } else if (normalized.startsWith('1') && normalized.length == 11) {
      normalized = normalized.substring(1);
    } else if (normalized.startsWith('44') && normalized.length > 10) {
      normalized = normalized.substring(2);
    }
    
    normalized = normalized.replaceFirst(RegExp(r'^0+'), '');
    
    return normalized;
  }
}

/// Helper class to pair device contact with ZealChat profile
class _ContactItem {
  final Contact contact;
  final Map<String, dynamic>? profile;
  final String? phoneNumber;

  _ContactItem({
    required this.contact,
    this.profile,
    this.phoneNumber,
  });
}

/// Contact tile widget (registered or unregistered)
class _ContactTile extends StatelessWidget {
  final _ContactItem contactItem;
  final bool isDark;
  final bool isRegistered;
  final VoidCallback? onTap;
  final VoidCallback? onInvite;
  final bool creating;

  const _ContactTile({
    required this.contactItem,
    required this.isDark,
    required this.isRegistered,
    this.onTap,
    this.onInvite,
    this.creating = false,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = contactItem.contact.displayName!;
    final phoneDisplay = contactItem.contact.phones.isNotEmpty
        ? contactItem.contact.phones.first.number
        : '';
    
    final avatarUrl = isRegistered
        ? (contactItem.profile?['avatar_url'] as String?)
        : null;

    return ListTile(
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.primary.withOpacity(0.1),
        backgroundImage: avatarUrl != null
            ? CachedNetworkImageProvider(avatarUrl)
            : null,
        child: avatarUrl == null
            ? Text(
                displayName[0].toUpperCase(),
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              )
            : null,
      ),
      title: Text(
        displayName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        ),
      ),
      subtitle: Text(
        phoneDisplay,
        style: TextStyle(
          fontSize: 13,
          color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
        ),
      ),
      trailing: isRegistered
          ? (creating
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2))
              : const Icon(Icons.chat_bubble_outline_rounded,
                  color: AppColors.primary, size: 22))
          : TextButton.icon(
              onPressed: onInvite,
              icon: const Icon(Icons.share_outlined, size: 18, color: AppColors.primary),
              label: const Text(
                'Invite',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: const BorderSide(color: AppColors.primary, width: 1.5),
                ),
              ),
            ),
      onTap: onTap,
    );
  }
}

/// Person tile for group selection (existing implementation)
class _PersonTile extends StatelessWidget {
  final Map<String, dynamic> profile;
  final String? contactName;
  final bool isDark;
  final Widget? trailing;
  final VoidCallback? onTap;

  const _PersonTile({
    required this.profile,
    this.contactName,
    required this.isDark,
    this.trailing,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final displayName = contactName ?? (profile['full_name'] as String? ?? 'Unknown');
    final username = profile['username'] as String?;
    final avatarUrl = profile['avatar_url'] as String?;

    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        radius: 24,
        backgroundColor: AppColors.primary.withOpacity(0.1),
        backgroundImage:
            avatarUrl != null ? CachedNetworkImageProvider(avatarUrl) : null,
        child: avatarUrl == null
            ? Text(
                displayName[0].toUpperCase(),
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                  fontSize: 18,
                ),
              )
            : null,
      ),
      title: Text(
        displayName,
        style: TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 15,
          color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
        ),
      ),
      subtitle: username != null
          ? Text(
              '@$username',
              style: TextStyle(
                fontSize: 13,
                color:
                    isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
              ),
            )
          : null,
      trailing: trailing,
    );
  }
}
