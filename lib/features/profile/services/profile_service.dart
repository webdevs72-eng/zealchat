import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/firebase_storage_service.dart';
import '../../../../core/config/firebase_storage_config.dart';
import '../../../../core/services/profile_cache_service.dart';

class ProfileService {
  final FirebaseFirestore _firestore;

  ProfileService({
    FirebaseFirestore? firestore,
  })  : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<Map<String, dynamic>> fetchProfile(String userId) async {
    appLogger.i('Fetching profile for user: $userId');
    try {
      // Try cache first
      final cached = await ProfileCacheService.instance.getProfile(userId);
      if (cached != null) {
        return {...cached, 'id': userId};
      }
      
      // Not in cache, fetch from Firestore
      final doc = await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .get();
      
      if (doc.exists) {
        appLogger.i('Profile fetched successfully');
        final data = doc.data();
        if (data == null) {
          throw Exception('Profile document exists but has no data');
        }
        
        // Cache it
        ProfileCacheService.instance.getProfile(userId); // This will cache it
        
        return {...data, 'id': doc.id};
      }
      
      appLogger.i('Profile not found, creating one for user: $userId');
      return await createProfileIfNotExists(userId);
    } catch (e) {
      appLogger.e('Fetch profile failed', error: e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> createProfileIfNotExists(String userId, {
    String? username,
    String? fullName,
  }) async {
    appLogger.i('Creating profile if not exists for user: $userId');
    
    final defaultData = <String, dynamic>{
      'username': username ?? 'user_$userId',
      'full_name': fullName ?? 'User',
      'avatar_url': null,
      'bio': null,
      'phone_number': null,
      'phone_verified': false,
      'is_merchant': false,
      'is_online': true,
      'location': null,
      'cover_image_url': null,
      'created_at': FieldValue.serverTimestamp(),
      'updated_at': FieldValue.serverTimestamp(),
      'last_seen_at': FieldValue.serverTimestamp(),
    };

    try {
      await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .set(defaultData, SetOptions(merge: true));
      
      final doc = await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .get();
      
      appLogger.i('Profile created/retrieved successfully');
      final data = doc.data();
      if (data == null) {
        throw Exception('Failed to retrieve profile after creation');
      }
      // Always include the ID field
      return {...data, 'id': doc.id};
    } catch (e) {
      appLogger.e('Create profile failed', error: e);
      rethrow;
    }
  }

  Future<Map<String, dynamic>> updateProfile({
    required String userId,
    String? username,
    String? fullName,
    String? bio,
    String? phoneNumber,
    String? location,
  }) async {
    appLogger.i('Updating profile for user: $userId');
    final updates = <String, dynamic>{};
    
    if (username != null) updates['username'] = username;
    if (fullName != null) updates['full_name'] = fullName;
    if (bio != null) updates['bio'] = bio;
    if (phoneNumber != null) updates['phone_number'] = phoneNumber;
    if (location != null) updates['location'] = location;
    updates['updated_at'] = FieldValue.serverTimestamp();

    try {
      // Invalidate cache before updating
      ProfileCacheService.instance.invalidate(userId);
      
      // Use set with merge instead of update to avoid errors if profile doesn't exist
      await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .set(updates, SetOptions(merge: true));
      
      final doc = await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .get();
      
      if (!doc.exists) {
        // Profile still doesn't exist, create it
        appLogger.w('Profile not found after update, creating...');
        return await createProfileIfNotExists(userId, username: username, fullName: fullName);
      }
      
      appLogger.i('Profile updated successfully');
      final data = doc.data();
      if (data == null) {
        throw Exception('Failed to retrieve profile after update');
      }
      return {...data, 'id': doc.id};
    } catch (e) {
      appLogger.e('Update profile failed', error: e);
      rethrow;
    }
  }

  Future<String> uploadProfileImage({
    required String userId,
    required File file,
  }) async {
    appLogger.i('Uploading profile image for user: $userId');
    try {
      final fileExt = file.path.split('.').last;
      final filePath = FirebaseStorageConfig.getAvatarPath(userId, fileExt);

      // Upload to Firebase Storage
      final publicUrl = await FirebaseStorageService.uploadFile(
        filePath: file.path,
        remoteFilePath: filePath,
      );
      
      // Invalidate cache before updating
      ProfileCacheService.instance.invalidate(userId);
      
      // Check if profile exists, create if not
      final doc = await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .get();
      
      if (!doc.exists) {
        appLogger.w('Profile not found during image upload, creating profile');
        await createProfileIfNotExists(userId);
      }
      
      // Update Firestore with new URL - use set with merge to avoid errors if profile doesn't exist
      await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .set({
            'avatar_url': publicUrl,
            'updated_at': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));

      appLogger.i('Profile image uploaded successfully: $publicUrl');
      return publicUrl;
    } catch (e) {
      appLogger.e('Upload profile image failed', error: e);
      rethrow;
    }
  }

  Stream<Map<String, dynamic>?> listenToProfile(String userId) {
    appLogger.i('Listening to profile changes for user: $userId');
    return _firestore
        .collection(FirebaseConstants.profilesCollection)
        .doc(userId)
        .snapshots()
        .map((doc) {
          if (doc.exists) {
            appLogger.i('Received profile stream event');
            final data = doc.data();
            if (data == null) return null;
            // Include the document ID in the returned data
            return {...data, 'id': doc.id};
          }
          return null;
        })
        .handleError((error) {
          appLogger.e('Profile stream error', error: error);
          throw error;
        });
  }
}
