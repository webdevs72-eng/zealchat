import 'dart:async';
import 'dart:convert';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../utils/logger.dart';

/// Railway-based Presence Service
/// 
/// Replaces Firebase RTDB presence tracking with Railway REST API.
/// Uses heartbeat mechanism: sends POST request every 20 seconds to stay online.
/// Server automatically marks users offline after 30 seconds of no heartbeat.
/// 
/// Cache: 10-second TTL to balance between performance and real-time updates.
/// Polling: UI streams poll every 5 seconds for near-real-time status.
class RailwayPresenceService {
  static final RailwayPresenceService _instance = RailwayPresenceService._internal();
  factory RailwayPresenceService() => _instance;
  RailwayPresenceService._internal();

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final http.Client _httpClient = http.Client();
  
  Timer? _heartbeatTimer;
  String? _currentUserId;
  String? _currentConversationId;
  
  // Cache for presence data (30 second TTL to reduce API calls)
  final Map<String, _CachedPresence> _presenceCache = {};
  
  /// Initialize and start heartbeat for current user
  Future<void> initialize(String userId) async {
    if (kDebugMode) {
      appLogger.d('═══════════════════════════════════════════════════════');
      appLogger.d('🟢 [RailwayPresenceService] initialize()');
      appLogger.d('   userId: $userId');
      appLogger.d('   already initialized: ${_currentUserId == userId}');
    }
    
    if (_currentUserId == userId && _heartbeatTimer != null && _heartbeatTimer!.isActive) {
      // Already initialized and heartbeat is running, just send immediate heartbeat
      appLogger.d('   ⚠️ Already initialized for this user');
      appLogger.d('   ✅ Re-sending heartbeat (app resumed or reconnection)');
      await _sendHeartbeat();
      appLogger.d('═══════════════════════════════════════════════════════');
      return;
    }
    
    // Clean up previous user if different
    if (_currentUserId != null && _currentUserId != userId) {
      appLogger.d('   🧹 Different user - cleaning up previous presence');
      await dispose();
    }
    
    _currentUserId = userId;
    
    // Send initial heartbeat immediately
    await _sendHeartbeat();
    
    // Start periodic heartbeat timer (every 20 seconds)
    _startHeartbeatTimer();
    
    if (kDebugMode) {
      appLogger.d('   ✅ Heartbeat timer started (20s interval)');
      appLogger.d('═══════════════════════════════════════════════════════');
    }
  }
  
  /// Start 20-second heartbeat timer
  void _startHeartbeatTimer() {
    _heartbeatTimer?.cancel();
    
    _heartbeatTimer = Timer.periodic(
      const Duration(seconds: 20),
      (timer) => _sendHeartbeat(),
    );
  }
  
  /// Send heartbeat to Railway backend
  /// Server expects: POST /api/v1/presence/heartbeat
  /// Body: { status: 'online' | 'offline' | 'away' }
  Future<void> _sendHeartbeat() async {
    if (_currentUserId == null) return;
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) {
        appLogger.w('⚠️ [Heartbeat] No auth token available');
        return;
      }
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/heartbeat');
      
      final body = <String, dynamic>{
        'status': 'online',
      };
      
      // Add optional fields
      if (_currentConversationId != null) {
        body['conversationId'] = _currentConversationId!;
      }
      
      final response = await _httpClient.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode(body),
      ).timeout(
        const Duration(seconds: 10),
        onTimeout: () {
          appLogger.w('⚠️ [Heartbeat] Request timed out');
          throw TimeoutException('Heartbeat timed out');
        },
      );
      
      if (response.statusCode == 200) {
        if (kDebugMode) {
          appLogger.d('💚 Heartbeat sent successfully');
        }
      } else {
        appLogger.w('⚠️ [Heartbeat] Failed: ${response.statusCode} ${response.body}');
      }
    } catch (e) {
      appLogger.w('❌ [Heartbeat] Error: $e');
    }
  }
  
  /// Set current conversation (for "online in chat with X" feature)
  /// Call this when user opens a specific chat screen
  void setCurrentConversation(String? conversationId) {
    _currentConversationId = conversationId;
    
    // Immediately send heartbeat with new conversation
    if (_currentUserId != null) {
      _sendHeartbeat();
    }
  }
  
  /// Set user offline (call on app background/logout)
  /// Stops heartbeat timer and clears state
  Future<void> setOffline() async {
    if (kDebugMode) {
      appLogger.d('🔴 [RailwayPresenceService] setOffline()');
    }
    
    _heartbeatTimer?.cancel();
    _heartbeatTimer = null;
    
    // Server will automatically mark user offline after 30s timeout
    // No need to send explicit offline status
    
    _currentConversationId = null;
  }
  
  /// Get single user presence
  /// Uses 10-second cache to reduce API calls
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
      
      final response = await _httpClient.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 10));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        
        // Backend returns: { success: true, presence: {...} }
        final presenceData = data['presence'];
        
        if (presenceData == null) {
          // No presence data, return offline
          return UserPresence(
            userId: userId,
            isOnline: false,
            lastSeen: null,
          );
        }
        
        // Add userId to presenceData since backend doesn't include it
        final presenceWithUserId = Map<String, dynamic>.from(presenceData);
        presenceWithUserId['userId'] = userId;
        
        final presence = UserPresence.fromJson(presenceWithUserId);
        
        // Cache it
        _presenceCache[userId] = _CachedPresence(presence);
        
        return presence;
      } else {
        throw Exception('Failed to get presence: ${response.statusCode}');
      }
    } catch (e) {
      appLogger.w('❌ Error getting presence for $userId: $e');
      
      // Return offline as fallback
      return UserPresence(
        userId: userId,
        isOnline: false,
        lastSeen: null,
      );
    }
  }
  
  /// Get multiple users' presence (batch)
  /// More efficient than calling getUserPresence multiple times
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
    
    // If all cached, return early
    if (toFetch.isEmpty) return result;
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) {
        throw Exception('Not authenticated');
      }
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/batch');
      
      final response = await _httpClient.post(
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
        
        // Backend returns: { success: true, presence: { userId1: {...}, userId2: {...} } }
        final presenceMap = (data['presence'] ?? {}) as Map<String, dynamic>;
        
        for (final entry in presenceMap.entries) {
          // Add userId to each presence object
          final presenceData = Map<String, dynamic>.from(entry.value as Map);
          presenceData['userId'] = entry.key;
          
          final presence = UserPresence.fromJson(presenceData);
          result[entry.key] = presence;
          
          // Cache it
          _presenceCache[entry.key] = _CachedPresence(presence);
        }
      } else {
        appLogger.w('⚠️ Batch presence failed: ${response.statusCode}');
      }
    } catch (e) {
      appLogger.w('❌ Error getting batch presence: $e');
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
  /// Server expects: POST /api/v1/presence/typing
  /// Body: { conversationId, userId, isTyping }
  Future<void> setTyping(String conversationId, bool isTyping) async {
    if (_currentUserId == null) return;
    
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) return;
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/typing');
      
      await _httpClient.post(
        url,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: jsonEncode({
          'conversationId': conversationId,
          'userId': _currentUserId!,
          'isTyping': isTyping,
        }),
      ).timeout(const Duration(seconds: 5));
    } catch (e) {
      appLogger.w('❌ Error setting typing: $e');
    }
  }
  
  /// Get who's typing in a conversation
  /// Server expects: GET /api/v1/presence/typing/:conversationId
  /// Returns: { success: true, data: { conversationId, typingUsers: [] } }
  Future<List<String>> getTypingUsers(String conversationId) async {
    try {
      final token = await _auth.currentUser?.getIdToken();
      if (token == null) return [];
      
      final url = Uri.parse('${ApiConfig.apiBaseUrl}/presence/typing/$conversationId');
      
      final response = await _httpClient.get(
        url,
        headers: {
          'Authorization': 'Bearer $token',
        },
      ).timeout(const Duration(seconds: 5));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        // Backend returns: { success: true, typing: [{userId, isTyping}] }
        final typingArray = data['typing'] as List?;
        if (typingArray != null) {
          return typingArray
              .map((t) => t['userId'] as String?)
              .whereType<String>()
              .toList();
        }
      }
    } catch (e) {
      appLogger.w('❌ Error getting typing users: $e');
    }
    
    return [];
  }
  
  /// Clear presence cache (call when user manually refreshes)
  void clearCache() {
    _presenceCache.clear();
    appLogger.d('🧹 Presence cache cleared');
  }
  
  /// Cleanup - stop heartbeat and clear state
  Future<void> dispose() async {
    if (kDebugMode) {
      appLogger.d('🧹 [RailwayPresenceService] dispose()');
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
    // Backend returns 'status' field ('online', 'offline', 'away')
    // Convert to boolean isOnline
    final status = json['status'] as String? ?? 'offline';
    final isOnline = status == 'online';
    
    // Handle lastSeen - backend returns timestamp in milliseconds or ISO string
    DateTime? lastSeen;
    if (json['lastSeen'] != null) {
      final lastSeenValue = json['lastSeen'];
      if (lastSeenValue is int) {
        lastSeen = DateTime.fromMillisecondsSinceEpoch(lastSeenValue);
      } else if (lastSeenValue is String) {
        try {
          lastSeen = DateTime.parse(lastSeenValue);
        } catch (e) {
          // Invalid date format, ignore
        }
      }
    }
    
    return UserPresence(
      userId: json['userId'] as String? ?? '',
      isOnline: isOnline,
      lastSeen: lastSeen,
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

/// Cached presence entry with 10-second TTL
class _CachedPresence {
  final UserPresence presence;
  final DateTime cachedAt;
  
  _CachedPresence(this.presence) : cachedAt = DateTime.now();
  
  bool get isExpired {
    final age = DateTime.now().difference(cachedAt);
    return age.inSeconds > 10; // 10 second cache (reduced from 30s for faster updates)
  }
}
