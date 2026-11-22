import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';

/// Global in-memory cache for user profiles to reduce Firestore reads.
/// 
/// This service caches user profiles for 5 minutes and batches requests
/// to minimize Firestore costs. Profiles are fetched once and reused across
/// the entire app.
class ProfileCacheService {
  ProfileCacheService._();
  static final instance = ProfileCacheService._();

  final _cache = <String, _CachedProfile>{};
  final _pendingRequests = <String, Future<Map<String, dynamic>?>>{};
  final _firestore = FirebaseFirestore.instance;
  
  // Cache duration - adjust as needed
  static const _cacheDuration = Duration(minutes: 5);
  
  /// Get a profile from cache or fetch from Firestore
  Future<Map<String, dynamic>?> getProfile(String userId) async {
    if (userId.isEmpty) return null;
    
    // Check cache first
    final cached = _cache[userId];
    if (cached != null && !cached.isExpired) {
      print('✅ [ProfileCache] Hit for $userId');
      return cached.data;
    }
    
    // Check if already fetching this profile
    if (_pendingRequests.containsKey(userId)) {
      print('⏳ [ProfileCache] Waiting for pending request: $userId');
      return await _pendingRequests[userId];
    }
    
    // Fetch from Firestore
    print('📥 [ProfileCache] Fetching $userId from Firestore');
    final future = _fetchProfile(userId);
    _pendingRequests[userId] = future;
    
    try {
      final data = await future;
      
      // Cache the result (even if null to avoid repeated failed fetches)
      _cache[userId] = _CachedProfile(
        data: data,
        fetchedAt: DateTime.now(),
      );
      
      return data;
    } finally {
      _pendingRequests.remove(userId);
    }
  }
  
  /// Batch fetch multiple profiles at once (more efficient)
  Future<Map<String, Map<String, dynamic>?>> getProfiles(List<String> userIds) async {
    final result = <String, Map<String, dynamic>?>{};
    final toFetch = <String>[];
    
    // Separate cached from uncached
    for (final userId in userIds) {
      if (userId.isEmpty) continue;
      
      final cached = _cache[userId];
      if (cached != null && !cached.isExpired) {
        result[userId] = cached.data;
      } else if (!_pendingRequests.containsKey(userId)) {
        toFetch.add(userId);
      }
    }
    
    // Fetch uncached profiles
    if (toFetch.isNotEmpty) {
      print('📥 [ProfileCache] Batch fetching ${toFetch.length} profiles');
      final futures = toFetch.map((id) => getProfile(id)).toList();
      final fetched = await Future.wait(futures);
      
      for (var i = 0; i < toFetch.length; i++) {
        result[toFetch[i]] = fetched[i];
      }
    }
    
    return result;
  }
  
  Future<Map<String, dynamic>?> _fetchProfile(String userId) async {
    try {
      final doc = await _firestore
          .collection('users')  // Changed from 'profiles' to 'users'
          .doc(userId)
          .get()
          .timeout(const Duration(seconds: 10));
      
      if (!doc.exists) {
        print('⚠️ [ProfileCache] Profile not found: $userId');
        return null;
      }
      
      return doc.data();
    } catch (e) {
      print('❌ [ProfileCache] Error fetching $userId: $e');
      return null;
    }
  }
  
  /// Invalidate a specific user's cache (call after profile updates)
  void invalidate(String userId) {
    _cache.remove(userId);
    print('🗑️ [ProfileCache] Invalidated $userId');
  }
  
  /// Invalidate all cached profiles
  void invalidateAll() {
    _cache.clear();
    print('🗑️ [ProfileCache] Cleared all cache');
  }
  
  /// Get cache statistics
  Map<String, dynamic> getStats() {
    final active = _cache.values.where((c) => !c.isExpired).length;
    final expired = _cache.length - active;
    
    return {
      'total_cached': _cache.length,
      'active': active,
      'expired': expired,
      'pending_requests': _pendingRequests.length,
    };
  }
  
  /// Clean up expired entries (call periodically)
  void cleanupExpired() {
    _cache.removeWhere((_, cached) => cached.isExpired);
    print('🧹 [ProfileCache] Cleaned up expired entries');
  }
}

class _CachedProfile {
  final Map<String, dynamic>? data;
  final DateTime fetchedAt;
  
  _CachedProfile({
    required this.data,
    required this.fetchedAt,
  });
  
  bool get isExpired {
    return DateTime.now().difference(fetchedAt) > ProfileCacheService._cacheDuration;
  }
}
