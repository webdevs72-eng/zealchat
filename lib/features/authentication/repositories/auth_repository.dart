import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../models/user_profile.dart';
import '../services/auth_service.dart';

class AuthRepository {
  final AuthService _authService;
  final FirebaseFirestore _firestore;

  AuthRepository(this._authService, [FirebaseFirestore? firestore])
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Future<UserProfile?> signUpWithEmail({
    required String email,
    required String password,
    required String username,
    required String fullName,
  }) async {
    try {
      final credential = await _authService.signUpWithEmail(
        email: email,
        password: password,
        username: username,
        fullName: fullName,
      );
      
      if (credential.user != null) {
        // Create profile document
        await _createUserProfile(credential.user!.uid, username, fullName);
        return await fetchUserProfile(credential.user!.uid);
      }
      return null;
    } catch (e) {
      appLogger.e('Sign up failed', error: e);
      rethrow;
    }
  }

  Future<UserProfile?> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      if (credential.user != null) {
        return await fetchUserProfile(credential.user!.uid);
      }
      return null;
    } catch (e) {
      appLogger.e('Sign in failed', error: e);
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      await _authService.signOut();
    } catch (e) {
      appLogger.e('Sign out failed', error: e);
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _authService.sendPasswordResetEmail(email);
    } catch (e) {
      appLogger.e('Password reset email failed', error: e);
      rethrow;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      await _authService.resendVerificationEmail();
    } catch (e) {
      appLogger.e('Resend verification email failed', error: e);
      rethrow;
    }
  }

  Future<void> updateUserPassword(String newPassword) async {
    try {
      await _authService.updateUserPassword(newPassword);
    } catch (e) {
      appLogger.e('Update password failed', error: e);
      rethrow;
    }
  }

  bool get isEmailVerified => _authService.isEmailVerified;

  Future<UserProfile?> fetchUserProfile(String userId) async {
    try {
      final doc = await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .get();
      
      if (doc.exists) {
        final data = doc.data();
        if (data == null) throw Exception('Profile document exists but has no data');
        return UserProfile.fromJson(data);
      }
      return null;
    } catch (e) {
      appLogger.e('Fetch user profile failed', error: e);
      return null;
    }
  }

  Future<void> _createUserProfile(
    String userId,
    String username,
    String fullName,
  ) async {
    try {
      await _firestore
          .collection(FirebaseConstants.profilesCollection)
          .doc(userId)
          .set({
        'id': userId,
        'username': username,
        'full_name': fullName,
        'avatar_url': null,
        'bio': null,
        'phone_number': null,
        'location': null,
        'cover_image_url': null,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      appLogger.e('Create user profile failed', error: e);
      rethrow;
    }
  }

  User? get currentUser => _authService.currentUser;
  Stream<User?> get authStateChanges => _authService.authStateChanges;
}
