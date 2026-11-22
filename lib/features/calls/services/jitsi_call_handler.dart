import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_callkit_incoming/flutter_callkit_incoming.dart';
import 'package:flutter_callkit_incoming/entities/entities.dart';
import 'package:logger/logger.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:go_router/go_router.dart';
import '../screens/incoming_call_screen.dart';
import '../screens/livekit_call_screen.dart';
import '../../../main.dart' show navigatorKey, setOpenedViaCallKitAccept, clearOpenedViaCallKitAccept;
import '../../../core/services/contacts_service.dart';
import 'livekit_call_service.dart';

/// Handles native call UI integration with CallKit (iOS) and ConnectionService (Android)
/// for Jitsi Meet calls
class JitsiCallHandler {
  // Singleton pattern
  static final JitsiCallHandler _instance = JitsiCallHandler._internal();
  factory JitsiCallHandler() => _instance;
  JitsiCallHandler._internal();

  static final Logger _logger = Logger();
  static final Map<String, Map<String, dynamic>> _pendingCalls = {};
  static final Map<String, StreamSubscription<DocumentSnapshot>> _callStatusListeners = {};
  
  // Firebase Functions instance
  final _functions = FirebaseFunctions.instanceFor(region: 'europe-west1');

  /// Initialize the call handler
  Future<void> initialize() async {
    try {
      _logger.i('🎬 [JitsiCallHandler] Initializing...');
      print('🎬 [JitsiCallHandler] Setting up event listener');
      
      // Listen to CallKit/ConnectionService events
      FlutterCallkitIncoming.onEvent.listen((CallEvent? event) {
        print('🔔 [JitsiCallHandler] *** EVENT RECEIVED ***');
        if (event == null) {
          print('⚠️ [JitsiCallHandler] Event is null!');
          return;
        }
        
        print('📞 [JitsiCallHandler] Event type: ${event.event}');
        print('📞 [JitsiCallHandler] Event body: ${event.body}');
        _logger.i('📞 [JitsiCallHandler] CallKit event: ${event.event}');
        
        switch (event.event) {
          case Event.actionCallAccept:
            print('✅ [JitsiCallHandler] Accept event detected');
            final callId = event.body['id'] as String;
            
            // CRITICAL: Set flag to bypass splash screen
            print('🎯 [JitsiCallHandler] Setting CallKit accept flag for: $callId');
            setOpenedViaCallKitAccept(callId);
            
            _handleCallAccepted(callId);
            break;
          case Event.actionCallDecline:
            print('❌ [JitsiCallHandler] Decline event detected');
            _handleCallDeclined(event.body['id'] as String);
            break;
          case Event.actionCallEnded:
            print('🔚 [JitsiCallHandler] Ended event detected');
            
            // Clear the CallKit accept flag when call ends
            print('🎯 [JitsiCallHandler] Clearing CallKit accept flag');
            clearOpenedViaCallKitAccept();
            
            _handleCallEnded(event.body['id'] as String);
            break;
          case Event.actionCallTimeout:
            print('⏰ [JitsiCallHandler] Timeout event detected');
            
            // Clear the CallKit accept flag on timeout
            print('🎯 [JitsiCallHandler] Clearing CallKit accept flag (timeout)');
            clearOpenedViaCallKitAccept();
            
            _handleCallTimeout(event.body['id'] as String);
            break;
          default:
            print('ℹ️ [JitsiCallHandler] Unhandled event: ${event.event}');
            _logger.i('ℹ️ [JitsiCallHandler] Unhandled event: ${event.event}');
        }
      });
      
      print('✅ [JitsiCallHandler] Event listener set up successfully');
      
      // Check for any calls that were accepted before the listener was ready
      // This handles the case where the app was opened via CallKit Accept
      Future.delayed(const Duration(seconds: 1), () async {
        try {
          print('🔍 [JitsiCallHandler] Checking for active calls after initialization...');
          final calls = await FlutterCallkitIncoming.activeCalls();
          
          if (calls.isNotEmpty) {
            print('📞 [JitsiCallHandler] Found ${calls.length} active call(s) after init');
            final call = calls.first;
            final callId = call['id'] as String?;
            final isAccepted = call['accepted'] == true || call['isAccepted'] == true;
            
            print('📞 [JitsiCallHandler] Call isAccepted: $isAccepted');
            print('📞 [JitsiCallHandler] Call data: $call');
            
            if (callId != null && isAccepted) {
              print('✅ [JitsiCallHandler] Found accepted call after init: $callId');
              print('🎯 [JitsiCallHandler] Setting CallKit accept flag (delayed check)');
              setOpenedViaCallKitAccept(callId);
              
              // Extract call data from CallKit extras
              final extra = call['extra'] as Map<dynamic, dynamic>?;
              print('📦 [JitsiCallHandler] CallKit extras: $extra');
              
              if (extra != null) {
                final roomId = extra['roomId'] as String? ?? '';
                final callType = extra['callType'] as String? ?? 'audio';
                
                // Store the data for _handleCallAccepted to use
                _pendingCalls[callId] = {
                  'callId': callId,
                  'callerName': call['nameCaller'] ?? 'Unknown',
                  'callerAvatar': call['avatar'],
                  'callType': callType,
                  'roomId': roomId,
                  'jwtToken': '', // Will be generated on join
                };
                print('✅ [JitsiCallHandler] Stored call data from CallKit: ${_pendingCalls[callId]}');
              }
              
              // Handle the accepted call
              _handleCallAccepted(callId);
            } else if (callId != null) {
              print('ℹ️ [JitsiCallHandler] Found ringing call (not yet accepted): $callId');
            }
          } else {
            print('ℹ️ [JitsiCallHandler] No active calls found after init');
          }
        } catch (e) {
          print('❌ [JitsiCallHandler] Error checking active calls: $e');
        }
      });
      
      _logger.i('✅ [JitsiCallHandler] Initialized successfully');
    } catch (e, stackTrace) {
      print('❌ [JitsiCallHandler] Initialization error: $e');
      _logger.e('❌ [JitsiCallHandler] Initialization error', error: e, stackTrace: stackTrace);
    }
  }

  /// Show incoming call UI
  Future<void> showIncomingCall({
    required String callId,
    required String callerName,
    required String callType,
    required String callerId,
    String? callerAvatar,
    required String roomId,
    required String jwtToken,
  }) async {
    try {
      print('📞 [JitsiCallHandler] Showing incoming call: $callId');
      _logger.i('📞 [JitsiCallHandler] Showing incoming call: $callId');
      _logger.i('   Caller: $callerName');
      _logger.i('   Type: $callType');
      _logger.i('   Room: $roomId');

      // CRITICAL: Clear any stale active calls before showing new one
      // This prevents the "normal FCM notification" issue
      try {
        print('🧹 [JitsiCallHandler] Clearing stale calls...');
        final activeCalls = await FlutterCallkitIncoming.activeCalls();
        
        if (activeCalls.isNotEmpty) {
          print('⚠️ [JitsiCallHandler] Found ${activeCalls.length} stale call(s), ending them...');
          for (final call in activeCalls) {
            final staleCallId = call['id'] as String?;
            if (staleCallId != null) {
              print('🗑️ [JitsiCallHandler] Ending stale call: $staleCallId');
              await FlutterCallkitIncoming.endCall(staleCallId);
            }
          }
          print('✅ [JitsiCallHandler] Stale calls cleared');
        } else {
          print('✅ [JitsiCallHandler] No stale calls found');
        }
        
        // Also clean up stale calls in Firestore
        try {
          print('🗄️ [JitsiCallHandler] Cleaning up stale Firestore calls...');
          final result = await _functions.httpsCallable('cleanupUserStaleCalls').call();
          final cleaned = result.data['cleaned'] ?? 0;
          if (cleaned > 0) {
            print('✅ [JitsiCallHandler] Cleaned up $cleaned stale Firestore call(s)');
          }
        } catch (firestoreError) {
          print('⚠️ [JitsiCallHandler] Firestore cleanup error (non-critical): $firestoreError');
        }
      } catch (e) {
        print('❌ [JitsiCallHandler] Error clearing stale calls: $e');
      }

      // Store call data for later use
      _pendingCalls[callId] = {
        'callId': callId,
        'callerName': callerName,
        'callType': callType,
        'callerId': callerId,
        'callerAvatar': callerAvatar,
        'roomId': roomId,
        'jwtToken': jwtToken,
      };

      print('🎬 [JitsiCallHandler] About to call showCallkitIncoming...');
      
      // Show native call UI
      await FlutterCallkitIncoming.showCallkitIncoming(
        CallKitParams(
          id: callId,
          nameCaller: callerName,
          appName: 'ZealChat',
          avatar: callerAvatar,
          handle: callerId,
          type: callType == 'video' ? 1 : 0, // 0: audio, 1: video
          duration: 60000, // 60 seconds timeout
          textAccept: 'Accept',
          textDecline: 'Decline',
          extra: <String, dynamic>{
            'callId': callId,
            'roomId': roomId,
            'jwtToken': jwtToken,
            'callType': callType,
          },
          headers: <String, dynamic>{},
          android: const AndroidParams(
            isCustomNotification: true,
            isShowLogo: false,
            ringtonePath: 'system_ringtone_default',
            backgroundColor: '#0955fa',
            backgroundUrl: '',
            actionColor: '#4CAF50',
          ),
          ios: const IOSParams(
            iconName: 'AppIcon',
            handleType: 'generic',
            supportsVideo: true,
            maximumCallGroups: 1,
            maximumCallsPerCallGroup: 1,
            audioSessionMode: 'default',
            audioSessionActive: true,
            audioSessionPreferredSampleRate: 44100.0,
            audioSessionPreferredIOBufferDuration: 0.005,
            supportsDTMF: true,
            supportsHolding: false,
            supportsGrouping: false,
            supportsUngrouping: false,
            ringtonePath: 'system_ringtone_default',
          ),
        ),
      );

      _logger.i('✅ [JitsiCallHandler] Call UI shown successfully');
      
      // Start listening to call status to auto-dismiss if call is ended/canceled
      _startListeningToCallStatus(callId);
      
    } catch (e, stackTrace) {
      _logger.e('❌ [JitsiCallHandler] Error showing call UI', error: e, stackTrace: stackTrace);
    }
  }

  /// Listen to call status and auto-dismiss CallKit UI when call is ended/canceled
  void _startListeningToCallStatus(String callId) {
    // Cancel existing listener if any
    _callStatusListeners[callId]?.cancel();
    
    print('👂 [JitsiCallHandler] Starting to listen to call status: $callId');
    
    _callStatusListeners[callId] = FirebaseFirestore.instance
        .collection('calls')
        .doc(callId)
        .snapshots()
        .listen((snapshot) async {
      if (!snapshot.exists) {
        print('📞 [JitsiCallHandler] Call deleted, ending CallKit UI: $callId');
        await endCall(callId);
        _callStatusListeners[callId]?.cancel();
        _callStatusListeners.remove(callId);
        return;
      }

      final data = snapshot.data();
      final status = data?['status'] as String?;

      print('📞 [JitsiCallHandler] Call status changed: $status for $callId');

      // Auto-dismiss CallKit UI if call ended, canceled, or missed
      if (status == 'ended' || status == 'canceled' || status == 'missed') {
        print('🔚 [JitsiCallHandler] Call $status, dismissing CallKit UI: $callId');
        await endCall(callId);
        _callStatusListeners[callId]?.cancel();
        _callStatusListeners.remove(callId);
      }
    });
  }

  /// End a call
  Future<void> endCall(String callId) async {
    try {
      _logger.i('🔚 [JitsiCallHandler] Ending call: $callId');
      
      await FlutterCallkitIncoming.endCall(callId);
      _pendingCalls.remove(callId);
      
      // Cancel status listener
      _callStatusListeners[callId]?.cancel();
      _callStatusListeners.remove(callId);
      
      _logger.i('✅ [JitsiCallHandler] Call ended successfully');
    } catch (e, stackTrace) {
      _logger.e('❌ [JitsiCallHandler] Error ending call', error: e, stackTrace: stackTrace);
    }
  }

  /// Process pending call when app is opened from terminated state
  static Future<void> processPendingCall(BuildContext context) async {
    try {
      _logger.i('🔍 [JitsiCallHandler] Checking for pending calls...');
      
      final calls = await FlutterCallkitIncoming.activeCalls();
      
      if (calls.isEmpty) {
        _logger.i('ℹ️ [JitsiCallHandler] No pending calls');
        return;
      }

      _logger.i('📞 [JitsiCallHandler] Found ${calls.length} active call(s)');
      
      // Process the first active call
      final call = calls.first;
      final callId = call['id'] as String?;
      
      if (callId == null) {
        _logger.w('⚠️ [JitsiCallHandler] Call ID is null');
        return;
      }

      _logger.i('   Processing call: $callId');

      // Navigate to incoming call screen (now using LiveKit)
      if (context.mounted) {
        // Fetch call details for LiveKit screen
        final callData = _pendingCalls[callId];
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => IncomingCallScreen(
              callId: callId,
              callerName: callData?['callerName'] ?? 'Unknown',
              callerAvatar: callData?['callerAvatar'],
              callType: callData?['type'] ?? 'video',
            ),
          ),
        );
      }
      
      _logger.i('✅ [JitsiCallHandler] Navigated to incoming call screen');
    } catch (e, stackTrace) {
      _logger.e('❌ [JitsiCallHandler] Error processing pending call', error: e, stackTrace: stackTrace);
    }
  }

  void _handleCallAccepted(String callId) async {
    print('✅========================================');
    print('✅ [JitsiCallHandler] _handleCallAccepted START');
    print('✅ callId: $callId');
    print('✅========================================');
    _logger.i('✅ [JitsiCallHandler] Call accepted: $callId');
    
    // Check if we have call data
    var callData = _pendingCalls[callId];
    
    // If no call data in memory, fetch from Firestore
    if (callData == null) {
      print('⚠️ [JitsiCallHandler] No call data in memory, fetching from Firestore...');
      try {
        final callDoc = await FirebaseFirestore.instance
            .collection('calls')
            .doc(callId)
            .get();
        
        if (callDoc.exists) {
          final data = callDoc.data()!;
          print('✅ [JitsiCallHandler] Firestore data: $data');
          
          // Extract caller name and try to get contact name
          String callerName = data['callerName'] ?? 'Unknown';
          
          // Try to get contact name from device contacts if we have callerPhone
          final callerPhone = data['callerPhone'] as String?;
          if (callerPhone != null && callerPhone.isNotEmpty) {
            print('📇 [JitsiCallHandler] Looking up contact for: $callerPhone');
            
            // Initialize contacts if needed
            if (!ContactsService.instance.isInitialized) {
              print('🔄 [JitsiCallHandler] Initializing ContactsService...');
              await ContactsService.instance.initialize();
            }
            
            final contactName = ContactsService.instance.getContactName(callerPhone);
            if (contactName != null) {
              callerName = contactName;
              print('✅ [JitsiCallHandler] Found contact name: $callerName');
            } else {
              // Use phone number if not in contacts
              callerName = callerPhone;
              print('ℹ️ [JitsiCallHandler] Using phone number: $callerPhone');
            }
          }
          
          callData = {
            'callId': callId,
            'callerName': callerName,
            'callerAvatar': data['callerAvatar'],
            'callType': data['callType'] ?? 'audio',
            'roomId': data['roomName'] ?? '',
            'jwtToken': '',
          };
          print('✅ [JitsiCallHandler] Prepared call data: $callData');
        } else {
          print('❌ [JitsiCallHandler] Call document not found in Firestore');
        }
      } catch (e) {
        print('❌ [JitsiCallHandler] Error fetching call from Firestore: $e');
      }
    } else {
      print('✅ [JitsiCallHandler] Using cached call data: $callData');
    }
    
    if (callData != null) {
      print('📞 [JitsiCallHandler] CallKit Accept clicked - joining call immediately');
      
      // Wait for navigation context to be ready
      // Try immediately first, then with increasing delays
      int attempts = 0;
      const maxAttempts = 10; // Try for up to 5 seconds
      
      while (attempts < maxAttempts) {
        attempts++;
        print('🔄 [JitsiCallHandler] Navigation attempt $attempts/$maxAttempts');
        
        final context = navigatorKey.currentContext;
        if (context != null && context.mounted) {
          print('✅ [JitsiCallHandler] Navigation context is ready!');
          
          try {
            // Join the call immediately (don't show IncomingCallScreen)
            print('🔧 [JitsiCallHandler] Calling joinCall Cloud Function...');
            print('🔧 [JitsiCallHandler] callId: $callId');
            
            // Add timeout to joinCall
            final result = await LiveKitCallService().joinCall(callId).timeout(
              const Duration(seconds: 10),
              onTimeout: () {
                print('❌ [JitsiCallHandler] joinCall TIMED OUT after 10 seconds');
                throw TimeoutException('Failed to join call - connection timeout');
              },
            );
            
            print('✅ [JitsiCallHandler] joinCall successful!');
            print('✅ [JitsiCallHandler] token: ${result['token']?.substring(0, 20)}...');
            print('✅ [JitsiCallHandler] roomName: ${result['roomName']}');
            
            // Ensure context is still valid
            if (context.mounted) {
              print('🚀 [JitsiCallHandler] Navigating to LiveKitCallScreen...');
              
              // Navigate directly to call screen
              await Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) {
                    print('🏗️ [JitsiCallHandler] Building LiveKitCallScreen widget');
                    return LiveKitCallScreen(
                      callId: callId,
                      token: result['token'],
                      roomName: result['roomName'],
                      isVideoCall: (callData!['callType'] ?? 'audio') == 'video',
                      isInitiator: false,
                      contactName: callData['callerName'] ?? 'Unknown',
                      contactAvatar: callData['callerAvatar'],
                    );
                  },
                ),
              );
              
              print('✅========================================');
              print('✅ [JitsiCallHandler] Successfully navigated to LiveKitCallScreen');
              print('✅ Call ended or user left call screen');
              print('✅========================================');
              
              // Clear the flag after navigation completes (when user leaves call screen)
              print('🎯 [JitsiCallHandler] Clearing CallKit accept flag (navigation complete)');
              clearOpenedViaCallKitAccept();
            } else {
              print('❌ [JitsiCallHandler] Context lost after joinCall');
            }
            
            return; // Exit the function successfully
            
          } catch (e, stackTrace) {
            print('❌========================================');
            print('❌ [JitsiCallHandler] Error joining call: $e');
            print('❌ StackTrace: $stackTrace');
            print('❌========================================');
            
            // Clean up CallKit call on error
            print('🧹 [JitsiCallHandler] Cleaning up CallKit call due to error...');
            try {
              await FlutterCallkitIncoming.endCall(callId);
              print('✅ [JitsiCallHandler] CallKit call ended');
            } catch (cleanupError) {
              print('⚠️ [JitsiCallHandler] Error cleaning up CallKit: $cleanupError');
            }
            
            // Clear the flag
            clearOpenedViaCallKitAccept();
            
            // Remove from pending
            _pendingCalls.remove(callId);
            
            // Try to end the call in Firestore to notify caller
            print('🧹 [JitsiCallHandler] Ending call in Firestore...');
            try {
              final callService = LiveKitCallService();
              await callService.endCall(callId);
              print('✅ [JitsiCallHandler] Call ended in Firestore');
            } catch (firestoreError) {
              print('⚠️ [JitsiCallHandler] Error ending call in Firestore: $firestoreError');
            }
            
            // Show error to user if context is available
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    e is TimeoutException 
                      ? 'Call connection timed out. Please try again.' 
                      : 'Failed to join call: ${e.toString()}'
                  ),
                  duration: const Duration(seconds: 5),
                  backgroundColor: Colors.red,
                ),
              );
              
              // Navigate back to chats after showing error
              Future.delayed(const Duration(seconds: 2), () {
                if (context.mounted) {
                  context.go('/chats');
                }
              });
            }
            
            return; // Exit after error
          }
        } else {
          print('⏳ [JitsiCallHandler] Navigator context not ready, waiting... (attempt $attempts)');
          await Future.delayed(Duration(milliseconds: 500));
        }
      }
      
      print('❌========================================');
      print('❌ [JitsiCallHandler] Failed to get navigation context after $maxAttempts attempts');
      print('❌ This should not happen!');
      print('❌========================================');
      
    } else {
      print('⚠️========================================');
      print('⚠️ [JitsiCallHandler] No call data found for callId: $callId');
      print('⚠️========================================');
    }
  }

  void _handleCallDeclined(String callId) async {
    print('❌ [JitsiCallHandler] _handleCallDeclined called for: $callId');
    _logger.i('❌ [JitsiCallHandler] Call declined: $callId');
    
    // Clear the CallKit accept flag
    print('🎯 [JitsiCallHandler] Clearing CallKit accept flag (declined)');
    clearOpenedViaCallKitAccept();
    
    // Call the reject Cloud Function to update Firestore
    try {
      print('🔧 [JitsiCallHandler] Calling rejectCall Cloud Function');
      final callService = LiveKitCallService();
      await callService.rejectCall(callId);
      print('✅ [JitsiCallHandler] rejectCall completed successfully');
      _logger.i('✅ [JitsiCallHandler] Call rejected successfully');
    } catch (e) {
      print('❌ [JitsiCallHandler] Error calling rejectCall: $e');
      _logger.e('❌ [JitsiCallHandler] Error rejecting call', error: e);
    }
    
    _pendingCalls.remove(callId);
    print('🗑️ [JitsiCallHandler] Removed call from pending: $callId');
  }

  void _handleCallEnded(String callId) {
    _logger.i('🔚 [JitsiCallHandler] Call ended: $callId');
    _pendingCalls.remove(callId);
    
    // Navigate back to home screen when call ends
    try {
      final context = navigatorKey.currentContext;
      if (context != null && context.mounted) {
        // Check if we can pop back
        if (Navigator.of(context).canPop()) {
          print('✅ [JitsiCallHandler] Popping back from ended call');
          Navigator.of(context).pop();
        } else {
          // No navigation stack - navigate to home
          print('⚠️ [JitsiCallHandler] No navigation stack, navigating to /chats');
          context.go('/chats');
        }
      } else {
        print('⚠️ [JitsiCallHandler] No context available for navigation');
      }
    } catch (e) {
      print('❌ [JitsiCallHandler] Error navigating after call ended: $e');
    }
  }

  void _handleCallTimeout(String callId) {
    _logger.i('⏰ [JitsiCallHandler] Call timeout: $callId');
    _pendingCalls.remove(callId);
  }
}
