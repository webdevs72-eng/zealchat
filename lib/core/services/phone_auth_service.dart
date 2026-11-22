import 'dart:async';
import 'dart:math';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../utils/logger.dart';
import 'sendchamp_sms_service.dart';

/// Phone Authentication Service - SendChamp Only
/// 
/// Simplified phone authentication that uses SendChamp exclusively for OTP.
/// Bypasses Firebase phone auth to avoid SafetyNet/SHA fingerprint issues.
/// 
/// Flow:
/// 1. Send OTP via SendChamp SMS
/// 2. Verify OTP on client side
/// 3. Create Firebase Auth user with phone number
/// 4. Store phone in Firestore profile
class PhoneAuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  PhoneAuthService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  // Store verification IDs and OTPs temporarily
  final Map<String, _VerificationData> _verificationStore = {};

  /// Send OTP to phone number via SendChamp (WhatsApp or SMS)
  /// 
  /// Parameters:
  /// - [phoneNumber]: Phone number in E.164 format (e.g., +2348012345678)
  /// - [sendchampApiKey]: SendChamp API key (from admin settings)
  /// - [sendchampSenderId]: SendChamp sender ID (from admin settings, optional)
  /// - [channel]: Preferred channel - 'auto' (WhatsApp first, SMS fallback), 'whatsapp', or 'sms'
  /// - [onCodeSent]: Callback when OTP is sent successfully (receives verificationId and channel)
  /// - [onError]: Callback when error occurs
  /// 
  /// Returns map with:
  /// - verificationId: ID for later use with verifyOTP()
  /// - channel: actual channel used ('whatsapp' or 'sms')
  Future<Map<String, dynamic>?> sendOTP({
    required String phoneNumber,
    String? sendchampApiKey,
    String? sendchampSenderId,
    String channel = 'auto',
    Function(String verificationId, String channel)? onCodeSent,
    Function(String error)? onError,
  }) async {
    try {
      appLogger.i('📱 Starting phone verification for: $phoneNumber');

      // Validate phone number format
      if (!phoneNumber.startsWith('+')) {
        throw Exception('Phone number must be in E.164 format (start with +)');
      }

      // Validate phone number has correct digit count
      // Remove '+' and check digits
      final digits = phoneNumber.substring(1);
      
      // For Nigerian numbers (+234): must have exactly 13 digits total (234 + 10 digits)
      if (digits.startsWith('234')) {
        if (digits.length != 13) {
          throw Exception(
            'Invalid Nigerian phone number. Expected format: +234XXXXXXXXXX (13 digits total). '
            'You entered: $phoneNumber (${digits.length} digits after +)'
          );
        }
      } else {
        // For other countries: 10-15 digits total
        if (digits.length < 10 || digits.length > 15) {
          throw Exception(
            'Invalid phone number length. Expected 10-15 digits after country code. '
            'You entered: $phoneNumber (${digits.length} digits after +)'
          );
        }
      }

      // Validate SendChamp API key
      if (sendchampApiKey == null || sendchampApiKey.isEmpty) {
        final errorMsg = 'SendChamp API key not configured in admin settings';
        appLogger.e(errorMsg);
        onError?.call(errorMsg);
        return null;
      }

      // Use SendChamp's built-in OTP API (handles WhatsApp/SMS automatically)
      appLogger.i('📧 Sending OTP via SendChamp ($channel) for: $phoneNumber');
      final result = await SendChampSmsService.sendOTPViaSendChamp(
        phoneNumber: phoneNumber,
        apiKey: sendchampApiKey,
        channel: channel,
      );

      if (result['success'] == true) {
        // Generate a verification ID for our system
        final String verificationId = _generateVerificationId();
        final String usedChannel = result['channel'] ?? 'sms';
        final String? reference = result['reference'];

        // Store verification data
        _verificationStore[verificationId] = _VerificationData(
          phoneNumber: phoneNumber,
          otp: '', // OTP is managed by SendChamp, we don't store it
          createdAt: DateTime.now(),
          sendchampReference: reference,
          channel: usedChannel,
        );

        appLogger.i('✅ OTP sent successfully via $usedChannel');
        onCodeSent?.call(verificationId, usedChannel);
        
        return {
          'verificationId': verificationId,
          'channel': usedChannel,
          'success': true,
        };
      }

      // SendChamp failed
      final errorMsg = result['error'] ?? 'Failed to send OTP via SendChamp';
      appLogger.e(errorMsg);
      onError?.call(errorMsg);
      return null;
      
    } catch (e, stackTrace) {
      appLogger.e('Phone verification failed', error: e, stackTrace: stackTrace);
      onError?.call(e.toString());
      return null;
    }
  }

  /// Verify OTP code
  /// 
  /// Validates the OTP code entered by the user using SendChamp's verification API.
  /// 
  /// Parameters:
  /// - [verificationId]: The verification ID returned by sendOTP()
  /// - [otp]: The 6-digit OTP code entered by user
  /// - [sendchampApiKey]: SendChamp API key (required for verification)
  /// 
  /// Returns:
  /// - true if verification successful
  /// - false if verification failed
  Future<bool> verifyOTP({
    required String verificationId,
    required String otp,
    String? sendchampApiKey,
  }) async {
    try {
      appLogger.i('🔐 Verifying OTP for verification ID: $verificationId');

      // Get verification data
      final verificationData = _verificationStore[verificationId];
      if (verificationData == null) {
        appLogger.e('Verification ID not found or expired');
        throw Exception('Verification session expired. Please request a new OTP.');
      }

      // Check if OTP is expired (5 minutes)
      if (DateTime.now().difference(verificationData.createdAt).inMinutes > 5) {
        _verificationStore.remove(verificationId);
        appLogger.e('OTP expired');
        throw Exception('OTP expired. Please request a new one.');
      }

      // If we have a SendChamp reference, verify with SendChamp API
      if (verificationData.sendchampReference != null && sendchampApiKey != null) {
        appLogger.i('Verifying OTP with SendChamp API');
        final isValid = await SendChampSmsService.verifyOTPViaSendChamp(
          reference: verificationData.sendchampReference!,
          otp: otp,
          apiKey: sendchampApiKey,
        );

        if (isValid) {
          appLogger.i('✅ OTP verified successfully via SendChamp');
          return true;
        } else {
          appLogger.e('Invalid OTP (SendChamp verification failed)');
          throw Exception('Invalid OTP. Please try again.');
        }
      } else {
        // Fallback: client-side verification (for backward compatibility)
        if (verificationData.otp == otp) {
          appLogger.i('✅ OTP verified successfully (client-side)');
          return true;
        } else {
          appLogger.e('Invalid OTP (client-side verification failed)');
          throw Exception('Invalid OTP. Please try again.');
        }
      }
    } catch (e, stackTrace) {
      appLogger.e('OTP verification failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Get phone number for a verified session
  String? getPhoneNumber(String verificationId) {
    return _verificationStore[verificationId]?.phoneNumber;
  }

  /// Sign in or create user with phone number
  /// 
  /// After OTP verification, this creates/signs in the Firebase Auth user.
  /// Uses anonymous auth + phone number linking strategy.
  /// 
  /// Parameters:
  /// - [verificationId]: The verification ID (must be verified first)
  /// - [otp]: The verified OTP code
  /// - [sendchampApiKey]: SendChamp API key (for OTP verification)
  /// 
  /// Returns UserCredential for the signed-in user
  Future<UserCredential?> signInWithPhone({
    required String verificationId,
    required String otp,
    String? sendchampApiKey,
  }) async {
    try {
      // First verify the OTP
      final isValid = await verifyOTP(
        verificationId: verificationId,
        otp: otp,
        sendchampApiKey: sendchampApiKey,
      );
      if (!isValid) {
        throw Exception('OTP verification failed');
      }

      final verificationData = _verificationStore[verificationId];
      if (verificationData == null) {
        throw Exception('Verification data not found');
      }

      final phoneNumber = verificationData.phoneNumber;
      appLogger.i('📱 Signing in user with phone: $phoneNumber');

      // Check if user already exists with this phone number
      final existingUserDoc = await _firestore
          .collection('users')  // Changed from 'profiles' to 'users'
          .where('phone_number', isEqualTo: phoneNumber)
          .limit(1)
          .get();

      if (existingUserDoc.docs.isNotEmpty) {
        // User exists - sign in with their existing account
        final userId = existingUserDoc.docs.first.id;
        appLogger.i('Found existing user: $userId');
        
        // For existing users, we need to sign them in
        // We'll use a custom token approach or anonymous auth
        // For simplicity, let's use email/password with phone as email
        final email = '${phoneNumber.replaceAll('+', '')}@zealchat.phone';
        final password = _generatePasswordFromPhone(phoneNumber);
        
        try {
          // Try to sign in with existing credentials
          final userCredential = await _auth.signInWithEmailAndPassword(
            email: email,
            password: password,
          );
          
          // Clean up verification data
          _verificationStore.remove(verificationId);
          
          appLogger.i('✅ Existing user signed in successfully');
          return userCredential;
        } catch (e) {
          appLogger.w('Failed to sign in existing user, may need password reset: $e');
          throw Exception('Account exists but sign-in failed. Please contact support.');
        }
      } else {
        // New user - will be created in the registration flow
        // Just verify OTP and return null to indicate new user
        appLogger.i('New user - registration required');
        return null;
      }
    } catch (e, stackTrace) {
      appLogger.e('Phone sign-in failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Register new user with phone number
  /// 
  /// Creates a new Firebase Auth user and Firestore profile
  /// 
  /// Parameters:
  /// - [verificationId]: The verification ID (must be verified first)
  /// - [otp]: The verified OTP code
  /// - [username]: User's username
  /// - [fullName]: User's full name
  /// - [sendchampApiKey]: SendChamp API key (for OTP verification)
  /// 
  /// Returns UserCredential for the newly created user
  Future<UserCredential?> registerWithPhone({
    required String verificationId,
    required String otp,
    required String username,
    required String fullName,
    String? sendchampApiKey,
  }) async {
    try {
      // First verify the OTP
      final isValid = await verifyOTP(
        verificationId: verificationId,
        otp: otp,
        sendchampApiKey: sendchampApiKey,
      );
      if (!isValid) {
        throw Exception('OTP verification failed');
      }

      final verificationData = _verificationStore[verificationId];
      if (verificationData == null) {
        throw Exception('Verification data not found');
      }

      final phoneNumber = verificationData.phoneNumber;
      appLogger.i('📱 Registering new user with phone: $phoneNumber');

      // Create email/password account (using phone as email)
      final email = '${phoneNumber.replaceAll('+', '')}@zealchat.phone';
      final password = _generatePasswordFromPhone(phoneNumber);

      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user == null) {
        throw Exception('Failed to create user');
      }

      appLogger.i('✅ Firebase Auth user created: ${user.uid}');

      // Create Firestore profile
      await _firestore.collection('users').doc(user.uid).set({  // Changed from 'profiles' to 'users'
        'username': username,
        'full_name': fullName,
        'phone_number': phoneNumber,
        'phone_verified': true,
        'avatar_url': null,
        'bio': null,
        'is_merchant': false,
        'is_online': true,
        'last_seen_at': FieldValue.serverTimestamp(),
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Also create users collection entry
      await _firestore.collection('users').doc(user.uid).set({
        'email': email,
        'phone_number': phoneNumber,
        'is_admin': false,
        'is_suspended': false,
        'role': 'user',
        'created_at': FieldValue.serverTimestamp(),
        'updated_at': FieldValue.serverTimestamp(),
      });

      // Clean up verification data
      _verificationStore.remove(verificationId);

      appLogger.i('✅ User registration completed successfully');
      return userCredential;
      
    } catch (e, stackTrace) {
      appLogger.e('Phone registration failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  /// Link phone number to existing user account (not used in current flow)
  Future<void> linkPhoneToAccount({
    required String verificationId,
    required String otp,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) {
        throw Exception('No user logged in');
      }

      final isValid = await verifyOTP(verificationId: verificationId, otp: otp);
      if (!isValid) {
        throw Exception('OTP verification failed');
      }

      final phoneNumber = _verificationStore[verificationId]?.phoneNumber;
      if (phoneNumber == null) {
        throw Exception('Phone number not found');
      }

      // Update user profile in Firestore
      await _firestore.collection('users').doc(user.uid).update({  // Changed from 'profiles' to 'users'
        'phone_number': phoneNumber,
        'phone_verified': true,
        'updated_at': FieldValue.serverTimestamp(),
      });

      _verificationStore.remove(verificationId);
      appLogger.i('✅ Phone number linked successfully to user: ${user.uid}');
    } catch (e, stackTrace) {
      appLogger.e('Link phone failed', error: e, stackTrace: stackTrace);
      rethrow;
    }
  }

  // ============================================================================
  // PRIVATE METHODS
  // ============================================================================

  /// Generate unique verification ID
  String _generateVerificationId() {
    final random = Random.secure();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final randomStr = List.generate(8, (_) => random.nextInt(16).toRadixString(16)).join();
    return 'verify_${timestamp}_$randomStr';
  }

  /// Generate deterministic password from phone number
  /// This is used to create email/password accounts from phone numbers
  String _generatePasswordFromPhone(String phoneNumber) {
    // Create a secure but reproducible password from phone number
    // Add salt and hash for security
    final salt = 'ZealChat_Phone_Auth_2024';
    final combined = '$phoneNumber$salt';
    return combined.hashCode.abs().toString().padLeft(16, '0');
  }

  /// Clear expired verification data (cleanup)
  void clearExpiredVerifications() {
    final now = DateTime.now();
    _verificationStore.removeWhere((key, value) {
      return now.difference(value.createdAt).inMinutes > 5;
    });
  }
}

// ============================================================================
// INTERNAL DATA CLASSES
// ============================================================================

class _VerificationData {
  final String phoneNumber;
  final String otp;
  final DateTime createdAt;
  final String? sendchampReference;
  final String? channel;

  _VerificationData({
    required this.phoneNumber,
    required this.otp,
    required this.createdAt,
    this.sendchampReference,
    this.channel,
  });
}
