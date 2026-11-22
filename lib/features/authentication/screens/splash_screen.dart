import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/services/fcm_service.dart';
import '../../../core/services/auth_persistence_service.dart';
import '../../calls/screens/incoming_call_screen.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen>
    with SingleTickerProviderStateMixin {
  // Reduced minimum duration for faster startup
  static const _minDuration = Duration(milliseconds: 1200);
  // Hard timeout to prevent getting stuck - REDUCED to 2 seconds for faster recovery
  static const _maxDuration = Duration(seconds: 2);

  StreamSubscription<User?>? _authSub;
  late AnimationController _anim;
  late Animation<double> _fade;
  late Animation<double> _scale;
  bool _navigated = false;
  User? _resolvedUser;
  bool _authResolved = false;
  bool _minTimeElapsed = false;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _scale = Tween<double>(begin: 0.8, end: 1.0)
        .animate(CurvedAnimation(parent: _anim, curve: Curves.easeOutBack));
    _anim.forward();
    _begin();
  }

  void _begin() {
    appLogger.i('🚀 [SplashScreen] Starting initialization...');
    final startTime = DateTime.now();
    
    // CRITICAL FIX: Attempt to restore auth state SYNCHRONOUSLY first
    _attemptSyncRestore();
    
    // Check for existing user immediately
    final initial = FirebaseAuth.instance.currentUser;
    if (initial != null) {
      appLogger.i('✅ [SplashScreen] User already logged in: ${initial.uid}');
      _resolvedUser = initial;
      _authResolved = true;
      
      // CRITICAL: Initialize FCM now that we have authenticated user
      _initializeFCMForUser(initial);
      
      // Verify and save auth state (non-blocking, with error handling)
      AuthPersistenceService.verifyAuthState().then((verified) {
        if (verified) {
          appLogger.i('✅ [SplashScreen] Auth state verified');
        }
        return verified;
      }).catchError((error) {
        appLogger.e('❌ [SplashScreen] Auth verify error: $error');
        return false;
      });
      
      // Immediately try to navigate if user is already resolved
      _tryNavigate();
    } else {
      appLogger.i('ℹ️ [SplashScreen] No existing user session');
      // Mark as resolved immediately if no user exists
      _authResolved = true;
      
      // Check if there should be a session based on local state (non-blocking)
      AuthPersistenceService.hasRecentAuthSession().then((hasRecent) {
        if (hasRecent) {
          appLogger.w('⚠️ [SplashScreen] Local state indicates recent auth but Firebase Auth is null');
          appLogger.w('⚠️ [SplashScreen] User will need to re-login');
          // Clear stale state
          AuthPersistenceService.clearAuthState();
        }
        return hasRecent;
      }).catchError((error) {
        appLogger.e('❌ [SplashScreen] Recent session check error: $error');
        return false;
      });
      
      // Immediately try to navigate to login if no user
      _tryNavigate();
    }

    // Listen to auth state changes
    _authSub = FirebaseAuth.instance.authStateChanges().listen(
      (user) {
        if (!mounted) return;
        appLogger.i('📡 [SplashScreen] Auth state changed: ${user?.uid ?? "null"}');
        _resolvedUser = user;
        _authResolved = true;
        
        // CRITICAL: Initialize FCM when user logs in
        if (user != null) {
          _initializeFCMForUser(user);
        }
        
        _tryNavigate();
      },
      onError: (error) {
        appLogger.e('❌ [SplashScreen] Auth state error: $error');
        // Mark as resolved even on error to prevent infinite waiting
        if (!mounted) return;
        _authResolved = true;
        _tryNavigate();
      },
    );

    // Minimum display time
    Future.delayed(_minDuration, () {
      if (!mounted) return;
      final elapsed = DateTime.now().difference(startTime);
      appLogger.i('⏱️ [SplashScreen] Min time elapsed (${elapsed.inMilliseconds}ms)');
      _minTimeElapsed = true;
      _tryNavigate();
    });

    // Hard timeout - force navigation if stuck
    Future.delayed(_maxDuration, () {
      if (!mounted) return;
      if (!_navigated) {
        final elapsed = DateTime.now().difference(startTime);
        appLogger.w('⚠️ [SplashScreen] Hard timeout reached (${elapsed.inMilliseconds}ms), forcing navigation');
        _authResolved = true;
        _minTimeElapsed = true;
        
        // Force immediate navigation with retries
        _forceNavigationWithRetries();
      }
    });
  }

  Future<void> _tryNavigate() async {
    appLogger.d('🚀 [SplashScreen] _tryNavigate called');
    appLogger.d('  _navigated: $_navigated');
    appLogger.d('  _minTimeElapsed: $_minTimeElapsed');
    appLogger.d('  _authResolved: $_authResolved');
    appLogger.d('  mounted: $mounted');
    
    if (_navigated) {
      appLogger.d('⏭️ [SplashScreen] Already navigated, skipping');
      return;
    }
    if (!_minTimeElapsed) {
      appLogger.d('⏳ [SplashScreen] Waiting for min time...');
      return;
    }
    if (!_authResolved) {
      appLogger.d('⏳ [SplashScreen] Waiting for auth resolution...');
      return;
    }
    if (!mounted) {
      appLogger.w('⚠️ [SplashScreen] Widget not mounted, aborting navigation');
      return;
    }
    
    _navigated = true;
    
    appLogger.i('🚀 [SplashScreen] Performing navigation...');
    // Perform navigation with error handling
    try {
      await _performStandardNavigation();
    } catch (e, stackTrace) {
      appLogger.e('❌ [SplashScreen] Navigation failed', error: e, stackTrace: stackTrace);
      // Fallback navigation on error
      if (mounted) {
        if (_resolvedUser != null) {
          context.go('/chats');
        } else {
          context.go('/login');
        }
      }
    }
  }
  
  void _attemptSyncRestore() {
    // Synchronous attempt to refresh Firebase Auth token if user exists
    final currentUser = FirebaseAuth.instance.currentUser;
    if (currentUser != null) {
      appLogger.i('🔄 [SplashScreen] Attempting sync token refresh for ${currentUser.uid}');
      currentUser.getIdToken(true).then((_) {
        appLogger.i('✅ [SplashScreen] Token refreshed successfully');
      }).catchError((e) {
        // CRITICAL FIX: Don't clear user on network errors!
        // Only clear on FATAL auth errors (user-disabled, invalid-user-token, etc.)
        appLogger.w('⚠️ [SplashScreen] Token refresh failed: $e');
        
        if (e is FirebaseAuthException) {
          final fatalCodes = {
            'user-disabled',
            'user-not-found',
            'user-token-expired',
            'invalid-user-token'
          };
          
          if (fatalCodes.contains(e.code)) {
            appLogger.e('❌ [SplashScreen] FATAL auth error: ${e.code}, clearing session');
            if (mounted) {
              setState(() {
                _resolvedUser = null;
                _authResolved = true;
              });
            }
          } else {
            // Network error, timeout, etc. - KEEP the session!
            appLogger.w('⚠️ [SplashScreen] Non-fatal error, keeping session: ${e.code}');
          }
        } else {
          // Non-auth error (network, etc.) - KEEP the session!
          appLogger.w('⚠️ [SplashScreen] Network/other error, keeping session');
        }
      });
    } else {
      // No current user - this is fine, navigate to login
      appLogger.i('ℹ️ [SplashScreen] No current user, will navigate to login');
    }
  }

  Future<void> _performStandardNavigation() async {
    // Check if user is logged in
    if (_resolvedUser != null) {
      print('✅========================================');
      print('✅ [SplashScreen] User logged in: ${_resolvedUser!.uid}');
      print('✅========================================');
      appLogger.i('✅ [SplashScreen] User logged in, checking for active calls...');
      
      // CRITICAL: Check if app was opened via CallKit Accept action
      try {
        print('🔍 [SplashScreen] Checking for pending CallKit calls...');
        appLogger.i('🔍 [SplashScreen] Checking for pending CallKit calls...');
        final activeCalls = await FlutterCallkitIncoming.activeCalls();
        
        print('📞 [SplashScreen] Active calls count: ${activeCalls.length}');
        
        if (activeCalls.isNotEmpty) {
          print('📞========================================');
          print('📞 [SplashScreen] ACTIVE CALL DETECTED!');
          print('📞 Active call data: ${activeCalls.first}');
          print('📞========================================');
          appLogger.i('📞 [SplashScreen] Found ${activeCalls.length} active call(s)');
          
          final call = activeCalls.first;
          final callId = call['id'] as String?;
          
          if (callId != null) {
            print('✅ [SplashScreen] Active call ID: $callId');
            appLogger.i('✅ [SplashScreen] Active call found: $callId');
            
            // Wait briefly to ensure call handler event listener is set up
            print('⏳ [SplashScreen] Waiting 300ms for call handler to initialize...');
            await Future.delayed(const Duration(milliseconds: 300));
            
            // Navigate to chats - the call handler will show the call screen on top
            print('🎯 [SplashScreen] Navigating to /chats (call handler will show call screen)');
            appLogger.i('🎯 [SplashScreen] Navigating to /chats, call handler will show call screen');
            
            if (!mounted) {
              print('❌ [SplashScreen] Widget not mounted, aborting navigation');
              return;
            }
            
            print('✅ [SplashScreen] context.go(/chats) called');
            context.go('/chats');
            print('✅ [SplashScreen] context.go(/chats) completed');
            
            return;
          }
        } else {
          print('ℹ️ [SplashScreen] No active CallKit calls');
          appLogger.i('ℹ️ [SplashScreen] No active CallKit calls');
        }
      } catch (e, stackTrace) {
        print('❌========================================');
        print('❌ [SplashScreen] Error checking CallKit calls: $e');
        print('❌ StackTrace: $stackTrace');
        print('❌========================================');
        appLogger.e('❌ [SplashScreen] Error checking CallKit calls', error: e, stackTrace: stackTrace);
      }
      
      // No active call - proceed with normal navigation
      print('✅ [SplashScreen] No pending calls, navigating to /chats normally');
      if (!mounted) return;
      
      appLogger.i('✅ [SplashScreen] Navigating to /chats');
      context.go('/chats');
      
      // Initialize services in background (non-blocking)
      _initializeServicesInBackground();
      
    } else {
      // No user logged in - go directly to login
      print('✅ [SplashScreen] No user logged in, navigating to /login');
      appLogger.i('✅ [SplashScreen] No user logged in, navigating to /login');
      if (!mounted) return;
      context.go('/login');
    }
  }
  
  void _initializeServicesInBackground() {
    // Run service initialization after navigation to prevent blocking
    Future.microtask(() async {
      try {
        // Check contacts permission (non-blocking)
        final hasContactsPermission = await ContactsService.instance.hasPermission()
            .timeout(const Duration(seconds: 2), onTimeout: () => false);
        
        if (hasContactsPermission && !ContactsService.instance.isInitialized) {
          appLogger.i('🔄 [SplashScreen] Initializing contacts in background...');
          await ContactsService.instance.initialize()
              .timeout(const Duration(seconds: 3), onTimeout: () => Future.value());
        }
      } catch (e) {
        appLogger.w('⚠️ [SplashScreen] Background service initialization failed: $e');
      }
    });
  }

  void _initializeFCMForUser(User user) {
    appLogger.i('🔔 [SplashScreen] Initializing FCM for user: ${user.uid}');
    
    Future.microtask(() async {
      try {
        final fcmService = FCMService();
        await fcmService.initialize();
        appLogger.i('✅ [SplashScreen] FCM initialized, token: ${fcmService.fcmToken}');
        
        // Subscribe to topics
        await fcmService.subscribeToTopic('announcements');
        await fcmService.subscribeToTopic('announcements_customers');
        await fcmService.subscribeToTopic('announcements_merchants');
        appLogger.i('✅ [SplashScreen] FCM topics subscribed');
      } catch (e, stackTrace) {
        appLogger.e('❌ [SplashScreen] FCM initialization failed', error: e, stackTrace: stackTrace);
      }
    });
  }

  /// Force navigation with multiple retries to ensure we never get stuck
  void _forceNavigationWithRetries() {
    if (!mounted) return;
    _navigated = true;
    
    appLogger.w('⚠️ [SplashScreen] FORCING NAVIGATION WITH RETRIES');
    
    final user = FirebaseAuth.instance.currentUser;
    final targetRoute = user != null ? '/chats' : '/login';
    
    appLogger.w('⚠️ [SplashScreen] Target route: $targetRoute (user: ${user?.uid ?? "null"})');
    
    // Attempt 1: Normal navigation
    try {
      context.go(targetRoute);
      appLogger.i('✅ [SplashScreen] Navigation attempt 1 succeeded');
      return;
    } catch (e) {
      appLogger.e('❌ [SplashScreen] Navigation attempt 1 failed: $e');
    }
    
    // Attempt 2: After short delay
    Future.delayed(const Duration(milliseconds: 100), () {
      if (!mounted) return;
      try {
        context.go(targetRoute);
        appLogger.i('✅ [SplashScreen] Navigation attempt 2 succeeded');
        return;
      } catch (e) {
        appLogger.e('❌ [SplashScreen] Navigation attempt 2 failed: $e');
      }
      
      // Attempt 3: Force login as last resort
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!mounted) return;
        try {
          context.go('/login');
          appLogger.i('✅ [SplashScreen] Navigation attempt 3 (fallback to login) succeeded');
        } catch (e) {
          appLogger.e('❌ [SplashScreen] FATAL: All navigation attempts failed: $e');
        }
      });
    });
  }

  @override
  void dispose() {
    appLogger.d('🔄 [SplashScreen] Disposing...');
    _authSub?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.gradientPrimary),
        child: SafeArea(
          child: Center(
            child: FadeTransition(
              opacity: _fade,
              child: ScaleTransition(
                scale: _scale,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // App Icon
                    Container(
                      width: 88,
                      height: 88,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                            color: Colors.white.withValues(alpha: 0.3), width: 1.5),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Image.asset(
                          'assets/icons/app_icon.png',
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(Icons.chat_bubble_rounded,
                                color: Colors.white, size: 48);
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 28),
                    
                    // App Name
                    const Text(
                      'ZealChat',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    // Tagline
                    Text(
                      'Connect. Shop. Pay.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 64),
                    
                    // Loading indicator
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                        color: Colors.white.withValues(alpha: 0.7),
                        strokeWidth: 2.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
