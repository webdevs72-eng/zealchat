import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';
import '../../../core/constants/app_theme.dart';
import '../../../core/utils/logger.dart';
import '../../../core/utils/phone_utils.dart';
import '../../../core/services/auth_persistence_service.dart';
import '../widgets/auth_debug_panel.dart';

/// Passcode Login Screen
/// 
/// Simple phone number + 4-6 digit passcode authentication
/// No OTP required - instant login for better UX
class PasscodeLoginScreen extends ConsumerStatefulWidget {
  const PasscodeLoginScreen({super.key});

  @override
  ConsumerState<PasscodeLoginScreen> createState() => _PasscodeLoginScreenState();
}

class _PasscodeLoginScreenState extends ConsumerState<PasscodeLoginScreen> {
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _passcodeController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  bool _isLoading = false;
  String? _phoneNumber;
  String? _errorMessage;
  bool _obscurePasscode = true;

  @override
  void dispose() {
    _phoneController.dispose();
    _passcodeController.dispose();
    super.dispose();
  }

  String _hashPasscode(String passcode) {
    return sha256.convert(utf8.encode(passcode)).toString();
  }

  Future<void> _signIn() async {
    if (_phoneNumber == null || _phoneNumber!.isEmpty) {
      setState(() => _errorMessage = 'Please enter a valid phone number');
      return;
    }

    if (_passcodeController.text.length < 4) {
      setState(() => _errorMessage = 'Please enter your passcode');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Log the original phone number from IntlPhoneField
      appLogger.i('🔍 [LOGIN] Original phone from field: $_phoneNumber');
      
      // Normalize phone number (handles 08107760478 vs 8107760478)
      final normalizedPhone = PhoneUtils.normalize(_phoneNumber!);
      appLogger.i('🔍 [LOGIN] After normalize: $normalizedPhone');
      
      final e164Phone = PhoneUtils.toE164(normalizedPhone);
      appLogger.i('🔍 [LOGIN] Final E.164 format: $e164Phone');

      // Query users by normalized phone number with timeout
      appLogger.i('Querying Firestore for user with phone_number: $e164Phone');
      final usersQuery = await _firestore
          .collection('users')
          .where('phone_number', isEqualTo: e164Phone)
          .limit(1)
          .get()
          .timeout(
            const Duration(seconds: 10),
            onTimeout: () {
              appLogger.e('Firestore query timed out');
              throw Exception('Connection timeout. Please check your internet connection.');
            },
          );

      appLogger.i('Query completed. Found ${usersQuery.docs.length} users');

      if (usersQuery.docs.isEmpty) {
        // Try alternative format: Maybe phone was stored without country code
        appLogger.w('No user found with E.164 format, trying without country code...');
        final usersQueryAlt = await _firestore
            .collection('users')
            .where('phone_number', isEqualTo: normalizedPhone)
            .limit(1)
            .get()
            .timeout(const Duration(seconds: 10));
        
        if (usersQueryAlt.docs.isEmpty) {
          setState(() => _errorMessage = 'No account found with this phone number. Original: $_phoneNumber, Normalized: $normalizedPhone, E.164: $e164Phone');
          return;
        } else {
          // Found with alternative format
          appLogger.i('✅ Found user with alternative format: $normalizedPhone');
          final userDoc = usersQueryAlt.docs.first;
          final userData = userDoc.data();
          final storedPasscodeHash = userData['passcode_hash'] as String?;
          final email = userData['email'] as String?;

          if (storedPasscodeHash == null) {
            setState(() => _errorMessage = 'Account not properly set up. Please register again.');
            return;
          }

          // Verify passcode
          final enteredPasscodeHash = _hashPasscode(_passcodeController.text);
          if (enteredPasscodeHash != storedPasscodeHash) {
            setState(() => _errorMessage = 'Incorrect passcode');
            return;
          }

          appLogger.i('✅ Passcode verified, signing in...');

          // Sign in with email and passcode
          if (email == null) {
            setState(() => _errorMessage = 'Account email not found. Please contact support.');
            return;
          }

          try {
            await _auth.signInWithEmailAndPassword(
              email: email,
              password: _passcodeController.text,
            );
            
            appLogger.i('✅ Signed in successfully');
            
            final user = _auth.currentUser;
            if (user != null) {
              await AuthPersistenceService.saveAuthState(user);
            }

            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('✅ Signed in successfully!'),
                  backgroundColor: Colors.green,
                  duration: Duration(seconds: 2),
                ),
              );
            }
            return;
          } on FirebaseAuthException catch (authError) {
            _handleAuthError(authError);
            return;
          }
        }
      }

      final userDoc = usersQuery.docs.first;
      final userData = userDoc.data();
      final storedPasscodeHash = userData['passcode_hash'] as String?;
      final email = userData['email'] as String?;

      if (storedPasscodeHash == null) {
        setState(() => _errorMessage = 'Account not properly set up. Please register again.');
        return;
      }

      // Verify passcode
      final enteredPasscodeHash = _hashPasscode(_passcodeController.text);
      if (enteredPasscodeHash != storedPasscodeHash) {
        setState(() => _errorMessage = 'Incorrect passcode');
        return;
      }

      appLogger.i('✅ Passcode verified, signing in...');

      // Sign in with email and passcode
      if (email == null) {
        setState(() => _errorMessage = 'Account email not found. Please contact support.');
        return;
      }

      try {
        // Try signing in with email and passcode as password
        await _auth.signInWithEmailAndPassword(
          email: email,
          password: _passcodeController.text,
        );
        
        appLogger.i('✅ Signed in successfully');
        
        // Save auth state for persistence tracking
        final user = _auth.currentUser;
        if (user != null) {
          await AuthPersistenceService.saveAuthState(user);
        }
      } on FirebaseAuthException catch (authError) {
        _handleAuthError(authError);
        return;
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Signed in successfully!'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
        // Navigation will be handled automatically by auth state change
      }
    } catch (e) {
      appLogger.e('Sign in error', error: e);
      setState(() => _errorMessage = 'Sign in failed: ${e.toString()}');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleAuthError(FirebaseAuthException authError) {
    appLogger.e('Firebase Auth error: ${authError.code} - ${authError.message}');
    
    // If wrong-password, the Firebase Auth password is out of sync with passcode
    if (authError.code == 'wrong-password' || authError.code == 'invalid-credential') {
      // Update Firebase Auth password to match passcode
      appLogger.w('Password mismatch detected, attempting to sync Firebase Auth password...');
      
      setState(() => _errorMessage = 
        'Your account needs password synchronization. Please use "Forgot Passcode" to reset.');
    } else if (authError.code == 'user-not-found') {
      setState(() => _errorMessage = 'Firebase Auth account not found. Please register again.');
    } else if (authError.code == 'user-disabled') {
      setState(() => _errorMessage = 'Your account has been disabled. Please contact support.');
    } else if (authError.code == 'too-many-requests') {
      setState(() => _errorMessage = 'Too many failed attempts. Please try again later.');
    } else {
      setState(() => _errorMessage = 'Sign in failed: ${authError.message}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppColors.bgDark : AppColors.bgLight,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 20),
              Icon(
                Icons.lock_person_rounded,
                size: 80,
                color: AppColors.primary.withValues(alpha: 0.8),
              ),
              const SizedBox(height: 24),
              Text(
                'Sign In',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                'Enter your phone number and passcode',
                style: TextStyle(
                  fontSize: 15,
                  color: isDark ? AppColors.textSecondaryDark : AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 40),

              if (_errorMessage != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: Colors.red[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.red[300]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.error_outline, color: Colors.red[700]),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _errorMessage!,
                          style: TextStyle(color: Colors.red[700]),
                        ),
                      ),
                    ],
                  ),
                ),

              // Phone Number Field
              IntlPhoneField(
                controller: _phoneController,
                decoration: InputDecoration(
                  labelText: 'Phone Number',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.phone),
                ),
                initialCountryCode: 'NG',
                onChanged: (phone) {
                  setState(() {
                    _phoneNumber = phone.completeNumber;
                    _errorMessage = null;
                  });
                },
              ),
              const SizedBox(height: 16),

              // Passcode Field
              TextField(
                controller: _passcodeController,
                decoration: InputDecoration(
                  labelText: 'Passcode',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  prefixIcon: const Icon(Icons.lock),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePasscode ? Icons.visibility : Icons.visibility_off,
                    ),
                    onPressed: () {
                      setState(() => _obscurePasscode = !_obscurePasscode);
                    },
                  ),
                  hintText: '4-6 digits',
                ),
                keyboardType: TextInputType.number,
                obscureText: _obscurePasscode,
                maxLength: 6,
                onChanged: (_) => setState(() => _errorMessage = null),
                onSubmitted: (_) => _signIn(),
              ),
              const SizedBox(height: 24),

              // Sign In Button
              ElevatedButton(
                onPressed: _isLoading ? null : _signIn,
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text(
                        'Sign In',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                      ),
              ),

              const SizedBox(height: 16),

              // Forgot Passcode (Future implementation)
              TextButton(
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Contact support to reset your passcode'),
                    ),
                  );
                },
                child: const Text('Forgot Passcode?'),
              ),
              
              const SizedBox(height: 32),
              
              // Debug Panel - Remove after issue is resolved
              const AuthDebugPanel(),
            ],
          ),
        ),
      ),
    );
  }
}
