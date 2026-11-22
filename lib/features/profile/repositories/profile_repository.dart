import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../../authentication/models/user_profile.dart';
import '../services/profile_service.dart';

class ProfileRepository {
  final ProfileService _profileService;

  ProfileRepository(this._profileService);

  /// Converts Firestore Timestamps to ISO strings for JSON deserialization
  Map<String, dynamic> _convertTimestamps(Map<String, dynamic> data) {
    final converted = Map<String, dynamic>.from(data);
    final now = DateTime.now().toIso8601String();
    
    // Convert Firestore Timestamps to ISO strings
    for (var key in converted.keys) {
      if (converted[key] is Timestamp) {
        converted[key] = (converted[key] as Timestamp).toDate().toIso8601String();
      }
    }
    
    // Ensure required timestamp fields exist (Firestore update might not return them)
    if (!converted.containsKey('created_at') || converted['created_at'] == null) {
      converted['created_at'] = now;
    }
    if (!converted.containsKey('updated_at') || converted['updated_at'] == null) {
      converted['updated_at'] = now;
    }
    
    return converted;
  }

  Future<UserProfile?> fetchProfile(String userId) async {
    try {
      final data = await _profileService.fetchProfile(userId);
      final converted = _convertTimestamps(data);
      
      // Validate that all required fields exist
      final requiredFields = ['id', 'username', 'full_name', 'created_at', 'updated_at'];
      for (var field in requiredFields) {
        if (!converted.containsKey(field) || converted[field] == null) {
          appLogger.w('Missing required field: $field. Profile incomplete.');
          // Return null so UI can show KYC prompt
          return null;
        }
      }
      
      return UserProfile.fromJson(converted);
    } catch (e, stack) {
      appLogger.e('Fetch profile failed', error: e, stackTrace: stack);
      // Return null instead of rethrowing so UI can handle gracefully
      return null;
    }
  }

  Future<UserProfile?> createProfileIfNotExists(String userId, {
    String? username,
    String? fullName,
  }) async {
    try {
      final data = await _profileService.createProfileIfNotExists(
        userId,
        username: username,
        fullName: fullName,
      );
      final converted = _convertTimestamps(data);
      return UserProfile.fromJson(converted);
    } catch (e) {
      appLogger.e('Create profile failed', error: e);
      rethrow;
    }
  }

  Future<UserProfile?> updateProfile({
    required String userId,
    String? username,
    String? fullName,
    String? bio,
    String? phoneNumber,
  }) async {
    try {
      final data = await _profileService.updateProfile(
        userId: userId,
        username: username,
        fullName: fullName,
        bio: bio,
        phoneNumber: phoneNumber,
      );
      final converted = _convertTimestamps(data);
      return UserProfile.fromJson(converted);
    } catch (e) {
      appLogger.e('Update profile failed', error: e);
      rethrow;
    }
  }

  Future<String?> uploadProfileImage({
    required String userId,
    required File file,
  }) async {
    try {
      return await _profileService.uploadProfileImage(
        userId: userId,
        file: file,
      );
    } catch (e) {
      appLogger.e('Upload profile image failed', error: e);
      rethrow;
    }
  }

  Stream<UserProfile?> listenToProfile(String userId) {
    return _profileService.listenToProfile(userId).map((data) {
      if (data == null) return null;
      try {
        final converted = _convertTimestamps(data);
        
        // Validate that all required fields exist
        final requiredFields = ['id', 'username', 'full_name', 'created_at', 'updated_at'];
        for (var field in requiredFields) {
          if (!converted.containsKey(field) || converted[field] == null) {
            appLogger.w('Missing required field in stream: $field. Profile incomplete.');
            return null;
          }
        }
        
        return UserProfile.fromJson(converted);
      } catch (e, stack) {
        appLogger.e('Parse profile failed', error: e, stackTrace: stack);
        return null;
      }
    });
  }
}
