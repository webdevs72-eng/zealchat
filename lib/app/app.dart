import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:provider/provider.dart' as provider_pkg;

import '../core/config/firebase_config.dart';
import '../core/constants/app_theme.dart';
import '../core/services/connectivity_service.dart';
import '../core/services/lifecycle_service.dart';
import '../core/services/share_handler_service.dart';
import '../core/utils/logger.dart';
import '../features/authentication/providers/auth_providers.dart';
import '../features/authentication/services/presence_service.dart';
import '../features/chats/providers/chat_providers.dart';
import '../features/transfer/providers/transfer_provider.dart';
import '../features/transfer/providers/beneficiary_provider.dart';
import '../features/calls/providers/active_call_provider.dart';
import '../features/calls/services/call_overlay_manager.dart';
import '../features/calls/screens/livekit_call_screen.dart';
import 'router.dart';
import 'theme_mode_provider.dart';

class ZealChatApp extends ConsumerStatefulWidget {
  const ZealChatApp({super.key});

  @override
  ConsumerState<ZealChatApp> createState() => _ZealChatAppState();
}

class _ZealChatAppState extends ConsumerState<ZealChatApp> with WidgetsBindingObserver {
  bool _isInitialized = false;
  String? _initError;
  final _presenceService = PresenceService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeApp();
    
    // Listen to auth state changes to initialize presence when user logs in
    print('═══════════════════════════════════════════════════════');
    print('🔐 [APP] Setting up auth state listener');
    print('═══════════════════════════════════════════════════════');
  }

  // Listen to auth state changes using ref.listen
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Note: ref.listen is now handled in the build method
  }

  @override
  void dispose() {
    print('═══════════════════════════════════════════════════════');
    print('🛑 [APP] Widget disposing');
    WidgetsBinding.instance.removeObserver(this);
    
    // Dispose presence service (fire and forget since dispose is synchronous)
    print('   🧹 Calling PresenceService.dispose()');
    _presenceService.dispose().catchError((e) {
      print('   ❌ Error disposing presence service: $e');
      appLogger.e('Error disposing presence service: $e');
    });
    
    super.dispose();
    print('   ✅ Widget disposed');
    print('═══════════════════════════════════════════════════════');
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    print('═══════════════════════════════════════════════════════');
    print('📱 [APP] Lifecycle State Changed');
    print('   state: $state');
    print('   timestamp: ${DateTime.now()}');
    
    // CRITICAL: Ignore lifecycle events when native pickers are active
    if (LifecycleService.isNativePickerActive) {
      print('   ⚠️ Native picker active - IGNORING lifecycle event');
      print('═══════════════════════════════════════════════════════');
      return;
    }
    
    final user = ref.read(currentUserProvider);
    if (user == null) {
      print('   ⚠️ No user logged in - IGNORING lifecycle event');
      print('═══════════════════════════════════════════════════════');
      return;
    }
    
    print('   userId: ${user.uid}');
    
    // Simple rule: App resumed = online, App paused/detached = offline
    switch (state) {
      case AppLifecycleState.resumed:
        print('   ✅ APP RESUMED - Setting user ONLINE');
        LifecycleService.resetAllPickerStates();
        _presenceService.initialize(user.uid);
        
        // CRITICAL: Restore call screen if there's an active minimized call
        _restoreCallScreenIfMinimized();
        break;
        
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        print('   🔴 APP PAUSED/DETACHED - Setting user OFFLINE');
        _presenceService.setOffline();
        break;
        
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
        print('   ⏸️ APP INACTIVE/HIDDEN - No action (transient state)');
        break;
    }
    
    print('═══════════════════════════════════════════════════════');
  }

  /// Restore call screen if there's an active minimized call
  void _restoreCallScreenIfMinimized() {
    print('🔍 [APP] Checking for minimized call to restore...');
    
    // Get the active call state
    final callState = ref.read(activeCallProvider);
    
    print('   hasActiveCall: ${callState.hasActiveCall}');
    print('   isMinimized: ${callState.isMinimized}');
    print('   callId: ${callState.callId}');
    
    if (callState.hasActiveCall && callState.isMinimized) {
      print('   ✅ Found minimized call - restoring call screen');
      
      // Update state to maximized FIRST (before removing overlay)
      ref.read(activeCallProvider.notifier).maximize();
      
      // Navigate to call screen with delay to ensure context is ready
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted && context.mounted) {
          try {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (context) {
                  return LiveKitCallScreen(
                    callId: callState.callId!,
                    token: callState.token!,
                    roomName: callState.roomName!,
                    isVideoCall: callState.isVideoCall,
                    isInitiator: callState.isInitiator,
                    contactName: callState.contactName,
                    contactAvatar: callState.contactAvatar,
                  );
                },
              ),
            ).then((_) {
              // Navigation succeeded - overlay will hide automatically when isMinimized becomes false
              print('   ✅ Call screen restored successfully');
            }).catchError((error) {
              print('   ❌ Failed to restore call screen: $error');
              // Restore minimized state if navigation failed
              ref.read(activeCallProvider.notifier).minimize();
            });
          } catch (e) {
            print('   ❌ Exception while restoring call screen: $e');
            // Restore minimized state if navigation failed
            ref.read(activeCallProvider.notifier).minimize();
          }
        } else {
          print('   ⚠️ Context not mounted, keeping call minimized');
          // Keep it minimized if context isn't ready
        }
      });
    } else {
      print('   ℹ️ No minimized call to restore');
    }
  }

  Future<void> _initializeApp() async {
    try {
      appLogger.i('Initializing ZealChat...');

      // Fast-track initialization - don't block on optional services
      try {
        // Only wait for critical services, let others load in background
        await Future.wait<void>([
          _initializeHive(),
          _initializeFirebase(),
        ], eagerError: false).timeout(
          const Duration(seconds: 3),  // Reduced from 15s to 3s
          onTimeout: () {
            appLogger.w('Core initialization timeout - continuing anyway');
            return <void>[];  // Return empty list to satisfy Future<List<void>>
          },
        );
        
        // Connectivity check in background (non-blocking)
        _checkConnectivity().catchError((e) {
          appLogger.w('Background connectivity check failed: $e');
        });
        
      } on TimeoutException {
        appLogger.w('Initialization timeout - proceeding with partial setup');
      } catch (e) {
        appLogger.w('Initialization had issues but continuing: $e');
      }

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _initError = null;
        });
        
        // Initialize presence tracking after app is ready (background)
        print('═══════════════════════════════════════════════════════');
        print('🚀 [APP] Initialization complete - setting up presence');
        Future.microtask(() {
          final user = ref.read(currentUserProvider);
          print('   Current user: ${user?.uid ?? "none"}');
          if (user != null && mounted) {
            print('   ✅ Calling PresenceService.initialize()');
            _presenceService.initialize(user.uid);
          } else {
            print('   ⚠️ No user or not mounted - skipping presence init');
          }
        });
        print('═══════════════════════════════════════════════════════');
      }
      appLogger.i('ZealChat initialized successfully');
    } catch (e, stackTrace) {
      appLogger.e('Initialization failed', error: e, stackTrace: stackTrace);
      if (mounted) {
        setState(() {
          _initError = e.toString();
          _isInitialized = false;
        });
      }
    }
  }

  Future<void> _initializeHive() async {
    try {
      await Hive.initFlutter();
      appLogger.d('Hive initialized');

      await Hive.openBox<String>('app_settings');
      appLogger.d('App settings Hive box opened');
    } catch (e) {
      appLogger.w('Hive initialization warning: $e');
    }
  }

  Future<void> _initializeFirebase() async {
    try {
      await FirebaseConfig.initializeFirebase();
      appLogger.d('Firebase configured');

      final currentUser = FirebaseConfig.auth.currentUser;
      appLogger.d('User: ${currentUser != null ? currentUser.email : "None"}');
    } catch (e) {
      appLogger.e('Firebase initialization error: $e');
      rethrow;
    }
  }

  Future<void> _checkConnectivity() async {
    try {
      final isOnline = await ConnectivityService.checkConnectivity();
      appLogger.d('Connectivity: ${isOnline ? "Online" : "Offline"}');
    } catch (e) {
      appLogger.w('Connectivity check warning: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    // Listen to currentUserProvider to handle login/logout
    ref.listen<User?>(currentUserProvider, (previous, next) {
      print('═══════════════════════════════════════════════════════');
      print('🔐 [APP] Auth State Changed');
      print('   previous user: ${previous?.uid ?? "null"}');
      print('   next user: ${next?.uid ?? "null"}');
      
      if (next != null && previous?.uid != next.uid) {
        // User just logged in or switched accounts
        print('   ✅ USER LOGGED IN - Initializing presence');
        _presenceService.initialize(next.uid);
      } else if (next == null && previous != null) {
        // User logged out
        print('   🔴 USER LOGGED OUT - Setting offline');
        _presenceService.setOffline();
      }
      
      print('═══════════════════════════════════════════════════════');
    });

    if (_initError != null) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: const Color(0xFF1F2937),
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.error_outline, color: Colors.white54, size: 64),
                  const SizedBox(height: 24),
                  const Text(
                    'Failed to start ZealChat',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Please check your connection and try again.',
                    style: TextStyle(color: Colors.white60, fontSize: 14),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 32),
                  ElevatedButton.icon(
                    onPressed: () {
                      setState(() {
                        _initError = null;
                      });
                      _initializeApp();
                    },
                    icon: const Icon(Icons.refresh),
                    label: const Text('Retry'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 32, vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (!_isInitialized) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(
          backgroundColor: Color(0xFF1F2937),
          body: Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
      );
    }

    final themeMode = ref.watch(themeModeProvider);

    return provider_pkg.MultiProvider(
      providers: [
        provider_pkg.ChangeNotifierProvider(create: (_) => TransferProvider()),
        provider_pkg.ChangeNotifierProvider(create: (_) => BeneficiaryProvider()),
      ],
      child: MaterialApp.router(
        title: 'ZealChat',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: themeMode,
        routerConfig: router,
        builder: (context, child) {
          // CRITICAL: Set router for CallKit when app is ready
          // This allows CallKit accept to navigate even when app is already running
          WidgetsBinding.instance.addPostFrameCallback((_) {
            // Check for pending share content
            final pendingShare = ShareHandlerService.getPendingShare();
            if (pendingShare != null) {
              appLogger.i('[APP] Processing pending share - showing modal');
              print('🔗 [APP] Showing share modal with data: $pendingShare');
              
              // Show modal bottom sheet instead of navigating
              _showShareConversationPicker(context, pendingShare);
              ShareHandlerService.clearPendingShare();
            }
          });
          
          // Wrap child with Stack to add persistent call overlay
          return Stack(
            children: [
              child ?? const SizedBox.shrink(),
              // Persistent call overlay - stays alive when minimized
              Consumer(
                builder: (context, ref, _) {
                  final callState = ref.watch(activeCallProvider);
                  
                  // Call overlay removed - LiveKit handles calls in separate screens
                  // Old Jitsi overlay functionality no longer needed
                  
                  return const SizedBox.shrink();
                },
              ),
            ],
          );
        },
      ),
    );
  }

  /// Show modal bottom sheet for conversation picker
  void _showShareConversationPicker(BuildContext context, Map<String, dynamic> shareData) {
    print('🔗 [APP] _showShareConversationPicker called');
    appLogger.i('[APP] Showing share conversation picker modal');
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ShareConversationPickerModal(shareData: shareData),
    );
  }
}

/// Modal for picking a conversation to share content to
class ShareConversationPickerModal extends ConsumerStatefulWidget {
  final Map<String, dynamic> shareData;

  const ShareConversationPickerModal({
    super.key,
    required this.shareData,
  });

  @override
  ConsumerState<ShareConversationPickerModal> createState() =>
      _ShareConversationPickerModalState();
}

class _ShareConversationPickerModalState
    extends ConsumerState<ShareConversationPickerModal> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final conversationsAsync = ref.watch(conversationsProvider);
    
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: Theme.of(context).scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        children: [
          // Handle bar
          Container(
            margin: const EdgeInsets.only(top: 8),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey[300],
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Share to ZealChat',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          
          // Search bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search conversations...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[100],
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Conversation list
          Expanded(
            child: conversationsAsync.when(
              data: (conversations) {
                // Filter by search query
                final filteredConversations = _searchQuery.isEmpty
                    ? conversations
                    : conversations.where((conv) {
                        return conv.displayName
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase());
                      }).toList();
                
                if (filteredConversations.isEmpty) {
                  return Center(
                    child: Text(
                      _searchQuery.isEmpty
                          ? 'No conversations yet'
                          : 'No matching conversations',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Colors.grey,
                          ),
                    ),
                  );
                }
                
                return ListView.builder(
                  itemCount: filteredConversations.length,
                  itemBuilder: (context, index) {
                    final conversation = filteredConversations[index];
                    final name = conversation.displayName;
                    final avatarUrl = conversation.displayAvatar;
                    
                    return ListTile(
                      leading: CircleAvatar(
                        backgroundImage: avatarUrl != null
                            ? NetworkImage(avatarUrl)
                            : null,
                        child: avatarUrl == null
                            ? Text(name[0].toUpperCase())
                            : null,
                      ),
                      title: Text(name),
                      subtitle: conversation.lastMessageContent != null
                          ? Text(
                              conversation.lastMessageContent!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            )
                          : null,
                      onTap: () async {
                        Navigator.pop(context);
                        await _shareToConversation(conversation.id);
                      },
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, stack) => Center(
                child: Text('Error loading conversations: $error'),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _shareToConversation(String conversationId) async {
    try {
      print('🔗 [SHARE] Sharing to conversation: $conversationId');
      appLogger.i('[SHARE] Sharing content to conversation: $conversationId');
      
      final uris = widget.shareData['uris'] as List<String>;
      final contentType = widget.shareData['contentType'] as String;
      
      print('🔗 [SHARE] Content type: $contentType, URIs: $uris');
      
      // Close modal and navigate to the chat
      if (mounted) {
        Navigator.of(context).pop(); // Close modal
        
        // Navigate using go_router
        context.push('/chats/$conversationId');
        
        // Show feedback
        Future.delayed(const Duration(milliseconds: 500), () {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Opened conversation. Sharing feature coming soon!'),
                backgroundColor: Colors.orange,
                duration: Duration(seconds: 2),
              ),
            );
          }
        });
      }
      
      // TODO: Implement actual sharing logic
      // For now, just navigate to the conversation
      // In a complete implementation, you would:
      // 1. Process the shared URIs (images, videos, files, text)
      // 2. Send them as messages to the conversation
      
    } catch (e) {
      print('🔗 [SHARE] Error sharing: $e');
      appLogger.e('[SHARE] Error sharing to conversation: $e');
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}

