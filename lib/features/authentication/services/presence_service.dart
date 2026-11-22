import 'dart:async';
import 'package:firebase_database/firebase_database.dart';

/// Simple RTDB-based presence service for chat online status
/// Rule: App running = online, App closed = offline
class PresenceService {
  static final PresenceService _instance = PresenceService._internal();
  factory PresenceService() => _instance;
  PresenceService._internal();

  final FirebaseDatabase _rtdb = FirebaseDatabase.instance;
  
  String? _currentUserId;
  DatabaseReference? _myPresenceRef;
  StreamSubscription<DatabaseEvent>? _connectedSubscription;

  /// Initialize presence tracking for current user
  Future<void> initialize(String userId) async {
    print('═══════════════════════════════════════════════════════');
    print('🟢 [PresenceService] initialize() called');
    print('   userId: $userId');
    print('   _currentUserId: $_currentUserId');
    print('   Already initialized: ${_currentUserId == userId}');
    print('   RTDB path: presence/$userId');
    
    if (_currentUserId == userId) {
      print('   ⚠️ Already initialized for this user');
      print('   ✅ Re-setting online (app resumed or reconnection)');
      
      // User already initialized but app may have been backgrounded
      // Re-set online status
      if (_myPresenceRef != null) {
        try {
          final data = {
            'online': true,
            'last_seen': ServerValue.timestamp,
          };
          await _myPresenceRef!.set(data);
          print('   ✅ Successfully re-set online in RTDB');
          
          // Verify write by reading back
          final snapshot = await _myPresenceRef!.get();
          print('   📖 Verification read: ${snapshot.value}');
        } catch (e) {
          print('   ❌ Error re-setting online: $e');
        }
      }
      
      print('═══════════════════════════════════════════════════════');
      return;
    }
    
    // Clean up previous user's presence
    if (_currentUserId != null && _currentUserId != userId) {
      print('   🧹 Different user - cleaning up previous presence');
      await dispose();
    }
    
    _currentUserId = userId;
    _myPresenceRef = _rtdb.ref('presence/$userId');
    
    print('   📝 Setting up RTDB connection listener...');
    print('   RTDB URL: ${_rtdb.databaseURL}');
    
    try {
      final connectedRef = _rtdb.ref('.info/connected');
      
      // Cancel previous subscription if exists
      await _connectedSubscription?.cancel();
      
      // Listen to connection state
      _connectedSubscription = connectedRef.onValue.listen((event) async {
        final connected = event.snapshot.value as bool? ?? false;
        
        print('═══════════════════════════════════════════════════════');
        print('🔌 [PresenceService] RTDB Connection State Changed');
        print('   userId: $userId');
        print('   connected: $connected');
        print('   timestamp: ${DateTime.now()}');
        
        if (connected) {
          print('   ✅ CONNECTED - Setting user ONLINE');
          print('   Writing to: presence/$userId');
          
          // Set online immediately
          try {
            final data = {
              'online': true,
              'last_seen': ServerValue.timestamp,
            };
            print('   Data to write: $data');
            
            await _myPresenceRef!.set(data);
            print('   ✅ Successfully set online in RTDB');
            
            // Verify write by reading back
            final snapshot = await _myPresenceRef!.get();
            print('   📖 Verification read: ${snapshot.value}');
            
          } catch (e) {
            print('   ❌ Error setting online: $e');
          }
          
          // Set up onDisconnect to auto-set offline when connection drops
          try {
            await _myPresenceRef!.onDisconnect().set({
              'online': false,
              'last_seen': ServerValue.timestamp,
            });
            print('   ✅ onDisconnect handler registered');
          } catch (e) {
            print('   ❌ Error setting onDisconnect: $e');
          }
        } else {
          print('   ⚠️ DISCONNECTED from RTDB');
        }
        print('═══════════════════════════════════════════════════════');
      }, onError: (error) {
        print('═══════════════════════════════════════════════════════');
        print('❌ [PresenceService] Connection listener ERROR');
        print('   error: $error');
        print('═══════════════════════════════════════════════════════');
      });
      
      print('   ✅ Connection listener set up successfully');
      
    } catch (e) {
      print('   ❌ Error during initialization: $e');
    }
    
    print('═══════════════════════════════════════════════════════');
  }

  /// Set user as offline manually (on logout/app close)
  Future<void> setOffline() async {
    print('═══════════════════════════════════════════════════════');
    print('🔴 [PresenceService] setOffline() called');
    print('   _currentUserId: $_currentUserId');
    print('   _myPresenceRef exists: ${_myPresenceRef != null}');
    
    if (_currentUserId == null || _myPresenceRef == null) {
      print('   ⚠️ Cannot set offline - not initialized');
      print('═══════════════════════════════════════════════════════');
      return;
    }
    
    try {
      print('   📝 Writing offline status to RTDB...');
      await _myPresenceRef!.set({
        'online': false,
        'last_seen': ServerValue.timestamp,
      });
      print('   ✅ Successfully set offline in RTDB');
    } catch (e) {
      print('   ❌ Error setting offline: $e');
    }
    
    print('═══════════════════════════════════════════════════════');
  }

  /// Stream a user's online status
  Stream<bool> streamUserOnlineStatus(String userId) {
    print('═══════════════════════════════════════════════════════');
    print('👀 [PresenceService] streamUserOnlineStatus() START');
    print('   Watching userId: $userId');
    print('   Path: presence/$userId/online');
    print('═══════════════════════════════════════════════════════');
    
    return _rtdb.ref('presence/$userId/online').onValue.map((event) {
      final isOnline = event.snapshot.value as bool? ?? false;
      final rawValue = event.snapshot.value;
      print('═══════════════════════════════════════════════════════');
      print('   📡 Online status UPDATE received');
      print('   userId: $userId');
      print('   raw value: $rawValue');
      print('   parsed isOnline: $isOnline');
      print('   timestamp: ${DateTime.now()}');
      print('═══════════════════════════════════════════════════════');
      return isOnline;
    });
  }

  /// Stream a user's last seen timestamp
  Stream<DateTime?> streamUserLastSeen(String userId) {
    print('═══════════════════════════════════════════════════════');
    print('👀 [PresenceService] streamUserLastSeen() START');
    print('   Watching userId: $userId');
    print('   Path: presence/$userId/last_seen');
    print('═══════════════════════════════════════════════════════');
    
    return _rtdb.ref('presence/$userId/last_seen').onValue.map((event) {
      final timestamp = event.snapshot.value as int?;
      final lastSeen = timestamp != null ? DateTime.fromMillisecondsSinceEpoch(timestamp) : null;
      print('═══════════════════════════════════════════════════════');
      print('   📡 Last seen UPDATE received');
      print('   userId: $userId');
      print('   raw timestamp: $timestamp');
      print('   parsed lastSeen: $lastSeen');
      print('   timestamp: ${DateTime.now()}');
      print('═══════════════════════════════════════════════════════');
      return lastSeen;
    });
  }

  /// Get formatted last seen text
  String formatLastSeen(DateTime? lastSeen, bool isOnline) {
    if (isOnline) return 'Online';
    if (lastSeen == null) return 'Offline';
    
    final now = DateTime.now();
    final diff = now.difference(lastSeen);
    
    if (diff.inMinutes < 1) return 'Last seen just now';
    if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Last seen ${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Last seen yesterday';
    if (diff.inDays < 7) return 'Last seen ${diff.inDays}d ago';
    
    return 'Last seen ${lastSeen.day}/${lastSeen.month}/${lastSeen.year}';
  }

  /// Cleanup
  Future<void> dispose() async {
    print('═══════════════════════════════════════════════════════');
    print('🧹 [PresenceService] dispose() called');
    print('   _currentUserId: $_currentUserId');
    
    // Cancel connection listener
    if (_connectedSubscription != null) {
      print('   🛑 Cancelling connection subscription...');
      await _connectedSubscription?.cancel();
      _connectedSubscription = null;
      print('   ✅ Connection subscription cancelled');
    }
    
    // Set offline before cleaning up
    await setOffline();
    
    _currentUserId = null;
    _myPresenceRef = null;
    
    print('   ✅ Cleanup complete');
    print('═══════════════════════════════════════════════════════');
  }
}

