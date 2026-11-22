import 'dart:async';
import 'dart:io';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/logger.dart';
import '../../authentication/models/user_profile.dart';
import '../../authentication/providers/auth_providers.dart';
import '../../merchants/providers/merchant_providers.dart';
import '../repositories/profile_repository.dart';
import '../services/profile_service.dart';

// Provider for Firestore instance
final firestoreProvider = Provider<FirebaseFirestore>((ref) {
  return FirebaseFirestore.instance;
});

// Provider for ProfileService
final profileServiceProvider = Provider<ProfileService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return ProfileService(firestore: firestore);
});

// Provider for ProfileRepository
final profileRepositoryProvider = Provider<ProfileRepository>((ref) {
  final profileService = ref.watch(profileServiceProvider);
  return ProfileRepository(profileService);
});

// Provider for current user profile (stream with fallback)
final currentUserProfileProvider = StreamProvider<UserProfile?>((ref) async* {
  final user = ref.watch(currentUserProvider);
  print('📊 [currentUserProfileProvider] User: ${user?.uid ?? "NULL"}');
  
  if (user == null) {
    print('⚠️ [currentUserProfileProvider] No user logged in');
    yield null;
    return;
  }
  
  final profileRepository = ref.watch(profileRepositoryProvider);
  
  // First, try to fetch via future (immediate load)
  try {
    print('📊 [currentUserProfileProvider] Fetching initial profile for ${user.uid}...');
    final initialProfile = await profileRepository.fetchProfile(user.uid);
    print('✅ [currentUserProfileProvider] Initial profile fetched: ${initialProfile?.fullName ?? "NULL"}');
    yield initialProfile;
  } catch (e, stack) {
    print('❌ [currentUserProfileProvider] Initial profile fetch failed: $e');
    appLogger.e('Initial profile fetch failed', error: e, stackTrace: stack);
  }
  
  // Then listen to stream
  try {
    print('📊 [currentUserProfileProvider] Starting profile stream for ${user.uid}...');
    await for (final profile in profileRepository.listenToProfile(user.uid)) {
      print('📊 [currentUserProfileProvider] Stream update: ${profile?.fullName ?? "NULL"}');
      yield profile;
    }
  } catch (e, stack) {
    print('❌ [currentUserProfileProvider] Profile stream failed: $e');
    appLogger.e('Profile stream failed', error: e, stackTrace: stack);
    // If stream fails, keep yielding the last known value or refetch periodically
    // For now, just try to refetch once
    try {
      final fallbackProfile = await profileRepository.fetchProfile(user.uid);
      print('✅ [currentUserProfileProvider] Fallback profile fetched: ${fallbackProfile?.fullName ?? "NULL"}');
      yield fallbackProfile;
    } catch (e2, stack2) {
      print('❌ [currentUserProfileProvider] Fallback fetch also failed: $e2');
      appLogger.e('Fallback profile fetch also failed', error: e2, stackTrace: stack2);
      yield null;
    }
  }
});

// Provider for current user profile (async value)
final currentUserProfileAsyncProvider = FutureProvider<UserProfile?>((ref) async {
  final user = ref.watch(currentUserProvider);
  if (user == null) return null;
  final profileRepository = ref.watch(profileRepositoryProvider);
  return await profileRepository.fetchProfile(user.uid);
});

// Provider for fetching any user profile by ID
final userProfileByIdProvider = FutureProvider.family<UserProfile?, String>((ref, userId) async {
  final profileRepository = ref.watch(profileRepositoryProvider);
  return await profileRepository.fetchProfile(userId);
});

// Provider for fetching merchant by user ID
final merchantByUserIdProvider = FutureProvider.family<dynamic, String>((ref, userId) async {
  final merchantRepository = ref.watch(merchantRepositoryProvider);
  try {
    return await merchantRepository.getMerchantByUserId(userId);
  } catch (e) {
    // Return null if no merchant found (user is not a merchant)
    return null;
  }
});


// Notifier for updating profile
// Notifier for updating profile - simplified to avoid "Future already completed" errors
class ProfileUpdateNotifier {
  ProfileUpdateNotifier(this.ref);
  final Ref ref;

  Future<void> updateProfile({
    String? username,
    String? fullName,
    String? bio,
    String? phoneNumber,
    File? profileImage,
  }) async {
    try {
      final user = ref.read(currentUserProvider);
      if (user == null) throw Exception('No user logged in');

      final profileRepository = ref.read(profileRepositoryProvider);
      
      // Update profile text fields if provided
      if (username != null || fullName != null || bio != null || phoneNumber != null) {
        await profileRepository.updateProfile(
          userId: user.uid,
          username: username,
          fullName: fullName,
          bio: bio,
          phoneNumber: phoneNumber,
        );
      }
      
      // Upload profile image if provided
      if (profileImage != null) {
        await profileRepository.uploadProfileImage(
          userId: user.uid,
          file: profileImage,
        );
      }
      
      // Invalidate to refresh the profile stream
      ref.invalidate(currentUserProfileProvider);
      ref.invalidate(currentUserProfileAsyncProvider);
    } catch (e, stackTrace) {
      appLogger.e('Update profile failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }
}

final profileUpdateProvider = Provider.autoDispose<ProfileUpdateNotifier>((ref) {
  return ProfileUpdateNotifier(ref);
});
