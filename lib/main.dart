import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';

import 'app/app.dart';
import 'core/utils/logger.dart';
import 'core/services/fcm_service.dart';
import 'core/services/contacts_service.dart';
import 'core/services/auth_persistence_service.dart';
import 'core/services/lifecycle_service.dart';
import 'core/services/share_handler_service.dart';
import 'features/chats/services/chat_service.dart';
import 'features/calls/services/jitsi_call_handler.dart';
import 'firebase_options.dart';

// Global navigator key for navigation from background
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

// Global flag to track if app was opened via CallKit Accept
// This allows us to bypass splash screen and go directly to call
bool _openedViaCallKitAccept = false;
String? _callKitAcceptedCallId;

// Function to set the CallKit accept flag
void setOpenedViaCallKitAccept(String callId) {
  print('🎯 [MAIN] setOpenedViaCallKitAccept called with callId: $callId');
  _openedViaCallKitAccept = true;
  _callKitAcceptedCallId = callId;
}

// Function to clear the CallKit accept flag
void clearOpenedViaCallKitAccept() {
  print('🎯 [MAIN] clearOpenedViaCallKitAccept called');
  _openedViaCallKitAccept = false;
  _callKitAcceptedCallId = null;
}

// Function to check if app was opened via CallKit accept
bool isOpenedViaCallKitAccept() {
  return _openedViaCallKitAccept;
}

// Function to get the accepted call ID
String? getCallKitAcceptedCallId() {
  return _callKitAcceptedCallId;
}

// Global lifecycle observer instance
final _lifecycleObserver = AuthLifecycleObserver();

/// FCM Background Message Handler
/// CRITICAL: This handler runs in an isolate separate from the main app
/// It must be a top-level function (not a class method)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  // Initialize Firebase (required in background isolate)
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  print('📞 [BG-HANDLER] Background message received');
  print('📞 [BG-HANDLER] Data: ${message.data}');
  print('📞 [BG-HANDLER] callerName: ${message.data['callerName']}');
  print('📞 [BG-HANDLER] callerPhone: ${message.data['callerPhone']}');
  appLogger.i('📞 [BG-HANDLER] Background message received: ${message.data}');
  
  final data = message.data;
  
  // Handle incoming call notifications (both Jitsi legacy and LiveKit)
  if (data['type'] == 'call' || data['type'] == 'incoming_call') {
    print('📞 [BG-HANDLER] Incoming call notification');
    appLogger.i('📞 [BG-HANDLER] Incoming call notification');
    
    // CRITICAL: Check if the call is already ended/missed before showing UI
    // This prevents showing incoming call UI for calls that already timed out
    final callId = data['callId'] as String? ?? '';
    print('📞 [BG-HANDLER] Checking call status: $callId');
    
    try {
      final callDoc = await FirebaseFirestore.instance
          .collection('calls')
          .doc(callId)
          .get();
      
      if (callDoc.exists) {
        final callStatus = callDoc.data()?['status'] as String?;
        print('📞 [BG-HANDLER] Call status from Firestore: $callStatus');
        
        // If call is already ended, rejected, or missed, don't show UI
        if (callStatus == 'ended' || callStatus == 'rejected' || callStatus == 'missed') {
          print('⚠️ [BG-HANDLER] Call already $callStatus, skipping UI');
          appLogger.i('⚠️ [BG-HANDLER] Call already $callStatus, skipping UI');
          return;
        }
      } else {
        print('⚠️ [BG-HANDLER] Call document not found in Firestore');
      }
    } catch (e) {
      print('⚠️ [BG-HANDLER] Error checking call status: $e');
      appLogger.w('⚠️ [BG-HANDLER] Error checking call status: $e');
      // If we can't check, proceed anyway (network might be down)
    }
    
    // Check if it's a LiveKit call
    final isLiveKitCall = data['sdkType'] == 'livekit';
    print('📞 [BG-HANDLER] SDK Type: ${data['sdkType']}, isLiveKit: $isLiveKitCall');
    
    try {
      // Get caller info
      String callerName = data['callerName'] as String;
      final callerPhone = data['callerPhone'] as String?;
      
      // Try to get contact name from device contacts
      if (callerPhone != null && callerPhone.isNotEmpty) {
        // Initialize contacts service if needed
        if (!ContactsService.instance.isInitialized) {
          print('⚠️ [BG-HANDLER] Initializing contacts...');
          await ContactsService.instance.initialize();
        }
        
        // Try to get contact name
        final contactName = ContactsService.instance.getContactName(callerPhone);
        
        if (contactName != null) {
          // Use contact name from device
          callerName = contactName;
          print('✅ [BG-HANDLER] Using contact name: $contactName');
          appLogger.i('✅ [BG-HANDLER] Using contact name: $contactName');
        } else {
          // Fallback to phone number if not in contacts
          callerName = callerPhone;
          print('ℹ️ [BG-HANDLER] Contact not found, using phone: $callerPhone');
          appLogger.i('ℹ️ [BG-HANDLER] Contact not found, using phone: $callerPhone');
        }
      }
      
      // Show native call UI via flutter_callkit_incoming
      await JitsiCallHandler().showIncomingCall(
        callId: callId,
        callerName: callerName,
        callType: data['callType'] as String? ?? 'audio', // 'audio' or 'video'
        callerId: data['callerId'] as String? ?? '',
        callerAvatar: data['callerAvatar'] as String?,
        roomId: isLiveKitCall 
            ? (data['roomName'] as String? ?? '') // LiveKit uses roomName
            : (data['meetingId'] as String? ?? ''), // Jitsi uses meetingId
        jwtToken: data['authToken'] as String? ?? '', // Empty for LiveKit (token generated on accept)
      );
      
      print('✅ [BG-HANDLER] Call UI shown successfully');
      appLogger.i('✅ [BG-HANDLER] Call UI shown successfully');
      
    } catch (e, stackTrace) {
      print('❌ [BG-HANDLER] Error showing call UI: $e');
      appLogger.e('❌ [BG-HANDLER] Error showing call UI', error: e, stackTrace: stackTrace);
    }
  } else {
    // Handle other notification types (chat messages, etc.)
    print('💬 [BG-HANDLER] Non-call notification: ${data['type']}');
    appLogger.i('💬 [BG-HANDLER] Non-call notification: ${data['type']}');
  }
}

/// Auth State Lifecycle Observer
/// Refreshes auth token when app resumes to prevent logout issues on devices with aggressive battery optimization
class AuthLifecycleObserver extends WidgetsBindingObserver {
  Timer? _debounceTimer;
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    appLogger.i('📱 [LIFECYCLE] App state changed to: $state');
    
    // CRITICAL: Ignore lifecycle events when native pickers are active
    // image_picker/file_picker trigger ON_PAUSE/ON_STOP when opening, causing
    // false "app backgrounded" events that can trigger activity recreation
    if (LifecycleService.isNativePickerActive) {
      appLogger.d('📱 [LIFECYCLE] Ignoring event - native picker active (image/file/camera)');
      return;
    }
    
    if (state == AppLifecycleState.resumed) {
      // Reset picker states in case they got stuck
      LifecycleService.resetAllPickerStates();
      
      // Update online status
      _updateOnlineStatus(true);
      
      // Debounce rapid state changes (common on lock/unlock)
      _debounceTimer?.cancel();
      _debounceTimer = Timer(const Duration(milliseconds: 500), () {
        _refreshAuthState();
      });
    } else if (state == AppLifecycleState.paused) {
      appLogger.d('📱 [LIFECYCLE] App paused (screen locked or backgrounded)');
      _updateOnlineStatus(false);
    } else if (state == AppLifecycleState.inactive) {
      appLogger.d('📱 [LIFECYCLE] App inactive (temporary interruption)');
    }
  }

  void _updateOnlineStatus(bool isOnline) {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      ChatService().updateOnlineStatus(user.uid, isOnline);
    }
  }

  Future<void> _refreshAuthState() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        appLogger.d('🔄 [AUTH-REFRESH] App resumed, user exists: ${user.uid}');
        
        // Force token refresh to ensure session is still valid with timeout
        try {
          await user.getIdToken(true).timeout(
            const Duration(seconds: 5),
            onTimeout: () {
              appLogger.w('⚠️ [AUTH-REFRESH] Token refresh timed out');
              return null;
            },
          );
          appLogger.d('✅ [AUTH-REFRESH] Token refreshed successfully');
        } catch (e) {
          appLogger.w('⚠️ [AUTH-REFRESH] Token refresh failed: $e');
          // Token refresh failed, session might be invalid
          // Let the router handle redirect to login if needed
          return;
        }
        
        // Verify persistence state matches
        try {
          final verified = await AuthPersistenceService.verifyAuthState().timeout(
            const Duration(seconds: 2),
            onTimeout: () {
              appLogger.w('⚠️ [AUTH-REFRESH] Verification timed out');
              return false;
            },
          );
          if (!verified) {
            appLogger.w('⚠️ [AUTH-REFRESH] Auth state verification failed');
          }
        } catch (e) {
          appLogger.w('⚠️ [AUTH-REFRESH] Verification error: $e');
        }
      } else {
        appLogger.w('⚠️ [AUTH-REFRESH] No user session active - attempting restore');
        
        // CRITICAL: Try to restore session from secure storage (Android 17 fix)
        try {
          final restored = await AuthPersistenceService.tryRestoreAuthSession().timeout(
            const Duration(seconds: 3),
            onTimeout: () {
              appLogger.w('⚠️ [AUTH-REFRESH] Restore attempt timed out');
              return false;
            },
          );
          
          if (restored) {
            appLogger.i('✅ [AUTH-REFRESH] Session restored from secure storage!');
            // Force a state update to trigger router refresh
            await Future.delayed(const Duration(milliseconds: 500));
          } else {
            appLogger.i('ℹ️ [AUTH-REFRESH] Could not restore session, user must log in');
            // Check if there should be an active session
            final hasRecent = await AuthPersistenceService.hasRecentAuthSession().timeout(
              const Duration(seconds: 2),
              onTimeout: () {
                appLogger.w('⚠️ [AUTH-REFRESH] Recent session check timed out');
                return false;
              },
            );
            if (hasRecent) {
              appLogger.w('⚠️ [AUTH-REFRESH] Firebase Auth cleared but local state indicates recent auth');
              appLogger.w('⚠️ [AUTH-REFRESH] Clearing stale local state');
              await AuthPersistenceService.clearAuthState();
            }
          }
        } catch (e) {
          appLogger.w('⚠️ [AUTH-REFRESH] Restore attempt error: $e');
        }
      }
    } catch (e, stackTrace) {
      appLogger.e('❌ [AUTH-REFRESH] Critical error during refresh', error: e, stackTrace: stackTrace);
    }
  }
  
  void dispose() {
    _debounceTimer?.cancel();
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Add lifecycle observer for auth state refresh
  WidgetsBinding.instance.addObserver(_lifecycleObserver);
  
  // CRITICAL: Use print() before logger is ready
  print('🚀 [MAIN] ═══════════════════════════════════════════════════════════');
  print('🚀 [MAIN] App starting...');
  print('🚀 [MAIN] Timestamp: ${DateTime.now()}');
  print('🚀 [MAIN] ═══════════════════════════════════════════════════════════');
  
  // CRITICAL: Check if app was opened via CallKit Accept BEFORE anything else
  // Set flag immediately, then validate after Firebase initializes
  String? pendingCallId;
  try {
    print('🔍 [MAIN] Checking for active CallKit calls on startup...');
    final activeCalls = await FlutterCallkitIncoming.activeCalls();
    
    if (activeCalls.isNotEmpty) {
      final call = activeCalls.first;
      final isAccepted = call['accepted'] == true || call['isAccepted'] == true;
      final callId = call['id'] as String?;
      
      print('📞 [MAIN] Found ${activeCalls.length} active call(s) on startup');
      print('📞 [MAIN] isAccepted: $isAccepted, callId: $callId');
      
      if (isAccepted && callId != null) {
        // Set flag IMMEDIATELY to bypass splash screen
        // We'll validate it's not stale after Firebase initializes
        print('🎯 [MAIN] Setting CallKit accept flag immediately (will validate after Firebase init)');
        setOpenedViaCallKitAccept(callId);
        pendingCallId = callId;
      }
    } else {
      print('ℹ️ [MAIN] No active calls on startup');
    }
  } catch (e) {
    print('❌ [MAIN] Error checking CallKit on startup: $e');
  }
  
  // Catch any plugin initialization errors on web
  try {
    // Initialize Firebase with platform-specific options
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      print('✅ [MAIN] Firebase initialized successfully');
      appLogger.i('Firebase initialized successfully');
      
      // VERIFIED: On Android, currentUser is already correct after initializeApp()
      // The Android SDK restores the user from SharedPreferences synchronously
      // No need for setPersistence() - it's not available on mobile platforms
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser != null) {
        print('✅ [MAIN] User session restored: ${currentUser.uid}');
        appLogger.i('User session restored from local storage: ${currentUser.uid}');
      } else {
        print('ℹ️ [MAIN] No existing user session');
        appLogger.i('No existing user session');
      }
      
      // CRITICAL: Validate pending CallKit call now that Firebase is initialized
      if (pendingCallId != null) {
        print('🔍 [MAIN] Validating pending CallKit call: $pendingCallId');
        try {
          final callDoc = await FirebaseFirestore.instance
              .collection('calls')
              .doc(pendingCallId)
              .get();
          
          if (callDoc.exists) {
            final callData = callDoc.data()!;
            final status = callData['status'] as String?;
            final acceptedAt = callData['acceptedAt'] as Timestamp?;
            
            print('📞 [MAIN] Call status: $status');
            
            // If call is already ended or it's been too long, clean up
            if (status == 'ended' || status == 'rejected' || status == 'missed') {
              print('🧹 [MAIN] Call already ended, cleaning up CallKit...');
              await FlutterCallkitIncoming.endCall(pendingCallId);
              clearOpenedViaCallKitAccept();
              print('✅ [MAIN] Stale CallKit call cleaned up');
            } else if (acceptedAt != null) {
              final age = DateTime.now().difference(acceptedAt.toDate());
              if (age.inSeconds > 10) {
                print('🧹 [MAIN] Call accepted ${age.inSeconds}s ago (stale), cleaning up...');
                await FlutterCallkitIncoming.endCall(pendingCallId);
                clearOpenedViaCallKitAccept();
                print('✅ [MAIN] Stale accepted call cleaned up');
              } else {
                print('✅ [MAIN] Call is recent (${age.inSeconds}s), proceeding with accept');
              }
            } else {
              // No acceptedAt timestamp, assume it's fresh
              print('✅ [MAIN] No acceptedAt timestamp, assuming fresh call');
            }
          } else {
            print('⚠️ [MAIN] Call document not found, cleaning up CallKit...');
            await FlutterCallkitIncoming.endCall(pendingCallId);
            clearOpenedViaCallKitAccept();
          }
        } catch (e) {
          print('❌ [MAIN] Error validating call: $e');
          // On error, keep the flag set - let the call handler deal with it
          print('⚠️ [MAIN] Keeping CallKit flag despite validation error');
        }
      }
      
    } on FirebaseException catch (e) {
      if (e.code == 'duplicate-app') {
        print('ℹ️ [MAIN] Firebase already initialized');
        appLogger.i('Firebase already initialized, using existing instance');
      } else {
        print('❌ [MAIN] Firebase initialization error: ${e.message}');
        appLogger.e('Firebase initialization error: ${e.message}');
        rethrow;
      }
    }
    
    // Register FCM background message handler (MUST be before runApp)
    FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
    print('✅ [MAIN] FCM background handler registered');
    
    // Initialize JitsiCallHandler (for native call UI with Jitsi)
    await JitsiCallHandler().initialize();
    print('✅ [MAIN] JitsiCallHandler initialized');
    
    // Initialize FCM Service (non-blocking - happens in background)
    _initializeFCMInBackground();
    print('✅ [MAIN] FCM init started in background');
    
    // Initialize contacts service (non-blocking - optional)
    _initializeContactsInBackground();
    print('✅ [MAIN] Contacts init started in background');
    
    // Initialize share handler service
    await ShareHandlerService.initialize();
    print('✅ [MAIN] Share handler initialized');
    
    print('🚀 [MAIN] Starting ZealChat app...');
    appLogger.i('Starting ZealChat...');
  } catch (e) {
    print('❌ [MAIN] Error during main initialization: $e');
    appLogger.e('Error during main initialization: $e');
  }
  
  print('🚀 [MAIN] Running app widget...');
  runApp(const ProviderScope(child: ZealChatApp()));
}

/// Initialize FCM in background (don't block app startup)
void _initializeFCMInBackground() {
  print('🔔 [FCM-INIT] _initializeFCMInBackground() called');
  Future.microtask(() async {
    try {
      print('🔔 [FCM-INIT] Starting FCM initialization...');
      appLogger.i('🔔 [FCM-INIT] Starting FCM initialization...');
      final fcmService = FCMService();
      
      // Add 15-second timeout for FCM initialization
      await fcmService.initialize().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          print('⚠️ [FCM-INIT] FCM initialization timed out after 15 seconds');
          appLogger.w('⚠️ [FCM-INIT] FCM initialization timed out');
          throw TimeoutException('FCM initialization timed out');
        },
      );
      
      print('✅ [FCM-INIT] FCM Service initialized successfully');
      appLogger.i('✅ [FCM-INIT] FCM Service initialized successfully');
      print('📱 [FCM-INIT] FCM Token: ${fcmService.fcmToken}');
      appLogger.i('📱 [FCM-INIT] FCM Token: ${fcmService.fcmToken}');
      
      // Subscribe to announcement topics with timeout
      try {
        await Future.wait([
          fcmService.subscribeToTopic('announcements'),
          fcmService.subscribeToTopic('announcements_customers'),
          fcmService.subscribeToTopic('announcements_merchants'),
        ]).timeout(
          const Duration(seconds: 10),
          onTimeout: () {
            print('⚠️ [FCM-INIT] Topic subscription timed out');
            appLogger.w('⚠️ [FCM-INIT] Topic subscription timed out');
            return [];
          },
        );
        print('✅ [FCM-INIT] Subscribed to all announcement topics');
        appLogger.i('✅ [FCM-INIT] Subscribed to all announcement topics');
      } catch (e) {
        print('⚠️ [FCM-INIT] Failed to subscribe to topics: $e');
        appLogger.w('⚠️ [FCM-INIT] Failed to subscribe to topics: $e');
      }
    } catch (e, stackTrace) {
      print('❌ [FCM-INIT] Failed to initialize FCM: $e');
      appLogger.e('❌ [FCM-INIT] Failed to initialize FCM: $e', error: e, stackTrace: stackTrace);
      // Don't crash the app - FCM is not critical for basic functionality
    }
  });
}

/// Initialize contacts in background (don't block app startup)
void _initializeContactsInBackground() {
  Future.microtask(() async {
    try {
      print('📞 [CONTACTS-INIT] Starting contacts initialization...');
      appLogger.i('📞 [CONTACTS-INIT] Starting contacts initialization...');
      
      // Add 10-second timeout for contacts initialization
      await ContactsService.instance.initialize().timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          print('⚠️ [CONTACTS-INIT] Contacts initialization timed out after 10 seconds');
          appLogger.w('⚠️ [CONTACTS-INIT] Contacts initialization timed out');
          return false;
        },
      );
      
      print('✅ [CONTACTS-INIT] Contacts Service initialized successfully');
      appLogger.i('✅ [CONTACTS-INIT] Contacts Service initialized');
    } catch (e, stackTrace) {
      print('❌ [CONTACTS-INIT] Contacts Service initialization failed: $e');
      appLogger.w('❌ [CONTACTS-INIT] Contacts Service initialization failed: $e', error: e, stackTrace: stackTrace);
      // Don't crash the app - contacts are optional
    }
  });
}
