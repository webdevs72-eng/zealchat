import 'dart:typed_data';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/services/firebase_storage_service.dart';
import '../../../core/services/contacts_service.dart';
import '../../../core/config/firebase_storage_config.dart';
import '../../../core/utils/logger.dart';
import '../models/status.dart';

/// Status Service - Firestore operations with WhatsApp-style privacy
/// 
/// Privacy Model: Only users with active conversations can see your status
class StatusService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  StatusService();

  // ══════════════════════════════════════════════════════════════════════════
  // Privacy: Calculate Viewable By
  // ══════════════════════════════════════════════════════════════════════════

  /// Get list of user IDs who can see this user's status
  /// (all users with active conversations)
  Future<List<String>> _getViewableBy(String userId) async {
    try {
      appLogger.i('🔒 Calculating viewable_by for userId: $userId');
      
      // Query all conversations where user is a participant
      final conversationsSnapshot = await _firestore
          .collection('conversations')
          .where('participant_ids', arrayContains: userId)
          .get();
      
      // Extract all unique participant IDs (excluding self)
      final contacts = <String>{};
      for (final doc in conversationsSnapshot.docs) {
        final data = doc.data();
        final participantIds = List<String>.from(data['participant_ids'] ?? []);
        
        for (final id in participantIds) {
          if (id != userId) {
            contacts.add(id);
          }
        }
      }
      
      appLogger.i('✅ Found ${contacts.length} contacts who can view status');
      return contacts.toList();
    } catch (e) {
      appLogger.e('❌ Error calculating viewable_by', error: e);
      return [];
    }
  }

  // ══════════════════════════════════════════════════════════════════════════
  // Fetch Operations
  // ══════════════════════════════════════════════════════════════════════════

  /// Fetch status updates visible to current user (privacy-filtered)
  /// 
  /// Criteria for showing a status:
  /// 1. Contact is saved in phone's contact list
  /// 2. Contact is registered on the platform
  /// 3. Have a created chat conversation with that contact
  Future<List<Status>> fetchStatusUpdates(String currentUserId) async {
    try {
      appLogger.i('📊 Fetching statuses for user: $currentUserId');
      
      // Step 1: Get all conversations where current user is a participant
      final conversationsSnapshot = await _firestore
          .collection('conversations')
          .where('participant_ids', arrayContains: currentUserId)
          .get();
      
      appLogger.i('💬 Found ${conversationsSnapshot.docs.length} conversations');
      
      // Step 2: Extract all conversation partners (users I chat with)
      final conversationPartnerIds = <String>{};
      for (final doc in conversationsSnapshot.docs) {
        final data = doc.data();
        final participantIds = List<String>.from(data['participant_ids'] ?? []);
        
        for (final id in participantIds) {
          if (id != currentUserId) {
            conversationPartnerIds.add(id);
          }
        }
      }
      
      appLogger.i('👥 Found ${conversationPartnerIds.length} conversation partners');
      
      if (conversationPartnerIds.isEmpty) {
        appLogger.i('❌ No conversation partners, returning empty list');
        return [];
      }
      
      // Step 3: Fetch profiles of conversation partners to get their phone numbers
      final profiles = await _fetchProfiles(conversationPartnerIds.toList());
      
      // Step 4: Filter to only those who are in my contacts (registered + in contacts)
      final contactsService = ContactsService.instance;
      final validUserIds = <String>[];
      
      for (final userId in conversationPartnerIds) {
        final profile = profiles[userId];
        if (profile == null) continue;
        
        final phoneNumber = profile['phone_number'] as String?;
        if (phoneNumber == null) continue;
        
        // Check if this phone number is in my contacts
        final isInContacts = contactsService.isInContacts(phoneNumber);
        if (isInContacts) {
          validUserIds.add(userId);
        }
      }
      
      appLogger.i('✅ Found ${validUserIds.length} users matching all criteria (in contacts + have conversation)');
      
      if (validUserIds.isEmpty) {
        return [];
      }
      
      // Step 5: Fetch statuses from these valid users only
      // Firestore 'in' query supports max 30 items, so batch if needed
      final allStatuses = <Status>[];
      
      for (var i = 0; i < validUserIds.length; i += 30) {
        final batch = validUserIds.skip(i).take(30).toList();
        
        final snapshot = await _firestore
            .collection('status_updates')
            .where('user_id', whereIn: batch)
            .where('expires_at', isGreaterThan: Timestamp.now())
            .where('deleted_at', isEqualTo: null)
            .orderBy('expires_at', descending: true)
            .orderBy('created_at', descending: true)
            .get();
        
        for (final doc in snapshot.docs) {
          final status = Status.fromFirestore(doc);
          final profile = profiles[status.userId];
          
          // Get contact name from phone
          final phoneNumber = profile?['phone_number'] as String?;
          final contactName = phoneNumber != null 
              ? contactsService.getContactName(phoneNumber)
              : null;
          
          allStatuses.add(status.copyWith(
            userName: contactName ?? (profile?['full_name'] as String?),
            userAvatar: profile?['avatar_url'] as String?,
          ));
        }
      }
      
      appLogger.i('📊 Returning ${allStatuses.length} statuses');
      return allStatuses;
      return allStatuses;
    } catch (e) {
      appLogger.e('❌ Error fetching status updates', error: e);
      return [];
    }
  }

  /// Fetch my own status updates
  Future<List<Status>> fetchMyStatusUpdates(String userId) async {
    try {
      appLogger.i('📊 Fetching my statuses for userId: $userId');
      
      final snapshot = await _firestore
          .collection('status_updates')
          .where('user_id', isEqualTo: userId)
          .where('expires_at', isGreaterThan: Timestamp.now())
          .where('deleted_at', isEqualTo: null)
          .orderBy('expires_at', descending: false)
          .orderBy('created_at', descending: true)
          .get();
      
      appLogger.i('📊 Found ${snapshot.docs.length} my statuses');
      
      // Fetch profile once
      final profileData = await _fetchProfile(userId);
      
      // Convert to Status objects with profile data
      final statuses = snapshot.docs.map((doc) {
        final status = Status.fromFirestore(doc);
        return status.copyWith(
          userName: profileData?['full_name'] as String?,
          userAvatar: profileData?['avatar_url'] as String?,
        );
      }).toList();
      
      return statuses;
    } catch (e) {
      appLogger.e('❌ Error fetching my statuses', error: e);
      return [];
    }
  }

  /// Fetch user profiles in batch
  Future<Map<String, Map<String, dynamic>>> _fetchProfiles(List<String> userIds) async {
    final profiles = <String, Map<String, dynamic>>{};
    
    if (userIds.isEmpty) return profiles;
    
    try {
      // Firestore 'in' query limit is 10, so batch if needed
      const batchSize = 10;
      for (var i = 0; i < userIds.length; i += batchSize) {
        final batch = userIds.skip(i).take(batchSize).toList();
        
        final snapshot = await _firestore
            .collection('users')
            .where(FieldPath.documentId, whereIn: batch)
            .get();
        
        for (final doc in snapshot.docs) {
          if (doc.exists) {
            profiles[doc.id] = doc.data();
          }
        }
      }
    } catch (e) {
      appLogger.e('❌ Error fetching profiles', error: e);
    }
    
    return profiles;
  }

  /// Fetch single user profile
  Future<Map<String, dynamic>?> _fetchProfile(String userId) async {
    try {
      final doc = await _firestore.collection('users').doc(userId).get();  // Changed from 'profiles' to 'users'
      return doc.exists ? doc.data() : null;
    } catch (e) {
      appLogger.e('❌ Error fetching profile for $userId', error: e);
      return null;
    }
  }

  // ── Insert ─────────────────────────────────────────────────────────────────

  Future<void> postTextStatus({
    required String userId,
    required String content,
    String? backgroundColor,
  }) async {
    await _firestore.collection('status_updates').add({
      'user_id': userId,
      'type': 'text',
      'content': content,
      'background_color': backgroundColor,
      'created_at': FieldValue.serverTimestamp(),
      'expires_at': DateTime.now().add(const Duration(hours: 24)),
    });
  }

  Future<void> postImageStatus({
    required String userId,
    required String mediaUrl,
    String? content,
  }) async {
    await _firestore.collection('status_updates').add({
      'user_id': userId,
      'type': 'image',
      'media_url': mediaUrl,
      'content': content,
      'created_at': FieldValue.serverTimestamp(),
      'expires_at': DateTime.now().add(const Duration(hours: 24)),
    });
  }

  Future<void> postVideoStatus({
    required String userId,
    required String mediaUrl,
    String? content,
  }) async {
    await _firestore.collection('status_updates').add({
      'user_id': userId,
      'type': 'video',
      'media_url': mediaUrl,
      'content': content,
      'created_at': FieldValue.serverTimestamp(),
      'expires_at': DateTime.now().add(const Duration(hours: 24)),
    });
  }

  // ── Delete ─────────────────────────────────────────────────────────────────

  Future<void> deleteStatus(String statusId, String userId) async {
    await _firestore
        .collection('status_updates')
        .doc(statusId)
        .delete();
  }

  // ── Media Upload ───────────────────────────────────────────────────────────

  Future<String> uploadImage({
    required String userId,
    required String fileName,
    required List<int> bytes,
    String? localPath,
  }) async {
    try {
      print('[DEBUG] uploadImage called: fileName=$fileName, bytes.length=${bytes.length}, userId=$userId');
      appLogger.i('uploadImage called: fileName=$fileName, bytes.length=${bytes.length}, userId=$userId');
      
      final filePath = FirebaseStorageConfig.getStatusPath(userId, fileName);
      
      print('[DEBUG] About to call FirebaseStorageService.uploadBytes with filePath=$filePath');
      appLogger.i('About to call FirebaseStorageService.uploadBytes with filePath=$filePath');
      
      final url = await FirebaseStorageService.uploadBytes(
        bytes: bytes as Uint8List? ?? Uint8List.fromList(bytes),
        remoteFilePath: filePath,
      );
      
      print('[DEBUG] Firebase Storage upload succeeded: $url');
      appLogger.i('Firebase Storage upload succeeded: $url');
      return url;
    } catch (e, st) {
      print('[DEBUG] Failed to upload image: $e\n$st');
      appLogger.e('Failed to upload image', error: e, stackTrace: st);
      throw Exception('Failed to upload image: $e');
    }
  }

  Future<String> uploadVideo({
    required String userId,
    required String fileName,
    required List<int> bytes,
    String? localPath,
  }) async {
    try {
      appLogger.i('uploadVideo called: fileName=$fileName, bytes.length=${bytes.length}, userId=$userId');
      final filePath = FirebaseStorageConfig.getStatusPath(userId, fileName);
      
      appLogger.i('About to call FirebaseStorageService.uploadBytes with filePath=$filePath');
      
      final url = await FirebaseStorageService.uploadBytes(
        bytes: bytes as Uint8List? ?? Uint8List.fromList(bytes),
        remoteFilePath: filePath,
      );
      
      appLogger.i('Firebase Storage video upload succeeded: $url');
      return url;
    } catch (e, st) {
      appLogger.e('Failed to upload video', error: e, stackTrace: st);
      throw Exception('Failed to upload video: $e');
    }
  }

  // ── Views ──────────────────────────────────────────────────────────────────

  Future<void> recordView(String statusId, String userId) async {
    final docId = '$statusId-$userId';
    await _firestore.collection('status_views').doc(docId).set({
      'status_id': statusId,
      'user_id': userId,
      'viewed_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<List<Map<String, dynamic>>> fetchStatusViews(String statusId) async {
    try {
      final snapshot = await _firestore
          .collection('status_views')
          .where('status_id', isEqualTo: statusId)
          .orderBy('viewed_at', descending: true)
          .get();
      
      // Fetch user profiles for each viewer
      final views = <Map<String, dynamic>>[];
      for (final doc in snapshot.docs) {
        final data = doc.data();
        
        // Fetch user profile
        final userId = data['user_id'] as String?;
        if (userId != null) {
          try {
            final userDoc = await _firestore.collection('users').doc(userId).get();  // Changed from 'profiles' to 'users'
            if (userDoc.exists) {
              data['profiles'] = userDoc.data();
            }
          } catch (e) {
            print('[DEBUG STATUS SERVICE] Error fetching viewer profile for $userId: $e');
          }
        }
        
        views.add(data);
      }
      
      return views;
    } catch (e) {
      print('[DEBUG STATUS SERVICE] Error fetching status views: $e');
      return [];
    }
  }

  Future<int> fetchStatusViewCount(String statusId) async {
    final snapshot = await _firestore
        .collection('status_views')
        .where('status_id', isEqualTo: statusId)
        .count()
        .get();
    
    return snapshot.count ?? 0;
  }
}
