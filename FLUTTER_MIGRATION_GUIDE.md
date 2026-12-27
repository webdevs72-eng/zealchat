# Flutter RTDB → Railway Migration Guide

## 🎯 Overview

This guide walks you through migrating ZealChat Flutter app from Firebase Realtime Database (RTDB) to the new Railway-hosted presence system.

**What's changing:**
- ❌ Remove: `firebase_database` dependency (not in Spark plan)
- ✅ Add: Railway REST API calls for presence/online status
- ✅ Add: 20-second heartbeat timer
- ✅ Update: Chat screens to use new Railway presence API

**Estimated time:** 3-4 hours for experienced Flutter developer

---

## 📋 Step-by-Step Migration

### Step 1: Update Dependencies

**File: `pubspec.yaml`**

```yaml
dependencies:
  # ... existing dependencies ...
  
  # REMOVE THIS LINE ❌
  firebase_database: ^11.3.10
  
  # Keep these (already present) ✅
  http: ^1.2.2
  firebase_auth: ^5.7.0
```

**Run:**
```bash
flutter pub get
flutter pub upgrade
```

---

### Step 2: Create New Railway Presence Service

**Create new file: `lib/core/services/railway_presence_service.dart`**

```dart
import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';

/// Railway-based Presence Service
/// 
/// Replaces Firebase RTDB presence tracking with Railway REST API
class RailwayPresenceService {
  static final RailwayPresenceService _instance = RailwayPresenceService._internal();
  factory RailwayPresenceService() => _instance;
  RailwayPresenceService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  
  Timer? _heartbeatTimer;
  String? _currentUserId;
  String? _currentConversationId;
  
  // Cache for presence data (30 second TTL)
  final Map<String, _CachedPresence> _presenceCache = {};
  
  /// Initialize and start heartbeat
  Future<void> initialize(String userId) async {
    if (kDebugMode) {
      print('═══════════════════════════════════════════════════════');
      print('🟢 [RailwayPresenceService] initialize()');
      print('   userId: $userId');
      print('   already initialized: ${_currentUserId == userId}');
    }
    
    if (_currentUserId == userId) {
      // Already initialized, just send heartbeat
      await _sendHeartbeat('online');
      return;
    }
    
    // Clean up previous user
    if (_currentUserId != null && _currentUserId != userId) {
      await dispose();
    }
    
    _currentUserId = userId;
    _startHeartbeatTimer();
    
    // Send initial heartbeat
    await _sendHeartbeat('online');
    
    if (kDebugMode) {
      print('   ✅ Heartbeat timer started (20s interval)');
      print('═══════════════════════════════════════════════════════');
    }
  }
  
  /// Start 20-second heartbeat timer
  void _startHeartbeatTimer() {
    _heartbeatTimer?.cancel();
    
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 20),
      (timer) => _sendHeartbeat('online'),
    );
  }
  
  /// Send heartbeat to Railway backend
  Future<void> _sendHeartbeat(String status, {String? conversationId}) async {
    if (_currentUserId == null) return;
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) return;
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/heartbeat');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'userId': _currentUserId,
          'status': status,
          'conversationId': conversationId ?? _currentConversationId,
        }),
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        if (kDebugMode) {
          print('💚 Heartbeat sent: $status');
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Heartbeat failed: ${response.statusCode} ${response.body}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Heartbeat error: $e');
      }
    }
  }
  
  /// Set current conversation (for "online in chat with X" feature)
  void setCurrentConversation(String? conversationId) {
    _currentConversationId = conversationId;
    // Immediately send heartbeat with new conversation
    if (_currentUserId != null) {
      _sendHeartbeat('online', conversationId: conversationId);
    }
  }
  
  /// Set user offline (call on app background/logout)
  Future<void> setOffline() async {
    if (kDebugMode) {
      print('🔴 [RailwayPresenceService] setOffline()');
    }
    
    _heartbeatTimer?.cancel();
    await _sendHeartbeat('offline');
  }
  
  /// Get single user presence
  Future<UserPresence> getUserPresence(String userId) async {
    // Check cache first
    final cached = _presenceCache[userId];
    if (cached != null && !cached.isExpired) {
      return cached.presence;
    }
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/$userId');
      
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final presence = UserPresence.fromJson(data['data']);
        
        // Cache it
        _presenceCache[userId] = _CachedPresence(presence);
        
        return presence;
      } else {
        throw Exception('Failed to get presence: ${response.statusCode}');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting presence for $userId: $e');
      }
      // Return offline as fallback
      return UserPresence(
        userId: userId,
        isOnline: false,
        lastSeen: null,
      );
    }
  }
  
  /// Get multiple users' presence (batch)
  Future<Map<String, UserPresence>> getBatchPresence(List<String> userIds) async {
    if (userIds.isEmpty) return {};
    
    // Split into cached and non-cached
    final Map<String, UserPresence> result = {};
    final List<String> toFetch = [];
    
    for (final userId in userIds) {
      final cached = _presenceCache[userId];
      if (cached != null && !cached.isExpired) {
        result[userId] = cached.presence;
      } else {
        toFetch.add(userId);
      }
    }
    
    // Fetch non-cached ones
    if (toFetch.isEmpty) return result;
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/batch');
      
      final response = await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'userIds': toFetch,
        }),
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final presenceMap = data['data'] as Map<String, dynamic>;
        
        for (final entry in presenceMap.entries) {
          final presence = UserPresence.fromJson(entry.value);
          result[entry.key] = presence;
          
          // Cache it
          _presenceCache[entry.key] = _CachedPresence(presence);
        }
      } else {
        if (kDebugMode) {
          print('⚠️ Batch presence failed: ${response.statusCode}');
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting batch presence: $e');
      }
    }
    
    // Fill in missing users as offline
    for (final userId in toFetch) {
      if (!result.containsKey(userId)) {
        result[userId] = UserPresence(
          userId: userId,
          isOnline: false,
          lastSeen: null,
        );
      }
    }
    
    return result;
  }
  
  /// Set typing indicator
  Future<void> setTyping(String conversationId, bool isTyping) async {
    if (_currentUserId == null) return;
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) return;
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/typing');
      
      await http.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'conversationId': conversationId,
          'userId': _currentUserId,
          'isTyping': isTyping,
        }),
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error setting typing: $e');
      }
    }
  }
  
  /// Get who's typing in a conversation
  Future<List<String>> getTypingUsers(String conversationId) async {
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) return [];
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/typing/$conversationId');
      
      final response = await http.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return List<String>.from(data['data']['typingUsers'] ?? []);
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Error getting typing users: $e');
      }
    }
    
    return [];
  }
  
  /// Clear presence cache (call when user manually refreshes)
  void clearCache() {
    _presenceCache.clear();
  }
  
  /// Cleanup
  Future<void> dispose() async {
    if (kDebugMode) {
      print('🧹 [RailwayPresenceService] dispose()');
    }
    
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    
    await setOffline();
    
    _currentUserId = null;
    _currentConversationId = null;
    _presenceCache.clear();
  }
}

/// User presence model
class UserPresence {
  final String userId;
  final bool isOnline;
  final DateTime? lastSeen;
  final String? currentConversation;
  
  UserPresence({
    required this.userId,
    required this.isOnline,
    this.lastSeen,
    this.currentConversation,
  });
  
  factory UserPresence.fromJson(Map<String, dynamic> json) {
    return UserPresence(
      userId: json['userId'] as String,
      isOnline: json['isOnline'] as bool? ?? false,
      lastSeen: json['lastSeen'] != null 
          ? DateTime.parse(json['lastSeen'] as String)
          : null,
      currentConversation: json['currentConversation'] as String?,
    );
  }
  
  /// Format last seen for UI display
  String get formattedLastSeen {
    if (isOnline) return 'Online';
    if (lastSeen == null) return 'Offline';
    
    final now = DateTime.now();
    final diff = now.difference(lastSeen!);
    
    if (diff.inMinutes < 1) return 'Last seen just now';
    if (diff.inMinutes < 60) return 'Last seen ${diff.inMinutes}m ago';
    if (diff.inHours < 24) return 'Last seen ${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Last seen yesterday';
    if (diff.inDays < 7) return 'Last seen ${diff.inDays}d ago';
    
    return 'Last seen ${lastSeen!.day}/${lastSeen!.month}/${lastSeen!.year}';
  }
}

/// Cached presence entry with TTL
class _CachedPresence {
  final UserPresence presence;
  final DateTime cachedAt;
  
  _CachedPresence(this.presence) : cachedAt = DateTime.now();
  
  bool get isExpired {
    final age = DateTime.now().difference(cachedAt);
    return age.inSeconds > 30; // 30 second cache
  }
}
```

---

### Step 3: Update Main App Lifecycle

**File: `lib/main.dart` or wherever you initialize services**

Add app lifecycle observer to handle background/foreground transitions:

```dart
import 'package:flutter/material.dart';
import 'core/services/railway_presence_service.dart';

class MyApp extends StatefulWidget {
  // ... existing code ...
  
  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final _presenceService = RailwayPresenceService();
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializePresence();
  }
  
  Future<void> _initializePresence() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user != null) {
      await _presenceService.initialize(user.uid);
    }
  }
  
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    super.didChangeAppLifecycleState(state);
    
    switch (state) {
      case AppLifecycleState.resumed:
        // App came to foreground
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          _presenceService.initialize(user.uid);
        }
        break;
        
      case AppLifecycleState.paused:
        // App going to background
        _presenceService.setOffline();
        break;
        
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
      case AppLifecycleState.hidden:
        break;
    }
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presenceService.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    // ... existing build code ...
  }
}
```

---

### Step 4: Update Authentication Flow

**File: `lib/features/authentication/services/presence_service.dart`**

**Replace entire file content:**

```dart
// This file is now DEPRECATED
// All presence functionality moved to RailwayPresenceService
// 
// Migration:
// - Old: PresenceService().initialize(userId)
// - New: RailwayPresenceService().initialize(userId)
// 
// This file kept for backward compatibility only
// TODO: Remove after migration complete

import '../../../core/services/railway_presence_service.dart';

/// Legacy presence service - forwards to Railway implementation
@Deprecated('Use RailwayPresenceService() instead')
class PresenceService {
  static final PresenceService _instance = PresenceService._internal();
  factory PresenceService() => _instance;
  PresenceService._internal();

  final _railway = RailwayPresenceService();

  Future<void> initialize(String userId) => _railway.initialize(userId);
  Future<void> setOffline() => _railway.setOffline();
  Future<void> dispose() => _railway.dispose();
  
  String formatLastSeen(DateTime? lastSeen, bool isOnline) {
    return UserPresence(
      userId: '',
      isOnline: isOnline,
      lastSeen: lastSeen,
    ).formattedLastSeen;
  }
}
```

---

### Step 5: Update Chat List Screen

**File: Look for your conversation list widget (e.g., `lib/features/chats/screens/chats_screen.dart` or similar)**

**Old code (using RTDB StreamBuilder):**

```dart
// ❌ OLD - Remove this
StreamBuilder<bool>(
  stream: PresenceService().streamUserOnlineStatus(otherUserId),
  builder: (context, snapshot) {
    final isOnline = snapshot.data ?? false;
    return OnlineIndicator(isOnline: isOnline);
  },
)
```

**New code (using Railway API):**

```dart
// ✅ NEW - Add this
FutureBuilder<UserPresence>(
  future: RailwayPresenceService().getUserPresence(otherUserId),
  builder: (context, snapshot) {
    if (!snapshot.hasData) {
      return const OnlineIndicator(isOnline: false);
    }
    
    final presence = snapshot.data!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        OnlineIndicator(isOnline: presence.isOnline),
        if (!presence.isOnline && presence.lastSeen != null)
          Text(
            presence.formattedLastSeen,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
      ],
    );
  },
)
```

**For better performance with many conversations, use batch loading:**

```dart
class _ChatsScreenState extends State<ChatsScreen> {
  Map<String, UserPresence> _presenceMap = {};
  
  @override
  void initState() {
    super.initState();
    _loadPresenceBatch();
  }
  
  Future<void> _loadPresenceBatch() async {
    // Get all user IDs from conversations
    final userIds = conversations.map((c) => c.otherUserId).toList();
    
    // Fetch all at once
    final presenceMap = await RailwayPresenceService().getBatchPresence(userIds);
    
    setState(() {
      _presenceMap = presenceMap;
    });
  }
  
  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      itemCount: conversations.length,
      itemBuilder: (context, index) {
        final conv = conversations[index];
        final presence = _presenceMap[conv.otherUserId];
        
        return ConversationTile(
          conversation: conv,
          isOnline: presence?.isOnline ?? false,
          lastSeen: presence?.formattedLastSeen ?? 'Offline',
        );
      },
    );
  }
}
```

---

### Step 6: Update Individual Chat Screen

**File: Look for your chat message screen (e.g., `lib/features/chats/screens/chat_screen.dart`)**

**Add these at the top of your chat screen state:**

```dart
class _ChatScreenState extends State<ChatScreen> with WidgetsBindingObserver {
  final _presenceService = RailwayPresenceService();
  UserPresence? _otherUserPresence;
  Timer? _presenceRefreshTimer;
  Timer? _typingDebounce;
  bool _isTyping = false;
  
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    
    // Tell Railway we're in this conversation (for "online in chat with X" feature)
    _presenceService.setCurrentConversation(widget.conversationId);
    
    // Start polling other user's presence every 10 seconds
    _loadOtherUserPresence();
    _presenceRefreshTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _loadOtherUserPresence(),
    );
  }
  
  Future<void> _loadOtherUserPresence() async {
    final presence = await _presenceService.getUserPresence(widget.otherUserId);
    if (mounted) {
      setState(() {
        _otherUserPresence = presence;
      });
    }
  }
  
  void _onTextChanged(String text) {
    // Typing indicator logic
    if (text.isNotEmpty && !_isTyping) {
      _isTyping = true;
      _presenceService.setTyping(widget.conversationId, true);
    }
    
    // Auto-stop typing after 3 seconds of inactivity
    _typingDebounce?.cancel();
    _typingDebounce = Timer(const Duration(seconds: 3), () {
      if (_isTyping) {
        _isTyping = false;
        _presenceService.setTyping(widget.conversationId, false);
      }
    });
  }
  
  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _presenceRefreshTimer?.cancel();
    _typingDebounce?.cancel();
    
    // Clear typing indicator
    if (_isTyping) {
      _presenceService.setTyping(widget.conversationId, false);
    }
    
    // Clear current conversation
    _presenceService.setCurrentConversation(null);
    
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.otherUserName),
            Text(
              _otherUserPresence?.formattedLastSeen ?? 'Loading...',
              style: const TextStyle(fontSize: 12),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: ListView.builder(/* ... */),
          ),
          
          // Message input
          TextField(
            onChanged: _onTextChanged,
            // ... other properties ...
          ),
        ],
      ),
    );
  }
}
```

---

### Step 7: Update Logout Flow

**Wherever you handle logout (e.g., `lib/features/authentication/screens/login_screen.dart`):**

```dart
Future<void> _logout() async {
  // Set presence offline BEFORE signing out
  await RailwayPresenceService().dispose();
  
  // Then sign out
  await FirebaseAuth.instance.signOut();
  
  // Navigate to login
  if (mounted) {
    Navigator.pushReplacementNamed(context, '/login');
  }
}
```

---

### Step 8: Remove Old RTDB References

**Search your entire codebase for:**

1. `firebase_database` imports → Remove all
2. `FirebaseDatabase.instance` → Remove all
3. `DatabaseReference` → Remove all
4. `.onValue` streams (from RTDB) → Replace with Railway API calls
5. Any RTDB-specific code

**Use IDE search:**
```
Ctrl+Shift+F (VS Code/Android Studio)
Search: "firebase_database"
Search: "FirebaseDatabase"
Search: "DatabaseReference"
Search: ".ref("
Search: ".onValue"
```

---

### Step 9: Test Migration

**Testing checklist:**

1. **Login:**
   - [ ] User goes online after login
   - [ ] Check Railway logs show heartbeat received

2. **Chat list:**
   - [ ] Other users show correct online/offline status
   - [ ] "Last seen" displays correctly for offline users
   - [ ] Batch loading works (no performance issues)

3. **Individual chat:**
   - [ ] Other user's status shows in app bar
   - [ ] Typing indicator works (shows "typing..." in other user's screen)
   - [ ] Status updates when other user goes online/offline

4. **App lifecycle:**
   - [ ] User goes offline when app is backgrounded
   - [ ] User comes back online when app is resumed
   - [ ] Heartbeat stops when app is closed

5. **Logout:**
   - [ ] User goes offline immediately on logout
   - [ ] No presence updates after logout

**Test commands:**

```bash
# Check Railway logs for heartbeats
railway logs --tail

# Should see:
# 💚 Heartbeat received: userId=abc123, status=online
# 💚 Heartbeat received: userId=abc123, status=online
# (every 20 seconds)
```

---

### Step 10: Deploy

```bash
# 1. Clean and test
flutter clean
flutter pub get
flutter analyze
flutter test

# 2. Build release APK
flutter build apk --release

# 3. Install on test device
adb install -r build/app/outputs/flutter-apk/app-release.apk

# 4. Test all features

# 5. If all good, deploy to production
```

---

## 🔥 Common Issues & Solutions

### Issue 1: "Package firebase_database not found"

**Solution:** You forgot to remove it from `pubspec.yaml`. Run:
```bash
flutter pub get
flutter clean
```

---

### Issue 2: Presence not updating

**Check:**
1. Railway backend is running: `curl https://your-railway-url.railway.app/health`
2. Heartbeat timer is active: Check debug logs for `💚 Heartbeat sent`
3. User is authenticated: Check `FirebaseAuth.instance.currentUser != null`
4. Railway logs show heartbeats: `railway logs --tail`

---

### Issue 3: "Everyone showing offline"

**Possible causes:**
- Railway backend not deployed
- API URL wrong in `api_config.dart`
- Firebase Auth token expired (check `getIdToken()` returns valid token)
- Network issue (check device has internet)

---

### Issue 4: Old RTDB code still running

**Solution:** 
1. Search entire project for `firebase_database`
2. Remove all imports
3. Remove all `DatabaseReference` variables
4. Replace with Railway API calls

---

## 📊 Performance Comparison

### Before (RTDB)
- ❌ Not available on Spark plan
- ❌ Real-time listeners (1 connection per user per screen)
- ❌ Firebase bill: $25/month minimum (Blaze plan)

### After (Railway)
- ✅ Works on Spark plan (Firestore + Railway)
- ✅ Polling with 30s cache (1 request per 10-30s)
- ✅ Total cost: $0 (Spark plan + Railway free tier)

**Firestore quota usage:**
- Presence writes: ~4,000/day per active user (heartbeats)
- Presence reads: ~100/day per active user (cached)
- **Well within Spark 50K read/day limit** ✅

---

## ✅ Migration Checklist

- [ ] Step 1: Remove `firebase_database` from `pubspec.yaml`
- [ ] Step 2: Create `railway_presence_service.dart`
- [ ] Step 3: Add app lifecycle observer to `main.dart`
- [ ] Step 4: Deprecate old `presence_service.dart`
- [ ] Step 5: Update chat list screen (batch presence loading)
- [ ] Step 6: Update individual chat screen (presence + typing)
- [ ] Step 7: Update logout flow (call `dispose()`)
- [ ] Step 8: Search and remove all RTDB references
- [ ] Step 9: Test all features
- [ ] Step 10: Deploy to production

---

## 🚀 After Migration

Your app will:
- ✅ Work on Firebase Spark (free) plan
- ✅ Show accurate online/offline status
- ✅ Have typing indicators
- ✅ Have "last seen" timestamps
- ✅ Use Railway self-hosted backend (no Firebase RTDB costs)
- ✅ Stay within Firestore quota limits

---

## 📞 Need Help?

- Check Railway logs: `railway logs --tail`
- Check Flutter logs: `adb logcat | grep -i presence`
- Backend API docs: See `TEST_RAILWAY_ENDPOINTS.md`
- Full backend details: See `RTDB_MIGRATION_COMPLETE.md`

---

**Migration Status:**
- Backend: ✅ Complete (deployed to Railway)
- Flutter: ⏳ This guide (3-4 hours work)
- Testing: ⏳ After Flutter changes

**Last Updated:** January 2024
