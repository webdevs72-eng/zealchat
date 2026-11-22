import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../core/utils/logger.dart';
import '../../../../core/constants/firebase_constants.dart';
import '../../../../core/services/auth_persistence_service.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthService({
    FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Future<UserCredential> signUpWithEmail({
    required String email,
    required String password,
    required String username,
    required String fullName,
    String? phoneNumber,
    String? passcodeHash,
  }) async {
    try {
      appLogger.i('========== SIGNUP START ==========');
      appLogger.i('Email: $email, Username: $username');
      
      // Step 1: Validate inputs
      if (email.isEmpty || password.isEmpty || username.isEmpty || fullName.isEmpty) {
        throw Exception('All fields are required');
      }
      
      // Step 2: Create user in Firebase Auth
      appLogger.i('Step 1: Creating Firebase Auth user...');
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      appLogger.i('✓ Auth user created: ${credential.user?.uid}');
      
      final user = credential.user;
      if (user == null) throw Exception('User creation returned null');

      // Step 3: Create user document in Firestore
      appLogger.i('Step 2: Creating Firestore users document...');
      final userData = {
        'uid': user.uid,
        'email': email,
        'username': username,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'phone_verified': phoneNumber != null ? true : false,
        'email_verified': user.emailVerified,
        'role': FirebaseConstants.roleCustomer,
        'is_suspended': false,
        'account_verified': false,
        if (passcodeHash != null) 'passcode_hash': passcodeHash,
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      };
      
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(user.uid)
          .set(userData);
      appLogger.i('✓ Firestore users document created');

      // Step 4: Send verification email
      appLogger.i('Step 4: Sending verification email...');
      try {
        await user.sendEmailVerification();
        appLogger.i('✓ Verification email sent');
      } catch (e) {
        appLogger.w('Could not send verification email: $e');
      }

      appLogger.i('========== SIGNUP SUCCESS ==========');
      return credential;
    } on FirebaseAuthException catch (e) {
      appLogger.e('========== AUTH ERROR ==========');
      appLogger.e('Code: ${e.code}');
      appLogger.e('Message: ${e.message}');
      appLogger.e('Full error: $e');
      rethrow;
    } on FirebaseException catch (e) {
      appLogger.e('========== FIREBASE ERROR ==========');
      appLogger.e('Code: ${e.code}');
      appLogger.e('Message: ${e.message}');
      appLogger.e('Full error: $e');
      rethrow;
    } catch (e, st) {
      appLogger.e('========== UNKNOWN ERROR ==========');
      appLogger.e('Error: $e');
      appLogger.e('Stack: $st');
      rethrow;
    }
  }

  Future<UserCredential> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      appLogger.i('========== SIGNIN START ==========');
      appLogger.i('Email: $email');
      
      if (email.isEmpty || password.isEmpty) {
        throw Exception('Email and password are required');
      }
      
      appLogger.i('Attempting Firebase Auth sign in...');
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      appLogger.i('✓ Auth sign in successful: ${credential.user?.uid}');
      
      // CRITICAL: Save auth state to secure storage (Android 17 fix)
      if (credential.user != null) {
        await AuthPersistenceService.saveAuthState(credential.user!);
      }
      
      // Verify user document exists
      appLogger.i('Verifying user profile in Firestore...');
      final userDoc = await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(credential.user!.uid)
          .get();
      
      if (!userDoc.exists) {
        appLogger.w('User document not found in Firestore, creating it...');
        await _firestore
            .collection(FirebaseConstants.usersCollection)
            .doc(credential.user!.uid)
            .set({
              'uid': credential.user!.uid,
              'email': email,
              'created_at': FieldValue.serverTimestamp(),
              'updated_at': FieldValue.serverTimestamp(),
            });
      } else {
        appLogger.i('✓ User profile exists in Firestore');
      }
      
      appLogger.i('========== SIGNIN SUCCESS ==========');
      return credential;
    } on FirebaseAuthException catch (e) {
      appLogger.e('========== AUTH ERROR ==========');
      appLogger.e('Code: ${e.code}');
      appLogger.e('Message: ${e.message}');
      appLogger.e('Full error: $e');
      rethrow;
    } on FirebaseException catch (e) {
      appLogger.e('========== FIREBASE ERROR ==========');
      appLogger.e('Code: ${e.code}');
      appLogger.e('Message: ${e.message}');
      appLogger.e('Full error: $e');
      rethrow;
    } catch (e, st) {
      appLogger.e('========== UNKNOWN ERROR ==========');
      appLogger.e('Error: $e');
      appLogger.e('Stack: $st');
      rethrow;
    }
  }

  Future<void> signOut() async {
    try {
      appLogger.i('Signing out');
      await _firebaseAuth.signOut();
      // Clear auth persistence state
      await AuthPersistenceService.clearAuthState();
      appLogger.i('Sign out successful');
    } catch (e) {
      appLogger.e('Sign out failed', error: e);
      rethrow;
    }
  }

  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await _firebaseAuth.sendPasswordResetEmail(email: email);
      appLogger.i('Password reset email sent to: $email');
    } catch (e) {
      appLogger.e('Password reset email failed', error: e);
      rethrow;
    }
  }

  Future<void> resendVerificationEmail() async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('No user logged in');
      }
      await user.sendEmailVerification();
      appLogger.i('Verification email resent to: ${user.email}');
    } catch (e) {
      appLogger.e('Resend verification email failed', error: e);
      rethrow;
    }
  }

  Future<void> updateUserPassword(String newPassword) async {
    try {
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('No user logged in');
      }
      await user.updatePassword(newPassword);
      appLogger.i('Password updated successfully');
    } catch (e) {
      appLogger.e('Update password failed', error: e);
      rethrow;
    }
  }

  bool get isEmailVerified => _firebaseAuth.currentUser?.emailVerified ?? false;

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  /// Permanently deletes the user account and all associated data
  /// This includes: profile, wallet, transactions, chats, products, orders, etc.
  Future<void> deleteAccount() async {
    try {
      appLogger.i('========== DELETE ACCOUNT START ==========');
      
      final user = _firebaseAuth.currentUser;
      if (user == null) {
        throw Exception('No user logged in');
      }
      
      final userId = user.uid;
      appLogger.i('Deleting account for user: $userId');

      // Step 1: Delete user document
      appLogger.i('Step 1: Deleting user profile...');
      await _firestore
          .collection(FirebaseConstants.usersCollection)
          .doc(userId)
          .delete();
      appLogger.i('✓ User profile deleted');

      // Step 2: Delete wallet document
      appLogger.i('Step 2: Deleting wallet...');
      try {
        await _firestore
            .collection(FirebaseConstants.walletCollection)
            .doc(userId)
            .delete();
        appLogger.i('✓ Wallet deleted');
      } catch (e) {
        appLogger.w('Wallet deletion failed (may not exist): $e');
      }

      // Step 3: Delete all transactions where user is involved
      appLogger.i('Step 3: Deleting transactions...');
      try {
        final transactionsQuery = await _firestore
            .collection(FirebaseConstants.transactionsCollection)
            .where('user_id', isEqualTo: userId)
            .get();
        
        for (var doc in transactionsQuery.docs) {
          await doc.reference.delete();
        }
        appLogger.i('✓ Deleted ${transactionsQuery.docs.length} transactions');
      } catch (e) {
        appLogger.w('Transaction deletion failed: $e');
      }

      // Step 4: Delete conversations where user is a participant
      appLogger.i('Step 4: Deleting conversations...');
      try {
        final conversationsQuery = await _firestore
            .collection(FirebaseConstants.conversationsCollection)
            .where('participant_ids', arrayContains: userId)
            .get();
        
        for (var doc in conversationsQuery.docs) {
          // Delete all messages in the conversation
          final messagesQuery = await doc.reference
              .collection('messages')
              .get();
          for (var msgDoc in messagesQuery.docs) {
            await msgDoc.reference.delete();
          }
          // Delete the conversation itself
          await doc.reference.delete();
        }
        appLogger.i('✓ Deleted ${conversationsQuery.docs.length} conversations');
      } catch (e) {
        appLogger.w('Conversation deletion failed: $e');
      }

      // Step 5: Delete products where user is the seller
      appLogger.i('Step 5: Deleting products...');
      try {
        final productsQuery = await _firestore
            .collection(FirebaseConstants.productsCollection)
            .where('seller_id', isEqualTo: userId)
            .get();
        
        for (var doc in productsQuery.docs) {
          await doc.reference.delete();
        }
        appLogger.i('✓ Deleted ${productsQuery.docs.length} products');
      } catch (e) {
        appLogger.w('Product deletion failed: $e');
      }

      // Step 6: Delete orders where user is buyer or seller
      appLogger.i('Step 6: Deleting orders...');
      try {
        // Delete orders where user is buyer
        final buyerOrdersQuery = await _firestore
            .collection(FirebaseConstants.ordersCollection)
            .where('buyer_id', isEqualTo: userId)
            .get();
        
        for (var doc in buyerOrdersQuery.docs) {
          await doc.reference.delete();
        }
        
        // Delete orders where user is seller
        final sellerOrdersQuery = await _firestore
            .collection(FirebaseConstants.ordersCollection)
            .where('seller_id', isEqualTo: userId)
            .get();
        
        for (var doc in sellerOrdersQuery.docs) {
          await doc.reference.delete();
        }
        
        appLogger.i('✓ Deleted ${buyerOrdersQuery.docs.length + sellerOrdersQuery.docs.length} orders');
      } catch (e) {
        appLogger.w('Order deletion failed: $e');
      }

      // Step 7: Delete notifications
      appLogger.i('Step 7: Deleting notifications...');
      try {
        final notificationsQuery = await _firestore
            .collection('notifications')
            .where('user_id', isEqualTo: userId)
            .get();
        
        for (var doc in notificationsQuery.docs) {
          await doc.reference.delete();
        }
        appLogger.i('✓ Deleted ${notificationsQuery.docs.length} notifications');
      } catch (e) {
        appLogger.w('Notification deletion failed: $e');
      }

      // Step 8: Delete FCM tokens
      appLogger.i('Step 8: Deleting FCM tokens...');
      try {
        final tokensQuery = await _firestore
            .collection('fcm_tokens')
            .where('user_id', isEqualTo: userId)
            .get();
        
        for (var doc in tokensQuery.docs) {
          await doc.reference.delete();
        }
        appLogger.i('✓ Deleted ${tokensQuery.docs.length} FCM tokens');
      } catch (e) {
        appLogger.w('FCM token deletion failed: $e');
      }

      // Step 9: Delete Firebase Auth account
      appLogger.i('Step 9: Deleting Firebase Auth account...');
      await user.delete();
      appLogger.i('✓ Firebase Auth account deleted');

      // Step 10: Clear local auth state
      await AuthPersistenceService.clearAuthState();
      appLogger.i('✓ Local auth state cleared');

      appLogger.i('========== DELETE ACCOUNT SUCCESS ==========');
    } on FirebaseAuthException catch (e) {
      appLogger.e('========== AUTH ERROR ==========');
      appLogger.e('Code: ${e.code}');
      appLogger.e('Message: ${e.message}');
      
      // If requires recent login, throw specific error
      if (e.code == 'requires-recent-login') {
        throw Exception('For security, please sign out and sign in again before deleting your account');
      }
      
      rethrow;
    } catch (e, st) {
      appLogger.e('========== DELETE ACCOUNT ERROR ==========');
      appLogger.e('Error: $e');
      appLogger.e('Stack: $st');
      rethrow;
    }
  }
}
